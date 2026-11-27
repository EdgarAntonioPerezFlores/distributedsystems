#!/usr/bin/env bash
# Bloque 11 — despliegue distribuido por etapas (MariaDB Galera, MongoDB RS, Redis+Sentinel, RabbitMQ, aplicación).
#   bash scripts/k3s-bloque11.sh capacidad                 # solo lectura: simula la carga de 3 nodos contra la capacidad real
#   bash scripts/k3s-bloque11.sh precheck                  # solo lectura: nodos, secretos, imágenes, capacidad
#   bash scripts/k3s-bloque11.sh datos --confirmar         # Galera+MaxScale, MongoDB, Redis, RabbitMQ (espera cada etapa)
#   bash scripts/k3s-bloque11.sh app --confirmar [--retirar-demo]   # aplicación (overlay OVERLAY, por defecto lab-local)
#   bash scripts/k3s-bloque11.sh estado                    # solo lectura
# Exige EXPECTED_NODES (3) nodos Ready: la antiafinidad de los manifiestos es obligatoria y NO se debilita.
# Ante un error se detiene sin limpiar nada (no se borran PVC ni datos); se muestran comandos de diagnóstico.
set -euo pipefail
: "${KUBECONFIG:?Defina KUBECONFIG}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPECTED_NODES="${EXPECTED_NODES:-3}"
OVERLAY="${OVERLAY:-deploy/overlays/lab-local}"
VIP="${LAB_VIP:-$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)}"
LOG_DIR="$ROOT/results"; mkdir -p "$LOG_DIR"; chmod 700 "$LOG_DIR"
LOG="$LOG_DIR/bloque11-$(date -u +%Y%m%dT%H%M%SZ).log"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$LOG"; }
die() { log "ERROR: $*"; log "Diagnóstico: kubectl -n catalog get pods,events --sort-by=.lastTimestamp | tail -30"; exit 1; }

nodos_listos() { kubectl get nodes --no-headers | awk '$2=="Ready"' | wc -l; }

capacidad() {
python3 - <<'PY'
import json, subprocess, sys
def k(*a): return json.loads(subprocess.check_output(["kubectl", *a, "-o", "json"]))
def cpu(v): return int(v[:-1]) if v.endswith("m") else int(float(v) * 1000)
def mem(v):
    u = {"Ki": 1/1024, "Mi": 1, "Gi": 1024}
    for s, f in u.items():
        if v.endswith(s): return float(v[:-2]) * f
    return float(v) / 2**20
# (cpu_m, mem_Mi_requests, rss_tipico_Mi) por réplica, según deploy/direct, redis-values, broker.yaml, base/apps.yaml
carga = {
  "galera (1/nodo)":        (100, 256, 350),
  "mongod+agent (1/nodo)":  (150, 384, 420),
  "redis+sentinel (1/nodo)": (100, 128, 30),
  "rabbitmq (1/nodo)":      (100, 256, 300),
  "maxscale (peor caso 1)": (50, 96, 60),
  "web (1/nodo)":           (100, 96, 10),
  "api (1/nodo)":           (100, 96, 90),
  "worker (peor caso 1)":   (100, 96, 80),
}
SISTEMA_MI = 350  # k3s-agent + SO, estimación
pods = k("get", "pods", "-A")["items"]
print(f"{'NODO':20} {'CPU req (m)':>12} {'MEM req (Mi)':>13} {'RSS típico (Mi)':>16}  VEREDICTO")
rc = 0
for n in k("get", "nodes")["items"]:
    nm = n["metadata"]["name"]; a = n["status"]["allocatable"]
    ac, am = cpu(a["cpu"]), mem(a["memory"])
    total_ram = mem(n["status"]["capacity"]["memory"])
    c0 = m0 = 0
    for p in pods:
        if p["spec"].get("nodeName") != nm or p["status"].get("phase") in ("Succeeded", "Failed"): continue
        if p["metadata"]["namespace"] == "catalog-gitops-demo": continue
        for c in p["spec"]["containers"]:
            r = c.get("resources", {}).get("requests", {})
            c0 += cpu(r.get("cpu", "0")); m0 += mem(r.get("memory", "0"))
    c = c0 + sum(v[0] for v in carga.values()); m = m0 + sum(v[1] for v in carga.values())
    rss = SISTEMA_MI + sum(v[2] for v in carga.values())
    ok_req = c <= ac and m <= am
    ok_rss = rss <= total_ram * 0.85
    v = "OK" if ok_req and ok_rss else ("AJUSTADO (RSS > 85% de RAM)" if ok_req else "NO CABE (requests)")
    if not (ok_req and ok_rss): rc = 1
    print(f"{nm:20} {c:>6}/{ac:<5} {m:>7.0f}/{am:<5.0f} {rss:>8.0f}/{total_ram*0.85:<7.0f}  {v}")
print("Nota: el RSS es una estimación típica; validar con 'kubectl top nodes' tras el despliegue.")
sys.exit(rc)
PY
}

