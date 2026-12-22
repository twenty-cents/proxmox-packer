#cloud-config
autoinstall:
  version: 1
  locale: en_GB
  keyboard:
    layout: fr
  ssh:
    install-server: true
    allow-pw: true
    disable_root: true
    ssh_quiet_keygen: true
    allow_public_ssh_keys: true
  network:
    network:
      version: 2
      ethernets:
        any:
          match:
            name: en*
          dhcp4: true
          dhcp6: false
          nameservers:
            addresses:
            - "${dns_primary}"
  packages:
    - qemu-guest-agent
    - sudo
    - openssh-server
    - net-tools
    - perl
    - open-iscsi
    - curl
    - vim
    - ifupdown
    - zip
    - unzip
    - gnupg2
    - software-properties-common
    - apt-transport-https
    - ca-certificates
    - lsb-release
    - python3-pip
    - jq
    - cloud-init
  storage:
    layout:
      name: direct
    swap:
      size: 0
  user-data:
    package_update: true
    package_upgrade: true
    timezone: Europe/Paris
    disable_root: true
    users:
      - name: "${ssh_ansible_username}"
        passwd: "${ssh_ansible_password_hash}"
        groups: [adm, cdrom, dip, plugdev, lxd, sudo]
        lock-passwd: false
        sudo: ALL=(ALL) NOPASSWD:ALL
        shell: /bin/bash
        ssh_authorized_keys:
          - ${ssh_public_key}
      - name: "${ssh_admin_username}"
        passwd: "${ssh_admin_password_hash}"
        groups: [adm, cdrom, dip, plugdev, lxd, sudo]
        lock-passwd: false
        sudo: ALL=(ALL) NOPASSWD:ALL
        shell: /bin/bash
        ssh_authorized_keys:
          - ${ssh_public_key}
