#!/usr/bin/env bash
# Garantiza que TODOS los nodos tengan en caché las imágenes que usan los pods de catalog (y operadores), para
# arrancar sin Internet en la universidad. Se ejecuta DESPUÉS de desplegar el Bloque 11 con Internet (o con IMAGENES_BASE=1 antes).
#   bash scripts/k3s-precargar-imagenes.sh estado              # solo lectura
#   bash scripts/k3s-precargar-imagenes.sh ejecutar            # crea pods temporales (ns precarga-imagenes) que fuerzan la descarga
# Protección de disco: no descarga si el imagefs libre del nodo es < MIN_LIBRE_GIB (4 por defecto).
set -euo pipefail
: "${KUBECONFIG:?Defina KUBECONFIG}"
MIN_LIBRE_GIB="${MIN_LIBRE_GIB:-4}"
NAMESPACES="${NAMESPACES:-catalog observability}"
NS_TMP="precarga-imagenes"

faltantes() {
python3 - "$NAMESPACES" "${IMAGENES_BASE:-1}" <<'PY'
import json, subprocess, sys
def k(*a): return json.loads(subprocess.check_output(["kubectl", *a, "-o", "json"]))
def norm(i):
    if "@" in i: i = i.split("@")[0] if ":" in i.split("@")[0].rsplit("/", 1)[-1] else i
    p = i.split("/")
    if len(p) == 1: i = "docker.io/library/" + i
    elif "." not in p[0] and ":" not in p[0] and p[0] != "localhost": i = "docker.io/" + i
    if ":" not in i.rsplit("/", 1)[-1] and "@" not in i: i += ":latest"
    return i
imgs = set()
if sys.argv[2] == "1":
    for base in (
        "docker.io/library/busybox:1.37.0",
        "docker-registry1.mariadb.com/library/mariadb:11.4.5",
        "docker-registry3.mariadb.com/mariadb-operator/mariadb-operator:0.38.1",
        "docker-registry2.mariadb.com/mariadb/maxscale:23.08.5",
        "docker.io/mongodb/mongodb-community-server:7.0.18-ubi8",
        "quay.io/mongodb/mongodb-agent-ubi:108.0.6.8796-1",
        "quay.io/mongodb/mongodb-kubernetes-readinessprobe:1.0.23",
        "quay.io/mongodb/mongodb-kubernetes-operator-version-upgrade-post-start-hook:1.0.10",
        "docker.io/bitnamilegacy/redis:7.4.3-debian-12-r0",
        "docker.io/bitnamilegacy/redis-sentinel:7.4.3-debian-12-r0",
        "docker.io/library/rabbitmq:4.0.5-management",
        "docker.io/rabbitmqoperator/default-user-credential-updater:1.0.2",
    ):
        imgs.add(norm(base))
for ns in sys.argv[1].split():
    try: items = k("get", "pods", "-n", ns)["items"]
    except Exception: continue
    for p in items:
        for c in p["spec"].get("initContainers", []) + p["spec"]["containers"]:
            imgs.add(norm(c["image"]))
nodos = k("get", "nodes")["items"]
for n in nodos:
    tiene = {norm(x) for im in n["status"].get("images", []) for x in im.get("names", [])}
    libre = "N/D"
    try:
        st = json.loads(subprocess.check_output(["kubectl", "get", "--raw", f"/api/v1/nodes/{n['metadata']['name']}/proxy/stats/summary"]))
        libre = f"{st['node']['runtime']['imageFs']['availableBytes']/2**30:.1f}GiB"
    except Exception:
        pass
    for img in sorted(imgs):
        print(f'{n["metadata"]["name"]}\t{libre}\t{img}\t{"PRESENTE" if img in tiene else "AUSENTE"}')
PY
}

