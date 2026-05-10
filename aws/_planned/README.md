# AWS — planned (only if scale forces it)

**Not in scope for the MVP.** The AWS Free Tier evaluation (chopnow-api retro
2026-05-10) concluded that AWS pricing past the 6-month $200 credit window is
3–5× more expensive than Hetzner for our profile, with punitive egress costs
that don't appear in the headline price.

## When AWS becomes worth a second look

- **>1000 cmd/jour sustained** — at this scale, Hetzner's CX52 (~€18/mo, 16 vCPU / 32 GB) is still cheaper than AWS equivalents, but managed services may save operations time. Re-evaluate.
- **Specific service requirement** — Bedrock for Claude API access at scale, Kinesis for streaming, SES for high-volume email, etc. Spot uses, not platform migration.
- **Funding round** — different cost-of-time math, AWS becomes attractive for the hire-velocity it enables.

## What would land here when the time comes

Mirror the layout of `digitalocean/` and `hetzner/`:

```
aws/
├── staging/
└── production/
```

Each environment with its own Terraform root: VPC, subnets, security groups,
EC2/ECS, RDS, ElastiCache, S3, CloudFront — managed via the official
`hashicorp/aws` provider.

## Until then

This directory exists as a placeholder so the `aws/` path is reserved and
the multi-cloud intent is visible. Don't add Terraform here without a
business reason listed above.
