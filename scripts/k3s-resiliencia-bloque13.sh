#!/usr/bin/env bash
# Bloque 13 — pruebas de resiliencia con sonda HTTPS continua y evidencia verificable de acción.
#   bash scripts/k3s-resiliencia-bloque13.sh precheck
#   bash scripts/k3s-resiliencia-bloque13.sh <escenario|todos> --respaldo-verificado [--confirmar] [--autorizar-drain] [--permitir-emptydir]
# Escenarios: pod-api | pod-galera | pod-mongo | redis-failover | pod-rabbit | nodo-agente | todos
# Seguridad: exige --respaldo-verificado; nodo-agente exige --autorizar-drain y auditoría completa pre-drain.
set -euo pipefail
set -o noclobber
: "${KUBECONFIG:?Defina KUBECONFIG}"
ROOT="${CATALOG_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
VIP="${LAB_VIP:-$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)}"
: "${VIP:?No se pudo detectar la VIP de Traefik; define LAB_VIP con la dirección local.}"
PROBE_PORT="${LAB_PORT:-443}"
PROBE_HOST_IP="$VIP"
AGENTE="${AGENTE:-k3s-agent-edgar}"
CA_FILE="${CURL_CA_BUNDLE:-/tmp/lab-ca.crt}"
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$(date -u +%N | cut -c1-6)-$$"
RUN="${RESILIENCIA_RUN_DIR:-$ROOT/results/resiliencia-${RUN_ID}}"

if [[ -n "${TODOS_ESCENARIOS_LISTA:-}" ]]; then
  read -r -a TODOS_ESCENARIOS <<<"$TODOS_ESCENARIOS_LISTA"
else
  TODOS_ESCENARIOS=(pod-api pod-galera pod-mongo redis-failover pod-rabbit nodo-agente)
fi

AUTORIZAR_DRAIN=0
PERMITIR_EMPTYDIR=0

# Estado global de limpieza y recuperación ante EXIT / SIGINT / SIGTERM
SONDA_PID=""
SONDA_STARTTIME=""
SLEEP_PID=""
SLEEP_STARTTIME=""
NODO_PENDIENTE_UNCORDON=0
UNCORDON_EMERGENCIA_EJECUTADO=0
UNCORDON_FALLO_CRITICO=0
INTERRUPCION_ACTIVA=""
ESC_ACTUAL=""
CSV_ACTUAL=""
ELOG_ACTUAL=""
AJSON_ACTUAL=""
RESF_ACTUAL=""
PODSF_ACTUAL=""
INICIO_UTC_ACTUAL=""
INICIO_US_ACTUAL="0"
VICTIM_ACTUAL=""
PRE_UID_ACTUAL=""
PRE_UIDS_CSV_ACTUAL=""
MASTER_BEFORE_ACTUAL=""
DRAINED_ACTUAL="false"

leer_starttime_pid() {
  local pid="$1"
  [[ -r "/proc/$pid/stat" ]] || { echo ""; return 0; }
  awk '{sub(/^.*\) /, ""); print $20}' "/proc/$pid/stat" 2>/dev/null || true
}

es_hijo_propio() {
  local pid="$1" st_esp="${2:-}" ppid="" st_act=""
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  (( pid > 1 && pid != $$ )) || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  if [[ -r "/proc/$pid/status" ]]; then
    ppid="$(awk '/^PPid:/{print $2}' "/proc/$pid/status" 2>/dev/null || true)"
    [[ "$ppid" == "$$" ]] || return 1
  fi
  if [[ -n "$st_esp" && -r "/proc/$pid/stat" ]]; then
    st_act="$(leer_starttime_pid "$pid")"
    [[ -z "$st_act" || "$st_act" == "$st_esp" ]] || return 1
  fi
  return 0
}

terminar_pid_propio() {
  local pid="$1" st_esp="${2:-}" etiqueta="${3:-auxiliar}"
  es_hijo_propio "$pid" "$st_esp" || return 0
  kill -TERM "$pid" 2>/dev/null || true
  local paso_i
  for paso_i in $(seq 1 "${SIGTERM_GRACE_STEPS:-30}"); do
    if ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid" 2>/dev/null || true
      return 0
    fi
    sleep 0.1
  done
  if es_hijo_propio "$pid" "$st_esp"; then
    echo "AVISO: proceso auxiliar propio $etiqueta (PID=$pid, PPID=$$) no terminó tras SIGTERM; aplicando SIGKILL únicamente sobre PID=$pid." >&2
    kill -KILL "$pid" 2>/dev/null || true
  fi
  wait "$pid" 2>/dev/null || true
}

dormir_interrumpible() {
  sleep "$1" &
  SLEEP_PID=$!
  SLEEP_STARTTIME="$(leer_starttime_pid "$SLEEP_PID")"
  wait "$SLEEP_PID" 2>/dev/null || true
  SLEEP_PID=""
  SLEEP_STARTTIME=""
}

detener_procesos_auxiliares() {
  if [[ -n "$SLEEP_PID" ]]; then
    terminar_pid_propio "$SLEEP_PID" "$SLEEP_STARTTIME" "temporizador"
    SLEEP_PID=""
    SLEEP_STARTTIME=""
  fi
  if [[ -n "$SONDA_PID" ]]; then
    terminar_pid_propio "$SONDA_PID" "$SONDA_STARTTIME" "sonda_https"
    SONDA_PID=""
    SONDA_STARTTIME=""
  fi
}

