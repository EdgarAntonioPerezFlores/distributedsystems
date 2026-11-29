terraform {
  required_version = ">= 1.10"
}
variable "servers" { type = list(string) }

variable "isolated_docker_network" {
  description = "Optional internal Docker bridge for an isolated lab. The LAN default uses existing hosts."
  type        = string
  default     = null
  validation {
    condition     = var.isolated_docker_network == null || can(regex("^catalog-tf-network-lab-[a-z0-9]+$", var.isolated_docker_network))
    error_message = "Use the prefix catalog-tf-network-lab- followed by lowercase letters or digits."
  }
}

resource "terraform_data" "isolated_bridge" {
  count            = var.isolated_docker_network == null ? 0 : 1
  input            = var.isolated_docker_network
  triggers_replace = var.isolated_docker_network

  provisioner "local-exec" {
    command = <<-SHELL
      set -eu
      if docker network inspect "$BRIDGE" >/dev/null 2>&1; then
        echo "The lab network name already exists" >&2
        exit 1
      fi
      docker network create --driver bridge --internal --label "catalog.terraform.owner=$OWNER" "$BRIDGE"
    SHELL
    environment = {
      BRIDGE = self.input
      OWNER  = self.id
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<-SHELL
      set -eu
      if owner=$(docker network inspect --format '{{ index .Labels "catalog.terraform.owner" }}' "$BRIDGE" 2>/dev/null); then
        test "$owner" = "$OWNER"
        docker network rm "$BRIDGE"
      fi
    SHELL
    environment = {
      BRIDGE = self.input
      OWNER  = self.id
    }
  }
}

output "servers" { value = var.servers }
