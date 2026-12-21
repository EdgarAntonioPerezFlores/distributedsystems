#!/usr/bin/env bash
# Prueba controlada y no destructiva de persistencia de PVC local-path en K3s (Fase 8)
# y validación local de los workflows de GitHub Actions.
set -euo pipefail
umask 077

export PATH="$HOME/.local/bin:$PATH"
: "${KUBECONFIG:=$HOME/.kube/catalog-dev}"
export KUBECONFIG

echo "--- [0/3] Verificando ausencia de namespaces residuales pvc-verify-* ---"
! kubectl get namespaces -o name | grep -q "^namespace/pvc-verify-"

echo "--- [1/3] Validando estructura YAML, rutas y referencias de los 3 workflows de GitHub Actions ---"
python3 -c '
import glob, os, yaml
for path in sorted(glob.glob(".github/workflows/*.yml")):
    with open(path, "r", encoding="utf-8") as f:
        data = yaml.safe_load(f)
    assert isinstance(data, dict) and "jobs" in data, path
    print("Workflow YAML OK:", path, "-> jobs:", list(data["jobs"].keys()))
for req in ("application/Dockerfile.k3s", "web/Dockerfile.k3s", "infra/terraform/main.tf", "infra/terraform-lan/main.tf", "tests/events.test.mjs", "deploy/direct/kustomization.yaml"):
    assert os.path.isfile(req), f"Falta archivo referenciado en CI: {req}"
print("PASS: Archivos y Dockerfiles referenciados por GitHub Actions verificados localmente.")
'

echo "--- [2/3] Prueba real de persistencia de datos con PVC local-path ante recreación de pod ---"
pvc_ns="pvc-verify-$(date -u +%s)-$$"
! kubectl get namespace "$pvc_ns" >/dev/null 2>&1
ns_created=0

cleanup_pvc() {
  local rc=$?
  trap - EXIT
  if (( ns_created == 1 )); then
    echo "Limpiando recursos temporales del namespace $pvc_ns..."
    kubectl -n "$pvc_ns" delete pod writer reader --ignore-not-found --wait=true || rc=1
    kubectl -n "$pvc_ns" delete pvc test-pvc --ignore-not-found --wait=true || rc=1
    kubectl delete namespace "$pvc_ns" --ignore-not-found --wait=true || rc=1
    if kubectl get namespace "$pvc_ns" >/dev/null 2>&1; then
      echo "Error: el namespace temporal $pvc_ns aún existe tras la limpieza." >&2
      rc=1
    fi
  fi
  exit "$rc"
}
trap cleanup_pvc EXIT

kubectl create namespace "$pvc_ns"
ns_created=1
marker="persistencia-k3s-$(date -u +%Y%m%dT%H%M%SZ)-$$"
expected_sha=$(printf '%s\n' "$marker" | sha256sum | cut -d ' ' -f 1)

cat <<YAML | kubectl apply --dry-run=server -f - >/dev/null
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: test-pvc
  namespace: $pvc_ns
spec:
  accessModes:
  - ReadWriteOnce
  storageClassName: local-path
  resources:
    requests:
      storage: 64Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: writer
  namespace: $pvc_ns
spec:
  restartPolicy: Never
  containers:
  - name: writer
    image: busybox:1.37.0
    command: ["sh", "-c", "printf '%s\n' '$marker' > /data/marker.txt && sync && sha256sum /data/marker.txt | cut -d ' ' -f 1"]
    volumeMounts:
    - name: vol
      mountPath: /data
  volumes:
  - name: vol
    persistentVolumeClaim:
      claimName: test-pvc
YAML

cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: test-pvc
  namespace: $pvc_ns
spec:
  accessModes:
  - ReadWriteOnce
  storageClassName: local-path
  resources:
    requests:
      storage: 64Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: writer
  namespace: $pvc_ns
spec:
  restartPolicy: Never
  containers:
  - name: writer
    image: busybox:1.37.0
    command: ["sh", "-c", "printf '%s\n' '$marker' > /data/marker.txt && sync && sha256sum /data/marker.txt | cut -d ' ' -f 1"]
    volumeMounts:
    - name: vol
      mountPath: /data
  volumes:
  - name: vol
    persistentVolumeClaim:
      claimName: test-pvc