escribir_json_accion() {
  python3 - "$@" <<'PY'
import json, sys
(out, run_id, esc, rc, cod_sal, res, motivo, ini_u, fin_u, ini_us, fin_us, csv_sha,
 tgt, pre_u, post_u, rep_pod, pre_csv, v_gone, mb, ma, dr, un, nsano, evc, seg) = sys.argv[1:26]
doc = {
    "run_id": run_id,
    "escenario": esc,
    "rc_accion": int(rc),
    "codigo_salida": int(cod_sal),
    "resultado": res,
    "motivo_fallo": motivo,
    "inicio_utc": ini_u,
    "fin_utc": fin_u,
    "inicio_epoch_us": int(ini_us),
    "fin_epoch_us": int(fin_us),
    "csv_sha256": csv_sha,
    "target": tgt,
    "pre_uid": pre_u,
    "post_uid": post_u,
    "replacement_pod": rep_pod,
    "pre_uids": [x for x in pre_csv.split(",") if x],
    "victim_gone": (v_gone == "true"),
    "master_before": mb,
    "master_after": ma,
    "drained": (dr == "true"),
    "uncordoned": (un == "true"),
    "node_ready_schedulable": (nsano == "true"),
    "evicted_or_recreated": int(evc),
    "recuperado_s": int(seg) if seg.isdigit() else 0,
}
with open(out, "x", encoding="utf-8") as fh:
    json.dump(doc, fh, indent=2)
PY
}

verificar_nodo_ready_schedulable() {
  local nd="$1" raw_nd="" rc_nd=0
  raw_nd="$(kubectl get node "$nd" -o json 2>/dev/null)" || rc_nd=$?
  if (( rc_nd != 0 )) || [[ -z "$raw_nd" ]]; then
    echo "false|kubectl_rc_${rc_nd}"
    return 0
  fi
  python3 - "$nd" "$raw_nd" <<'PY' 2>/dev/null || echo "false|json_nodo_invalido"
import json, sys
nd, raw = sys.argv[1], sys.argv[2]
n = json.loads(raw)
if not isinstance(n, dict) or n.get("kind") != "Node" or n.get("metadata", {}).get("name") != nd:
    print("false|objeto_nodo_invalido"); sys.exit(0)
unsched = bool(n.get("spec", {}).get("unschedulable"))
rdy = any(c.get("type") == "Ready" and c.get("status") == "True" for c in (n.get("status", {}).get("conditions") or []) if isinstance(c, dict))
ok_s = "true" if (not unsched and rdy) else "false"
print(f"{ok_s}|Ready={rdy},unschedulable={unsched}")
PY
}

intentar_uncordon_seguro() {
  local contexto="${1:-normal}" out_unc="" rc_unc=0 ver_nodo="false|sin_verificar" nodo_ok="false" det_nodo=""
  out_unc="$(kubectl uncordon "$AGENTE" 2>&1)" || rc_unc=$?
  if [[ -n "$ELOG_ACTUAL" && -e "$ELOG_ACTUAL" ]]; then
    printf '[uncordon:%s] rc=%s %s\n' "$contexto" "$rc_unc" "$out_unc" >> "$ELOG_ACTUAL"
  fi
  if (( rc_unc == 0 )); then
    local intento
    for intento in $(seq 1 "${UNCORDON_VERIFY_TRIES:-5}"); do
      ver_nodo="$(verificar_nodo_ready_schedulable "$AGENTE")"
      nodo_ok="${ver_nodo%%|*}"
      det_nodo="${ver_nodo#*|}"
      [[ "$nodo_ok" == "true" ]] && break
      sleep "${UNCORDON_VERIFY_WAIT_S:-1}"
    done
    if [[ "$nodo_ok" == "true" ]]; then
      NODO_PENDIENTE_UNCORDON=0
      local ok_msg="Nodo $AGENTE reincorporado y verificado mediante kubectl ($det_nodo, contexto=$contexto)"
      echo "$ok_msg"
      if [[ -n "$ELOG_ACTUAL" && -e "$ELOG_ACTUAL" ]]; then
        echo "$ok_msg" >> "$ELOG_ACTUAL"
      fi
      return 0
    fi
  else
    det_nodo="uncordon_rc_${rc_unc}"
  fi
  UNCORDON_FALLO_CRITICO=1
  local err_msg="ERROR CRÍTICO: falló la recuperación de $AGENTE tras uncordon (contexto=$contexto, rc=$rc_unc, verificacion_kubectl=$det_nodo). El nodo NO quedó Ready y schedulable; verifique con: kubectl uncordon $AGENTE && kubectl get node $AGENTE"
  echo "$err_msg" >&2
  [[ -n "$out_unc" ]] && echo "$out_unc" >&2
  if [[ -n "$ELOG_ACTUAL" && -e "$ELOG_ACTUAL" ]]; then
    printf '%s\n%s\n' "$err_msg" "$out_unc" >> "$ELOG_ACTUAL"
  fi
  return 1
}

