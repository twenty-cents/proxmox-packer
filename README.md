# proxmox-packer

Build automated, cloud-init-ready Ubuntu Server VM templates on Proxmox VE using [Packer](https://developer.hashicorp.com/packer) (`proxmox-iso` builder) and optional OS/SSH hardening via [Ansible](https://docs.ansible.com/).

## Table of Contents

- [Repository Structure](#repository-structure)
- [Build Pipeline](#build-pipeline)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Configuration](#configuration)
  - [Environment Variables (`PKR_VAR_*`)](#environment-variables-pkr_var_)
  - [Release vs. Environment Overrides](#release-vs-environment-overrides)
- [Usage Examples](#usage-examples)
- [Variables Reference](#variables-reference)
  - [Proxmox Connection Settings](#proxmox-connection-settings)
  - [VM General Settings](#vm-general-settings)
  - [VM OS Settings](#vm-os-settings)
  - [VM System Settings](#vm-system-settings)
  - [VM Disk Settings](#vm-disk-settings)
  - [VM CPU & Memory Settings](#vm-cpu--memory-settings)
  - [VM Network, Cloud-Init & DNS Settings](#vm-network-cloud-init--dns-settings)
  - [Packer Boot & Autoinstall Settings](#packer-boot--autoinstall-settings)
  - [SSH & Provisioning Settings](#ssh--provisioning-settings)
- [Notes on Hardening & Security](#notes-on-hardening--security)
- [License](#license)

## Repository Structure

```text
.
├── os/
│   └── ubuntu/
│       ├── ubuntu-server.pkr.hcl               # Main Packer template (source, variables, build)
│       ├── playbook.yml                        # Ansible hardening playbook (devsec.hardening)
│       ├── requirements.yml                    # Ansible Galaxy collections
│       └── resolute/
│           ├── template-variables.pkrvars.hcl  # Release-specific defaults for Ubuntu 26.04.1 LTS
│           └── http/
│               ├── meta-data                   # Cloud-init autoinstall meta-data
│               └── user-data.pkrtpl.hcl        # Cloud-init autoinstall user-data template
├── .gitignore                                  # Excludes *.pkrvars.hcl except os/**/template-variables.pkrvars.hcl
├── LICENSE
└── README.md
```

## Build Pipeline

1. **Autoinstall**: Packer boots the Ubuntu Server ISO, serves `/meta-data` and `/user-data` over HTTP (`http_port_min`–`http_port_max`), installs the base OS with `qemu-guest-agent` and `cloud-init`, and creates the Ansible and admin users with your SSH public key.
2. **Wait for cloud-init**: Polls `/var/lib/cloud/instance/boot-finished` until initial setup completes.
3. **SSH setup**: Generates host keys (`ssh-keygen -A`), enables, and restarts `ssh.service`.
4. **Optional hardening** (`enable_hardening = true`): Runs [os/ubuntu/playbook.yml](os/ubuntu/playbook.yml) using `devsec.hardening.os_hardening` and `devsec.hardening.ssh_hardening` (disables root login and SSH password auth, limits max auth tries, disables ICMP redirects).
5. **Security audit**: Installs and runs `lynis audit system --quick --no-colors`.
6. **Cleanup**: Removes SSH host keys, truncates `/etc/machine-id`, cleans APT caches, runs `cloud-init clean`, deletes `subiquity-disable-cloudinit-networking.cfg`, and calls `sync` before converting the VM to a Proxmox template.

## Prerequisites

- **Proxmox VE** host reachable over HTTPS with permissions to create VMs, download/store ISOs, and convert VMs to templates.
- **Packer** (HCL2; validated with `v1.14.3`).
- **Ansible** (`ansible-playbook` and `ansible-galaxy`) installed locally when `enable_hardening = true`.
- **SSH key pair** (defaults to `~/.ssh/id_ed25519` and `~/.ssh/id_ed25519.pub`).
- **Network connectivity**: The booting VM on Proxmox must be able to reach the machine running Packer on the HTTP port configured by `http_port_min`–`http_port_max` (default `8802`).

## Installation

1. **Clone the repository**:

   ```bash
   git clone https://github.com/twenty-cents/proxmox-packer.git
   cd proxmox-packer
   ```

2. **Initialize Packer plugins** (`github.com/hashicorp/proxmox >= 1.2.4` and `github.com/hashicorp/ansible >= 1.1.6`):

   ```bash
   packer init ./os/ubuntu/ubuntu-server.pkr.hcl
   ```

3. **Install Ansible Galaxy collections** (`devsec.hardening`, required for hardening):

   ```bash
   ansible-galaxy collection install -r ./os/ubuntu/requirements.yml
   ```

4. **Generate SHA-512 password hashes** for the Ansible and admin accounts (if you do not already have them):

   ```bash
   openssl passwd -6
   ```

## Configuration

### Environment Variables (`PKR_VAR_*`)

Packer automatically maps `PKR_VAR_<exact_variable_name>` environment variables to HCL variables. Export your credentials and account settings before running `packer validate` or `packer build`:

```bash
export PKR_VAR_proxmox_api_url="https://<proxmox-host>:8006/api2/json"
export PKR_VAR_proxmox_user="root@pam"
export PKR_VAR_proxmox_pwd="<password>"

export PKR_VAR_ssh_ansible_username="ansible"
export PKR_VAR_ssh_ansible_password_hash="<sha512-password-hash>"

export PKR_VAR_ssh_admin_username="admin"
export PKR_VAR_ssh_admin_password_hash="<sha512-password-hash>"
```

### Release vs. Environment Overrides

- **Versioned release defaults**: [os/ubuntu/resolute/template-variables.pkrvars.hcl](os/ubuntu/resolute/template-variables.pkrvars.hcl) is explicitly tracked in Git (see `.gitignore`) and holds release-specific settings (`iso_url`, `iso_checksum`, `http_directory`, `boot_command`, `tags`, `template_description`, `disk_size`, `mtu`, `ssh_pty`).
- **Regional autoinstall defaults**: [os/ubuntu/resolute/http/user-data.pkrtpl.hcl](os/ubuntu/resolute/http/user-data.pkrtpl.hcl) currently sets `locale: en_GB`, `keyboard.layout: fr`, and `timezone: Europe/Paris`. Update these values directly in the template if you need different regional settings.
- **Environment-specific overrides**: All other `*.pkrvars.hcl` files (e.g., `local.pkrvars.hcl`, `prod.pkrvars.hcl`, `*.auto.pkrvars.hcl`) remain excluded by `.gitignore`. Put values like `node`, `vm_id`, `vm_name`, `bridge`, `dns_primary`, or `storage_pool` in a local file or pass them with `-var`.

## Usage Examples

### 1. Validate the Template

```bash
packer validate \
  -var "node=pve1" \
  -var "vm_id=10001" \
  -var "vm_name=ubuntu-server-26-04-01-LTS" \
  -var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl" \
  ./os/ubuntu/ubuntu-server.pkr.hcl
```

### 2. Minimal Hardened Build (from repository root)

Hardening is enabled by default (`enable_hardening = true`):

```bash
packer build \
  -var "node=pve1" \
  -var "vm_id=10001" \
  -var "vm_name=ubuntu-server-hardened-26-04-01-LTS" \
  -var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl" \
  ./os/ubuntu/ubuntu-server.pkr.hcl
```

### 3. Build Without Hardening and With a Self-Signed Proxmox Certificate

```bash
packer build \
  -var "node=pve1" \
  -var "vm_id=10001" \
  -var "vm_name=ubuntu-server-vmbr0-26-04-01-LTS" \
  -var "enable_hardening=false" \
  -var "dns_primary=1.1.1.1" \
  -var "insecure_skip_tls_verify=true" \
  -var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl" \
  ./os/ubuntu/ubuntu-server.pkr.hcl
```

### 4. Build Using a Local Environment Var-File

Create an ignored local file, for example `os/ubuntu/resolute/local.pkrvars.hcl`:

```hcl
node                     = "pve1"
vm_id                    = 10021
vm_name                  = "ubuntu-server-lab-hardened-26-04-01-LTS"
bridge                   = "vmbr0"
storage_pool             = "local-lvm"
cloud_init_storage_pool  = "local-lvm"
dns_primary              = "1.1.1.1"
insecure_skip_tls_verify = true
cores                    = 4
memory                   = 4096
disk_size                = "32G"
ssh_private_key_file     = "~/.ssh/packer_ed25519"
ssh_public_key_file      = "~/.ssh/packer_ed25519.pub"
```

Then run (order matters: later `-var-file` entries override earlier ones):

```bash
packer build \
  -var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl" \
  -var-file="./os/ubuntu/resolute/local.pkrvars.hcl" \
  ./os/ubuntu/ubuntu-server.pkr.hcl
```

### 5. Build With Verbose Ansible Output and Debug Logging

```bash
PACKER_LOG=1 packer build \
  -var "node=pve1" \
  -var "vm_id=10001" \
  -var "vm_name=ubuntu-server-debug" \
  -var "ansible_verbose=vvv" \
  -var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl" \
  ./os/ubuntu/ubuntu-server.pkr.hcl
```

### 6. Build Directly From `os/ubuntu/`

Because `http_directory` resolves relative to the template directory and `playbook_file` uses `${path.root}`, builds also work from `os/ubuntu/`:

```bash
cd os/ubuntu
packer build \
  -var "node=pve1" \
  -var "vm_id=10001" \
  -var "vm_name=ubuntu-server-26-04-01-LTS" \
  -var-file="./resolute/template-variables.pkrvars.hcl" \
  ./ubuntu-server.pkr.hcl
```

## Variables Reference

All variables are defined in [os/ubuntu/ubuntu-server.pkr.hcl](os/ubuntu/ubuntu-server.pkr.hcl). Values marked **Sensitive** are defined with `sensitive = true` so Packer redacts them from logs and errors.

> **Tip**: Pass the release file `-var-file="./os/ubuntu/resolute/template-variables.pkrvars.hcl"` to supply defaults for `tags`, `template_description`, `iso_url`, `iso_checksum`, `disk_size` (`"20G"`), `mtu` (`null`), `ssh_pty` (`false`), `http_directory` (`"resolute/http"`), and `boot_command`.

### Proxmox Connection Settings

| Variable | Type | Default | Sensitive | Description |
| --- | --- | --- | --- | --- |
| `proxmox_api_url` | `string` | *(required)* | No | Proxmox API endpoint URL (e.g., `https://pve.example.com:8006/api2/json`). Must be non-empty. |
| `proxmox_user` | `string` | *(required)* | **Yes** | Proxmox username with realm (e.g., `root@pam`). Must be non-empty. |
| `proxmox_pwd` | `string` | *(required)* | **Yes** | Proxmox password. Must be non-empty. |
| `insecure_skip_tls_verify` | `bool` | `false` | No | Skip TLS certificate verification when connecting to the Proxmox API. |

### VM General Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `node` | `string` | *(required)* | Target Proxmox node name (e.g., `pve1`). |
| `vm_id` | `number` | *(required)* | Numeric Proxmox VM/template ID (e.g., `10001`). |
| `vm_name` | `string` | *(required)* | Name of the resulting VM template. |
| `tags` | `string` | *(required)* | Semicolon-separated Proxmox tags (set to `"template"` in the Resolute var-file). |
| `template_description` | `string` | *(required)* | Template description; Packer appends ` - Creation date : <timestamp>`. |
| `onboot` | `bool` | `false` | Start the VM automatically when the Proxmox host boots. |

### VM OS Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `iso_file` | `string` | `""` | Existing ISO path in Proxmox storage (e.g., `local:iso/ubuntu.iso`). **Note:** currently commented out in the `boot_iso` block of [ubuntu-server.pkr.hcl](os/ubuntu/ubuntu-server.pkr.hcl#L340); uncomment it (and comment `iso_url`/`iso_checksum`) to use a local ISO instead of downloading. |
| `iso_url` | `string` | *(required)* | URL to download the Ubuntu Server ISO (set in the Resolute var-file). |
| `iso_checksum` | `string` | *(required)* | Checksum matching `iso_url` (set in the Resolute var-file). |
| `iso_storage_pool` | `string` | `"local"` | Proxmox storage pool where the downloaded ISO is saved. |
| `unmount` | `bool` | `true` | Unmount the ISO after installation completes. |
| `os` | `string` | `"l26"` | Proxmox guest OS type (`l26` = Linux 2.6 - 6.x kernel). |

### VM System Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `machine` | `string` | `"q35"` | QEMU machine type. |
| `vga_type` | `string` | `"std"` | Virtual display adapter type. |
| `scsi_controller` | `string` | `"virtio-scsi-single"` | SCSI controller model. |
| `qemu_agent` | `bool` | `true` | Enable the QEMU Guest Agent integration in Proxmox. |
| `bios` | `string` | `"seabios"` | Firmware type (`seabios` or `ovmf`). |

### VM Disk Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `disk_type` | `string` | `"scsi"` | Disk bus type (`scsi`, `virtio`, `sata`, `ide`). |
| `storage_pool` | `string` | `"local-lvm"` | Proxmox storage pool for the VM root disk. |
| `disk_size` | `string` | `"12G"` | Root disk size (overridden to `"20G"` in the Resolute var-file). |
| `disk_format` | `string` | `"raw"` | Disk image format (`raw`, `qcow2`, `vmdk`). |
| `cache_mode` | `string` | `"none"` | Disk cache mode. |
| `discard` | `bool` | `false` | Enable TRIM/discard passthrough. |
| `io_thread` | `bool` | `true` | Enable dedicated IO thread for the disk. |
| `ssd` | `bool` | `true` | Advertise the disk as an SSD. |

### VM CPU & Memory Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `sockets` | `number` | `2` | Number of CPU sockets. |
| `cores` | `number` | `2` | Number of CPU cores per socket. |
| `cpu_type` | `string` | `"x86-64-v2-AES"` | Emulated CPU type. |
| `numa` | `bool` | `false` | Enable NUMA topology. |
| `memory` | `number` | `2048` | Memory size in MiB. |
| `ballooning_minimum` | `number` | `0` | Minimum ballooning memory in MiB (`0` disables ballooning). |

### VM Network, Cloud-Init & DNS Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `bridge` | `string` | `"vmbr0"` | Proxmox network bridge. |
| `model` | `string` | `"virtio"` | Network adapter model. |
| `firewall` | `bool` | `false` | Enable the Proxmox firewall on the network interface. |
| `mtu` | `number` | `1500` | Network interface MTU (overridden to `null` in the Resolute var-file to inherit the bridge MTU). |
| `cloud_init_storage_pool` | `string` | `"local-lvm"` | Proxmox storage pool for the Cloud-Init drive. |
| `dns_primary` | `string` | `"8.8.8.8"` | Primary DNS nameserver injected into `/user-data` during autoinstall. |

### Packer Boot & Autoinstall Settings

| Variable | Type | Default | Description |
| --- | --- | --- | --- |
| `boot_wait` | `string` | `"10s"` | Delay before typing `boot_command`. |
| `boot` | `string` | `"c"` | Boot device order string. |
| `boot_key_interval` | `string` | `"100ms"` | Delay between keystrokes in `boot_command`. |
| `boot_command` | `list(string)` | *(required)* | Keystrokes sent to launch Ubuntu autoinstall (set in the Resolute var-file). |
| `http_directory` | `string` | `"http"` | Directory containing `meta-data` and `user-data.pkrtpl.hcl`, relative to the template directory (overridden to `"resolute/http"` in the Resolute var-file). |
| `http_port_min` | `number` | `8802` | Minimum port for Packer's embedded HTTP server. |
| `http_port_max` | `number` | `8802` | Maximum port for Packer's embedded HTTP server. |

### SSH & Provisioning Settings

| Variable | Type | Default | Sensitive | Description |
| --- | --- | --- | --- | --- |
| `ssh_handshake_attempts` | `number` | `6` | No | Maximum SSH handshake attempts. |
| `ssh_pty` | `bool` | `true` | No | Allocate a PTY for SSH provisioners (must be `false` for Ansible; overridden to `false` in the Resolute var-file). |
| `ssh_timeout` | `string` | `"25m"` | No | Timeout waiting for SSH to become available after boot. |
| `ssh_private_key_file` | `string` | `"~/.ssh/id_ed25519"` | No | Path to the SSH private key used by Packer (`~` is expanded via `pathexpand`). |
| `ssh_public_key_file` | `string` | `"~/.ssh/id_ed25519.pub"` | No | Path to the SSH public key injected into both users via cloud-init (`~` is expanded via `pathexpand`). |
| `ssh_ansible_username` | `string` | *(required)* | No | Username created for Packer/Ansible provisioning. Must be non-empty. |
| `ssh_ansible_password_hash` | `string` | *(required)* | **Yes** | Password hash for `ssh_ansible_username`. Must be non-empty. |
| `ssh_admin_username` | `string` | *(required)* | No | Admin username created in the VM template. Must be non-empty. |
| `ssh_admin_password_hash` | `string` | *(required)* | **Yes** | Password hash for `ssh_admin_username`. Must be non-empty. |
| `enable_hardening` | `bool` | `true` | No | Enable or disable the Ansible hardening step ([os/ubuntu/playbook.yml](os/ubuntu/playbook.yml)). |
| `ansible_verbose` | `string` | `"v"` | No | Ansible verbosity flag without the leading dash (e.g., `"v"`, `"vv"`, `"vvv"`). |

## Notes on Hardening & Security

- Both created accounts (`ssh_ansible_username` and `ssh_admin_username`) receive passwordless `sudo` and the SSH public key from `ssh_public_key_file`.
- When `enable_hardening = true`, [os/ubuntu/playbook.yml](os/ubuntu/playbook.yml) enforces:
  - `ssh_permit_root_login: "no"`
  - `ssh_password_authentication: "no"`
  - `ssh_max_auth_tries: 3`
  - `net.ipv4.conf.all.accept_redirects: 0`
  - `net.ipv4.conf.all.send_redirects: 0`
- Keep `insecure_skip_tls_verify = false` when Proxmox uses a trusted TLS certificate; set it to `true` only for self-signed lab environments.
- Never commit secrets or local `*.pkrvars.hcl` files. Only `os/**/template-variables.pkrvars.hcl` is un-ignored in `.gitignore`.

## License

See [LICENSE](LICENSE) for details.
