# Reserved primary IP for bastion — survives server destroy/recreate
resource "hcloud_primary_ip" "bastion_ipv4" {
  name          = "bastion"
  location      = "nbg1"
  type          = "ipv4"
  assignee_type = "server"
  auto_delete   = false

  labels = {
    project = "bastet"
    env     = "playground"
    role    = "bastion"
  }
}

# Reserved primary IP for NAT box — stable outbound IP for all private servers
resource "hcloud_primary_ip" "nat_ipv4" {
  name          = "nat"
  location      = "nbg1"
  type          = "ipv4"
  assignee_type = "server"
  auto_delete   = false

  labels = {
    project = "bastet"
    env     = "playground"
    role    = "nat"
  }
}

# Reserved primary IP for ingress node — stable public IP for HTTP traffic
resource "hcloud_primary_ip" "ingress_ipv4" {
  name          = "ingress"
  location      = "nbg1"
  type          = "ipv4"
  assignee_type = "server"
  auto_delete   = false

  labels = {
    project = "bastet"
    env     = "playground"
    role    = "ingress"
  }
}
