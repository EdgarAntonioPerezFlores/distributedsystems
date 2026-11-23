#!/usr/bin/env bash
# Aplicar solo la etapa autorizada en el laboratorio.
set -euo pipefail
: "${KUBECONFIG:?Seleccione el kubeconfig del laboratorio}"
root=$(cd "$(dirname "$0")/.." && pwd)
kubectl get node catalog-0 >/dev/null
install_chart() {
  local release=$1 chart=$2 url=$3 version=$4 namespace=$5
  shift 5
  helm upgrade --install "$release" "$chart" --repo "$url" --version "$version" \
    --namespace "$namespace" --create-namespace --wait --timeout 15m "$@"
}
case "${1:-}" in
  ingreso)
    install_chart metallb metallb https://metallb.github.io/metallb 0.14.9 metallb-system
    install_chart cert-manager cert-manager https://charts.jetstack.io v1.17.2 cert-manager --set crds.enabled=true
    ;;
  operadores-datos)
    install_chart mariadb-operator-crds mariadb-operator-crds https://helm.mariadb.com/mariadb-operator 0.38.1 operators
    install_chart mariadb-operator mariadb-operator https://helm.mariadb.com/mariadb-operator 0.38.1 operators
    install_chart community-operator community-operator https://mongodb.github.io/helm-charts 0.13.0 catalog
    ;;
  redis)
    kubectl -n catalog get secret catalog-auth >/dev/null
    install_chart cache redis https://charts.bitnami.com/bitnami 20.13.4 catalog -f "$root/deploy/direct/redis-values.yaml"
    ;;
  *) echo 'Uso: k3s-helm.sh ingreso|operadores-datos|redis' >&2; exit 2 ;;
esac
