#!/usr/bin/env bash
# End-to-end 2-VM verification of pure Caddy + workerd bowring Caddyfile + newport proxy
set -euo pipefail

NEWPORT_IP=$(limactl shell test-newport -- sh -c "ip -4 addr | awk '/inet 192\.168\.104\./{print \$2}' | cut -d/ -f1 | head -n1")
if [ -z "$NEWPORT_IP" ]; then
  NEWPORT_IP=$(limactl shell test-newport -- sh -c "ip -4 -o addr show scope global | awk '{print \$4}' | cut -d/ -f1 | head -n1")
fi
if [ -z "$NEWPORT_IP" ]; then
  echo "ERROR: Could not detect test-newport IP"
  exit 1
fi
echo "Detected test-newport IP (simulated Tailscale): $NEWPORT_IP"

limactl shell test-bowring -- sudo bash -s "$NEWPORT_IP" <<'REMOTE'
set -euo pipefail
NEWPORT_IP="$1"

cat >/usr/local/bin/mock-upstream.py <<'PY'
import http.server, json, sys
name, port = sys.argv[1], int(sys.argv[2])
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        body = json.dumps({"upstream": name, "host": self.headers.get("Host"), "path": self.path}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *args): pass
http.server.HTTPServer(("127.0.0.1", port), H).serve_forever()
PY

pkill -f "[m]ock-upstream.py" || true
pkill -x caddy || true
nohup python3 /usr/local/bin/mock-upstream.py harrhy-hub 4200 >/tmp/hub.log 2>&1 &
nohup python3 /usr/local/bin/mock-upstream.py harrhy-telemetry 4220 >/tmp/tel.log 2>&1 &
sleep 1

export SITE_PREFIX="http://"
export CADDY_GLOBAL_OPTS="auto_https off"
export NEWPORT_ORIGIN="${NEWPORT_IP}:80"

caddy validate --config /mnt/infra-v2/hosts/bowring/Caddyfile --adapter caddyfile
nohup caddy run --config /mnt/infra-v2/hosts/bowring/Caddyfile --adapter caddyfile >/tmp/caddy.log 2>&1 &
sleep 1

check_body() {
  local host="$1" path="$2" expect="$3"
  local out
  out=$(curl -sS -H "Host: $host" "http://127.0.0.1${path}")
  if echo "$out" | grep -q "$expect"; then
    echo "PASS  $host$path -> $out"
  else
    echo "FAIL  $host$path -> expected '$expect', got '$out'"
    exit 1
  fi
}

check_redir() {
  local host="$1" path="$2" expect_loc="$3"
  local hdrs
  hdrs=$(curl -sS -I -H "Host: $host" "http://127.0.0.1${path}")
  if echo "$hdrs" | grep -qi "301" && echo "$hdrs" | grep -qi "location: $expect_loc"; then
    echo "PASS  $host$path -> 301 $expect_loc"
  else
    echo "FAIL  $host$path -> expected 301 $expect_loc, got:"
    echo "$hdrs"
    exit 1
  fi
}

echo ""
echo "=== Running Pure Caddy + workerd & Cross-VM Proxy Assertions ==="
check_body  "harrhy.xyz"              "/"        "harrhy-hub"
check_body  "plow.harrhy.xyz"         "/status"  "harrhy-hub"
check_body  "teacms.harrhy.xyz"       "/admin"   "harrhy-hub"
check_body  "auth.harrhy.xyz"         "/login"   "harrhy-hub"
check_body  "siliconharbour.dev"      "/jobs"    "harrhy-hub"
check_body  "andrewgossecomposer.com" "/"        "harrhy-hub"
check_body  "telemetry.harrhy.xyz"    "/traces"  "harrhy-telemetry"
check_redir "jackharrhy.dev"          "/posts"   "https://harrhy.xyz/posts"
check_redir "jackharrhy.com"          "/about"   "https://harrhy.xyz/about"
check_redir "plow.jackharrhy.dev"     "/map"     "https://plow.harrhy.xyz/map"
check_redir "teacms.jackharrhy.dev"   "/"        "https://teacms.harrhy.xyz/"
check_body  "jackharrhy.dev"          "/bar/1"   "test-newport"
check_body  "stackcoin.world"         "/api"     "test-newport"
check_body  "big.burger.beauty"       "/"        "test-newport"
check_body  "artbin.harrhy.xyz"       "/"        "test-newport"
echo ""
echo "ALL 15 PURE CADDY + WORKERD CHECKS PASSED!"
REMOTE
