terraform {
  required_version = ">= 1.7.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.66"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.7"
    }
  }
}

provider "proxmox" {
  endpoint  = var.pve_endpoint
  api_token = var.pve_api_token # format "user@pam!tokenid=secret"
  insecure  = true

  tmp_dir = "/var/tmp"

  # Le provider utilise SSH (en plus de l'API) pour certaines operations :
  # creation de disques personnalises, upload de fichiers, etc.
  # Auth par ssh-agent : charger ta cle avec "ssh-add" au prealable.
  ssh {
    agent    = true
    username = "root"

    node {
      name    = var.pve_node
      address = "192.168.88.10"
      port    = 22
    }
  }
}
