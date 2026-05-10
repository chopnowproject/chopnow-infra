# Hetzner — production

**Status: planned.** Lands when we cut over from DigitalOcean staging at the
end of June 2026.

## What this will provision (sketch — not yet committed)

- Server: **CAX11** (2 vCPU Ampere ARM, 4 GB RAM, 40 GB SSD), Falkenstein (`fsn1`), Ubuntu 24.04 LTS, with backups.
- SSH key: `chopnow-prod-operator` — same shape as staging, separate name.
- Cloud firewall: **22 / 80 / 443 / ICMP** inbound, locked down to Cloudflare IP ranges for 80/443 (per `architecture.md` FR-160).
- DNS: `api.chopnow.app` A-record pointing at the server (managed by Cloudflare, not Hetzner).

Estimated cost: **~€4.55/mo** (€3.79 server + €0.76 backups, ~3 100 FCFA).

## Why ARM (CAX11 vs CX23)

CAX11 (Ampere) is ~20% cheaper than the equivalent Intel-based CX23 and ChopNow's stack runs on ARM with no source change (validated locally on Apple Silicon during the Sprint-1 image build). The CI workflow on `chopnow-api` already builds an `arm64` image variant on PR → main and Trivy-scans it.

## When this gets written

After we have:
1. A valid Hetzner Cloud account + project (manual one-time setup).
2. A scoped API token saved in `TF_VAR_hcloud_token` (or repo secret for CI apply).
3. A green deploy from `main` to staging on DigitalOcean — proves the deploy mechanics before we point them at production.

Mirror the structure of `digitalocean/staging/`:

```
hetzner/production/
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf
├── terraform.tfvars.example
└── README.md   ← this file becomes the operating manual
```
