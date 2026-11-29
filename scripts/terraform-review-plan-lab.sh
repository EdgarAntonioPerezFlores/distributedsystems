#!/usr/bin/env bash
# Reproduce a plan with the built-in provider and an empty local backend.
set -euo pipefail
[[ $# -eq 0 ]] || { echo 'Uso: bash scripts/terraform-review-plan-lab.sh' >&2; exit 2; }
umask 077
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/config" "$work/data"
export TF_DATA_DIR="$work/data" TF_CLI_CONFIG_FILE="$work/terraform.rc" TF_IN_AUTOMATION=1
unset TF_WORKSPACE TF_CLI_ARGS TF_CLI_ARGS_init TF_CLI_ARGS_plan TF_CLI_ARGS_show
: > "$TF_CLI_CONFIG_FILE"
cat >"$work/config/main.tf" <<'HCL'
terraform {
  required_version = ">= 1.10"
}

resource "terraform_data" "review_probe" {
  input = "isolated-review-probe"
}
HCL
tf=(terraform -chdir="$work/config")
"${tf[@]}" init -input=false -no-color >"$work/init.log"
"${tf[@]}" plan -input=false -lock=false -no-color -out="$work/review.tfplan" >"$work/plan.log"
grep '^Plan:' "$work/plan.log"
"${tf[@]}" show -json "$work/review.tfplan" | python3 -c '
import json
import sys

plan = json.load(sys.stdin)
changes = [(r["address"], r["change"]["actions"]) for r in plan["resource_changes"]]
assert changes == [("terraform_data.review_probe", ["create"])], changes
print("Plan verificado: solo terraform_data.review_probe, proveedor integrado, estado local vacío.")
'
