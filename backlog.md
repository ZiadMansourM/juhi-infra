# Backlog

## Dynamic Ansible Inventory

Currently `ansible/inventory/hosts.ini` is a static file with hardcoded IPs and a
manually-filled bastion public IP placeholder. This should be replaced with a
dynamic inventory generated from Terraform outputs.

Options:
- Terraform `local_file` resource that renders an inventory template on `terraform apply`
- Custom script: `terraform -chdir=terraform/stage-10-base-setup output -json | jq ...`
- `terraform-inventory` third-party tool

Blocked on: nothing — can be done once the static setup is stable.