auditar_cargas_y_emptydir_nodo() {
  local nd="$1" raw_node="" raw_pods="" rc_n=0 rc_p=0
  raw_node="$(kubectl get node "$nd" -o json 2>/dev/null)" || rc_n=$?
  if (( rc_n != 0 )) || [[ -z "$raw_node" ]]; then
    echo "ERROR_AUDITORIA|kubectl_get_node_rc_${rc_n}||"
    return 0
  fi
  raw_pods="$(kubectl get pods -A --field-selector=spec.nodeName="$nd" -o json 2>/dev/null)" || rc_p=$?
  if (( rc_p != 0 )) || [[ -z "$raw_pods" ]]; then
    echo "ERROR_AUDITORIA|kubectl_get_pods_rc_${rc_p}||"
    return 0
  fi
  python3 - "$nd" "$raw_node" "$raw_pods" <<'PY' 2>/dev/null || echo "ERROR_AUDITORIA|excepcion_python||"
import json, sys
nd, raw_node, raw_pods = sys.argv[1], sys.argv[2], sys.argv[3]
nd_doc = json.loads(raw_node)
pod_doc = json.loads(raw_pods)
if not isinstance(nd_doc, dict) or nd_doc.get("kind") != "Node" or nd_doc.get("metadata", {}).get("name") != nd:
    print("ERROR_AUDITORIA|json_nodo_invalido||"); sys.exit(0)
if not isinstance(pod_doc, dict) or pod_doc.get("kind") not in ("PodList", "List") or "items" not in pod_doc or not isinstance(pod_doc["items"], list):
    print("ERROR_AUDITORIA|json_pods_invalido||"); sys.exit(0)
evictable, orphans, emptydirs = [], [], []
for p in pod_doc["items"]:
    if not isinstance(p, dict):
        print("ERROR_AUDITORIA|item_pod_invalido||"); sys.exit(0)
    meta = p.get("metadata")
    spec = p.get("spec")
    status = p.get("status")
    if not isinstance(meta, dict) or not isinstance(spec, dict) or not isinstance(status, dict):
        print("ERROR_AUDITORIA|estructura_pod_incompleta||"); sys.exit(0)
    ns = meta.get("namespace") or "default"
    nm = meta.get("name") or ""
    if not nm or spec.get("nodeName") != nd:
        print("ERROR_AUDITORIA|metadatos_pod_incompletos||"); sys.exit(0)
    if status.get("phase") in ("Succeeded", "Failed"):
        continue
    ann = meta.get("annotations") or {}
    if not isinstance(ann, dict):
        print("ERROR_AUDITORIA|annotations_invalidas||"); sys.exit(0)
    if "kubernetes.io/config.mirror" in ann:
        continue
    owners = meta.get("ownerReferences")
    if owners is not None and not isinstance(owners, list):
        print("ERROR_AUDITORIA|owners_invalidos||"); sys.exit(0)
    owners = owners or []
    if any(not isinstance(o, dict) or not o.get("kind") for o in owners):
        print("ERROR_AUDITORIA|owner_incompleto||"); sys.exit(0)
    kinds = [o["kind"] for o in owners]
    if "DaemonSet" in kinds:
        continue
    kind_s = kinds[0] if kinds else "SinControlador"
    evictable.append(f"{ns}/{nm}({kind_s})")
    if not owners:
        orphans.append(f"{ns}/{nm}")
    vols = spec.get("volumes")
    if vols is not None and not isinstance(vols, list):
        print("ERROR_AUDITORIA|volumenes_invalidos||"); sys.exit(0)
    for v in (vols or []):
        if not isinstance(v, dict) or not v.get("name"):
            print("ERROR_AUDITORIA|entrada_volumen_incompleta||"); sys.exit(0)
        if "emptyDir" in v:
            vnm = v["name"]
            emptydirs.append(f"{ns}/{nm}:{vnm}")
print("AUDIT_OK|" + ";".join(evictable) + "|" + ";".join(orphans) + "|" + ";".join(emptydirs))
PY
}

conservar_evidencias_interrupcion() {
  local motivo="$1" cod_int="${2:-1}"
  [[ -n "$ESC_ACTUAL" && -d "$RUN" ]] || return 0
  if [[ -n "$CSV_ACTUAL" && ! -e "$CSV_ACTUAL" ]]; then
    echo "t_rel_s,codigo_readyz,codigo_deep" > "$CSV_ACTUAL" 2>/dev/null || true
  fi
  if [[ -n "$ELOG_ACTUAL" ]]; then
    printf 'INTERRUPCIÓN (%s, codigo_salida=%s) en escenario %s a las %s\n' "$motivo" "$cod_int" "$ESC_ACTUAL" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$ELOG_ACTUAL" 2>/dev/null || true
  fi
  local fallos=0 total=0 csv_sha="" fin_utc fin_us uncordoned_str="false" nsano_str="false"
  if [[ -n "$CSV_ACTUAL" && -e "$CSV_ACTUAL" ]]; then
    fallos="$(awk -F, 'NR>1 && ($2!=200 || $3!=200)' "$CSV_ACTUAL" 2>/dev/null | wc -l)"
    total="$(($(wc -l < "$CSV_ACTUAL" 2>/dev/null || echo 1) - 1))"
    (( total < 0 )) && total=0
    csv_sha="$(sha256sum "$CSV_ACTUAL" 2>/dev/null | awk '{print $1}')"
  fi
  if [[ -n "$RESF_ACTUAL" && ! -e "$RESF_ACTUAL" ]]; then
    echo "Escenario $ESC_ACTUAL interrumpido ($motivo, codigo_salida=$cod_int). Sondas registradas: ${fallos}/${total} con fallo (CSV: $CSV_ACTUAL)" > "$RESF_ACTUAL" 2>/dev/null || true
  fi
  if [[ -n "$PODSF_ACTUAL" && ! -e "$PODSF_ACTUAL" ]]; then
    kubectl -n catalog get pods -o wide > "$PODSF_ACTUAL" 2>/dev/null || echo "No disponible tras interrupción ($motivo)" > "$PODSF_ACTUAL" 2>/dev/null || true
  fi
  if [[ -n "$AJSON_ACTUAL" && ! -e "$AJSON_ACTUAL" ]]; then
    fin_utc="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    fin_us="$(python3 -c 'import time; print(int(time.time_ns()//1000))' 2>/dev/null || echo 0)"
    if (( NODO_PENDIENTE_UNCORDON == 0 && UNCORDON_FALLO_CRITICO == 0 )) && [[ "$DRAINED_ACTUAL" == "true" ]]; then
      uncordoned_str="true"
      nsano_str="true"
    fi
    escribir_json_accion "$AJSON_ACTUAL" "$(basename "$RUN")" "$ESC_ACTUAL" "$cod_int" "$cod_int" "FAIL" "$motivo" \
      "${INICIO_UTC_ACTUAL:-$fin_utc}" "$fin_utc" "${INICIO_US_ACTUAL:-0}" "$fin_us" "$csv_sha" \
      "$VICTIM_ACTUAL" "$PRE_UID_ACTUAL" "" "" "$PRE_UIDS_CSV_ACTUAL" "false" \
      "$MASTER_BEFORE_ACTUAL" "" "$DRAINED_ACTUAL" "$uncordoned_str" "$nsano_str" "0" "0" 2>/dev/null || true
  fi
}

manejar_senal() {
  local sig="$1" code="$2"
  trap '' INT TERM
  set +e
  INTERRUPCION_ACTIVA="$sig"
  echo "INTERRUPCIÓN ${sig} recibida (código previsto=${code}): deteniendo sondas con SIGTERM y ejecutando limpieza segura..." >&2
  detener_procesos_auxiliares
  local motivo="interrumpido_${sig}"
  if (( NODO_PENDIENTE_UNCORDON == 1 )); then
    UNCORDON_EMERGENCIA_EJECUTADO=1
    if ! intentar_uncordon_seguro "senal_${sig}"; then
      motivo="interrumpido_${sig}_fallo_uncordon"
      code=1
    fi
  fi
  conservar_evidencias_interrupcion "$motivo" "$code"
  exit "$code"
}

