#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_URL="${BASE_URL:-}"
auth=()
netrc_default="$HOME/.config/catalog-writer.netrc"
if [[ -n "${CATALOG_NETRC:-}" ]]; then
  auth+=(--netrc-file "$CATALOG_NETRC")
elif [[ -r "$netrc_default" ]]; then
  auth+=(--netrc-file "$netrc_default")
fi
if [[ ! -s /tmp/lab-ca.crt ]]; then
  if [[ -s "$ROOT/results/lab-ca.crt" ]]; then
    cp -f "$ROOT/results/lab-ca.crt" /tmp/lab-ca.crt && chmod 0644 /tmp/lab-ca.crt
  elif [[ -n "${KUBECONFIG:-}" ]] && command -v kubectl >/dev/null 2>&1; then
    kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' 2>/dev/null | base64 -d > /tmp/lab-ca.crt && chmod 0644 /tmp/lab-ca.crt || true
  fi
fi
ca_opts=()
if [[ -n "${CURL_CA_BUNDLE:-}" && -s "${CURL_CA_BUNDLE}" ]]; then
  ca_opts+=(--cacert "$CURL_CA_BUNDLE")
elif [[ -s /tmp/lab-ca.crt ]]; then
  ca_opts+=(--cacert /tmp/lab-ca.crt)
fi
if [[ -z "$BASE_URL" ]]; then
  vip_cand="${LAB_VIP:-}"
  if [[ -n "${KUBECONFIG:-}" ]] && command -v kubectl >/dev/null 2>&1; then
    vip_k8s="$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"
    [[ -n "${LAB_VIP:-}" ]] || vip_cand="${vip_k8s:-}"
  fi
  if [[ -n "$vip_cand" ]] && nc -z -w 2 "$vip_cand" 443 >/dev/null 2>&1; then
    BASE_URL="https://catalog.lab.test"
    LAB_VIP="$vip_cand"
  elif [[ -n "${KUBECONFIG:-}" ]] && command -v kubectl >/dev/null 2>&1; then
    srv_ip="$(kubectl get node catalog-server-1 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)"
    np="$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}' 2>/dev/null || echo 32711)"
    BASE_URL="https://catalog.lab.test:${np}"
    LAB_VIP="${srv_ip:-$vip_cand}"
  else
    BASE_URL="https://catalog.lab.test"
  fi
fi
resolve_opts=()
host_port="$(python3 -c 'import urllib.parse,sys; u=urllib.parse.urlparse(sys.argv[1]); print(u.hostname + ":" + str(u.port or (443 if u.scheme=="https" else 80)))' "$BASE_URL")"
host_only="${host_port%:*}"
if [[ -n "${LAB_VIP:-}" ]]; then
  resolve_opts+=(--resolve "${host_port}:${LAB_VIP}")
elif ! getent hosts "$host_only" >/dev/null 2>&1 && [[ "$host_only" == "catalog.lab.test" ]]; then
  echo "No se pudo resolver catalog.lab.test; define LAB_VIP con la dirección local o configura DNS." >&2
  exit 2
fi

id=$(python3 -c 'import uuid; print(uuid.uuid4())')
url="${BASE_URL%/}/api/products/ST-001/reviews"
for _ in 1 2; do
  code=$(curl "${auth[@]}" "${ca_opts[@]}" "${resolve_opts[@]}" -sS -o /dev/null -w '%{http_code}' \
    -H 'Content-Type: application/json' -H "Idempotency-Key: $id" \
    -d "{\"reviewer\":\"lab\",\"rating\":5,\"comment\":\"$id\"}" "$url")
  test "$code" = 202
done
for _ in $(seq 1 30); do
  count=$(curl "${ca_opts[@]}" "${resolve_opts[@]}" -fsS "$url" | python3 -c 'import json,sys;print(sum(x["comment"]==sys.argv[1] for x in json.load(sys.stdin)["reviews"]))' "$id")
  [[ "$count" == 1 ]] && { echo "202 dos veces; una reseña visible ($id)"; exit 0; }
  sleep 1
done
exit 1