YAML

for _ in $(seq 1 60); do
  phase=$(kubectl -n "$pvc_ns" get pod writer -o jsonpath='{.status.phase}' 2>/dev/null || true)
  [[ "$phase" == "Succeeded" ]] && break
  [[ "$phase" == "Failed" ]] && { kubectl -n "$pvc_ns" logs writer >&2; exit 1; }
  sleep 1
done
[[ "$(kubectl -n "$pvc_ns" get pod writer -o jsonpath='{.status.phase}')" == "Succeeded" ]]
writer_node=$(kubectl -n "$pvc_ns" get pod writer -o jsonpath='{.spec.nodeName}')
pvc_status=$(kubectl -n "$pvc_ns" get pvc test-pvc -o jsonpath='{.status.phase}')
pvc_vol=$(kubectl -n "$pvc_ns" get pvc test-pvc -o jsonpath='{.spec.volumeName}')
echo "PVC estado: $pvc_status | PV: $pvc_vol | Pod writer nodo: $writer_node"
kubectl -n "$pvc_ns" delete pod writer --wait=true

cat <<YAML | kubectl apply --dry-run=server -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: reader
  namespace: $pvc_ns
spec:
  restartPolicy: Never
  containers:
  - name: reader
    image: busybox:1.37.0
    command: ["sh", "-c", "sha256sum /data/marker.txt | cut -d ' ' -f 1"]
    volumeMounts:
    - name: vol
      mountPath: /data
  volumes:
  - name: vol
    persistentVolumeClaim:
      claimName: test-pvc
YAML

cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: reader
  namespace: $pvc_ns
spec:
  restartPolicy: Never
  containers:
  - name: reader
    image: busybox:1.37.0
    command: ["sh", "-c", "sha256sum /data/marker.txt | cut -d ' ' -f 1"]
    volumeMounts:
    - name: vol
      mountPath: /data
  volumes:
  - name: vol
    persistentVolumeClaim:
      claimName: test-pvc
YAML

for _ in $(seq 1 60); do
  phase=$(kubectl -n "$pvc_ns" get pod reader -o jsonpath='{.status.phase}' 2>/dev/null || true)
  [[ "$phase" == "Succeeded" ]] && break
  [[ "$phase" == "Failed" ]] && { kubectl -n "$pvc_ns" logs reader >&2; exit 1; }
  sleep 1
done
[[ "$(kubectl -n "$pvc_ns" get pod reader -o jsonpath='{.status.phase}')" == "Succeeded" ]]
reader_node=$(kubectl -n "$pvc_ns" get pod reader -o jsonpath='{.spec.nodeName}')
actual_sha=$(kubectl -n "$pvc_ns" logs reader | tr -d '[:space:]')
echo "Pod reader nodo: $reader_node | SHA-256 original: $expected_sha | SHA-256 leído: $actual_sha"
[[ "$actual_sha" == "$expected_sha" ]]

echo "--- [3/3] Limpieza de recursos temporales (vía trap) y verificación final de nodos y HTTPS ---"
kubectl -n "$pvc_ns" delete pod reader --ignore-not-found --wait=true
kubectl -n "$pvc_ns" delete pvc test-pvc --ignore-not-found --wait=true
kubectl delete namespace "$pvc_ns" --ignore-not-found --wait=true
! kubectl get namespace "$pvc_ns" >/dev/null 2>&1
ns_created=0
kubectl get nodes -o wide
VIP="${LAB_VIP:-$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)}"
: "${VIP:?No se pudo detectar la VIP de Traefik; define LAB_VIP con la dirección local.}"
http_code=$(curl -sS -o /dev/null -w '%{http_code}' --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:443:${VIP}" "https://catalog.lab.test/")
echo "Verificación HTTPS catalog-demo: HTTP $http_code"
[[ "$http_code" == "200" ]]
echo "PASS: Bloque 8 completado exitosamente."
