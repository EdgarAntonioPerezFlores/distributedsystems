> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== TERRAFORM LOCAL CHECK (1.1, 1.2, 4.3) ===
/home/usuario-local/.local/bin/terraform
infra
infra/terraform-lan
infra/terraform-lan/main.tf
infra/terraform-lan/install.sh
infra/terraform-lan/lab.tfvars.example
infra/terraform
infra/terraform/versions.tf
infra/terraform/main.tf
infra/terraform/antecedentes
infra/terraform/antecedentes/flux-bootstrap
infra/terraform/backend-lan.hcl.example
infra/terraform/lab.tfvars.example
infra/terraform/modules
infra/terraform/modules/flux-bootstrap
infra/terraform/modules/k3s-nodes
infra/terraform/modules/network
infra/terraform/modules/storage
infra/terraform/providers.tf
infra/terraform/variables.tf
infra/terraform/.terraform
infra/terraform/.terraform/modules
.github/workflows/terraform-modules-check.yml:28:          for module in network k3s-nodes storage flux-bootstrap; do
=== TERRAFORM FMT & VALIDATE (infra/terraform) ===
[32m[1mSuccess![0m The configuration is valid.
[0m
--- module network ---
main.tf
[32m[1mSuccess![0m The configuration is valid.
[0m
--- module k3s-nodes ---
install.sh
main.tf
[32m[1mSuccess![0m The configuration is valid.
[0m
--- module storage ---
main.tf
[32m[1mSuccess![0m The configuration is valid.
[0m
--- module flux-bootstrap ---
main.tf
[32m[1mSuccess![0m The configuration is valid.
[0m
=== OIDC REFERENCES (4.3) ===
.github/workflows/terraform.yml:33:    permissions: {contents: read, actions: read, pull-requests: write, id-token: write}
.github/workflows/release.yml:8:permissions: {contents: read, packages: write, id-token: write}
infra/terraform/modules/flux-bootstrap/.terraform/providers/registry.terraform.io/fluxcd/flux/1.5.1/linux_amd64/CHANGELOG.md:49:- Import client-go auth plugin to fix oidc auth issue
=== 1.1 / 4.4 TERRAFORM PLAN ENTORNO AISLADO ===

Error: Backend initialization required, please run "terraform init"

Reason: Initial configuration of the requested backend "s3"

The "backend" is the interface that Terraform uses to store state,
perform operations, etc. If this message is showing up, it means that the
Terraform configuration you're using is using a custom configuration for
the Terraform backend.

Changes to backend configurations require reinitialization. This allows
Terraform to set up the new configuration, copy existing state, etc. Please
run
"terraform init" with either the "-reconfigure" or "-migrate-state" flags to
use the current configuration.

If the change reason above is incorrect, please verify your configuration
hasn't changed and try again. At this point, no changes to your existing
configuration or state have been made.
```
