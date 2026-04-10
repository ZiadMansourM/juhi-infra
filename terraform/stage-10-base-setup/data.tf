# Look up reserved IPs created in stage-00
data "hcloud_primary_ip" "bastion" {
  name = "bastion"
}

data "hcloud_primary_ip" "nat" {
  name = "nat"
}

data "hcloud_primary_ip" "ingress" {
  name = "ingress"
}
