#!/usr/bin/env bash
# Importa catalog-api/catalog-web:local-verify en el containerd de cada nodo K3s (requiere sudo al importar).
#   bash scripts/k3s-importar-imagenes-locales.sh exportar-tar [archivo] # guarda .tar local (sin sudo, útil para USB)
#   bash scripts/k3s-importar-imagenes-locales.sh servidor               # este equipo (pide sudo)
#   bash scripts/k3s-importar-imagenes-locales.sh agente usuario@host    # nodo remoto vía scp+ssh (pide sudo allí)
#   bash scripts/k3s-importar-imagenes-locales.sh estado                 # qué nodos ya tienen las imágenes (solo lectura)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGES=(catalog-api:local-verify catalog-web:local-verify)
case "${1:-}" in
  exportar-tar)
    out="${2:-$ROOT/results/catalog-local-images.tar}"
    mkdir -p "$(dirname "$out")"
    docker save "${IMAGES[@]}" -o "$out"
    chmod 0600 "$out"
    ls -lh "$out"
    echo "Para importar en cualquier nodo K3s: sudo k3s ctr -n k8s.io images import $out"
    ;;
  servidor)
    docker save "${IMAGES[@]}" | sudo k3s ctr -n k8s.io images import -
    ;;
  agente)
    destino="${2:?Uso: $0 agente usuario@host}"
    tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
    docker save "${IMAGES[@]}" -o "$tmp"
    scp -q "$tmp" "$destino:/tmp/catalog-images.tar"
    ssh -t "$destino" 'sudo k3s ctr -n k8s.io images import /tmp/catalog-images.tar && rm -f /tmp/catalog-images.tar'
    ;;
  estado)
    : "${KUBECONFIG:?Defina KUBECONFIG}"
    for n in $(kubectl get nodes -o name | cut -d/ -f2); do
      for img in "${IMAGES[@]}"; do
        if kubectl get node "$n" -o jsonpath='{range .status.images[*]}{.names[*]}{"\n"}{end}' | grep -q "$img"; then
          echo "$n: $img PRESENTE"
        else
          echo "$n: $img AUSENTE"
        fi
      done
    done
    ;;
  *) echo "Uso: $0 exportar-tar [archivo] | servidor | agente usuario@host | estado" >&2; exit 2 ;;
esac