limpiar_al_salir() {
  local rc=$?
  set +e
  detener_procesos_auxiliares
  if (( NODO_PENDIENTE_UNCORDON == 1 && UNCORDON_EMERGENCIA_EJECUTADO == 0 )); then
    UNCORDON_EMERGENCIA_EJECUTADO=1
    if ! intentar_uncordon_seguro "salida_exit"; then
      rc=1
    fi
  fi
  if (( UNCORDON_FALLO_CRITICO == 1 )); then
    rc=1
  fi
  exit "$rc"
}

trap 'manejar_senal INT 130' INT
trap 'manejar_senal TERM 143' TERM
trap 'limpiar_al_salir' EXIT

sonda() {
  local base="https://catalog.lab.test"
  (( PROBE_PORT != 443 )) && base="https://catalog.lab.test:${PROBE_PORT}"
  curl --disable -s -o /dev/null -w '%{http_code}' --max-time 5 --cacert "$CA_FILE" --resolve "catalog.lab.test:${PROBE_PORT}:${PROBE_HOST_IP}" "${base}${1}" 2>/dev/null || echo 000
}

contar_nodos_operativos() {
  local raw_nodes="" rc_kn=0
  raw_nodes="$(kubectl get nodes -o json 2>/dev/null)" || rc_kn=$?
  if (( rc_kn != 0 )) || [[ -z "$raw_nodes" ]]; then
    echo "0|error_kubectl"
    return 0
  fi
  python3 - "$raw_nodes" <<'PY' 2>/dev/null || echo "0|json_invalido"
import json, sys
doc = json.loads(sys.argv[1])
if not isinstance(doc, dict) or doc.get("kind") not in ("NodeList", "List") or not isinstance(doc.get("items"), list):
    print("0|objeto_nodelist_invalido"); sys.exit(0)
items = doc["items"]
ok_nodes = []
bad_nodes = []
for n in items:
    if not isinstance(n, dict):
        bad_nodes.append("item_invalido"); continue
    nm = n.get("metadata", {}).get("name", "desconocido")
    unsched = bool(n.get("spec", {}).get("unschedulable"))
    rdy = any(c.get("type") == "Ready" and c.get("status") == "True" for c in (n.get("status", {}).get("conditions") or []) if isinstance(c, dict))
    if not unsched and rdy:
        ok_nodes.append(nm)
    else:
        bad_nodes.append(nm)
print(f"{len(ok_nodes)}|" + ",".join(bad_nodes))
PY
}

precheck() {
  if [[ ! -s "$CA_FILE" ]]; then
    if [[ -s "$ROOT/results/lab-ca.crt" ]]; then
      cp -f "$ROOT/results/lab-ca.crt" "$CA_FILE" && chmod 0644 "$CA_FILE"
    else
      kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' 2>/dev/null | base64 -d >| "$CA_FILE" && chmod 0644 "$CA_FILE"
    fi
  fi
  kubectl -n catalog get deploy api >/dev/null 2>&1 || { echo "FAIL: Bloque 11 no desplegado (falta deploy/api en catalog)" >&2; return 1; }
  if [[ "$(sonda /api/readyz)" != "200" ]]; then
    local srv_ip np
    srv_ip="$(kubectl get node catalog-server-1 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)"
    np="$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}' 2>/dev/null || echo 32711)"
    if [[ -n "$srv_ip" ]]; then
      PROBE_PORT="$np"
      PROBE_HOST_IP="$srv_ip"
      echo "AVISO: VIP ${VIP}:443 no alcanzable; usando contingencia NodePort ${PROBE_PORT} en ${PROBE_HOST_IP}"
    fi
  fi
  [[ "$(sonda /api/readyz)" == "200" && "$(sonda /api/health/deep)" == "200" ]] || { echo "FAIL: /api/readyz o /api/health/deep no responden 200 antes de la prueba" >&2; return 1; }
  local estado_nodos op_cnt bad_list
  estado_nodos="$(contar_nodos_operativos)"
  op_cnt="${estado_nodos%%|*}"
  bad_list="${estado_nodos#*|}"
  if (( op_cnt < 3 )) || [[ -n "$bad_list" ]]; then
    echo "FAIL: se requieren 3 nodos Ready y schedulable (operativos=${op_cnt}, no disponibles=${bad_list:-ninguno})" >&2
    return 1
  fi
  echo "PRECHECK: PASS"
}

RECUPERADO_SEG="0"
recuperar() {
  local limite=${1:-240} t0=$SECONDS paso="${PROBE_INTERVAL_S:-2}"
  RECUPERADO_SEG="0"
  until [[ "$(sonda /api/health/deep)" == "200" && "$(sonda /api/readyz)" == "200" ]]; do
    [[ -n "$INTERRUPCION_ACTIVA" ]] && return 1
    (( SECONDS - t0 > limite )) && return 1
    dormir_interrumpible "$paso"
  done
  RECUPERADO_SEG="$((SECONDS - t0))"
  return 0
}

verificar_cluster_seguro_post_escenario() {
  local esc_prev="$1"
  [[ -z "$INTERRUPCION_ACTIVA" ]] || return 1
  if (( NODO_PENDIENTE_UNCORDON == 1 || UNCORDON_FALLO_CRITICO == 1 )); then
    echo "ERROR CRÍTICO: tras '$esc_prev', $AGENTE sigue pendiente de uncordon o falló su recuperación; estado inseguro." >&2
    return 1
  fi
  local estado_nodos ok_cnt bad_list
  estado_nodos="$(contar_nodos_operativos)"
  ok_cnt="${estado_nodos%%|*}"
  bad_list="${estado_nodos#*|}"
  if (( ok_cnt < 3 )) || [[ -n "$bad_list" ]]; then
    echo "ERROR CRÍTICO: tras '$esc_prev', el clúster quedó en estado inseguro (nodos operativos=${ok_cnt}, no disponibles=${bad_list:-desconocido})." >&2
    return 1
  fi
  if [[ "$(sonda /api/readyz)" != "200" || "$(sonda /api/health/deep)" != "200" ]]; then
    echo "ERROR CRÍTICO: tras '$esc_prev', /api/readyz o /api/health/deep no responden 200; clúster en estado inseguro." >&2
    return 1
  fi
  return 0
}

