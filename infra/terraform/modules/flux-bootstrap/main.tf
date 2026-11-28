terraform {
  required_version = ">= 1.10"
  required_providers {
    flux = {
      source  = "fluxcd/flux"
      version = "~> 1.5.0"
    }
  }
}

variable "environment" {
  description = "Ruta GitOps aislada que se usará si un operador invoca el bootstrap."
  type        = string
  validation {
    condition     = contains(["demo", "dev", "prod"], var.environment)
    error_message = "El entorno Flux debe ser demo, dev o prod."
  }
}

resource "flux_bootstrap_git" "cluster" {
  path = "clusters/${var.environment}"

  components_extra = var.environment == "demo" ? [] : [
    "image-reflector-controller",
    "image-automation-controller",
  ]
}
