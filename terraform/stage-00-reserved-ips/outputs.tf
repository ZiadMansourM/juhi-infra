output "bastion_ipv4_address" {
  description = "Reserved public IPv4 for bastion"
  value       = hcloud_primary_ip.bastion_ipv4.ip_address
}

output "bastion_ipv4_id" {
  description = "Primary IP resource ID (used to attach to server)"
  value       = hcloud_primary_ip.bastion_ipv4.id
}

output "nat_ipv4_address" {
  description = "Reserved public IPv4 for NAT box"
  value       = hcloud_primary_ip.nat_ipv4.ip_address
}

output "nat_ipv4_id" {
  description = "Primary IP resource ID (used to attach to NAT server)"
  value       = hcloud_primary_ip.nat_ipv4.id
}

output "ingress_ipv4_address" {
  description = "Reserved public IPv4 for ingress server"
  value       = hcloud_primary_ip.ingress_ipv4.ip_address
}

output "ingress_ipv4_id" {
  description = "Primary IP resource ID (used to attach to ingress server)"
  value       = hcloud_primary_ip.ingress_ipv4.id
}
