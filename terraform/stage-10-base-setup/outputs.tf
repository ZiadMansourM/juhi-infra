output "network_id" {
  description = "Private network ID"
  value       = hcloud_network.main.id
}

output "bastion_public_ipv4" {
  description = "Reserved public IPv4 of bastion"
  value       = data.hcloud_primary_ip.bastion.ip_address
}

output "nat_public_ipv4" {
  description = "Reserved public IPv4 of NAT box"
  value       = data.hcloud_primary_ip.nat.ip_address
}

output "ingress_public_ipv4" {
  description = "Reserved public IPv4 of ingress server"
  value       = data.hcloud_primary_ip.ingress.ip_address
}

output "bastion_private_ip" {
  description = "Private IP of bastion"
  value       = var.hcloud_server_bastion_ipv4_private_address
}

output "ingress_private_ip" {
  description = "Private IP of ingress server in edge subnet"
  value       = var.hcloud_server_ingress_ipv4_private_address
}

output "nat_private_ip" {
  description = "Private IP of NAT box"
  value       = var.hcloud_server_nat_ipv4_private_address
}

output "bastet_app_01_private_ip" {
  description = "Private IP of bastet-app-01"
  value       = var.hcloud_server_app_ipv4_private_address
}

output "bastet_dns_01_private_ip" {
  description = "Private IP of bastet-dns-01"
  value       = var.hcloud_server_dns_ipv4_private_address
}

output "debug_cloudinit_bastion" {
  description = "Rendered cloud-init for bastion"
  value       = data.cloudinit_config.bastion.rendered
}

output "debug_cloudinit_nat" {
  description = "Rendered cloud-init for NAT server"
  value       = data.cloudinit_config.nat.rendered
}

output "debug_cloudinit_private_server" {
  description = "Rendered cloud-init for private servers"
  value       = data.cloudinit_config.private_server.rendered
}

output "debug_cloudinit_ingress" {
  description = "Rendered cloud-init for ingress"
  value       = data.cloudinit_config.ingress.rendered
}

output "debug_cloudinit_dns_server" {
  description = "Rendered cloud-init for DNS server"
  value       = data.cloudinit_config.dns_server.rendered
}


# output "ssh_bastion" {
#   description = "SSH to bastion"
#   value       = "ssh -i ~/.ssh/ziadmmhassanin root@${data.hcloud_primary_ip.bastion_ipv4.ip_address}"
# }

# output "ssh_app_01_via_bastion" {
#   description = "SSH to bastet-app-01 via bastion"
#   value       = "ssh -i ~/.ssh/ziadmmhassanin -J root@${data.hcloud_primary_ip.bastion_ipv4.ip_address} root@10.0.1.1"
# }

# output "ssh_nginx" {
#   description = "SSH to nginx directly (public IP)"
#   value       = "ssh -i ~/.ssh/ziadmmhassanin root@${data.hcloud_primary_ip.nginx_ipv4.ip_address}"
# }
