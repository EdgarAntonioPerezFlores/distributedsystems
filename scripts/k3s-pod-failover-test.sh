#!/usr/bin/env bash
# Prueba controlada y reversible de resiliencia (failover de pod) en K3s (Fase 8).
# Elimina un pod de la capa stateless seleccionada (web o api) mientras ejecuta sondas
# continuas HTTP/HTTPS contra el ingreso, registrando disponibilidad y tiempo de recuperación.
# Uso: KUBECONFIG=... BASE_URL=https://catalog.lab.test [CURL_CA_BUNDLE=...] bash scripts/k3s-pod-failover-test.sh [web|api]
set -euo pipefail
umask 077

: "${KUBECONFIG:?Define KUBECONFIG con la ruta del kubeconfig del clúster}"
: "${BASE_URL:?Define BASE_URL (ejemplo: https://catalog.lab.test)}"
tier="${1:-web}"
case "$tier" in
  web|api) ;;
  *) echo "Uso: $0 [web|api]" >&2; exit 2 ;;
esac

kubectl get nodes >/dev/null 2>&1 || { echo "Error: clúster no alcanzable con KUBECONFIG" >&2; exit 1; }
replicas=$(kubectl -n catalog get deployment "$tier" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
if [[ "${replicas:-0}" -lt 2 ]]; then
  echo "Error: deployment/$tier tiene ${replicas:-0} réplicas listas (se requieren >= 2 para probar alta disponibilidad)." >&2
  exit 1
fi

victim=$(kubectl -n catalog get pods -l "app=$tier" --field-selector=status.phase=Running -o jsonpath='{.items[0].metadata.name}')
victim_node=$(kubectl -n catalog get pod "$victim" -o jsonpath='{.spec.nodeName}')
timestamp=$(date -u +'%Y%m%dT%H%M%SZ')
out="results/failover-k3s-${tier}-${timestamp}"
mkdir -p "$out"

echo "============================================================"
echo "  Prueba de Resiliencia K3s — Failover de Pod ($tier)"
echo "  Pod objetivo: $victim (Nodo: $victim_node)"
echo "  Endpoint:     ${BASE_URL%/}/api/health/deep"
echo "  Evidencia:    $out"
echo "  Fecha UTC:    $timestamp"
echo "============================================================"

kubectl -n catalog get pods -l "app=$tier" -o wide > "$out/pods-antes.txt"

probe_url="${BASE_URL%/}/api/health/deep"
[[ "$tier" == "web" ]] && probe_url="${BASE_URL%/}/api/readyz"

csv="$out/sondas.csv"
echo "utc,fase,http_code,total_s" > "$csv"

sondear() {
  local fase="$1" count="$2"
  for _ in $(seq 1 "$count"); do
    local utc stats code t
    utc=$(date -u +'%Y-%m-%dT%H:%M:%SZ')
    stats=$(curl -sS -o /dev/null -w '%{http_code},%{time_total}' --connect-timeout 3 --max-time 6 "$probe_url" 2>/dev/null || echo "000,0")
    code="${stats%,*}"
    t="${stats#*,}"
    echo "$utc,$fase,$code,$t" >> "$csv"
    sleep 1
  done
}

echo "[1/4] Tomando línea base previa (5 sondas)..."
sondear "antes" 5

echo "[2/4] Eliminando pod $victim (recreación automática por ReplicaSet/PDB)..."
date -u +'%Y-%m-%dT%H:%M:%SZ' > "$out/instante-fallo.txt"
kubectl -n catalog delete pod "$victim" --wait=false >/dev/null

echo "[3/4] Sondeando disponibilidad durante la recreación (15 sondas)..."
sondear "durante" 15

echo "[4/4] Esperando convergencia completa de deployment/$tier..."
kubectl -n catalog rollout status "deployment/$tier" --timeout=120s
date -u +'%Y-%m-%dT%H:%M:%SZ' > "$out/instante-recuperado.txt"
sondear "despues" 5

kubectl -n catalog get pods -l "app=$tier" -o wide > "$out/pods-despues.txt"

total=$(awk -F, 'NR>1 {n++} END {print n+0}' "$csv")
ok=$(awk -F, 'NR>1 && $3=="200" {n++} END {print n+0}' "$csv")
fail=$((total - ok))
echo "Total sondas: $total | HTTP 200: $ok | Fallos: $fail" | tee "$out/resumen.txt"
(( fail == 0 )) || { echo "Se observaron $fail respuestas distintas de 200 durante el failover." >&2; exit 1; }
