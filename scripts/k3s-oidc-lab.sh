#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 0 ]] || { echo "Uso: bash scripts/k3s-oidc-lab.sh" >&2; exit 2; }
umask 077
work=$(mktemp -d)
lab="catalog-oidc-$$"
issuer="$lab-issuer"
issuer_url="https://$issuer:8443"
k3s=rancher/k3s:v1.33.5-k3s1
nginx=nginx:alpine
cleanup() {
  docker rm -fv "$lab" "$issuer" >/dev/null 2>&1 || true
  docker network rm "$lab" >/dev/null 2>&1 || true
  rm -rf -- "$work"
}
trap cleanup EXIT

docker image inspect "$nginx" "$k3s" >/dev/null
mkdir -p "$work/www/.well-known"
openssl req -new -newkey rsa:2048 -nodes -x509 -days 1 -subj "/CN=$issuer" \
  -addext "subjectAltName=DNS:$issuer" -keyout "$work/tls.key" -out "$work/tls.crt" 2>/dev/null
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$work/signing.key" 2>/dev/null
python3 - "$work" "$issuer_url" <<'PY'
import base64
import json
from pathlib import Path
import subprocess
import sys
import time

work = Path(sys.argv[1])
issuer = sys.argv[2]
key = work / "signing.key"

def encode(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b"=")

def json64(value):
    return encode(json.dumps(value, separators=(",", ":")).encode())

modulus = subprocess.check_output(["openssl", "rsa", "-in", str(key), "-noout", "-modulus"], text=True)
(work / "www/jwks.json").write_text(json.dumps({"keys": [{
    "kty": "RSA", "kid": "catalog-lab", "alg": "RS256", "use": "sig",
    "n": encode(bytes.fromhex(modulus.strip().split("=")[1])).decode(), "e": "AQAB",
}]}))
(work / "www/.well-known/openid-configuration").write_text(json.dumps({
    "issuer": issuer, "jwks_uri": issuer + "/jwks.json",
    "id_token_signing_alg_values_supported": ["RS256"],
}))

now = int(time.time())
for identity, group, audience, expiry in [
    ("reader", "readers", "catalog-lab", now + 600),
    ("writer", "writers", "catalog-lab", now + 600),
    ("expired", "writers", "catalog-lab", now - 600),
    ("wrong-audience", "writers", "different-app", now + 600),
]:
    token = json64({"alg": "RS256", "kid": "catalog-lab", "typ": "JWT"}) + b"." + json64({
        "iss": issuer, "aud": audience, "sub": identity, "groups": [group], "exp": expiry,
    })
    signature = subprocess.check_output(
        ["openssl", "dgst", "-sha256", "-sign", str(key)], input=token
    )
    (work / identity).write_bytes(token + b"." + encode(signature))
    if identity == "writer":
        (work / "altered").write_bytes(token + b"." + encode(bytes([signature[0] ^ 1]) + signature[1:]))
PY
cat >"$work/nginx.conf" <<'NGINX'
events {}
http {
  default_type application/json;
  server {
    listen 8443 ssl;
    ssl_certificate /tmp/issuer/tls.crt;
    ssl_certificate_key /tmp/issuer/tls.key;
    root /tmp/issuer/www;
  }
}
NGINX
cat >"$work/audit.yaml" <<'YAML'
apiVersion: audit.k8s.io/v1
kind: Policy
omitStages:
- RequestReceived
rules:
- level: Metadata
  namespaces: [oidc-lab]
  resources:
  - group: ""
    resources: [configmaps]
- level: None
YAML
docker network create "$lab" >/dev/null
docker run -d --pull never --name "$issuer" --network "$lab" --memory 96m --cpus 0.25 \
  --entrypoint /bin/sh "$nginx" -c 'while [ ! -f /tmp/ready ]; do sleep 1; done; exec nginx -c /tmp/issuer/nginx.conf -g "daemon off;"' >/dev/null
docker exec "$issuer" mkdir -p /tmp/issuer
chmod 755 "$work/www" "$work/www/.well-known"
chmod 644 "$work/www/jwks.json" "$work/www/.well-known/openid-configuration"
for input in www tls.crt tls.key nginx.conf; do
  docker cp "$work/$input" "$issuer:/tmp/issuer/"
