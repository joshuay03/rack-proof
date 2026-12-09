// Minimal HTTP/1.x probe server backed by Node.js's built-in `http` module (llhttp).
// Speaks Rack Proof's file-based observation protocol (RACK_PROOF_LOG, RACK_PROOF_RESPOND,
// RACK_PROOF_PORT_FILE) using native HTTP observations (no Rack CGI mapping).

import http from "node:http";
import fs from "node:fs";

const SYNC_PREFIX = "/__rack_proof__/";
const logPath = process.env.RACK_PROOF_LOG;
const respondPath = process.env.RACK_PROOF_RESPOND;
const portFile = process.env.RACK_PROOF_PORT_FILE;

let port = 0;
for (let i = 2; i < process.argv.length; i++) {
  if (process.argv[i] === "--port" && i + 1 < process.argv.length) {
    port = Number.parseInt(process.argv[++i], 10);
  }
}

const toHex = (buf) => Buffer.from(buf, typeof buf === "string" ? "latin1" : undefined).toString("hex");
const fromHex = (hex) => Buffer.from(hex, "hex");

let inFlight = 0;

function appendLog(obj) {
  const line = JSON.stringify(obj);
  if (logPath) {
    fs.appendFileSync(logPath, line + "\n");
  }
  return line;
}

function nextRespondDirective() {
  if (!respondPath || !fs.existsSync(respondPath)) return null;
  let parsed;
  try {
    parsed = JSON.parse(fs.readFileSync(respondPath, "utf8"));
  } catch {
    return null;
  }
  if (!Array.isArray(parsed)) return parsed;
  if (parsed.length === 0) return null;

  const countPath = `${respondPath}.count`;
  let idx = 0;
  try {
    idx = Number.parseInt(fs.readFileSync(countPath, "utf8").trim(), 10) || 0;
  } catch {
    idx = 0;
  }
  fs.writeFileSync(countPath, String(idx + 1));
  return parsed[Math.min(idx, parsed.length - 1)];
}

function rawFields(req) {
  const fields = [];
  const raw = req.rawHeaders || [];
  for (let i = 0; i + 1 < raw.length; i += 2) {
    fields.push([toHex(raw[i]), toHex(raw[i + 1])]);
  }
  return fields;
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let ended = false;
    req.on("data", (chunk) => chunks.push(chunk));
    req.on("end", () => {
      ended = true;
      resolve(Buffer.concat(chunks));
    });
    req.on("aborted", () => {
      if (!ended) reject(new Error("aborted"));
    });
    req.on("error", (err) => {
      if (!ended) reject(err);
    });
    req.on("close", () => {
      if (!ended && !req.complete) reject(new Error("closed before complete"));
    });
  });
}

const server = http.createServer(async (req, res) => {
  const url = req.url || "";
  const method = req.method || "";
  const protocol = `HTTP/${req.httpVersion}`;

  if (url.startsWith(SYNC_PREFIX)) {
    appendLog({
      http: {
        method: toHex(method),
        target: toHex(url),
        protocol: toHex(protocol),
        fields: [],
      },
      body: "",
      in_flight: inFlight,
    });
    res.writeHead(200, { "content-type": "text/plain" });
    res.end("ok");
    return;
  }

  inFlight += 1;
  try {
    const directive = nextRespondDirective();
    const readsBody = directive ? directive.reads_body !== false : true;
    let body = Buffer.alloc(0);
    if (readsBody) {
      try {
        body = await readBody(req);
      } catch {
        // Incomplete or aborted request body: do not log an invocation.
        if (!res.writableEnded) res.destroy();
        return;
      }
    }

    const delayMs = directive?.delay_ms || 0;
    if (delayMs > 0) {
      await new Promise((r) => setTimeout(r, delayMs));
    }

    const record = appendLog({
      http: {
        method: toHex(method),
        target: toHex(url),
        protocol: toHex(protocol),
        fields: rawFields(req),
      },
      body: body.toString("hex"),
    });

    const status = directive?.status ?? 200;
    const responseBody =
      directive && directive.body !== null && directive.body !== undefined
        ? fromHex(directive.body)
        : Buffer.from(record, "utf8");

    try {
      res.statusCode = status;
      if (directive?.headers && directive.headers.length > 0) {
        const grouped = new Map();
        for (const [nameHex, valueHex] of directive.headers) {
          const name = fromHex(nameHex).toString("latin1");
          const value = fromHex(valueHex).toString("latin1");
          const key = name.toLowerCase();
          if (!grouped.has(key)) {
            grouped.set(key, { name, values: [value] });
          } else {
            grouped.get(key).values.push(value);
          }
        }
        for (const { name, values } of grouped.values()) {
          res.setHeader(name, values.length === 1 ? values[0] : values);
        }
      } else if (!directive) {
        res.setHeader("content-type", "application/json");
      }

      if (method === "HEAD" || status === 204 || status === 304 || (status >= 100 && status < 200)) {
        res.end();
      } else {
        res.end(responseBody);
      }
    } catch {
      if (!res.headersSent) {
        try {
          res.statusCode = 500;
          res.end();
        } catch {
          res.destroy();
        }
      } else {
        res.destroy();
      }
    }
  } finally {
    inFlight -= 1;
  }
});

// Handle CONNECT requests as well (Node's http.Server emits 'connect' instead of 'request').
server.on("connect", (req, socket, head) => {
  inFlight += 1;
  try {
    const directive = nextRespondDirective();
    appendLog({
      http: {
        method: toHex(req.method || "CONNECT"),
        target: toHex(req.url || ""),
        protocol: toHex(`HTTP/${req.httpVersion}`),
        fields: rawFields(req),
      },
      body: (head || Buffer.alloc(0)).toString("hex"),
    });
    const status = directive?.status ?? 200;
    if (status >= 200 && status < 300) {
      socket.write(`HTTP/1.1 ${status} OK\r\n\r\n`);
    } else {
      socket.write(`HTTP/1.1 ${status} Refused\r\nContent-Length: 0\r\nConnection: close\r\n\r\n`);
    }
    socket.end();
  } finally {
    inFlight -= 1;
  }
});

server.listen(port, "127.0.0.1", () => {
  const actualPort = server.address().port;
  if (portFile) {
    fs.writeFileSync(`${portFile}.tmp`, `${actualPort}\n`);
    fs.renameSync(`${portFile}.tmp`, portFile);
  }
});

for (const sig of ["SIGTERM", "SIGINT"]) {
  process.on(sig, () => {
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(0), 500).unref();
  });
}
