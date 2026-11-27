terraform {
  required_version = ">= 1.10, < 2.0"
}

variable "nodes" {
  description = "Servidor seguido de agente Edgar y agente Daniela. Cada IP debe aceptar SSH en su propio Linux."
  type = list(object({
    name  = string
    ip    = string
    user  = string
    iface = string
  }))
  validation {
    condition = length(var.nodes) >= 2 && length(var.nodes) <= 3 && length(distinct(var.nodes[*].name)) == length(var.nodes) && length(distinct(var.nodes[*].ip)) == length(var.nodes) && alltrue([
      for n in var.nodes : can(cidrnetmask("${n.ip}/32")) && can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", n.name)) && can(regex("^[a-z_][a-z0-9_-]*$", n.user)) && can(regex("^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,14}$", n.iface))
    ])
    error_message = "Indicar dos o tres IPv4 y nombres únicos, usuarios SSH e interfaces válidas."
  }
}
variable "k3s_version" {
  type    = string
  default = "v1.33.5+k3s1"
  validation {
    condition     = can(regex("^v[0-9]+[.][0-9]+[.][0-9]+[+]k3s[0-9]+$", var.k3s_version))
    error_message = "Fijar una versión de distribución K3s."
  }
}

locals {
  inputs = { NODES = jsonencode(var.nodes), VERSION = var.k3s_version }
}
resource "terraform_data" "preflight" {
  triggers_replace = [local.inputs, filesha256("${path.module}/install.sh")]
  provisioner "local-exec" {
    command     = "bash ./install.sh preflight"
    environment = local.inputs
  }
}
resource "terraform_data" "server" {
  triggers_replace = terraform_data.preflight.id
  provisioner "local-exec" {
    command     = "bash ./install.sh 0"
    environment = local.inputs
  }
}
resource "terraform_data" "agent" {
  count            = length(var.nodes) - 1
  triggers_replace = terraform_data.server.id
  provisioner "local-exec" {
    command     = "bash ./install.sh ${count.index + 1}"
    environment = local.inputs
  }
}
