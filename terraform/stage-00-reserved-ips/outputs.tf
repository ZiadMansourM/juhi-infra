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

output "nginx_ipv4_address" {
  description = "Reserved public IPv4 for nginx ingress"
  value       = hcloud_primary_ip.nginx_ipv4.ip_address
}

output "nginx_ipv4_id" {
  description = "Primary IP resource ID (used to attach to nginx server)"
  value       = hcloud_primary_ip.nginx_ipv4.id
}