precheck() {
  local fallos=0
  listos="$(nodos_listos)"
  if (( listos >= EXPECTED_NODES )); then log "OK  nodos Ready: ${listos}/${EXPECTED_NODES}"; else log "FALLO nodos Ready: ${listos}/${EXPECTED_NODES} (falta catalog-agent-daniela; Bloque 10)"; fallos=$((fallos + 1)); fi
  for s in catalog-auth catalog-writers; do kubectl -n catalog get secret "$s" >/dev/null 2>&1 && log "OK  secret $s" || { log "FALLO secret $s ausente (bash scripts/k3s-prepare.sh)"; fallos=$((fallos + 1)); }; done
  for crd in mariadbs.k8s.mariadb.com mongodbcommunity.mongodbcommunity.mongodb.com rabbitmqclusters.rabbitmq.com; do kubectl get crd "$crd" >/dev/null 2>&1 && log "OK  CRD $crd" || { log "FALLO CRD $crd"; fallos=$((fallos + 1)); }; done
  kubectl -n flux-system get kustomization -o name 2>/dev/null | grep -Ev 'catalog-gitops-demo-local' | grep . >/dev/null && { log "FALLO hay Kustomizations de Flux ajenas a la demo (podrían desplegar el Bloque 11)"; fallos=$((fallos + 1)); } || log "OK  Flux no gestiona el Bloque 11"
  if python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "${VIP:-}" 2>/dev/null; then
    log "OK  VIP Traefik detectada: $VIP"
  else
    log "PENDIENTE VIP Traefik sin asignar o inválida (${VIP:-vacía}); requerirá configurar VIP o verificar contingencia NodePort"
  fi
  bash "$ROOT/scripts/k3s-importar-imagenes-locales.sh" estado | tee -a "$LOG" | grep -q AUSENTE && log "AVISO imágenes locales ausentes en algún nodo (solo necesarias con OVERLAY=lab-local)"
  capacidad | tee -a "$LOG" || { log "AVISO capacidad ajustada o insuficiente (ver tabla)"; }
  (( fallos == 0 )) && log "PRECHECK: PASS" || { log "PRECHECK: FAIL (${fallos})"; return 1; }
}

esperar() { log "Esperando: $*"; "$@" >>"$LOG" 2>&1 || die "tiempo agotado: $*"; }

datos() {
  [[ "${1:-}" == "--confirmar" ]] || die "agregue --confirmar para modificar el clúster"
  precheck || die "precheck falló; no se despliega nada"
  log "ETAPA 1/4: MariaDB Galera + MaxScale + MongoDB ReplicaSet"
  kubectl apply -k "$ROOT/deploy/direct" 2>&1 | tee -a "$LOG"
  esperar kubectl -n catalog wait --for=condition=Ready mariadb/galera --timeout=900s
  esperar kubectl -n catalog wait --for=condition=Ready maxscale/sql-proxy --timeout=600s
  esperar kubectl -n catalog wait --for=jsonpath='{.status.phase}'=Running mongodbcommunity/reviews --timeout=900s
  log "ETAPA 2/4: Redis HA + Sentinel"
  CHART="$HOME/.cache/catalog-charts/redis-20.13.4.tgz"
  if [[ -f "$CHART" ]]; then
    helm upgrade --install cache "$CHART" -n catalog -f "$ROOT/deploy/direct/redis-values.yaml" --wait --timeout 15m 2>&1 | tee -a "$LOG"
  else
    bash "$ROOT/scripts/k3s-helm.sh" redis 2>&1 | tee -a "$LOG"
  fi
  esperar kubectl -n catalog rollout status statefulset/cache-node --timeout=600s
  log "ETAPA 3/4: RabbitMQ (3 réplicas, colas quorum)"
  kubectl apply -k "$ROOT/deploy/platform/queues" 2>&1 | tee -a "$LOG"
  esperar kubectl -n catalog wait --for=condition=AllReplicasReady rabbitmqcluster/broker --timeout=900s
  log "ETAPA 4/4: distribución por nodo"
  kubectl -n catalog get pods -o wide | tee -a "$LOG"
  kubectl top nodes | tee -a "$LOG" || true
  log "DATOS: IMPLEMENTADO Y DESPLEGADO (verificación funcional: tests/lan-k3s/capturar-evidencias-viernes.sh)"
}

