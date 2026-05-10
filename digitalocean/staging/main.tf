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

# SSH key authorized on the droplet for `root` login. Read from local pub key
# at apply time — the PRIVATE key never leaves the operator's machine.
resource "digitalocean_ssh_key" "operator" {
  name       = "chopnow-staging-operator"
  public_key = file(pathexpand(var.ssh_pub_key_path))
}

resource "digitalocean_droplet" "staging" {
  name       = "chopnow-staging"
  region     = var.region
  size       = var.droplet_size
  image      = var.image
  backups    = var.enable_backups
  ipv6       = true
  monitoring = true
  ssh_keys   = [digitalocean_ssh_key.operator.fingerprint]
  tags       = ["chopnow", "staging", "managed-by-terraform"]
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
