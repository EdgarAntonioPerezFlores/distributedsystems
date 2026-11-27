#!/usr/bin/env bash
# Verificación integral del estado del clúster K3s tras la unión de nodos
# Requiere KUBECONFIG configurado.
set -euo pipefail
: "${KUBECONFIG:?Define la variable KUBECONFIG con la ruta del kubeconfig}"

echo "============================================================"
echo "  Verificación de Estado del Clúster K3s"
echo "  Fecha UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

# 1. Estado de los nodos
echo ""
echo "[1/7] Nodos del clúster y roles:"
kubectl get nodes -o wide

expected_nodes="${EXPECTED_NODES:-3}"
kubectl get nodes -o json | python3 -c '
import json, sys
expected = int(sys.argv[1])
nodes = json.load(sys.stdin)["items"]
ready = [n["metadata"]["name"] for n in nodes if any(
    c["type"] == "Ready" and c["status"] == "True" for c in n["status"]["conditions"])]
print(f"Nodos totales: {len(nodes)} | Nodos Ready: {len(ready)} | Esperados: {expected}")
if len(nodes) < expected or len(ready) < expected:
    sys.exit(f"Se requieren al menos {expected} nodos con la condición Ready=True.")
' "$expected_nodes"

# 2. Pods del sistema base (kube-system)
echo ""
echo "[2/7] Pods de sistema (kube-system):"
kubectl -n kube-system get pods -o wide

# 3. Estado de Traefik Ingress
echo ""
echo "[3/7] Estado del controlador Traefik:"
kubectl -n kube-system get deployment traefik 2>/dev/null || echo "Despliegue de Traefik no encontrado en kube-system."
kubectl -n kube-system get svc traefik 2>/dev/null || echo "Servicio de Traefik no encontrado."

# 4. Pods en namespace catalog
echo ""
echo "[4/7] Cargas de trabajo en namespace catalog:"
if kubectl get namespace catalog >/dev/null 2>&1; then
  kubectl -n catalog get pods,svc,ingress,pvc -o wide
else
  echo "Namespace catalog no creado todavía."
fi

# 5. Prueba de DNS interno (CoreDNS)
echo ""
echo "[5/7] Comprobación de DNS interno de Kubernetes:"
dns_pod=$(kubectl -n kube-system get pods -l k8s-app=kube-dns -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
if [[ -n "$dns_pod" ]]; then
  echo "  CoreDNS pod: $dns_pod (Estado: $(kubectl -n kube-system get pod "$dns_pod" -o jsonpath='{.status.phase}'))"
else
  echo "  ADVERTENCIA: No se encontró pod de CoreDNS activo."
fi

# 6. Almacenamiento y StorageClasses
echo ""
echo "[6/7] StorageClasses disponibles:"
kubectl get storageclass

# 7. Eventos de advertencia recientes
echo ""
echo "[7/7] Eventos recientes del tipo Warning:"
kubectl get events --all-namespaces --field-selector type=Warning --sort-by='.lastTimestamp' 2>/dev/null | tail -15 || echo "Sin eventos de advertencia."

echo ""
echo "============================================================"
echo "  Verificación del clúster finalizada."
echo "============================================================"