crear_directorio_run() {
  local parent
  parent="$(dirname "$RUN")"
  umask 077
  mkdir -p "$parent"
  if [[ -e "$RUN" ]]; then
    echo "ERROR: el directorio de evidencias ya existe ($RUN); no se sobrescribe." >&2
    return 1
  fi
  mkdir -m 0700 "$RUN"
}

escenario() {
  local esc="$1"
  [[ -z "$INTERRUPCION_ACTIVA" ]] || return 1
  if [[ ! -d "$RUN" || "$(stat -c %a "$RUN")" != "700" ]]; then
    echo "ERROR: directorio RUN inexistente o sin permisos 0700 ($RUN)" >&2
    return 1
  fi
  local csv="$RUN/$esc.csv" elog="$RUN/$esc-ejecucion.log" ajson="$RUN/$esc-accion.json"
  local resf="$RUN/$esc-resumen.txt" podsf="$RUN/$esc-pods-despues.txt"
  for f in "$csv" "$elog" "$ajson" "$resf" "$podsf"; do
    if [[ -e "$f" ]]; then
      echo "ERROR: archivo de evidencia ya existe ($f); abortando sin sobrescribir." >&2
      return 1
    fi
  done

  local inicio_utc inicio_us fin_utc fin_us paso="${PROBE_INTERVAL_S:-1}"
  inicio_utc="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  inicio_us="$(python3 -c 'import time; print(int(time.time_ns()//1000))')"

  ESC_ACTUAL="$esc"
  CSV_ACTUAL="$csv"
  ELOG_ACTUAL="$elog"
  AJSON_ACTUAL="$ajson"
  RESF_ACTUAL="$resf"
  PODSF_ACTUAL="$podsf"
  INICIO_UTC_ACTUAL="$inicio_utc"
  INICIO_US_ACTUAL="$inicio_us"
  VICTIM_ACTUAL=""
  PRE_UID_ACTUAL=""
  PRE_UIDS_CSV_ACTUAL=""
  MASTER_BEFORE_ACTUAL=""
  DRAINED_ACTUAL="false"

  echo "t_rel_s,codigo_readyz,codigo_deep" > "$csv"

  (
    exec >/dev/null 2>&1
    sp=""
    trap '' INT
    trap '[[ -n "$sp" ]] && kill -TERM "$sp" 2>/dev/null || true; exit 0' TERM
    set +e
    t0=$SECONDS
    while :; do
      echo "$((SECONDS - t0)),$(sonda /api/readyz),$(sonda /api/health/deep)" >> "$csv"
      sleep "$paso" &
      sp=$!
      wait "$sp" 2>/dev/null || true
      sp=""
    done
  ) &
  SONDA_PID=$!
  SONDA_STARTTIME="$(leer_starttime_pid "$SONDA_PID")"
  dormir_interrumpible "$(( paso * 3 ))"

  # Desactivar errexit dentro del cuerpo del escenario para garantizar la escritura de los 5 artefactos;
  # los traps globales de INT, TERM y EXIT permanecen activos en todo momento.
  set +e
  echo "== Escenario $esc: inicio $inicio_utc (run_id=$(basename "$RUN")) ==" | tee "$elog"
  local victim="" pre_uid="" post_uid="" replacement_pod="" pre_uids_csv=""
  local master_before="" master_after="" pre_uids_agent=""
  local rc_accion=0 drained="false" uncordoned="false" victim_gone="false" nodo_sano="true" evicted_cnt=0
  local motivo_fallo="" drain_iniciado=0

  case "$esc" in
    pod-api)
      local raw_api="" rc_api=0
      raw_api="$(kubectl -n catalog get pods -l app=api -o json 2>>"$elog")" || rc_api=$?
      if (( rc_api == 0 )) && [[ -n "$raw_api" ]]; then
        pre_uids_csv="$(python3 - "$raw_api" <<'PY' 2>>"$elog"
