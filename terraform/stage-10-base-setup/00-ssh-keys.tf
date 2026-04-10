# SSH Key
resource "hcloud_ssh_key" "default" {
  name       = "Ziad Hassanin (ziadmmhassanin@gmail.com)"
  public_key = var.ssh_public_key

  labels = {
    project = "bastet"
    env     = "playground"
    role    = "ziad-macbook-pro"
  }
}
