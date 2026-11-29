#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 0 ]] || { echo 'Uso: bash scripts/terraform-network-lab.sh' >&2; exit 2; }
cd "$(dirname "$0")/.."
umask 077
work=$(mktemp -d)
bridge="catalog-tf-network-lab-$(openssl rand -hex 6)"
log="$work/run.log"
applied=false
cleanup() {
  local code=$?
  if "$applied"; then
    if ! terraform -chdir="$work" destroy -auto-approve -input=false -no-color >>"$log" 2>&1; then
      tail -n 10 "$log" >&2
      printf 'Se conservó el estado aislado en %s\n' "$work" >&2
      return 1
    fi
  fi
  if (( code != 0 )); then tail -n 18 "$log" >&2; fi
  rm -rf -- "$work"
}
trap cleanup EXIT
mkdir "$work/network"
cp infra/terraform/modules/network/main.tf "$work/network/main.tf"
cat >"$work/main.tf" <<HCL
module "network" {
  source                  = "./network"
  servers                 = []
  isolated_docker_network = "$bridge"
}
HCL
terraform -chdir="$work" init -input=false -no-color >"$log" 2>&1
terraform -chdir="$work" plan -input=false -no-color -out=network.tfplan >>"$log" 2>&1
applied=true
terraform -chdir="$work" apply -input=false -no-color network.tfplan >>"$log" 2>&1
grep -E 'Plan:|Apply complete' "$log"
test "$(docker network inspect --format '{{.Driver}} {{.Internal}} {{len .Containers}}' "$bridge")" = 'bridge true 0'
printf 'Docker inspeccionó bridge interno sin contenedores: %s\n' "$bridge"
terraform -chdir="$work" plan -detailed-exitcode -input=false -no-color >>"$log" 2>&1
grep -F 'No changes.' "$log"
terraform -chdir="$work" destroy -auto-approve -input=false -no-color >>"$log" 2>&1
applied=false
grep -F 'Destroy complete!' "$log"
test -z "$(docker network ls --filter "name=^$bridge$" --format '{{.Name}}')"
printf 'Red del laboratorio retirada: %s\n' "$bridge"
