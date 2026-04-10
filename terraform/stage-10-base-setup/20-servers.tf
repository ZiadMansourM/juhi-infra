locals {
  # NAT server cloud-init (Ubuntu 24.04):
  #   - /etc/sysctl.d/ persists ip_forward across reboots (loaded by systemd-sysctl at boot)
  #   - iptables-persistent saves rules to /etc/iptables/rules.v4, loaded at boot by systemd
  #   - applies immediately via runcmd — no reboot needed
  #   - eth0 is the public interface on Hetzner servers
  nat_user_data = <<-EOF
    #cloud-config
    write_files:
      - path: /etc/sysctl.d/99-ip-forward.conf
        content: |
          net.ipv4.ip_forward=1
    runcmd:
      - sysctl -p /etc/sysctl.d/99-ip-forward.conf
      - iptables -t nat -A POSTROUTING -s '10.0.0.0/16' -o eth0 -j MASQUERADE
      - DEBIAN_FRONTEND=noninteractive apt-get install -y iptables-persistent
      - netfilter-persistent save
  EOF

  # Private server cloud-init (Ubuntu 24.04):
  #   - default route via 10.0.0.1 (Hetzner's internal SDN router) — NOT pushed by DHCP
  #   - DNS via Hetzner nameservers — private DHCP pushes no DNS servers
  #   - interface name enp7s0 confirmed from running servers
  #   - Docker + git for GitOps: GitHub Actions SSHes in and runs docker compose up
  #   - optional password auth (toggle via private_server_password_auth_enabled)
  private_server_user_data = <<-EOF
    #cloud-config
    packages:
      - docker.io
      - docker-compose-plugin
      - git
    %{if var.private_server_password_auth_enabled}
    chpasswd:
      list: |
        root:${var.private_server_root_password}
      expire: false
    ssh_pwauth: true
    %{endif}
    write_files:
      - path: /etc/systemd/network/10-enp7s0.network
        content: |
          [Match]
          Name=enp7s0

          [Network]
          DHCP=yes
          Gateway=10.0.0.1
        append: true
      - path: /etc/systemd/resolved.conf
        content: |
          [Resolve]
          DNS=185.12.64.2 185.12.64.1
          FallbackDNS=8.8.8.8
        append: true
    runcmd:
      - systemctl restart systemd-networkd
      - systemctl restart systemd-resolved
      - systemctl enable --now docker
      - mkdir -p /opt/apps
  EOF

  # Nginx ingress cloud-init (Ubuntu 24.04):
  #   - has public IP so gets DNS + default route from public DHCP — no static route needed
  #   - Docker + Docker Compose for running nginx via GitOps
  nginx_user_data = <<-EOF
    #cloud-config
    packages:
      - docker.io
      - docker-compose-plugin
    runcmd:
      - systemctl enable --now docker
      - mkdir -p /opt/apps/nginx
  EOF
}

# # Route internet-bound traffic from private servers through the NAT box
# resource "hcloud_network_route" "nat" {
#   network_id  = hcloud_network.main.id
#   destination = "0.0.0.0/0"
#   gateway     = hcloud_server.nat.ipv4_address
# }

# Bastion — edge subnet, reserved public IP
resource "hcloud_server" "bastion" {
  name        = "bastion"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "edge"
    role    = "bastion"
  }

  public_net {
    ipv4_enabled = true
    ipv4         = data.hcloud_primary_ip.bastion.id
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_bastion_ipv4_private_address
  }

  depends_on = [hcloud_network_subnet.edge]
}

# NAT box — edge subnet, public IP
resource "hcloud_server" "nat" {
  name        = "nat"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  # user_data   = local.nat_user_data

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "edge"
    role    = "nat"
  }

  public_net {
    ipv4_enabled = true
    ipv4         = data.hcloud_primary_ip.nat.id
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_nat_ipv4_private_address
  }

  depends_on = [hcloud_network_subnet.edge]
}

# ingress — edge subnet, reserved public IP
resource "hcloud_server" "ingress" {
  name        = "ingress"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  # user_data   = local.nginx_user_data

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "edge"
    role    = "ingress"
  }

  public_net {
    ipv4_enabled = true
    ipv4         = data.hcloud_primary_ip.ingress.id
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_ingress_ipv4_private_address
  }

  depends_on = [hcloud_network_subnet.edge]
}

# bastet-app-01 — app subnet, no public IP
resource "hcloud_server" "bastet_app_01" {
  name        = "bastet-app-01"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  # user_data   = local.private_server_user_data

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "app"
    role    = "app"
  }

  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_app_ipv4_private_address
  }

  depends_on = [
    hcloud_network_subnet.app,
    # hcloud_network_route.nat,
  ]
}

# bastet-pg-01 — data subnet, no public IP
resource "hcloud_server" "bastet_pg_01" {
  name        = "bastet-pg-01"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  # user_data   = local.private_server_user_data

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "data"
    role    = "postgres"
  }

  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_pg_ipv4_private_address
  }

  depends_on = [
    hcloud_network_subnet.data,
    # hcloud_network_route.nat,
  ]
}
