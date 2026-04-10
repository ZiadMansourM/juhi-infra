# ─── Cloud-init building blocks ──────────────────────────────────────────────
# Each local is one concern. Composed per server role via cloudinit_config below.
# cloud-init default merge REPLACES lists (write_files, runcmd). Parts after
# the first must set merge_type to append lists instead of replacing them.

locals {
  # ── NAT: IP forwarding + MASQUERADE ──────────────────────────────────────
  # Enables the NAT box to forward private traffic to the internet.
  # eth0 = public interface on Hetzner servers.
  # iptables-persistent saves rules to /etc/iptables/rules.v4 for boot.
  nat_setup = <<-EOF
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

  # ── Default route for private servers ────────────────────────────────────
  # Adds 0.0.0.0/0 → 10.0.0.1 (SDN router) so internet-bound packets leave
  # the server. Without this, kernel drops anything outside 10.0.0.0/16.
  # enp7s0 = private interface name on Hetzner cloud servers.
  # Hetzner already configures DHCP via its own networkd file — we only add
  # the static gateway to avoid duplicate DHCP routes.
  private_default_route = <<-EOF
    #cloud-config
    write_files:
      - path: /etc/systemd/network/10-enp7s0.network
        append: true
        content: |
          [Match]
          Name=enp7s0

          [Route]
          Gateway=10.0.0.1
          Destination=0.0.0.0/0
    runcmd:
      - systemctl restart systemd-networkd
  EOF

  # ── Global DNS for private servers ───────────────────────────────────────
  # Hetzner private DHCP does NOT push DNS. Set globally:
  #   Primary   → self-hosted Unbound (10.0.3.1)
  #   Fallback  → Hetzner public DNS (reachable once NAT is up)
  private_dns = <<-EOF
    #cloud-config
    write_files:
      - path: /etc/systemd/resolved.conf
        content: |
          [Resolve]
          DNS=10.0.3.1
          FallbackDNS=185.12.64.2 185.12.64.1
    runcmd:
      - systemctl restart systemd-resolved
  EOF

  # ── Docker + tools ──────────────────────────────────────────────────────
  # Docker + Compose + git for GitOps (GitHub Actions SSHes in → docker compose up)
  # May move to Ansible — kept here as optional cloud-init part.
  docker_setup = <<-EOF
    #cloud-config
    packages:
      - docker.io
      - docker-compose-plugin
      - git
    runcmd:
      - systemctl enable --now docker
      - mkdir -p /opt/apps
  EOF

  # ── Password auth (temporary access to private servers) ─────────────────
  password_auth = <<-EOF
    #cloud-config
    chpasswd:
      list: |
        root:${var.private_server_root_password}
      expire: false
    ssh_pwauth: true
  EOF

  # ── DNS config for the DNS server itself ──────────────────────────────────
  # Cannot use itself (10.0.3.1) as primary DNS before Unbound is running.
  # Uses Hetzner public DNS only at boot. Once Ansible installs Unbound,
  # /etc/resolv.conf is rewritten to 127.0.0.1.
  dns_server_dns = <<-EOF
    #cloud-config
    write_files:
      - path: /etc/systemd/resolved.conf
        content: |
          [Resolve]
          DNS=185.12.64.2 185.12.64.1
    runcmd:
      - systemctl restart systemd-resolved
  EOF
}

# ─── Composed cloud-init per server role ───────────────────────────────────
# cloudinit_config merges multiple #cloud-config parts into one user_data.
# Part order matters — runcmd arrays merge in sequence.

data "cloudinit_config" "nat" {
  gzip          = false
  base64_encode = false

  part {
    content_type = "text/cloud-config"
    content      = local.nat_setup
  }
}

data "cloudinit_config" "private_server" {
  gzip          = false
  base64_encode = false

  part {
    content_type = "text/cloud-config"
    content      = local.private_default_route
  }

  part {
    content_type = "text/cloud-config"
    merge_type   = "list(append)+dict(no_replace,recurse_list)+str(append)"
    content      = local.private_dns
  }

  # dynamic "part" {
  #   for_each = var.private_server_password_auth_enabled ? [1] : []
  #   content {
  #     content_type = "text/cloud-config"
  #     merge_type   = "list(append)+dict(no_replace,recurse_list)+str(append)"
  #     content      = local.password_auth
  #   }
  # }

  # Uncomment to install Docker via cloud-init (or handle via Ansible instead)
  # part {
  #   content_type = "text/cloud-config"
  #   merge_type   = "list(append)+dict(no_replace,recurse_list)+str(append)"
  #   content      = local.docker_setup
  # }
}

data "cloudinit_config" "nginx" {
  gzip          = false
  base64_encode = false

  part {
    content_type = "text/cloud-config"
    content      = local.docker_setup
  }

  part {
    content_type = "text/cloud-config"
    merge_type   = "list(append)+dict(no_replace,recurse_list)+str(append)"
    content      = <<-EOF
      #cloud-config
      runcmd:
        - mkdir -p /opt/apps/nginx
    EOF
  }
}

data "cloudinit_config" "dns_server" {
  gzip          = false
  base64_encode = false

  part {
    content_type = "text/cloud-config"
    content      = local.private_default_route
  }

  part {
    content_type = "text/cloud-config"
    merge_type   = "list(append)+dict(no_replace,recurse_list)+str(append)"
    content      = local.dns_server_dns
  }
}

# Route internet-bound traffic from private servers through the NAT box
resource "hcloud_network_route" "nat" {
  network_id  = hcloud_network.main.id
  destination = "0.0.0.0/0"
  gateway     = var.hcloud_server_nat_ipv4_private_address
}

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
  user_data   = data.cloudinit_config.nat.rendered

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
  # user_data   = data.cloudinit_config.nginx.rendered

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
  user_data   = data.cloudinit_config.private_server.rendered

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
    hcloud_network_route.nat,
  ]
}

# bastet-pg-01 — data subnet, no public IP
resource "hcloud_server" "bastet_pg_01" {
  name        = "bastet-pg-01"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  user_data   = data.cloudinit_config.private_server.rendered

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
    hcloud_network_route.nat,
  ]
}

# bastet-dns-01 — platform subnet, no public IP
resource "hcloud_server" "bastet_dns_01" {
  name        = "bastet-dns-01"
  server_type = "cx23"
  image       = "ubuntu-24.04"
  location    = "nbg1"
  ssh_keys    = [hcloud_ssh_key.default.id]
  user_data   = data.cloudinit_config.dns_server.rendered

  labels = {
    project = "bastet"
    env     = "playground"
    subnet  = "platform"
    role    = "dns"
  }

  public_net {
    ipv4_enabled = false
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.main.id
    ip         = var.hcloud_server_dns_ipv4_private_address
  }

  depends_on = [
    hcloud_network_subnet.platform,
    hcloud_network_route.nat,
  ]
}