done
docker exec "$issuer" touch /tmp/ready
docker run -d --pull never --name "$lab" --hostname "$lab" --network "$lab" \
  --privileged --memory 1536m --cpus 1.25 \
  --entrypoint /bin/sh "$k3s" -c '
    while [ ! -f /tmp/ready ]; do sleep 1; done
    exec k3s server --disable-agent --disable=traefik,servicelb,metrics-server,coredns,local-storage \
      --kube-apiserver-arg=oidc-issuer-url="$1" --kube-apiserver-arg=oidc-client-id=catalog-lab \
      --kube-apiserver-arg=oidc-ca-file=/tmp/tls.crt --kube-apiserver-arg=oidc-username-claim=sub \
      --kube-apiserver-arg=oidc-username-prefix=oidc: --kube-apiserver-arg=oidc-groups-claim=groups \
      --kube-apiserver-arg=oidc-groups-prefix=oidc: --kube-apiserver-arg=audit-policy-file=/tmp/audit.yaml \
      --kube-apiserver-arg=audit-log-path=/tmp/audit.json --kube-apiserver-arg=audit-log-mode=blocking
  ' sh "$issuer_url" >/dev/null
for input in tls.crt audit.yaml; do docker cp "$work/$input" "$lab:/tmp/"; done
docker exec "$lab" touch /tmp/ready
admin() { docker exec -i "$lab" kubectl --request-timeout=5s "$@"; }
for attempt in {1..32}; do
  admin get --raw /readyz >/dev/null 2>&1 && break
  sleep 1
done
if ! admin get --raw /readyz >/dev/null; then docker logs --tail 35 "$lab" >&2; exit 1; fi
admin create namespace oidc-lab
admin -n oidc-lab create configmap catalog --from-literal=stage=baseline
admin -n oidc-lab create role reader --verb=get --resource=configmaps --resource-name=catalog
admin -n oidc-lab create role writer --verb=get,patch --resource=configmaps --resource-name=catalog
admin -n oidc-lab create rolebinding reader --role=reader --group=oidc:readers
admin -n oidc-lab create rolebinding writer --role=writer --group=oidc:writers

# Supply credentials on stdin so Docker and kubectl argument lists omit the tokens.
call() {
  cat "$work/$1" | docker exec -i "$lab" /bin/sh -c '
    token=$(cat)
    umask 077
    file=$(mktemp)
    trap '\''rm -f "$file"'\'' EXIT
    cat > "$file" <<EOF
apiVersion: v1
kind: Config
clusters:
- name: lab
  cluster:
    server: https://127.0.0.1:6443
    certificate-authority: /var/lib/rancher/k3s/server/tls/server-ca.crt
users:
- name: oidc
  user:
    token: $token
contexts:
- name: lab
  context:
    cluster: lab
    user: oidc
    namespace: oidc-lab
current-context: lab
EOF
    kubectl --request-timeout=5s --kubeconfig="$file" "$@"
  ' sh "${@:2}"
}
for attempt in {1..18}; do
  call reader get configmap catalog >/dev/null 2>&1 && break
  sleep 2
done
call reader get configmap catalog
expect_denial() {
  local identity=$1 expected=$2
  shift 2
  if call "$identity" "$@" >"$work/result" 2>&1 || ! grep -Fq "($expected)" "$work/result"; then
    cat "$work/result" >&2
    return 1
  fi
  printf '%s: %s\n' "$identity" "$expected"
}
patch=(patch configmap catalog --type merge -p '{"data":{"stage":"oidc-writer"}}')
expect_denial reader Forbidden "${patch[@]}"
for identity in expired wrong-audience altered; do
  expect_denial "$identity" Unauthorized get configmap catalog
done
call writer "${patch[@]}"
test "$(admin -n oidc-lab get configmap catalog -o jsonpath='{.data.stage}')" = oidc-writer
docker exec "$lab" cat /tmp/audit.json | python3 -c '
import json, pathlib, sys
events = [json.loads(line) for line in sys.stdin]
for user, verb, code in [("oidc:reader", "get", 200), ("oidc:reader", "patch", 403), ("oidc:writer", "patch", 200)]:
    event = next((e for e in events if e.get("user", {}).get("username") == user and e.get("verb") == verb
                  and e.get("responseStatus", {}).get("code") == code
                  and e.get("objectRef", {}).get("name") == "catalog"), None)
    assert event, (user, verb, code)
    print(f"Kubernetes audit: {user} {verb} configmap/catalog HTTP {code}")
if sys.argv[1]:
    fields = ("apiVersion", "kind", "auditID", "stage", "verb", "objectRef", "responseStatus")
    projection = {field: event[field] for field in fields}
    projection["user"] = {"username": event["user"]["username"]}
    with pathlib.Path(sys.argv[1]).open("x", encoding="utf-8") as output:
        json.dump(projection, output)
        output.write("\n")
    print("Kubernetes audit ID exported:", projection["auditID"])
' "${CATALOG_AUDIT_EVENT_FILE:-}"
