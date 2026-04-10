variable "hcloud_token" {
  description = "Hetzner Cloud API token"
  type        = string
  sensitive   = true
}

variable "ssh_public_key" {
  description = "SSH public key for server access"
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINTGXpgh40ysboZu0tDliXi2AOwvYow7Qma9MGxNzPED Ziad Hassanin (ziadmmhassanin@gmail.com)"
}

variable "hcloud_server_bastion_ipv4_private_address" {
  description = "Private IPv4 address for the bastion server"
  type        = string
  default     = "10.0.10.1"
}

variable "hcloud_server_nat_ipv4_private_address" {
  description = "Private IPv4 address for the NAT server"
  type        = string
  default     = "10.0.10.20"
}

variable "hcloud_server_ingress_ipv4_private_address" {
  description = "Private IPv4 address for the ingress server"
  type        = string
  default     = "10.0.10.30"
}

variable "hcloud_server_app_ipv4_private_address" {
  description = "Private IPv4 address for the application server"
  type        = string
  default     = "10.0.1.1"
}

variable "hcloud_server_pg_ipv4_private_address" {
  description = "Private IPv4 address for the PostgreSQL server"
  type        = string
  default     = "10.0.2.1"
}

variable "hcloud_server_dns_ipv4_private_address" {
  description = "Private IPv4 address for the DNS server"
  type        = string
  default     = "10.0.3.1"
}

variable "private_server_password_auth_enabled" {
  description = "Enable password authentication on private/internal servers"
  type        = bool
  default     = true
}

variable "private_server_root_password" {
  description = "Root password for private/internal servers (only used when password auth is enabled)"
  type        = string
  sensitive   = true
}