app() {
  [[ "${1:-}" == "--confirmar" ]] || die "agregue --confirmar para modificar el clúster"
  kubectl -n catalog get rabbitmqcluster/broker >/dev/null 2>&1 || die "primero desplegar los datos (subcomando datos)"
  if [[ "${2:-}" == "--retirar-demo" ]]; then
    kubectl -n catalog-demo get ingress demo-web -o yaml > "$LOG_DIR/ingress-demo-web.respaldo.yaml" 2>/dev/null && chmod 600 "$LOG_DIR/ingress-demo-web.respaldo.yaml"
    log "Respaldo del Ingress demo en results/ingress-demo-web.respaldo.yaml"
    kubectl -n catalog-demo delete ingress demo-web 2>&1 | tee -a "$LOG"
  else
    log "AVISO: el Ingress demo-web comparte host/ruta con el catálogo; use --retirar-demo para evitar ambigüedad"
  fi
  kubectl apply -k "$ROOT/$OVERLAY" 2>&1 | tee -a "$LOG"
  for d in web api worker; do esperar kubectl -n catalog rollout status "deployment/$d" --timeout=300s; done
  esperar kubectl -n catalog wait --for=condition=Complete job/catalog-seed-v1 --timeout=600s
  if [[ ! -s /tmp/lab-ca.crt ]]; then
    if [[ -s "$ROOT/results/lab-ca.crt" ]]; then
      cp -f "$ROOT/results/lab-ca.crt" /tmp/lab-ca.crt && chmod 0644 /tmp/lab-ca.crt
    else
      kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > /tmp/lab-ca.crt && chmod 0644 /tmp/lab-ca.crt
    fi
  fi
  VIP="${LAB_VIP:-$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)}"
  srv_ip="$(kubectl get node catalog-server-1 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)"
  np="$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}' 2>/dev/null || true)"
  ep_host=""; ep_port=443; ep_etiqueta=""
  if python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "${VIP:-}" 2>/dev/null && \
     [[ "$(curl --disable -sS -o /dev/null -w '%{http_code}|%{ssl_verify_result}' --max-time 6 --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:443:${VIP}" "https://catalog.lab.test/api/readyz" 2>/dev/null || echo '000|99')" == "200|0" ]]; then
    ep_host="$VIP"; ep_port=443; ep_etiqueta="VIP ${VIP}:443"
  else
    log "VIP: PENDIENTE (${VIP:-sin_asignar} no válida o no alcanzable en 443); comprobando contingencia NodePort..."
    if python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "${srv_ip:-}" 2>/dev/null && [[ "${np:-}" =~ ^[0-9]+$ ]] && \
       [[ "$(curl --disable -sS -o /dev/null -w '%{http_code}|%{ssl_verify_result}' --max-time 6 --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:${np}:${srv_ip}" "https://catalog.lab.test:${np}/api/readyz" 2>/dev/null || echo '000|99')" == "200|0" ]]; then
      ep_host="$srv_ip"; ep_port="$np"; ep_etiqueta="contingencia NodePort verificada ${srv_ip}:${np}"
      log "Contingencia NodePort verificada (${ep_etiqueta})"
    else
      die "sin VIP verificada (PENDIENTE) y la contingencia NodePort (${srv_ip:-?}:${np:-?}) no superó verificación HTTPS/TLS"
    fi
  fi
  base_u="https://catalog.lab.test"
  (( ep_port != 443 )) && base_u="https://catalog.lab.test:${ep_port}"
  for ruta in / /api/healthz /api/readyz /api/health/deep; do
    code="$(curl --disable -sS -o /dev/null -w '%{http_code}' --max-time 6 --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:${ep_port}:${ep_host}" "${base_u}${ruta}" 2>/dev/null || echo 000)"
    log "HTTPS (${ep_etiqueta}) ${ruta} -> ${code}"
    [[ "$code" == "200" ]] || die "ruta ${ruta} devolvió HTTP ${code} vía ${ep_etiqueta}"
  done
  kubectl -n catalog get pods -o wide | tee -a "$LOG"
}

estado() {
  kubectl -n catalog get mariadb,maxscale,mongodbcommunity,rabbitmqcluster,statefulset,deploy,job,pvc 2>&1 | head -60
  kubectl -n catalog get pods -o wide
}

case "${1:-}" in
  capacidad) capacidad ;;
  precheck) precheck ;;
  datos) shift; datos "$@" ;;
  app) shift; app "$@" ;;
  estado) estado ;;
  *) sed -n '2,12p' "$0"; exit 2 ;;
esac
