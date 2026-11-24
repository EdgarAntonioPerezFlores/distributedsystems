#!/usr/bin/env bash
# Recolección no destructiva de evidencias operativas para el clúster K3s
# OPERACIÓN EXCLUSIVAMENTE DE LECTURA.
# No consulta Secrets, ConfigMaps sensibles ni variables de entorno.
# La salida se almacena en results/ en la raíz del repositorio (directorio ignorado por .gitignore).
set -euo pipefail
umask 077

: "${KUBECONFIG:?Define la variable KUBECONFIG con la ruta del archivo kubeconfig}"

root_dir=$(cd "$(dirname "$0")/../.." && pwd)
timestamp=$(date -u +'%Y%m%dT%H%M%SZ')
out_dir="$root_dir/results/evidencias-lan-$timestamp"
mkdir -p "$out_dir"
chmod 700 "$out_dir"

echo "============================================================"
echo "  Recolección de Evidencias Operativas K3s"
echo "  Destino privado: $out_dir"
echo "  Fecha UTC: $timestamp"
echo "============================================================"

fallos=0
guardar_evidencia() {
  local desc="$1"
  local archivo="$2"
  shift 2
  echo -n "  - $desc... "
  if "$@" > "$out_dir/$archivo" 2>"$out_dir/${archivo}.err"; then
    rm -f "$out_dir/${archivo}.err"
    local tam
    tam=$(wc -c < "$out_dir/$archivo" | tr -d ' ')
    chmod 600 "$out_dir/$archivo"
    echo "OK (${tam} bytes)"
  else
    fallos=$((fallos + 1))
    local err
    err=$(head -1 "$out_dir/${archivo}.err" 2>/dev/null || echo "Error desconocido")
    echo "OMITIDO/FALLÓ: $err"
    rm -f "$out_dir/$archivo" "$out_dir/${archivo}.err"
  fi
}

echo ""
echo "[1/6] Topología de Nodos y Capacidades..."
guardar_evidencia "Listado de nodos con IPs y roles" "nodos-tabla.txt" \
  kubectl get nodes -o wide

guardar_evidencia "Capacidades y condicion Ready de nodos" "nodos-condiciones.txt" \
  kubectl get nodes -o custom-columns='NOMBRE:.metadata.name,READY:.status.conditions[?(@.type=="Ready")].status,CPU:.status.capacity.cpu,MEMORIA:.status.capacity.memory,OS:.status.nodeInfo.osImage,KERNEL:.status.nodeInfo.kernelVersion,KUBELET:.status.nodeInfo.kubeletVersion'

echo ""
echo "[2/6] Estado de Cargas de Trabajo (Pods y Servicios)..."
guardar_evidencia "Pods en todos los namespaces" "pods-todos-namespaces.txt" \
  kubectl get pods -A -o wide

guardar_evidencia "Servicios y puertos expuestos" "servicios-todos-namespaces.txt" \
  kubectl get svc -A -o wide

echo ""
echo "[3/6] Despliegues y Versiones de Imagen (sin variables de entorno)..."
guardar_evidencia "Despliegues y referencias de imagen" "despliegues-imagenes.txt" \
  kubectl get deployments -A -o custom-columns='NAMESPACE:.metadata.namespace,NOMBRE:.metadata.name,REPLICAS_DESEADAS:.spec.replicas,REPLICAS_LISTAS:.status.readyReplicas,IMAGENES:.spec.template.spec.containers[*].image'

echo ""
echo "[4/6] Enrutamiento e Ingreso..."
guardar_evidencia "Ingress del cluster" "ingress.txt" \
  kubectl get ingress -A -o wide

guardar_evidencia "IngressRoutes de Traefik (CRD)" "traefik-ingressroutes.txt" \
  kubectl get ingressroutes.traefik.io -A -o wide

echo ""
echo "[5/6] Almacenamiento Persistente..."
guardar_evidencia "StorageClasses del cluster" "storageclasses.txt" \
  kubectl get storageclass

guardar_evidencia "PersistentVolumeClaims y enlaces" "pvc-estado.txt" \
  kubectl get pvc -A -o wide

echo ""
echo "[6/6] Eventos Operativos del Clúster..."
guardar_evidencia "Eventos recientes del cluster" "eventos-recientes.txt" \
  kubectl get events -A -o custom-columns='NAMESPACE:.metadata.namespace,TIPO:.type,MOTIVO:.reason,OBJETO:.involvedObject.name'

echo ""
echo "============================================================"
echo "  Resumen de recolección:"
echo "  Directorio de salida: $out_dir"
echo "  Total archivos generados: $(find "$out_dir" -type f | wc -l)"
echo ""
echo "  ADVERTENCIA DE SEGURIDAD Y PRIVACIDAD:"
echo "  - Por diseño NO se consultaron Secrets, ConfigMaps ni variables de entorno."
echo "  - El directorio $out_dir está excluido del repositorio Git mediante .gitignore."
echo "  - Los eventos, nombres de imágenes y direcciones IP recopilados pueden contener"
echo "    datos sensibles de la red local. Revise manualmente los archivos antes de utilizarlos"
echo "    en informes académicos públicos."
echo "============================================================"

(( fallos == 0 )) || { echo "Evidencia incompleta: $fallos consultas fallaron" >&2; exit 1; }
