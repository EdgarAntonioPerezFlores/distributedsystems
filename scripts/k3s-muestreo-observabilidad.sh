#!/usr/bin/env bash
# Ejecuta una muestra usando un túnel local de corta duración y puerto aleatorio.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/catalog-dev}"
log="$(mktemp)"
pid=
cleanup() {
  if [[ -n $pid ]]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  unlink "$log"
}
trap cleanup EXIT
kubectl -n observability port-forward --address 127.0.0.1 svc/otel :4318 >"$log" 2>&1 &
pid=$!
for _ in $(seq 1 12); do
  port="$(sed -n 's/^Forwarding from 127\.0\.0\.1:\([0-9][0-9]*\) -> .*/\1/p' "$log")"
  if [[ -n $port ]]; then
    python3 "$root/scripts/k3s-muestra-observabilidad.py" --port "$port"
    exit
  fi
  kill -0 "$pid" 2>/dev/null || break
  sleep 1
done
echo 'No se pudo abrir el túnel local al gateway OTLP.' >&2
exit 1
