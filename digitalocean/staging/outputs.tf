output "droplet_ipv4" {
  description = "Public IPv4 — feed this into chopnow-api's `STAGING_HOST` GitHub environment secret."
  value       = digitalocean_droplet.staging.ipv4_address
}

output "droplet_ipv6" {
  description = "Public IPv6, if available."
  value       = digitalocean_droplet.staging.ipv6_address
}

output "droplet_status" {
  description = "Droplet lifecycle state. Should read 'active' once provisioning completes."
  value       = digitalocean_droplet.staging.status
}

output "ssh_command" {
  description = "Quick-copy SSH invocation for first login."
  value       = "ssh root@${digitalocean_droplet.staging.ipv4_address}"
}
