#!/usr/bin/env bash
# Valida el código y los proveedores sin conectarse al backend ni aplicar recursos.
set -euo pipefail
dir=$(cd "$(dirname "$0")/../infra/terraform" && pwd)
command -v terraform >/dev/null || { echo 'Se necesita Terraform >= 1.10.' >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export TF_DATA_DIR="$work"
terraform version
terraform -chdir="$dir" fmt -check -recursive
terraform -chdir="$dir" init -input=false -backend=false -lockfile=readonly
terraform -chdir="$dir" validate
