#!/usr/bin/env bash
# Idempotent first-boot bootstrap for the chopnow-staging droplet.
#
# Embedded in Terraform as `user_data` (runs once at droplet creation via
# cloud-init) AND safe to re-run manually over SSH for an existing droplet:
#
#   ssh root@<ip> "DEPLOY_PUBKEY='ssh-ed25519 AAAA…' bash -s" < bootstrap.sh
#
# Sets up:
#   - SSH hardening (password auth off, root by key only)
#   - System updates + unattended-upgrades + fail2ban
#   - Docker Engine + Compose plugin (official upstream apt repo)
#   - `deploy` user with docker group + sudo NOPASSWD restricted to `systemctl`
#   - 2 GB swapfile (the s-1vcpu-2gb droplet has no swap by default; Postgres
#     + Redis + Node will OOM under load without it)
#   - /opt/chopnow/staging owned by deploy

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "must be run as root" >&2
  exit 1
fi

: "${DEPLOY_PUBKEY:?must be set — the public key the CI will use to ssh as the deploy user}"

log() { printf '\n[bootstrap] %s\n' "$*"; }

# ─── 1. APT base layer ──────────────────────────────────────────────────
log "apt update + base packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y \
  ca-certificates curl gnupg lsb-release \
  unattended-upgrades \
  fail2ban

# ─── 2. Unattended security upgrades ────────────────────────────────────
log "enable automatic security upgrades"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

# ─── 3. SSH hardening ───────────────────────────────────────────────────
log "harden sshd_config (password auth off, root by key only)"
sed -i \
  -e 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' \
  -e 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' \
  -e 's/^#*PermitRootLogin.*/PermitRootLogin prohibit-password/' \
  -e 's/^#*ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' \
  /etc/ssh/sshd_config
# Reload (not restart) — keeps existing sessions alive.
systemctl reload ssh

# ─── 4. fail2ban ────────────────────────────────────────────────────────
log "enable fail2ban (default sshd jail)"
systemctl enable --now fail2ban

# ─── 5. Docker Engine + Compose plugin ──────────────────────────────────
if ! command -v docker >/dev/null 2>&1; then
  log "install Docker (official upstream apt repo)"
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -y
  apt-get install -y \
    docker-ce docker-ce-cli containerd.io \
    docker-buildx-plugin docker-compose-plugin
  systemctl enable --now docker
else
  log "Docker already installed — skipping"
fi

# ─── 6. Deploy user ─────────────────────────────────────────────────────
if ! id deploy >/dev/null 2>&1; then
  log "create deploy user"
  useradd --create-home --shell /bin/bash deploy
fi
usermod -aG docker deploy

mkdir -p /home/deploy/.ssh
chmod 700 /home/deploy/.ssh
echo "$DEPLOY_PUBKEY" > /home/deploy/.ssh/authorized_keys
chmod 600 /home/deploy/.ssh/authorized_keys
chown -R deploy:deploy /home/deploy/.ssh

# Restricted sudo: only `systemctl` (for service ops post-deploy if ever needed)
# and only without password — the CI key isn't bound to an interactive shell.
cat > /etc/sudoers.d/deploy <<'EOF'
deploy ALL=(root) NOPASSWD: /usr/bin/systemctl
EOF
chmod 0440 /etc/sudoers.d/deploy
visudo -cf /etc/sudoers.d/deploy >/dev/null

# ─── 7. Swap (2 GB) ─────────────────────────────────────────────────────
if [[ ! -f /swapfile ]]; then
  log "create 2G swapfile"
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo "/swapfile none swap sw 0 0" >> /etc/fstab
  # Reduce swappiness — we want swap as an emergency cushion, not active use.
  sysctl -w vm.swappiness=10
  echo "vm.swappiness=10" > /etc/sysctl.d/99-chopnow-swap.conf
else
  log "swapfile already present — skipping"
fi

# ─── 8. App layout ──────────────────────────────────────────────────────
log "prepare /opt/chopnow/staging"
mkdir -p /opt/chopnow/staging
chown -R deploy:deploy /opt/chopnow

# ─── 9. Sanity output ───────────────────────────────────────────────────
log "bootstrap complete"
docker --version
docker compose version
echo "deploy user: $(id deploy)"
echo "swap: $(swapon --show=NAME,SIZE,USED --noheadings)"
echo "ssh hardening:"
grep -E '^(PasswordAuthentication|PermitRootLogin|PubkeyAuthentication)' /etc/ssh/sshd_config
