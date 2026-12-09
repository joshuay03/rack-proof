#!/usr/bin/env sh
set -eu

# Launch the compiled nginx probe binary with an isolated config and runtime
# directory inside the Rack Proof scenario workspace.

BINARY=""
PORT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --binary)
      BINARY="$2"
      shift 2
      ;;
    --port)
      PORT="$2"
      shift 2
      ;;
    *)
      echo "unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [ -z "$BINARY" ] || [ -z "$PORT" ]; then
  echo "usage: $0 --binary <path> --port <port>" >&2
  exit 2
fi

if [ -n "${RACK_PROOF_LOG:-}" ]; then
  WORK_DIR="$(dirname "$RACK_PROOF_LOG")/nginx"
else
  WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/rack-proof-nginx.XXXXXX")"
fi

mkdir -p "$WORK_DIR/logs" "$WORK_DIR/body"
CONF="$WORK_DIR/nginx.conf"

cat >"$CONF" <<EOF
daemon off;
master_process off;
worker_processes 1;
pid $WORK_DIR/nginx.pid;
error_log stderr notice;

env RACK_PROOF_LOG;
env RACK_PROOF_RESPOND;

events {
    worker_connections 1024;
}

http {
    access_log off;
    client_body_temp_path $WORK_DIR/body;
    client_body_buffer_size 16m;
    client_max_body_size 16m;
    keepalive_requests 10000;

    server {
        listen 127.0.0.1:$PORT;
        server_name _;

        rack_proof on;
    }
}
EOF

exec "$BINARY" -p "$WORK_DIR" -e stderr -c "$CONF"
