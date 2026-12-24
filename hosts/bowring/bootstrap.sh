#!/usr/bin/env bash
# Idempotent bootstrap for bowring (Ubuntu 26.04 OVH VPS — Pure Caddy + workerd, Zero Docker)
set -euo pipefail

WORKERD_VERSION="${WORKERD_VERSION:-1.20261202.1}"

# 1. 2G swapfile (OOM insurance on 3.7 GiB VPS)
if [ ! -f /swapfile ]; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
fi

# 2. Caddy (official apt repo)
if ! command -v caddy >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y debian-keyring debian-archive-keyring apt-transport-https curl gnupg rsync
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
  sudo apt-get update
  sudo apt-get install -y caddy
fi

# 3. Standalone workerd binary (/usr/local/bin/workerd — no Node/pnpm needed on VPS)
if ! command -v workerd >/dev/null 2>&1; then
  ARCH="$(uname -m)"
  case "$ARCH" in
    x86_64)  WARCH="linux-64" ;;
    aarch64) WARCH="linux-arm64" ;;
    *) echo "Unsupported arch: $ARCH" >&2; exit 1 ;;
  esac
  curl -fsSL "https://github.com/cloudflare/workerd/releases/download/v${WORKERD_VERSION}/workerd-${WARCH}.gz" \
    | gunzip | sudo tee /usr/local/bin/workerd >/dev/null
  sudo chmod +x /usr/local/bin/workerd
fi

# 4. Release + persistent state directories (DO SQLite lives in /var/lib/harrhy)
sudo mkdir -p /srv/harrhy/hub/releases /srv/harrhy/telemetry/releases \
              /var/lib/harrhy/hub /var/lib/harrhy/telemetry /etc/harrhy
sudo chown -R jack:jack /srv/harrhy /var/lib/harrhy

# 5. Tailscale
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi

# 6. Firewall (UFW): allow 80/443 + Tailscale (keep 22 until Tailscale SSH is verified!)
sudo apt-get install -y ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 443/udp
sudo ufw allow in on tailscale0
sudo ufw --force enable

echo "Bootstrap complete (zero Docker, standalone workerd v${WORKERD_VERSION})."
echo "Next:"
echo "  1. sudo tailscale up --ssh --advertise-tags=tag:bowring"
echo "  2. Verify SSH over Tailscale works, then close public port 22:"
echo "     sudo ufw delete allow 22/tcp"
