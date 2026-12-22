# Packer Dependencies
#---------------------------------------------------
packer {
  required_plugins {
    # Hashicorp documentation : https://developer.hashicorp.com/packer/integrations/hashicorp/proxmox
    # Github repository : https://github.com/hashicorp/packer-plugin-proxmox/tree/main/docs
    proxmox = {
      version = ">= 1.2.4"
      source  = "github.com/hashicorp/proxmox"
    }
    # Hashicorp documentation : https://developer.hashicorp.com/packer/integrations/hashicorp/ansible
    # Github repository : https://github.com/hashicorp/packer-plugin-ansible/tree/main/docs
    ansible = {
      version = ">= 1.1.6"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

# Variable Definitions
#---------------------------------------------------
variable "proxmox_api_url" {
  type = string
  validation {
    condition     = length(var.proxmox_api_url) > 0
    error_message = "The proxmox_api_url variable (or PKR_VAR_proxmox_api_url) must be set."
  }
}
variable "proxmox_user" {
  type      = string
  sensitive = true
  validation {
    condition     = length(var.proxmox_user) > 0
    error_message = "The proxmox_user variable (or PKR_VAR_proxmox_user) must be set."
  }
}
variable "proxmox_pwd" {
  type      = string
  sensitive = true
  validation {
    condition     = length(var.proxmox_pwd) > 0
    error_message = "The proxmox_pwd variable (or PKR_VAR_proxmox_pwd) must be set."
  }
}
variable "insecure_skip_tls_verify" {
  type        = bool
  default     = false
  description = "Skip TLS certificate verification when connecting to the Proxmox API"
}

# VM General Settings
variable "node" {
  type = string
}
variable "vm_id" {
  type = number

}
variable "vm_name" {
  type = string
}
variable "tags" {
  type = string
}
variable "template_description" {
  type = string
}
variable "onboot" {
  type    = bool
  default = false
}

# VM OS Settings
variable "iso_file" {
  type    = string
  default = ""
}
variable "iso_url" {
  type = string
}
variable "iso_checksum" {
  type = string
}
variable "iso_storage_pool" {
  type    = string
  default = "local"
}
variable "unmount" {
  type    = bool
  default = true
}
variable "os" {
  type    = string
  default = "l26"
}

# VM System Settings
variable "machine" {
  type    = string
  default = "q35"
}
variable "vga_type" {
  type    = string
  default = "std"
}
variable "scsi_controller" {
  type    = string
  default = "virtio-scsi-single"
}
variable "qemu_agent" {
  type    = bool
  default = true
}
variable "bios" {
  type    = string
  default = "seabios"
}

# VM Disks Settings
variable "disk_type" {
  type    = string
  default = "scsi"
}
variable "storage_pool" {
  type    = string
  default = "local-lvm"
}
variable "disk_size" {
  type    = string
  default = "12G"
}
variable "disk_format" {
  type    = string
  default = "raw"
}
variable "cache_mode" {
  type    = string
  default = "none"
}
variable "discard" {
  type    = bool
  default = false
}
variable "io_thread" {
  type    = bool
  default = true
}
variable "ssd" {
  type    = bool
  default = true
}

# VM CPU Settings
variable "sockets" {
  type    = number
  default = 2
}
variable "cores" {
  type    = number
  default = 2
}
variable "cpu_type" {
  type    = string
  default = "x86-64-v2-AES"
}
variable "numa" {
  type    = bool
  default = false
}

# VM Memory Settings
variable "memory" {
  type    = number
  default = 2048
}
variable "ballooning_minimum" {
  type    = number
  default = 0
}

# VM Network Settings
variable "bridge" {
  type    = string
  default = "vmbr0"
}
variable "model" {
  type    = string
  default = "virtio"
}
variable "firewall" {
  type    = bool
  default = false
}
variable "mtu" {
  type    = number
  default = 1500
}

# VM Cloud-Init Settings
variable "cloud_init_storage_pool" {
  type    = string
  default = "local-lvm"
}

# Packer Boot commands
variable "boot_wait" {
  type    = string
  default = "10s"
}
variable "boot" {
  type    = string
  default = "c"
}
variable "boot_key_interval" {
  type    = string
  default = "100ms"
}
variable "boot_command" {
  type = list(string)
}

# Packer Autoinstall Settings
variable "http_directory" {
  type    = string
  default = "http"
}
variable "http_port_min" {
  type    = number
  default = 8802
}
variable "http_port_max" {
  type    = number
  default = 8802
}

# DNS
variable "dns_primary" {
  type    = string
  default = "8.8.8.8"
}

# SSH Settings
variable "ssh_handshake_attempts" {
  type    = number
  default = 6
}
variable "ssh_pty" {
  type    = bool
  default = true
}
variable "ssh_timeout" {
  type    = string
  default = "25m"
}

# SSH - Key Files
variable "ssh_private_key_file" {
  type        = string
  default     = "~/.ssh/id_ed25519"
  description = "Path to the SSH private key used by Packer to connect to the VM"
}
variable "ssh_public_key_file" {
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
  description = "Path to the SSH public key injected via cloud-init autoinstall"
}

# SSH - Ansible
variable "ssh_ansible_username" {
  type = string
  validation {
    condition     = length(var.ssh_ansible_username) > 0
    error_message = "The ssh_ansible_username variable (or PKR_VAR_ssh_ansible_username) must be set."
  }
}
variable "ssh_ansible_password_hash" {
  type      = string
  sensitive = true
  validation {
    condition     = length(var.ssh_ansible_password_hash) > 0
    error_message = "The ssh_ansible_password_hash variable (or PKR_VAR_ssh_ansible_password_hash) must be set."
  }
}

# SSH - Admin
variable "ssh_admin_username" {
  type = string
  validation {
    condition     = length(var.ssh_admin_username) > 0
    error_message = "The ssh_admin_username variable (or PKR_VAR_ssh_admin_username) must be set."
  }
}
variable "ssh_admin_password_hash" {
  type      = string
  sensitive = true
  validation {
    condition     = length(var.ssh_admin_password_hash) > 0
    error_message = "The ssh_admin_password_hash variable (or PKR_VAR_ssh_admin_password_hash) must be set."
  }
}

variable "enable_hardening" {
  type        = bool
  default     = true
  description = "Enable or disable Ansible hardening provisioning"
}

variable "ansible_verbose" {
  type        = string
  default     = "v"
  description = "Ansible verbosity level"
}

locals {
  packer_timestamp = formatdate("DD MMM YYYY hh:mm ZZZ", timestamp())
}


# Configuration to build
#---------------------------------------------------
source "proxmox-iso" "ubuntu-server-template" {
  # Proxmox Connection Settings
  proxmox_url              = var.proxmox_api_url
  username                 = var.proxmox_user
  password                 = var.proxmox_pwd
  insecure_skip_tls_verify = var.insecure_skip_tls_verify

  # VM General Settings
  node                 = var.node
  vm_id                = var.vm_id
  vm_name              = var.vm_name
  tags                 = var.tags
  template_description = "${var.template_description} - Creation date : ${local.packer_timestamp}"
  onboot               = var.onboot

  # VM OS Settings
  os = var.os
  boot_iso {
    type = "ide"
    # iso_file       = var.iso_file
    iso_url          = var.iso_url
    iso_checksum     = var.iso_checksum
    iso_storage_pool = var.iso_storage_pool
    unmount          = var.unmount
  }

  # VM System Settings
  machine = var.machine
  vga {
    type = var.vga_type
  }
  scsi_controller = var.scsi_controller
  qemu_agent      = var.qemu_agent
  bios            = var.bios

  # Packer Boot commands
  boot_wait         = var.boot_wait
  boot              = var.boot
  boot_key_interval = var.boot_key_interval
  boot_command      = var.boot_command

  # VM Disks Settings
  disks {
    type         = var.disk_type
    storage_pool = var.storage_pool
    disk_size    = var.disk_size
    format       = var.disk_format
    cache_mode   = var.cache_mode
    discard      = var.discard
    io_thread    = var.io_thread
    ssd          = var.ssd
  }

  # VM CPU Settings
  sockets  = var.sockets
  cores    = var.cores
  cpu_type = var.cpu_type
  numa     = var.numa

  # VM Memory Settings
  memory             = var.memory
  ballooning_minimum = var.ballooning_minimum

  # VM Network Settings
  network_adapters {
    bridge   = var.bridge
    model    = var.model
    firewall = var.firewall
    mtu      = var.mtu
  }

  # VM Cloud-Init Settings
  cloud_init              = true
  cloud_init_storage_pool = var.cloud_init_storage_pool

  # Packer Autoinstall Settings
  http_content = {
    "/meta-data" = file("${var.http_directory}/meta-data")
    "/user-data" = templatefile("${var.http_directory}/user-data.pkrtpl.hcl", {
      ssh_ansible_username      = var.ssh_ansible_username
      ssh_ansible_password_hash = var.ssh_ansible_password_hash
      ssh_admin_username        = var.ssh_admin_username
      ssh_admin_password_hash   = var.ssh_admin_password_hash
      dns_primary               = var.dns_primary
      ssh_public_key            = trimspace(file(pathexpand(var.ssh_public_key_file)))
    })
  }
  http_port_min = var.http_port_min
  http_port_max = var.http_port_max

  # Packer SSH Settings
  ssh_handshake_attempts = var.ssh_handshake_attempts
  ssh_pty                = var.ssh_pty
  ssh_timeout            = var.ssh_timeout
  ssh_username           = var.ssh_ansible_username
  ssh_private_key_file   = pathexpand(var.ssh_private_key_file)
}

# Builder execution
#---------------------------------------------------
build {
  name    = "ubuntu-server"
  sources = ["source.proxmox-iso.ubuntu-server-template"]

  # Provisioning the VM Template for Cloud-Init Integration in Proxmox
  # Step 1 - Waiting for cloud-init end
  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 10; done"
    ]
  }

  # Provisioning the VM Template for Cloud-Init Integration in Proxmox
  # Step 2 - Install third party applications
  provisioner "shell" {
    inline = [
      "sudo ssh-keygen -A",
      "sudo systemctl enable ssh.service",
      "sudo systemctl restart ssh"
    ]
  }

  # Step 3 - Optional : Image Hardening (OS + SSH)
  dynamic "provisioner" {
    labels   = ["ansible"]
    for_each = var.enable_hardening ? [1] : []

    content {
      playbook_file = "${path.root}/playbook.yml"
      user          = var.ssh_ansible_username
      ansible_env_vars = [
        "ANSIBLE_REMOTE_TMP=/tmp/.ansible"
      ]
      extra_arguments = [
        "-${var.ansible_verbose}",
        "-e", "ansible_python_interpreter=/usr/bin/python3",
        "--ssh-extra-args", "-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null",
        "--extra-vars", "ansible_remote_tmp=/tmp/.ansible"
      ]
    }
  }

  # Step 4 - Security audit with Lynis
  provisioner "shell" {
    inline = [
      "sudo apt-get update && sudo apt-get install -y lynis",
      "sudo lynis audit system --quick --no-colors"
    ]
  }

  # Step 5 - Final Cleanup - Remove cloud init traces
  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 10; done",
      "sudo rm /etc/ssh/ssh_host_*",
      "sudo truncate -s 0 /etc/machine-id",
      "sudo apt -y autoremove --purge",
      "sudo apt -y clean",
      "sudo apt -y autoclean",
      "sudo cloud-init clean",
      "sudo rm -f /etc/cloud/cloud.cfg.d/subiquity-disable-cloudinit-networking.cfg",
      "sudo sync"
    ]
  }

}