import json, sys
items = json.loads(sys.argv[1]).get("items", [])
r = [p for p in items if p.get("status", {}).get("phase") == "Running" and not p.get("metadata", {}).get("deletionTimestamp")]
print((r[0]["metadata"]["name"] if r else "") + "|" + (r[0]["metadata"]["uid"] if r else "") + "|" + ",".join(sorted(p["metadata"]["uid"] for p in items if p.get("metadata", {}).get("uid"))))
PY
)"
      fi
      IFS='|' read -r victim pre_uid pre_uids_csv <<<"${pre_uids_csv:-||}"
      VICTIM_ACTUAL="$victim"; PRE_UID_ACTUAL="$pre_uid"; PRE_UIDS_CSV_ACTUAL="$pre_uids_csv"
      if [[ -z "$victim" || -z "$pre_uid" ]]; then
        rc_accion=1; motivo_fallo="sin_pod_api_Running"
        echo "FAIL: ningún pod api en Running antes de la falla" | tee -a "$elog" >&2
      else
        echo "Eliminando 1 pod de api: $victim (uid=$pre_uid)" | tee -a "$elog"
        kubectl -n catalog delete pod "$victim" --wait=false >>"$elog" 2>&1
        rc_accion=$?
      fi
      ;;
    pod-galera)
      victim="galera-1"
      pre_uid="$(kubectl -n catalog get pod "$victim" -o jsonpath='{.metadata.uid}' 2>>"$elog")"
      VICTIM_ACTUAL="$victim"; PRE_UID_ACTUAL="$pre_uid"; PRE_UIDS_CSV_ACTUAL="$pre_uid"
      if [[ -z "$pre_uid" ]]; then
        rc_accion=1; motivo_fallo="sin_pod_galera_1"
      else
        pre_uids_csv="$pre_uid"
        kubectl -n catalog delete pod "$victim" --wait=false >>"$elog" 2>&1
        rc_accion=$?
      fi
      ;;
    pod-mongo)
      pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.MONGO_PASSWORD}' 2>>"$elog" | base64 -d)"
      p=""
      for i in 0 1 2; do
        if printf '%s\n' "$pw" | kubectl -n catalog exec -i "reviews-$i" -c mongod -- sh -c 'IFS= read -r PW; mongosh --quiet -u catalog -p "$PW" --authenticationDatabase admin --eval "db.hello().isWritablePrimary"' 2>/dev/null | grep -q true; then
          p="reviews-$i"; break
        fi
      done
      unset pw
      if [[ -z "$p" ]]; then
        rc_accion=1; motivo_fallo="sin_primario_mongo"
        echo "FAIL: no se detectó primario escribible de MongoDB" | tee -a "$elog" >&2
      else
        victim="$p"
        pre_uid="$(kubectl -n catalog get pod "$victim" -o jsonpath='{.metadata.uid}' 2>>"$elog")"
        pre_uids_csv="$pre_uid"
        VICTIM_ACTUAL="$victim"; PRE_UID_ACTUAL="$pre_uid"; PRE_UIDS_CSV_ACTUAL="$pre_uid"
        echo "Primario MongoDB detectado: $victim (uid=$pre_uid)" | tee -a "$elog"
        kubectl -n catalog delete pod "$victim" --wait=false >>"$elog" 2>&1
        rc_accion=$?
      fi
      ;;
    redis-failover)
      victim="cachemaster"; VICTIM_ACTUAL="$victim"
      pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.REDIS_PASSWORD}' 2>>"$elog" | base64 -d)"
      master_before="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i cache-node-0 -c sentinel -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli --raw -p 26379 sentinel get-master-addr-by-name cachemaster' 2>>"$elog" | head -n 1 | tr -d '\r\n')"
      MASTER_BEFORE_ACTUAL="$master_before"
      echo "Master Redis antes: ${master_before:-desconocido}" | tee -a "$elog"
      if [[ -z "$master_before" ]]; then
        rc_accion=1; motivo_fallo="sin_master_redis_previo"
      else
        printf '%s\n' "$pw" | kubectl -n catalog exec -i cache-node-0 -c sentinel -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli -p 26379 sentinel failover cachemaster' >>"$elog" 2>&1
        rc_accion=$?
        dormir_interrumpible "${FAILOVER_WAIT_S:-5}"
      fi
      unset pw
      ;;
    pod-rabbit)
      victim="broker-server-1"
      pre_uid="$(kubectl -n catalog get pod "$victim" -o jsonpath='{.metadata.uid}' 2>>"$elog")"
      VICTIM_ACTUAL="$victim"; PRE_UID_ACTUAL="$pre_uid"; PRE_UIDS_CSV_ACTUAL="$pre_uid"
      if [[ -z "$pre_uid" ]]; then
        rc_accion=1; motivo_fallo="sin_pod_broker_1"
      else
        pre_uids_csv="$pre_uid"
        kubectl -n catalog delete pod "$victim" --wait=false >>"$elog" 2>&1
        rc_accion=$?
      fi
      ;;
    nodo-agente)
      victim="$AGENTE"; VICTIM_ACTUAL="$victim"
      local auditoria_drain estado_aud cargas_evac pods_huerfanos vols_emptydir rc_pre_u=0
      auditoria_drain="$(auditar_cargas_y_emptydir_nodo "$AGENTE")"
      IFS='|' read -r estado_aud cargas_evac pods_huerfanos vols_emptydir <<<"${auditoria_drain:-ERROR_AUDITORIA|sin_salida||}"
      echo "Auditoría previa a drain en $AGENTE: estado=${estado_aud} cargas=[${cargas_evac:-ninguna}] pods_sin_controlador=[${pods_huerfanos:-ninguno}] emptyDir=[${vols_emptydir:-ninguno}]" | tee -a "$elog"
      if [[ "$estado_aud" != "AUDIT_OK" ]]; then
        rc_accion=1; motivo_fallo="fallo_auditoria_pre_drain"
        echo "BLOQUEO DE SEGURIDAD: auditoría pre-drain fallida o incompleta en $AGENTE (${cargas_evac:-error}); no se ejecuta drain." | tee -a "$elog" >&2
      elif (( AUTORIZAR_DRAIN != 1 )); then
        rc_accion=1; motivo_fallo="drain_sin_autorizacion_explicita"
        echo "BLOQUEO DE SEGURIDAD: no se ejecuta drain real sin autorización explícita (--autorizar-drain)." | tee -a "$elog" >&2
      elif [[ -n "$pods_huerfanos" ]]; then
        rc_accion=1; motivo_fallo="pods_sin_controlador_en_nodo"
        echo "BLOQUEO DE SEGURIDAD: existen pods sin controlador en $AGENTE ($pods_huerfanos); se cancela drain para evitar pérdida de pods." | tee -a "$elog" >&2
      elif [[ -n "$vols_emptydir" ]] && (( PERMITIR_EMPTYDIR != 1 )); then
        rc_accion=1; motivo_fallo="riesgo_perdida_emptydir"
        echo "BLOQUEO DE SEGURIDAD: detectados volúmenes emptyDir en $AGENTE ($vols_emptydir); se cancela drain para evitar pérdida de datos (use --permitir-emptydir solo si son cachés efímeros)." | tee -a "$elog" >&2
      else
        pre_uids_agent="$(kubectl -n catalog get pods --field-selector=spec.nodeName="$AGENTE" -o jsonpath='{range .items[*]}{.metadata.uid}{"\n"}{end}' 2>>"$elog")" || rc_pre_u=$?
        pre_uids_agent="$(sed '/^$/d' <<<"$pre_uids_agent")"
        if (( rc_pre_u != 0 )); then
          rc_accion=1; motivo_fallo="fallo_lectura_uids_nodo"
          echo "BLOQUEO DE SEGURIDAD: falló lectura de pods previos en $AGENTE antes de drain." | tee -a "$elog" >&2
        else
          local -a drain_args=(--ignore-daemonsets --timeout=300s)
          if [[ -n "$vols_emptydir" ]] && (( PERMITIR_EMPTYDIR == 1 )); then
            drain_args+=(--delete-emptydir-data)
          fi
          drain_iniciado=1
          NODO_PENDIENTE_UNCORDON=1
          UNCORDON_EMERGENCIA_EJECUTADO=0
          kubectl drain "$AGENTE" "${drain_args[@]}" >>"$elog" 2>&1
          rc_accion=$?
          if (( rc_accion == 0 )); then
            drained="true"; DRAINED_ACTUAL="true"
          else
            motivo_fallo="fallo_drain"
          fi
        fi
      fi
      ;;
    *)
      echo "Escenario desconocido: $esc" >&2
      detener_procesos_auxiliares
      ESC_ACTUAL=""
      set -e; return 2
      ;;
  esac

  local res="PASS" seg="0"
  (( rc_accion == 0 )) || { res="FAIL"; [[ -n "$motivo_fallo" ]] || motivo_fallo="rc_accion_${rc_accion}"; }

  if recuperar "${RECUPERAR_LIMITE_S:-300}"; then
    seg="$RECUPERADO_SEG"
    echo "RECUPERADO: servicio HTTPS sano ${seg}s después de la acción" | tee -a "$elog"
  else
    seg="0"; res="FAIL"; motivo_fallo="${motivo_fallo:-servicio_no_recuperado}"
    echo "NO RECUPERADO en el tiempo límite" | tee -a "$elog"
  fi

  # Verificación específica post-acción por escenario
  case "$esc" in
    pod-api)
      kubectl -n catalog rollout status deployment/api --timeout=180s >>"$elog" 2>&1 || res="FAIL"
      local raw_api_post="" rc_api_post=0 post_check=""
      raw_api_post="$(kubectl -n catalog get pods -l app=api -o json 2>>"$elog")" || rc_api_post=$?
      if (( rc_api_post == 0 )) && [[ -n "$raw_api_post" ]]; then
        post_check="$(python3 - "$victim" "$pre_uid" "$pre_uids_csv" "$raw_api_post" <<'PY' 2>>"$elog"
