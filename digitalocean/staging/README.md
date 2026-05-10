# DigitalOcean — staging

Pre-production droplet for ChopNow until **2026-06-26**, after which we cut
over to Hetzner production and run `terraform destroy` here.

## What this provisions

- Droplet: **`chopnow-staging`** — `s-1vcpu-2gb` (1 vCPU, 2 GB RAM, 50 GB SSD), Frankfurt (`fra1`), Ubuntu 24.04 LTS, **with backups**.
- SSH key: referenced by name from the operator's DO account (`var.ssh_key_name`). The key must already exist at `Settings → Security → SSH keys` — Terraform looks it up rather than re-importing because DO dedupes by public-key content and re-importing under a new name fails with HTTP 422.
- Cloud firewall: **22 / 80 / 443 / ICMP** inbound from anywhere, all outbound. SSH is open but key-only.
- DigitalOcean project: **`ChopNow`** (groups all DO resources for billing visibility).

Estimated cost: **~$14.40/mo** ($12 droplet + $2.40 backups). Over 7 weeks: ~$24.50 (~14,700 FCFA).

## First-time apply

```bash
# 1. From this directory:
cd digitalocean/staging

# 2. Provide the DO token via env (preferred — no file written to disk):
export TF_VAR_do_token='dop_v1_…'

# 3. Init providers + state:
terraform init

# 4. Show what will be created:
terraform plan -out=tfplan

# 5. Read the plan, then apply:
terraform apply tfplan

# 6. Capture the IP:
terraform output droplet_ipv4
terraform output -raw ssh_command
```

The IP feeds into `chopnow-api`'s deploy job as `STAGING_HOST`
(GitHub repo settings → Environments → `staging` → secrets).

## Destroying when staging window ends

```bash
terraform destroy
```

This deletes the droplet, the cloud firewall, the SSH key (DO-side only —
the local key is untouched), and the project (after all resources are gone).
The state file (`terraform.tfstate`) becomes empty but is kept for audit;
delete it after the destroy is committed.

## Token rotation reminder

If `TF_VAR_do_token` was ever exposed (committed, pasted in chat, leaked),
revoke it immediately at https://cloud.digitalocean.com/account/api/tokens
and generate a new one. Terraform doesn't store the token in state — only
in the operator's shell — so rotation has no Terraform impact.
