# Release-specific VM Settings (environment overrides like node, vm_id, vm_name,
# bridge or dns_primary should be passed via -var or a local *.pkrvars.hcl)
tags                 = "template"
template_description = "Ubuntu Server Resolute Raccoon (26.04.1 LTS) image template with cloud-init. Please use Terraform cloud-init to setup the network configuration. Default DNS is 8.8.8.8 and DHCP is activated."

# VM OS Settings
iso_url      = "https://releases.ubuntu.com/26.04.1/ubuntu-26.04.1-live-server-amd64.iso"
iso_checksum = "cc8a95cde20f6ced61a322420de00f10cc3c90ced545daa46cb9c1a117f1d927"
# Or choose this if an ISO file is already available in Proxmox
# iso_file     = "local:iso/ubuntu-26.04.1-live-server-amd64.iso"

# VM Disks Settings
disk_size = "20G"

# VM Network Settings
mtu = null

# Must be set to false if ansible is used
ssh_pty = false

# Packer Autoinstall Settings (relative to the template directory)
http_directory = "resolute/http"

# Packer Boot commands
boot_command = [
  "<esc><wait>",
  "e<wait>",
  "<down><down><down><end>",
  " autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ ---<wait>",
  "<f10><wait>"
]
