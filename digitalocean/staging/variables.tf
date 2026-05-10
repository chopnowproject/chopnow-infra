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

variable "deploy_ssh_pubkey" {
  description = <<-EOT
    Public SSH key authorized on the droplet for the `deploy` user (the CI's
    identity). Embedded in cloud-init so a fresh droplet self-bootstraps.
    Empty = no user_data — current default for the already-bootstrapped droplet.

    For a brand-new provision:
      ssh-keygen -t ed25519 -f ./chopnow_staging_deploy -N ""
      export TF_VAR_deploy_ssh_pubkey="$(cat ./chopnow_staging_deploy.pub)"
      terraform apply
      gh secret set STAGING_SSH_KEY --env staging < ./chopnow_staging_deploy
      shred -u chopnow_staging_deploy chopnow_staging_deploy.pub
  EOT
  type        = string
  default     = ""
  sensitive   = false # public key — safe to log
}
