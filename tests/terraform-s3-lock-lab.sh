#!/usr/bin/env bash
# Usa un bucket temporal con archivos ficticios. Nunca usa el backend operativo.
set -euo pipefail
umask 077
root="$(git rev-parse --show-toplevel)"
work="$(mktemp -d)"
name="k3s-state-lab-${work##*.}"
created=false
cleanup() {
  if [[ $created == true ]]; then docker stop --time 15 "$name" >/dev/null; fi
  find "$work" -depth -delete
}
trap cleanup EXIT

unset AWS_SESSION_TOKEN AWS_PROFILE TF_WORKSPACE
export AWS_ACCESS_KEY_ID="test" AWS_SECRET_ACCESS_KEY="$(openssl rand -hex 24)"
image="localstack/localstack:4.4.0"
docker run -d --rm --name "$name" --memory 768m --cpus 1 \
  --publish 127.0.0.1::4566 --env SERVICES=s3 "$image" >"$work/container"
created=true
url="http://$(docker port "$name" 4566/tcp)"
bucket="terraform-fixture"
for _ in $(seq 1 25); do
  if curl -fsS --max-time 2 "$url/_localstack/health" >/dev/null 2>&1; then break; fi
  sleep 1
done
s3() {
  curl --silent --show-error --fail --max-time 5 --aws-sigv4 aws:amz:us-east-1:s3 \
    --user "$AWS_ACCESS_KEY_ID:$AWS_SECRET_ACCESS_KEY" "$@"
}
s3 -X PUT "$url/$bucket" >/dev/null
sed -e "s|https://estado.lab.test:9000|$url|" -e "s|terraform-catalog|$bucket|" \
  "$root/infra/terraform/backend-lan.hcl.example" >"$work/backend.hcl"
mkdir "$work/client-a" "$work/client-b"
cat >"$work/client-a/main.tf" <<'HCL'
terraform {
  backend "s3" {}
}
variable "environment" { type = string }
resource "terraform_data" "marker" {
  input = var.environment
  provisioner "local-exec" {
    command = "sleep 12"
  }
}
output "marker" { value = terraform_data.marker.output }
HCL
cp "$work/client-a/main.tf" "$work/client-b/main.tf"
printf 'environment = "fixture-dev"\n' >"$work/dev.tfvars"
printf 'environment = "fixture-prod"\n' >"$work/prod.tfvars"
a() { terraform -chdir="$work/client-a" "$@"; }
b() { terraform -chdir="$work/client-b" "$@"; }
a init -input=false -backend-config="$work/backend.hcl" >"$work/a.log"
b init -input=false -backend-config="$work/backend.hcl" >"$work/b.log"
a workspace new dev >>"$work/a.log"
b workspace select dev >>"$work/b.log"
a apply -input=false -auto-approve -var-file="$work/dev.tfvars" >>"$work/a.log" 2>&1 &
holder=$!
for _ in $(seq 1 15); do
  if s3 -I "$url/$bucket/env:/dev/catalog/terraform.tfstate.tflock" >/dev/null 2>&1; then break; fi
  sleep 1
done
if b plan -input=false -lock-timeout=0s -var-file="$work/dev.tfvars" >"$work/conflict.log" 2>&1; then
  wait "$holder"
  echo 'FAIL: el segundo cliente no respetó el bloqueo'
  exit 1
fi
wait "$holder"
grep -q 'Error acquiring the state lock' "$work/conflict.log"
printf 'PASS S3: el segundo cliente recibió Error acquiring the state lock\n'
b plan -input=false -lock-timeout=5s -var-file="$work/dev.tfvars" >>"$work/b.log"
printf 'PASS S3: el segundo cliente recuperó el acceso después del apply\n'
a workspace new prod >>"$work/a.log"
a apply -input=false -auto-approve -var-file="$work/prod.tfvars" >>"$work/a.log"
[[ "$(a output -raw marker)" == fixture-prod ]]
[[ "$(b output -raw marker)" == fixture-dev ]]
s3 -I "$url/$bucket/env:/dev/catalog/terraform.tfstate" >/dev/null
s3 -I "$url/$bucket/env:/prod/catalog/terraform.tfstate" >/dev/null
printf 'PASS workspaces y tfvars dev/prod: estados S3 separados y valores distintos\n'
