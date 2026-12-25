#!/bin/bash
# Run the nedbot gateway from a Mac, as a stand-in for the Windows machine.
# Runs the same gateway.ps1, so commands are only defined in one place.
#   bash laptop/gateway.sh
set -euo pipefail

TUNNEL="nedbot-gateway"
TUNNEL_ID="0fcdcbcd-f898-4c1e-aa2c-c350c332e7a5"
HEALTH="https://gateway.nedbot.site/health"
CF="$HOME/.cloudflared"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

for tool in pwsh cloudflared curl; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. Run laptop/setup-mac.sh first." >&2; exit 1; }
done

# Two machines on one tunnel would split requests between them.
if curl -fsS -m 10 "$HEALTH" >/dev/null 2>&1; then
  echo "The gateway is already running somewhere. Stop that one first." >&2
  exit 1
fi

mkdir -p "$CF"
if [ ! -f "$CF/$TUNNEL_ID.json" ]; then
  [ -f "$CF/cert.pem" ] || cloudflared tunnel login
  cloudflared tunnel token --cred-file "$CF/$TUNNEL_ID.json" "$TUNNEL"
  chmod 600 "$CF/$TUNNEL_ID.json"
fi
if [ ! -f "$CF/config.yml" ]; then
  cat > "$CF/config.yml" <<CONF
tunnel: $TUNNEL_ID
credentials-file: $CF/$TUNNEL_ID.json
ingress:
  - hostname: gateway.nedbot.site
    service: http://localhost:8888
  - service: http_status:404
CONF
fi

# caffeinate stops the Mac idling to sleep. Closing the lid still sleeps it.
if command -v caffeinate >/dev/null; then
  exec caffeinate -i pwsh -NoProfile -File "$ROOT/gateway.ps1"
fi
exec pwsh -NoProfile -File "$ROOT/gateway.ps1"
