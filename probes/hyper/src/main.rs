// Minimal HTTP/1.x probe server backed by Rust `hyper` (using `httparse`).
// Speaks Rack Proof's file-based observation protocol (RACK_PROOF_LOG, RACK_PROOF_RESPOND,
// RACK_PROOF_PORT_FILE) using native HTTP observations (no Rack CGI mapping).

use std::env;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::net::SocketAddr;
use std::sync::atomic::{AtomicI64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use bytes::Bytes;
use http::header::{HeaderName, HeaderValue};
use http::{Method, Request, Response, StatusCode, Version};
use http_body_util::{BodyExt, Full};
use hyper::body::Incoming;
use hyper::server::conn::http1;
use hyper::service::service_fn;
use hyper_util::rt::TokioIo;
use serde::{Deserialize, Serialize};
use tokio::net::TcpListener;

const SYNC_PREFIX: &str = "/__rack_proof__/";

struct Shared {
    log_path: Option<String>,
    respond_path: Option<String>,
    log_mu: Mutex<()>,
    respond_mu: Mutex<()>,
    in_flight: AtomicI64,
}

#[derive(Serialize)]
struct HttpObs {
    method: String,
    target: String,
    protocol: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    host: Option<String>,
    fields: Vec<[String; 2]>,
}

#[derive(Serialize)]
struct LogRecord {
    http: HttpObs,
    body: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    in_flight: Option<i64>,
}

#[derive(Deserialize)]
struct RespondDirective {
    status: Option<u16>,
    #[serde(default)]
    headers: Vec<[String; 2]>,
    body: Option<String>,
    reads_body: Option<bool>,
    #[serde(default)]
    delay_ms: u64,
}

fn to_hex(bytes: &[u8]) -> String {
    let mut out = String::with_capacity(bytes.len() * 2);
    for b in bytes {
        use std::fmt::Write as _;
        let _ = write!(&mut out, "{:02x}", b);
    }
    out
}

fn from_hex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 {
        return None;
    }
    let bytes = s.as_bytes();
    let mut out = Vec::with_capacity(bytes.len() / 2);
    for pair in bytes.chunks_exact(2) {
        let hi = (pair[0] as char).to_digit(16)?;
        let lo = (pair[1] as char).to_digit(16)?;
        out.push(((hi << 4) | lo) as u8);
    }
    Some(out)
}

fn version_str(v: Version) -> &'static str {
    match v {
        Version::HTTP_09 => "HTTP/0.9",
        Version::HTTP_10 => "HTTP/1.0",
        Version::HTTP_11 => "HTTP/1.1",
        Version::HTTP_2 => "HTTP/2.0",
        Version::HTTP_3 => "HTTP/3.0",
        _ => "HTTP/1.1",
    }
}

fn append_log(shared: &Shared, rec: &LogRecord) -> String {
    let line = serde_json::to_string(rec).unwrap_or_default();
    if let Some(ref path) = shared.log_path {
        let _guard = shared.log_mu.lock().unwrap();
        if let Ok(mut f) = OpenOptions::new().create(true).append(true).open(path) {
            let _ = writeln!(f, "{}", line);
        }
    }
    line
}

fn next_respond_directive(shared: &Shared) -> Option<RespondDirective> {
    let path = shared.respond_path.as_ref()?;
    let _guard = shared.respond_mu.lock().unwrap();
    let raw = fs::read_to_string(path).ok()?;
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    if trimmed.starts_with('[') {
        let mut list: Vec<RespondDirective> = serde_json::from_str(trimmed).ok()?;
        if list.is_empty() {
            return None;
        }
        let count_path = format!("{}.count", path);
        let idx = fs::read_to_string(&count_path)
            .ok()
            .and_then(|s| s.trim().parse::<usize>().ok())
            .unwrap_or(0);
        let _ = fs::write(&count_path, (idx + 1).to_string());
        let chosen = idx.min(list.len() - 1);
        Some(list.swap_remove(chosen))
    } else {
        serde_json::from_str(trimmed).ok()
    }
}

struct InFlightGuard(Arc<Shared>);
impl Drop for InFlightGuard {
    fn drop(&mut self) {
        self.0.in_flight.fetch_sub(1, Ordering::SeqCst);
    }
}