case "${1:-}" in
  estado)
    printf '%s\t%s\t%s\t%s\n' NODO LIBRE_IMAGEFS IMAGEN ESTADO | column -t -s $'\t'
    faltantes | column -t -s $'\t'
    ;;
  ejecutar)
    mapfile -t FALTAN < <(faltantes | awk -F'\t' '$4=="AUSENTE"')
    (( ${#FALTAN[@]} > 0 )) || { echo "Todas las imágenes ya están presentes en todos los nodos."; exit 0; }
    kubectl create namespace "$NS_TMP" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
    trap 'kubectl delete namespace "$NS_TMP" --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1 || true' EXIT
    i=0
    for linea in "${FALTAN[@]}"; do
      IFS=$'\t' read -r nodo _ img _ <<<"$linea"
      if [[ "$img" == *"catalog-api:local-verify"* || "$img" == *"catalog-web:local-verify"* ]]; then
        echo "OMITIDO $nodo $img: imagen local; usar scripts/k3s-importar-imagenes-locales.sh"
        continue
      fi
      libre="$(kubectl get --raw "/api/v1/nodes/$nodo/proxy/stats/summary" | python3 -c 'import sys,json;print(int(json.load(sys.stdin)["node"]["runtime"]["imageFs"]["availableBytes"]/2**30))')"
      if (( libre < MIN_LIBRE_GIB )); then
        echo "OMITIDO $nodo $img: imagefs libre ${libre} GiB < ${MIN_LIBRE_GIB} GiB" >&2
        continue
      fi
      i=$((i + 1))
      echo "Descargando $img en $nodo (imagefs libre ${libre} GiB)..."
      cat <<YAML | kubectl -n "$NS_TMP" apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata: {name: pre-$i}
spec:
  nodeName: $nodo
  restartPolicy: Never
  automountServiceAccountToken: false
  securityContext: {runAsNonRoot: true, runAsUser: 65532, seccompProfile: {type: RuntimeDefault}}
  containers:
  - name: c
    image: "$img"
    imagePullPolicy: IfNotPresent
    command: ["sh", "-c", "exit 0"]
    securityContext: {allowPrivilegeEscalation: false, capabilities: {drop: [ALL]}}
YAML
      for _ in $(seq 1 60); do
        sleep 5
        st_pod="$(kubectl -n "$NS_TMP" get pod "pre-$i" -o jsonpath='{.status.phase}:{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null || true)"
        case "$st_pod" in
          Pending:ContainerCreating|Pending:) continue ;;
          *) break ;;
        esac
      done
      kubectl -n "$NS_TMP" delete pod "pre-$i" --ignore-not-found --wait=false >/dev/null 2>&1 || true
    done
    faltantes | column -t -s $'\t'
    ;;
  exportar-tar)
    ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
    out="${2:-$ROOT/results/catalog-datos-images.tar.gz}"
    mkdir -p "$(dirname "$out")"
    IMGS_TAR=(
      "docker.io/library/busybox:1.37.0"
      "docker-registry1.mariadb.com/library/mariadb:11.4.5"
      "docker-registry3.mariadb.com/mariadb-operator/mariadb-operator:0.38.1"
      "docker-registry2.mariadb.com/mariadb/maxscale:23.08.5"
      "docker.io/mongodb/mongodb-community-server:7.0.18-ubi8"
      "quay.io/mongodb/mongodb-agent-ubi:108.0.6.8796-1"
      "quay.io/mongodb/mongodb-kubernetes-readinessprobe:1.0.23"
      "quay.io/mongodb/mongodb-kubernetes-operator-version-upgrade-post-start-hook:1.0.10"
      "docker.io/bitnamilegacy/redis:7.4.3-debian-12-r0"
      "docker.io/bitnamilegacy/redis-sentinel:7.4.3-debian-12-r0"
      "docker.io/library/rabbitmq:4.0.5-management"
      "docker.io/rabbitmqoperator/default-user-credential-updater:1.0.2"
    )
    for im in "${IMGS_TAR[@]}"; do
      echo "Pull Docker local: $im"
      docker pull -q "$im" >/dev/null
    done
    umask 077
    docker save "${IMGS_TAR[@]}" | gzip -1 > "$out"
    ls -lh "$out"
    echo "Importar en WSL2/nodo offline: gunzip -c $out | sudo k3s ctr -n k8s.io images import -"
    ;;
  *) echo "Uso: $0 estado | ejecutar | exportar-tar [archivo.tar.gz]" >&2; exit 2 ;;
esac
