# chopnow-infra

Infrastructure-as-code for the ChopNow platform. One repo, multiple clouds, one source of truth.

## Layout

```
chopnow-infra/
├── digitalocean/
│   └── staging/         ← live: pre-production droplet (until 2026-06-26)
├── hetzner/
│   └── production/      ← upcoming: Hetzner CAX11 Falkenstein
└── aws/
    └── _planned/        ← future: only if scale forces a move (>1000 cmd/jour)
```

Each `<provider>/<environment>/` directory is a self-contained Terraform root
module: `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `terraform.tfvars.example`.
Run `terraform` from inside the directory you're targeting — never from the repo root.

## Workflow

```
1. cd <provider>/<environment>
2. cp terraform.tfvars.example terraform.tfvars   # fill secrets
3. terraform init
4. terraform plan -out=tfplan
5. terraform apply tfplan
```

Secrets (API tokens, SSH keys) are passed via `terraform.tfvars` (gitignored)
or environment variables prefixed with `TF_VAR_`. Never commit a real token.

## State

Today: **local state** (`terraform.tfstate` in each environment directory).
Acceptable for solo-dev and one machine. Back up the file out-of-band before
each `apply` until we move to a remote backend.

Planned: **Terraform Cloud free tier** or **DO Spaces** (S3-compatible). Migration
is a one-time `terraform init -migrate-state` once the bucket/workspace exists.

## Providers in use

| Provider | Used by | Pinned version |
|---|---|---|
| `digitalocean/digitalocean` | `digitalocean/staging/` | ~> 2.43 |
| `hcloud` (Hetzner) | `hetzner/production/` (planned) | ~> 1.48 |

## Multi-cloud rationale

- **Staging on DigitalOcean** — 7-week pre-launch window. Mostly chosen for the
  $200 new-account credit which covers staging cost end-to-end. After 2026-06-26
  we tear down the droplet (`terraform destroy`).
- **Production on Hetzner** — sustained run on Hetzner CAX11 Ampere (arm64) for
  the cost-per-month profile. Set up at the same time we cut over (late June 2026).
- **AWS placeholder** — only relevant if we cross ~1000 cmd/jour and need
  managed services. Stays empty until then.

See `_bmad-output/planning-artifacts/architecture.md` (in `chopnow-api/`) for
the broader infrastructure decisions and cost model.

## After provisioning a droplet/server

1. Capture the IP from `terraform output`.
2. Add it as `STAGING_HOST` (or `PROD_HOST`) to the matching GitHub environment
   on the `chopnow-api` repo.
3. Add the matching SSH key as `STAGING_SSH_KEY` (or `PROD_SSH_KEY`) — same
   environment scope.
4. The deploy job in `chopnow-api/.github/workflows/ci.yml` (currently a
   placeholder) gets wired up to consume those secrets in a follow-up PR.

## Token rotation reminder

API tokens are valid until revoked. Rotate them when:
- A token is exposed (committed by accident, pasted in chat, etc.) → **immediately**
- Quarterly as a hygiene measure
- When a contributor leaves

DigitalOcean: https://cloud.digitalocean.com/account/api/tokens
Hetzner: https://console.hetzner.cloud/projects/<project>/security/api-tokens