import json, sys
vic, pre_u, pre_set_s, raw = sys.argv[1:5]
pre_set = set(x for x in pre_set_s.split(",") if x)
items = json.loads(raw).get("items", [])
still_there = any(p["metadata"].get("name") == vic or p["metadata"].get("uid") == pre_u for p in items)
ready_pods = [p for p in items if not p["metadata"].get("deletionTimestamp") and p.get("status", {}).get("phase") == "Running" and all(c.get("ready") for c in (p.get("status", {}).get("containerStatuses") or [{}]))]
new_ready = [p for p in ready_pods if p["metadata"].get("uid") not in pre_set]
nodes = {p.get("spec", {}).get("nodeName", "") for p in ready_pods if p.get("spec", {}).get("nodeName")}
rep_name = new_ready[0]["metadata"]["name"] if new_ready else ""
rep_uid = new_ready[0]["metadata"]["uid"] if new_ready else ""
ok = (not still_there and len(ready_pods) >= 3 and len(nodes) >= 3 and len(new_ready) >= 1)
gone_s = "true" if not still_there else "false"
ok_s = "1" if ok else "0"
print(f"{gone_s}|{rep_name}|{rep_uid}|{ok_s}")
PY
)"
      fi
      IFS='|' read -r victim_gone replacement_pod post_uid api_ok <<<"${post_check:-false|||0}"
      if [[ "$api_ok" != "1" ]]; then
        res="FAIL"; motivo_fallo="${motivo_fallo:-pod_api_no_sustituido}"
      fi
      ;;
    pod-galera|pod-mongo|pod-rabbit)
      if (( rc_accion == 0 )); then
        for _ in $(seq 1 "${STATEFUL_POLL_MAX:-60}"); do
          [[ -z "$INTERRUPCION_ACTIVA" ]] || break
          local raw_st="" rc_st=0 st_v=""
          raw_st="$(kubectl -n catalog get pod "$victim" -o json 2>/dev/null)" || rc_st=$?
          if (( rc_st == 0 )) && [[ -n "$raw_st" ]]; then
            st_v="$(python3 - "$raw_st" <<'PY' 2>/dev/null || true