async fn handle(
    shared: Arc<Shared>,
    req: Request<Incoming>,
) -> Result<Response<Full<Bytes>>, hyper::Error> {
    let method = req.method().clone();
    let target = req.uri().to_string();
    let protocol = version_str(req.version()).to_string();

    if target.starts_with(SYNC_PREFIX) {
        let n = shared.in_flight.load(Ordering::SeqCst);
        append_log(
            &shared,
            &LogRecord {
                http: HttpObs {
                    method: to_hex(method.as_str().as_bytes()),
                    target: to_hex(target.as_bytes()),
                    protocol: to_hex(protocol.as_bytes()),
                    host: None,
                    fields: Vec::new(),
                },
                body: String::new(),
                in_flight: Some(n),
            },
        );
        return Ok(Response::builder()
            .status(StatusCode::OK)
            .header("content-type", "text/plain")
            .body(Full::new(Bytes::from_static(b"ok")))
            .unwrap());
    }

    shared.in_flight.fetch_add(1, Ordering::SeqCst);
    let _guard = InFlightGuard(shared.clone());

    let host = req
        .uri()
        .authority()
        .map(|a| to_hex(a.as_str().as_bytes()));
    let fields: Vec<[String; 2]> = req
        .headers()
        .iter()
        .map(|(k, v)| [to_hex(k.as_str().as_bytes()), to_hex(v.as_bytes())])
        .collect();

    let directive = next_respond_directive(&shared);
    let reads_body = directive
        .as_ref()
        .and_then(|d| d.reads_body)
        .unwrap_or(true);

    let body_bytes = if reads_body {
        match req.into_body().collect().await {
            Ok(collected) => collected.to_bytes(),
            Err(e) => return Err(e),
        }
    } else {
        Bytes::new()
    };

    if let Some(ref d) = directive {
        if d.delay_ms > 0 {
            tokio::time::sleep(Duration::from_millis(d.delay_ms)).await;
        }
    }

    let record = append_log(
        &shared,
        &LogRecord {
            http: HttpObs {
                method: to_hex(method.as_str().as_bytes()),
                target: to_hex(target.as_bytes()),
                protocol: to_hex(protocol.as_bytes()),
                host,
                fields,
            },
            body: to_hex(&body_bytes),
            in_flight: None,
        },
    );

    let status_num = directive.as_ref().and_then(|d| d.status).unwrap_or(200);
    let status = match StatusCode::from_u16(status_num) {
        Ok(s) => s,
        Err(_) => {
            return Ok(Response::builder()
                .status(StatusCode::INTERNAL_SERVER_ERROR)
                .body(Full::new(Bytes::new()))
                .unwrap());
        }
    };

    let mut builder = Response::builder().status(status);
    if let Some(ref d) = directive {
        for pair in &d.headers {
            let Some(name_bytes) = from_hex(&pair[0]) else {
                return Ok(Response::builder()
                    .status(StatusCode::INTERNAL_SERVER_ERROR)
                    .body(Full::new(Bytes::new()))
                    .unwrap());
            };
            let Some(val_bytes) = from_hex(&pair[1]) else {
                return Ok(Response::builder()
                    .status(StatusCode::INTERNAL_SERVER_ERROR)
                    .body(Full::new(Bytes::new()))
                    .unwrap());
            };
            let (Ok(name), Ok(val)) = (
                HeaderName::from_bytes(&name_bytes),
                HeaderValue::from_bytes(&val_bytes),
            ) else {
                return Ok(Response::builder()
                    .status(StatusCode::INTERNAL_SERVER_ERROR)
                    .body(Full::new(Bytes::new()))
                    .unwrap());
            };
            builder = builder.header(name, val);
        }
    } else {
        builder = builder.header("content-type", "application/json");
    }

    let resp_body = if method == Method::HEAD
        || status == StatusCode::NO_CONTENT
        || status == StatusCode::NOT_MODIFIED
        || status.is_informational()
    {
        Bytes::new()
    } else if let Some(ref d) = directive {
        if let Some(ref hex_body) = d.body {
            Bytes::from(from_hex(hex_body).unwrap_or_default())
        } else {
            Bytes::from(record)
        }
    } else {
        Bytes::from(record)
    };

    let response = match builder.body(Full::new(resp_body)) {
        Ok(r) => r,
        Err(_) => Response::builder()
            .status(StatusCode::INTERNAL_SERVER_ERROR)
            .body(Full::new(Bytes::new()))
            .unwrap(),
    };
    Ok(response)
}

#[tokio::main]
async fn main() {
    let args: Vec<String> = env::args().collect();
    let mut port: u16 = 0;
    let mut i = 1;
    while i < args.len() {
        if args[i] == "--port" && i + 1 < args.len() {
            port = args[i + 1].parse().unwrap_or(0);
            i += 2;
        } else {
            i += 1;
        }
    }

    let addr: SocketAddr = ([127, 0, 0, 1], port).into();
    let listener = TcpListener::bind(addr).await.expect("bind failed");
    let actual_port = listener.local_addr().expect("local_addr failed").port();

    if let Ok(port_file) = env::var("RACK_PROOF_PORT_FILE") {
        let tmp = format!("{}.tmp", port_file);
        let _ = fs::write(&tmp, format!("{}\n", actual_port));
        let _ = fs::rename(&tmp, &port_file);
    }

    let shared = Arc::new(Shared {
        log_path: env::var("RACK_PROOF_LOG").ok(),
        respond_path: env::var("RACK_PROOF_RESPOND").ok(),
        log_mu: Mutex::new(()),
        respond_mu: Mutex::new(()),
        in_flight: AtomicI64::new(0),
    });

    loop {
        tokio::select! {
            _ = tokio::signal::ctrl_c() => break,
            accept_res = listener.accept() => {
                let Ok((stream, _)) = accept_res else { continue };
                let io = TokioIo::new(stream);
                let shared = shared.clone();
                tokio::spawn(async move {
                    let svc = service_fn(move |req| handle(shared.clone(), req));
                    let _ = http1::Builder::new()
                        .serve_connection(io, svc)
                        .await;
                });
            }
        }
    }
}
