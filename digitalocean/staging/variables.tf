variable "do_token" {
  description = "DigitalOcean Personal Access Token. Provide via TF_VAR_do_token env var or terraform.tfvars (gitignored). NEVER commit."
  type        = string
  sensitive   = true
}

variable "ssh_key_name" {
  description = "Name of an SSH key already uploaded to your DigitalOcean account (Settings → Security → SSH keys). Look up via the DO console or `curl /v2/account/keys`."
  type        = string
}

variable "region" {
  description = "DigitalOcean region. Frankfurt (fra1) gives the best RTT to Douala among DO locations."
  type        = string
  default     = "fra1"
}

variable "droplet_size" {
  description = <<-EOT
    Droplet slug. Defaults to s-1vcpu-2gb (Basic Regular, $12/mo + $2.40/mo backups)
    which is sized for staging traffic (1-5 internal testers). Mirror-prod option
    would be s-2vcpu-4gb at $24/mo.
  EOT
  type        = string
  default     = "s-1vcpu-2gb"
}

variable "image" {
  description = "Droplet image slug. Ubuntu 24.04 LTS x86_64 — matches DigitalOcean Basic Regular CPU architecture."
  type        = string
  default     = "ubuntu-24-04-x64"
}

variable "enable_backups" {
  description = "Daily snapshots, retained 7 days. +20% of droplet cost. Strongly recommended even for staging."
  type        = bool
  default     = true
}