import json, sys
p = json.loads(sys.argv[1])
cs = p.get("status", {}).get("containerStatuses") or []
ok = (not p.get("metadata", {}).get("deletionTimestamp") and p.get("status", {}).get("phase") == "Running" and bool(cs) and all(c.get("ready") for c in cs))
print(p.get("metadata", {}).get("uid", "") if ok else "")
PY
)"
          fi
          if [[ -n "$st_v" && "$st_v" != "$pre_uid" ]]; then
            post_uid="$st_v"; replacement_pod="$victim"; victim_gone="true"
            break
          fi
          dormir_interrumpible "${PROBE_INTERVAL_S:-2}"
        done
      fi
      if [[ -z "$post_uid" || "$post_uid" == "$pre_uid" ]]; then
        res="FAIL"; motivo_fallo="${motivo_fallo:-pod_stateful_no_recreado_o_mismo_uid}"
      fi
      ;;
    redis-failover)
      pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.REDIS_PASSWORD}' 2>>"$elog" | base64 -d)"
      master_after="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i cache-node-0 -c sentinel -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli --raw -p 26379 sentinel get-master-addr-by-name cachemaster' 2>>"$elog" | head -n 1 | tr -d '\r\n')"
      unset pw
      echo "Master Redis después: ${master_after:-desconocido}" | tee -a "$elog"
      if [[ -z "$master_before" || -z "$master_after" || "$master_before" == "$master_after" ]]; then
        res="FAIL"; motivo_fallo="${motivo_fallo:-maestro_redis_sin_cambio}"
      fi
      ;;
    nodo-agente)
      if (( drain_iniciado == 1 )); then
        if intentar_uncordon_seguro "nodo-agente"; then
          uncordoned="true"
        else
          uncordoned="false"; res="FAIL"; motivo_fallo="${motivo_fallo:-fallo_uncordon}"
        fi
        recuperar "${RECUPERAR_LIMITE_S:-300}" >/dev/null || { res="FAIL"; motivo_fallo="${motivo_fallo:-post_uncordon_no_200}"; }
      fi
      local ver_final
      ver_final="$(verificar_nodo_ready_schedulable "$AGENTE")"
      nodo_sano="${ver_final%%|*}"
      if (( drain_iniciado == 1 )); then
        local cur_uids="" rc_cur_u=0
        cur_uids="$(kubectl -n catalog get pods -o jsonpath='{range .items[*]}{.metadata.uid}{"\n"}{end}' 2>>"$elog")" || rc_cur_u=$?
        if (( rc_cur_u == 0 )); then
          cur_uids="$(sed '/^$/d' <<<"$cur_uids")"
          for u in $pre_uids_agent; do
            grep -qx "$u" <<<"$cur_uids" || evicted_cnt=$((evicted_cnt + 1))
          done
        else
          res="FAIL"; motivo_fallo="${motivo_fallo:-fallo_lectura_uids_post_drain}"
        fi
      fi
      if [[ "$drained" != "true" || "$uncordoned" != "true" || "$nodo_sano" != "true" ]] || (( evicted_cnt < 1 )); then
        res="FAIL"; motivo_fallo="${motivo_fallo:-nodo_agente_incompleto}"
      fi
      ;;
  esac

  # Cuatro muestras finales tras estabilización para acreditar disponibilidad sostenida al cierre (>= 6 muestras totales siempre)
  dormir_interrumpible "$(( paso * 4 ))"
  detener_procesos_auxiliares

  # Comprobar en el propio CSV que las últimas 3 sondas sean 200,200
  tail -n 3 "$csv" | awk -F, 'NF==3 && $2=="200" && $3=="200"{ok++} END{exit !(ok==3)}' || {
    res="FAIL"; motivo_fallo="${motivo_fallo:-sondas_finales_no_200}"
  }

  local fallos total csv_sha cod_esc=0
  fallos="$(awk -F, 'NR>1 && ($2!=200 || $3!=200)' "$csv" | wc -l)"
  total="$(($(wc -l < "$csv") - 1))"
  (( total >= 6 )) || { res="FAIL"; motivo_fallo="${motivo_fallo:-muestras_insuficientes}"; }

  echo "Sondas con fallo durante el escenario: ${fallos}/${total} (CSV: $csv)" | tee "$resf" >> "$elog"
  kubectl -n catalog get pods -o wide > "$podsf" 2>>"$elog" || res="FAIL"
  echo "RESULTADO $esc: $res ${motivo_fallo:+($motivo_fallo)}" | tee -a "$elog"

  [[ "$res" == "PASS" ]] || cod_esc=1
  fin_utc="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  fin_us="$(python3 -c 'import time; print(int(time.time_ns()//1000))')"
  csv_sha="$(sha256sum "$csv" | awk '{print $1}')"

  escribir_json_accion "$ajson" "$(basename "$RUN")" "$esc" "$rc_accion" "$cod_esc" "$res" "$motivo_fallo" \
    "$inicio_utc" "$fin_utc" "$inicio_us" "$fin_us" "$csv_sha" \
    "$victim" "$pre_uid" "$post_uid" "$replacement_pod" "$pre_uids_csv" "$victim_gone" \
    "$master_before" "$master_after" "$drained" "$uncordoned" "$nodo_sano" "$evicted_cnt" "${seg:-0}" || {
      res="FAIL"
      echo "ERROR: no se pudo escribir $ajson" >&2
    }

  # Los traps globales EXIT / INT / TERM siguen activos hasta finalizar todo el proceso.
  ESC_ACTUAL=""
  CSV_ACTUAL=""; ELOG_ACTUAL=""; AJSON_ACTUAL=""; RESF_ACTUAL=""; PODSF_ACTUAL=""
  set -e
  [[ "$res" == "PASS" ]]
}

case "${1:-}" in
  precheck) precheck ;;
  pod-api|pod-galera|pod-mongo|redis-failover|pod-rabbit|nodo-agente|todos)
    ACCION_SOLICITADA="$1"
    shift
    TIENE_RESPALDO=0
    TIENE_CONFIRMAR=0
    for opt in "$@"; do
      case "$opt" in
        --respaldo-verificado) TIENE_RESPALDO=1 ;;
        --confirmar) TIENE_CONFIRMAR=1 ;;
        --autorizar-drain) AUTORIZAR_DRAIN=1 ;;
        --permitir-emptydir) PERMITIR_EMPTYDIR=1 ;;
        *) echo "Opción desconocida: $opt" >&2; exit 2 ;;
      esac
    done
    (( TIENE_RESPALDO == 1 )) || { echo "Falta --respaldo-verificado (ejecute primero: KUBECONFIG=\$KUBECONFIG bash scripts/k3s-logical-backup.sh)" >&2; exit 1; }
    if (( PERMITIR_EMPTYDIR == 1 && AUTORIZAR_DRAIN != 1 )); then
      echo "ERROR: --permitir-emptydir requiere --autorizar-drain explícito." >&2
      exit 2
    fi
    precheck
    (( TIENE_CONFIRMAR == 1 )) || { echo "Simulación: precheck OK. Agregue --confirmar para ejecutar '$ACCION_SOLICITADA' (autorizar_drain=${AUTORIZAR_DRAIN}, permitir_emptydir=${PERMITIR_EMPTYDIR})."; exit 0; }
    crear_directorio_run
    echo "Directorio único de evidencias de resiliencia: $RUN"
    global_rc=0
    if [[ "$ACCION_SOLICITADA" == "todos" ]]; then
      for e in "${TODOS_ESCENARIOS[@]}"; do
        escenario "$e" || global_rc=1
        if ! verificar_cluster_seguro_post_escenario "$e"; then
          echo "ABORTO PREVENTIVO: se detiene el modo 'todos' tras '$e' porque el clúster no quedó en un estado seguro." >&2
          global_rc=1
          break
        fi
      done
    else
      escenario "$ACCION_SOLICITADA" || global_rc=1
      verificar_cluster_seguro_post_escenario "$ACCION_SOLICITADA" || global_rc=1
    fi
    exit "$global_rc"
    ;;
  *) sed -n '2,6p' "$0"; exit 2 ;;
esac
