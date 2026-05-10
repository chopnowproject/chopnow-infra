terraform {
  required_version = ">= 1.5.0"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.43"
    }
  }

  # Local state for now. When we add a second machine that runs `terraform`
  # against this env, migrate to a remote backend with `terraform init -migrate-state`.
  # backend "s3" { ... }   # DO Spaces is S3-compatible
}
