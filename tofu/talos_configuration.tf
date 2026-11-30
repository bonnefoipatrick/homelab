# Génération des configs machine Talos via le provider siderolabs/talos.
#
# IMPORTANT (erreur "UnattendedInstallConfig config is incompatible with
# v1alpha1 config (.machine.install)") : les patches ci-dessous utilisent le
# format v1alpha1 (machine.install, machine.network). Le contrat de la config
# générée doit donc rester en v1alpha1 : talos_version est épinglé à la même
# version que les noeuds (v1.10.5). Ne PAS monter ce champ sans migrer les
# patches vers les documents 1.14 (UnattendedInstallConfig, HostnameConfig...).

locals {
  cluster_name     = "homelab"
  cluster_endpoint = "https://172.16.32.10:6443"

  talos_nodes = {
    "talos-cp1" = { ip = "172.16.32.11", type = "controlplane" }
    "talos-w1"  = { ip = "172.16.32.12", type = "worker" }
    "talos-w2"  = { ip = "172.16.32.13", type = "worker" }
  }

  # Patch commun : IP statique par noeud + disque d'install
  common_patch = yamlencode({
    machine = {
      install = {
        disk  = "/dev/sda"
        image = "ghcr.io/siderolabs/installer:${var.talos_version}"
      }
      network = {
        hostname = ""
      }
    }
  })
}

# Secrets de cluster : générés une fois, stockés dans le state (protéger le
# backend, ou passer par talosctl gen secrets + variable).
resource "talos_machine_secrets" "this" {}

data "talos_machine_configuration" "controlplane" {
  cluster_name     = local.cluster_name
  cluster_endpoint = local.cluster_endpoint
  machine_type     = "controlplane"
  machine_secrets = talos_machine_secrets.this.machine_secrets
  talos_version    = var.talos_version # <- épinglage du contrat v1alpha1
  kubernetes_version = "1.33.2"

  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/sda"
        }
        network = {
          interfaces = [{
            interface = "eth0"
            addresses = ["172.16.32.11/24"]
            vip = { ip = "172.16.32.10" }
          }]
        }
      }
    }),
  ]
}

data "talos_machine_configuration" "worker" {
  cluster_name     = local.cluster_name
  cluster_endpoint = local.cluster_endpoint
  machine_type     = "worker"
  machine_secrets = talos_machine_secrets.this.machine_secrets
  talos_version    = var.talos_version # <- épinglage du contrat v1alpha1
  kubernetes_version = "1.33.2"

  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/sda"
        }
      }
    }),
  ]
}

resource "talos_machine_configuration_apply" "talos" {
  for_each = local.talos_nodes

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = each.value.ip
  endpoint             = local.cluster_endpoint

  machine_configuration_input = (
    each.value.type == "controlplane"
    ? data.talos_machine_configuration.controlplane.machine_configuration
    : data.talos_machine_configuration.worker.machine_configuration
  )
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [talos_machine_configuration_apply.talos]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = "172.16.32.11"
}

# kubeconfig pour la VM admin
resource "talos_cluster_kubeconfig" "this" {
  depends_on = [talos_machine_bootstrap.this]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = "172.16.32.10"
}

output "kubeconfig" {
  value     = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive = true
}
