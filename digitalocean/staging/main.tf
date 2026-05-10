provider "digitalocean" {
  token = var.do_token
}

# Group all chopnow resources under a single DO project for billing visibility.
resource "digitalocean_project" "chopnow" {
  name        = "ChopNow"
  description = "ChopNow platform — staging + future Hetzner-side mirrors."
  purpose     = "Web Application"
  environment = "Staging"

  resources = [digitalocean_droplet.staging.urn]
}

# SSH key authorized on the droplet for `root` login. Reference an existing
# key already uploaded to the DO account (looked up by `var.ssh_key_name`)
# rather than creating one from a local pub-key file. Why:
# - The operator typically already has their personal key on DO from prior
#   work; re-importing it under a different name would fail with a 422
#   "SSH Key is already in use" since DO dedupes by public-key content.
# - Project-scoped keys can be added later via a separate resource if a
#   service-account-style deploy key becomes useful.
data "digitalocean_ssh_key" "operator" {
  name = var.ssh_key_name
}

resource "digitalocean_droplet" "staging" {
  name       = "chopnow-staging"
  region     = var.region
  size       = var.droplet_size
  image      = var.image
  backups    = var.enable_backups
  ipv6       = true
  monitoring = true
  ssh_keys   = [data.digitalocean_ssh_key.operator.fingerprint]
  tags       = ["chopnow", "staging", "managed-by-terraform"]

  # cloud-init payload. Empty when var.deploy_ssh_pubkey is unset (the
  # already-bootstrapped droplet keeps null user_data and Terraform ignores
  # changes — see lifecycle below). When provisioning a fresh droplet, set
  # the variable and the bootstrap script runs at first boot.
  user_data = var.deploy_ssh_pubkey == "" ? null : <<-EOT
    #!/usr/bin/env bash
    set -euo pipefail
    export DEPLOY_PUBKEY=${jsonencode(var.deploy_ssh_pubkey)}
    ${file("${path.module}/bootstrap.sh")}
  EOT

  lifecycle {
    # user_data only takes effect at droplet creation; changing it on an
    # existing droplet would force a destroy+recreate (and lose the running
    # state). Ignoring changes lets us evolve the script in source without
    # nuking staging.
    #
    # backups: known DO Terraform provider quirk — after droplet creation,
    # `terraform plan` re-reads the droplet API and gets `backups = false`
    # even when the API's `features: [...]` array includes "backups". The
    # net effect is a phantom drift on every plan. Ignore it; verify backup
    # state via the DO console or `curl /v2/droplets/<id> | jq .features`.
    ignore_changes = [user_data, backups]
  }
}

# Cloud firewall: allow SSH + HTTP + HTTPS inbound, all outbound. Locking SSH
# down to a specific IP range comes when we add a bastion or VPN — for solo
# dev with rotating IPs (mobile, café), open SSH is the practical default
# and we rely on key-only auth.
resource "digitalocean_firewall" "staging" {
  name        = "chopnow-staging"
  droplet_ids = [digitalocean_droplet.staging.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "80"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "443"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol         = "icmp"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}
