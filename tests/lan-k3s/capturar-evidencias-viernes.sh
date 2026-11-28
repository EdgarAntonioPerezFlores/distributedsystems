#!/usr/bin/env bash
# Recolección y verificación semántica de evidencias REALES (viernes 27 / lunes 30).
# Uso:
#   bash tests/lan-k3s/capturar-evidencias-viernes.sh iniciar   [dir_sesion_nuevo]
#   bash tests/lan-k3s/capturar-evidencias-viernes.sh finalizar [dir_sesion_existente]
set -uo pipefail
set -o noclobber
: "${KUBECONFIG:=$HOME/.kube/catalog-dev}"; export KUBECONFIG
export PATH="$HOME/.local/bin:$PATH"
ROOT="${CATALOG_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
STAMP_UTC="$(date -u +%Y%m%dT%H%M%SZ)"
NANO_PART="$(date -u +%N | cut -c1-6)"
EPOCH_NOW="$(date -u +%s)"
EPOCH_NS_NOW="${EPOCH_NOW}${NANO_PART}"
RUN_ID="${STAMP_UTC}-${NANO_PART}-$$"

MODO="${1:-}"
if [[ "$MODO" != "iniciar" && "$MODO" != "finalizar" ]]; then
  echo "Uso obligatorio: $0 iniciar [dir_sesion_nuevo] | finalizar [dir_sesion_existente]" >&2
  exit 2
fi
shift

BASE_SESIONES="${EVIDENCIAS_BASE_DIR:-$ROOT/docs/evidencias/sesiones}"
PUNTERO_SESION="$BASE_SESIONES/SESION-ACTIVA.path"
umask 077
mkdir -p "$BASE_SESIONES"

if [[ "$MODO" == "iniciar" ]]; then
  if [[ -n "${1:-}" ]]; then
    SESION_DIR="$1"
    if [[ -e "$SESION_DIR" ]]; then
      echo "ERROR: el directorio de sesión ya existe ($SESION_DIR); no se reutiliza ni sobrescribe." >&2
      exit 1
    fi
  else
    SESION_DIR="$BASE_SESIONES/sesion-${RUN_ID}"
  fi
  mkdir "$SESION_DIR" "$SESION_DIR/capturas"
  META_SESION="$SESION_DIR/SESION-META.env"
  printf 'SESION_ID=%s\nSESION_INICIO_UTC=%s\nSESION_INICIO_EPOCH=%s\nSESION_INICIO_EPOCH_NS=%s\nSESION_HOST=%s\n' \
    "$(basename "$SESION_DIR")" "$STAMP_UTC" "$EPOCH_NOW" "$EPOCH_NS_NOW" "$(hostname)" > "$META_SESION"
  chmod 0400 "$META_SESION"
  rm -f "$PUNTERO_SESION"
  printf '%s\n' "$SESION_DIR" > "$PUNTERO_SESION"
else
  if [[ -n "${1:-}" ]]; then
    SESION_DIR="$1"
  elif [[ -s "$PUNTERO_SESION" ]]; then
    SESION_DIR="$(cat "$PUNTERO_SESION")"
  else
    echo "ERROR: no existe sesión iniciada previamente. Ejecute primero: bash $0 iniciar" >&2
    exit 1
  fi
  META_SESION="$SESION_DIR/SESION-META.env"
  if [[ ! -d "$SESION_DIR" || ! -r "$META_SESION" ]]; then
    echo "ERROR: sesión inválida o sin metadatos de inicio ($META_SESION). Ejecute primero: bash $0 iniciar" >&2
    exit 1
  fi
  if ! compgen -G "$SESION_DIR/iniciar-*/INDICE-EVIDENCIAS.md" >/dev/null 2>&1; then
    echo "ERROR: la sesión $SESION_DIR no tiene etapa 'iniciar' completada." >&2
    exit 1
  fi
fi

# shellcheck disable=SC1090
source "$META_SESION"
[[ -n "${SESION_INICIO_UTC:-}" && -n "${SESION_INICIO_EPOCH:-}" ]] || { echo "ERROR: metadatos de sesión corruptos en $META_SESION" >&2; exit 1; }
SESION_INICIO_EPOCH_NS="${SESION_INICIO_EPOCH_NS:-${SESION_INICIO_EPOCH}000000}"

ETAPA_DIR="$SESION_DIR/${MODO}-${RUN_ID}"
CAPT_DIR="$SESION_DIR/capturas"
mkdir "$ETAPA_DIR"
mkdir -p "$CAPT_DIR"

CA_FILE="${CURL_CA_BUNDLE:-/tmp/lab-ca.crt}"
if [[ ! -s "$CA_FILE" ]]; then
  if [[ -s "$ROOT/results/lab-ca.crt" ]]; then cp -f "$ROOT/results/lab-ca.crt" "$CA_FILE" && chmod 0644 "$CA_FILE"
  else kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' 2>/dev/null | base64 -d >| "$CA_FILE" && chmod 0644 "$CA_FILE" || true; fi
fi

VIP="${LAB_VIP:-$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo 192.168.1.50)}"
[[ -z "$VIP" ]] && VIP="192.168.1.50"
INGRESS_PORT=443; INGRESS_IP="$VIP"; INGRESS_URL="https://catalog.lab.test"; INGRESS_MODO="VIP MetalLB (${VIP}:443)"
if ! nc -z -w 2 "$VIP" 443 >/dev/null 2>&1; then
  srv_ip="$(kubectl get node catalog-server-1 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)"
  np="$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}' 2>/dev/null || echo 32711)"
  if [[ -n "$srv_ip" ]] && nc -z -w 2 "$srv_ip" "$np" >/dev/null 2>&1; then
    INGRESS_PORT="$np"; INGRESS_IP="$srv_ip"; INGRESS_URL="https://catalog.lab.test:${np}"
    INGRESS_MODO="Contingencia NodePort (${srv_ip}:${np})"
  fi
fi

declare -a REGISTRO=()
reg_ev() {
  local rel="$(basename "$ETAPA_DIR")/$2"
  REGISTRO+=("| $1 | \`${rel}\` | **$3** | $4 |")
  printf '  [%-14s] %-36s %s\n' "$3" "$2" "$4"
}
cab() {
  printf '# Evidencia: %s\n# Etapa ID: %s | Fecha UTC: %s | Inicio sesion: %s | Modo: %s | Host: %s\n# Endpoint HTTPS: %s | Origen: %s\n\n' \
    "$1" "$RUN_ID" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$SESION_INICIO_UTC" "$MODO" "$(hostname)" "$INGRESS_MODO" "$2" > "$3"
}

read -r -d '' PY_EVAL_CODE <<'PY' || true
import csv, glob, gzip, hashlib, json, os, re, sys

kind = sys.argv[1]
ESCENARIOS_REQ = ("pod-api", "pod-galera", "pod-mongo", "redis-failover", "pod-rabbit", "nodo-agente")

def jload(raw):
    try: return json.loads(raw)
    except Exception: return None

def mtime_us(path):
    st = os.stat(path)
    return int(st.st_mtime_ns // 1000)

def pod_ready(p):
    if p.get("metadata", {}).get("deletionTimestamp") or p.get("status", {}).get("phase") != "Running":
        return False
    cs = p.get("status", {}).get("containerStatuses") or []
    return bool(cs) and all(c.get("ready") is True for c in cs)

def op_nodes(doc):
    items = (doc or {}).get("items") or []
    op, bad, ips, mids = [], [], set(), set()
    for n in items:
        nm = n.get("metadata", {}).get("name", "")
        if n.get("spec", {}).get("unschedulable") is True:
            bad.append(nm + "(cordoned)"); continue
        conds = {c.get("type"): c.get("status") for c in n.get("status", {}).get("conditions", [])}
        press = [k for k in ("MemoryPressure", "DiskPressure", "PIDPressure") if conds.get(k) == "True"]
        if conds.get("Ready") != "True" or conds.get("NetworkUnavailable") == "True" or press:
            bad.append(nm + "(no-operativo)"); continue
        nip = next((a["address"] for a in n.get("status", {}).get("addresses", []) if a.get("type") == "InternalIP" and not a.get("address", "").startswith("127.")), "")
        mid = n.get("status", {}).get("nodeInfo", {}).get("machineID", "") or n.get("status", {}).get("nodeInfo", {}).get("systemUUID", "")
        if not nip or not mid:
            bad.append(nm + "(sin-IP-o-machineID)"); continue
        ips.add(nip); mids.add(mid); op.append(nm)
    return items, op, bad, ips, mids

if kind == "nodos":
    doc = jload(sys.stdin.read())
    if doc is None: print("ERROR|0|0||API K3s sin JSON valido"); sys.exit(0)
    items, op, bad, ips, mids = op_nodes(doc)
    tot, op_s, bad_s = len(items), ",".join(sorted(op)), ",".join(sorted(bad))
    if tot == 0: print("ERROR|0|0||Sin nodos en el cluster")
    elif bad: print(f"ERROR|{len(op)}|{tot}|{op_s}|Nodos no operativos: {bad_s}")
    elif tot < 3: print(f"PENDIENTE|{len(op)}|{tot}|{op_s}|Solo {len(op)}/3 nodos operativos ({op_s}); falta catalog-agent-daniela")
    elif len(ips) < 3 or len(mids) < 3: print(f"ERROR|{len(op)}|{tot}|{op_s}|IP o machineID duplicados (IPs={len(ips)}, machineIDs={len(mids)})")
    else: print(f"PASS|{len(op)}|{tot}|{op_s}|3 nodos operativos, programables, con IP y machineID distintos ({op_s})")

elif kind == "pods":
    op_set = set(x for x in sys.argv[2].split(",") if x)
    doc = jload(sys.stdin.read())
    if doc is None: print("ERROR|Sin JSON de pods"); sys.exit(0)
    items = doc.get("items") or []
    crit_ns = {"kube-system", "metallb-system", "cert-manager", "flux-system", "operators", "rabbitmq-system", "catalog"}
    bad, ready_list = [], []
    for p in items:
        ns = p.get("metadata", {}).get("namespace", "")
        nm = p.get("metadata", {}).get("name", "")
        ph = p.get("status", {}).get("phase", "")
        nd = p.get("spec", {}).get("nodeName", "")
        if ph == "Succeeded" and not p.get("metadata", {}).get("deletionTimestamp"): continue
        if not pod_ready(p):
            if ns in crit_ns: bad.append(f"{ns}/{nm}({ph})")
            continue
        ready_list.append((ns, nm, nd, p.get("metadata", {}).get("labels") or {}))
    req_infra = [
        ("kube-system", "coredns-"), ("kube-system", "local-path-provisioner-"), ("kube-system", "metrics-server-"), ("kube-system", "traefik-"),
        ("metallb-system", "metallb-controller-"), ("cert-manager", "cert-manager-"), ("cert-manager", "cert-manager-webhook-"),
        ("flux-system", "source-controller-"), ("flux-system", "kustomize-controller-"), ("flux-system", "helm-controller-"), ("flux-system", "notification-controller-"),
        ("operators", "mariadb-operator-"), ("catalog", "mongodb-kubernetes-operator-"), ("rabbitmq-system", "rabbitmq-cluster-operator-"),
    ]
    miss_infra = [ns + "/" + pref + "*" for ns, pref in req_infra if not any(r[0] == ns and r[1].startswith(pref) for r in ready_list)]
    spk_nodes = {r[2] for r in ready_list if r[0] == "metallb-system" and r[1].startswith("metallb-speaker-") and r[2] in op_set}
    if bad:
        bs = ", ".join(bad[:6]); print(f"ERROR|Pods fuera de Ready: {bs}")
    elif miss_infra:
        ms = ", ".join(miss_infra[:5]); print(f"ERROR|Faltan servicios base/operadores Ready: {ms}")
    elif op_set and len(spk_nodes) < len(op_set):
        print(f"ERROR|metallb-speaker Ready en {len(spk_nodes)}/{len(op_set)} nodos operativos")
    else:
        cat_pods = [r for r in ready_list if r[0] == "catalog" and not r[1].startswith("mongodb-kubernetes-operator-")]
        dist = {
            "galera": {r[2] for r in cat_pods if re.match(r"^galera-[012]$", r[1]) and r[2] in op_set},
            "reviews": {r[2] for r in cat_pods if re.match(r"^reviews-[012]$", r[1]) and r[2] in op_set},
            "cache": {r[2] for r in cat_pods if re.match(r"^cache-node-[012]$", r[1]) and r[2] in op_set},
            "broker": {r[2] for r in cat_pods if re.match(r"^broker-server-[012]$", r[1]) and r[2] in op_set},
            "web": {r[2] for r in cat_pods if r[3].get("app") == "web" and r[2] in op_set},
            "api": {r[2] for r in cat_pods if r[3].get("app") == "api" and r[2] in op_set},
        }
        has_wk = any(r[3].get("app") == "worker" for r in cat_pods)
        has_mx = sum(1 for r in cat_pods if "sql-proxy" in r[1]) >= 2
        if len(op_set) < 3 or not cat_pods:
            mc_s = ",".join(k for k, v in dist.items() if len(v) < 3)
            print(f"PENDIENTE|Infraestructura/operadores Ready en {len(op_set)} nodo(s); servicios distribuidos pendientes en 3 nodos: {mc_s}")
        else:
            inc = [f"{k}({len(v)}/3n)" for k, v in dist.items() if len(v) < 3]
            if not has_wk: inc.append("worker(0)")
            if not has_mx: inc.append("sql-proxy(<2)")
            if inc:
                inc_s = ", ".join(inc); print(f"ERROR|Servicios de catalog sin cobertura Ready en los 3 nodos operativos: {inc_s}")
            else:
                print("PASS|Infraestructura, operadores y los 8 servicios de catalog Running/Ready distribuidos en los 3 nodos operativos")

elif kind == "metallb":
    n_op = int(sys.argv[2])
    vip_svc, pool_ip, l2_pool, spk_ready, ctrl_ready, modo = sys.argv[3:9]
    if not vip_svc or vip_svc != pool_ip or l2_pool != "lab" or int(ctrl_ready) < 1:
        print(f"ERROR|svc={vip_svc}, pool={pool_ip}, l2={l2_pool}, controller_ready={ctrl_ready}")
    elif int(spk_ready) < n_op:
        print(f"ERROR|metallb-speaker Ready={spk_ready}/{n_op}")
    elif n_op < 3:
        print(f"PENDIENTE|VIP {vip_svc} y L2 configurados en {spk_ready}/2 nodos ({modo}); falta speaker en 3er nodo")
    else:
        print(f"PASS|VIP {vip_svc}, L2Advertisement=lab y speakers Ready en 3/3 nodos ({modo})")

elif kind == "flux":
    raw = jload(sys.stdin.read())
    if raw is None: print("ERROR|Sin JSON de FluxCD"); sys.exit(0)
    deps = raw.get("deps") or []
    grs = [x for x in (raw.get("grs") or []) if not x.get("spec", {}).get("suspend")]
    kss = [x for x in (raw.get("kss") or []) if not x.get("spec", {}).get("suspend")]
    r_deps = [d["metadata"]["name"] for d in deps if d.get("status", {}).get("readyReplicas", 0) >= 1 and d.get("status", {}).get("availableReplicas", 0) >= 1]
    bad = []
    for obj in grs + kss:
        conds = {c.get("type"): c.get("status") for c in obj.get("status", {}).get("conditions", [])}
        rev = obj.get("status", {}).get("artifact", {}).get("revision") or obj.get("status", {}).get("lastAppliedRevision") or ""
        if conds.get("Ready") != "True" or not rev:
            bad.append(obj.get("kind", "Flux") + "/" + obj.get("metadata", {}).get("name", "?"))
    if len(r_deps) < 4: print(f"ERROR|Controladores Flux Ready={len(r_deps)}/4")
    elif not grs or not kss: print(f"ERROR|Faltan fuentes o Kustomizations activas (GitRepository={len(grs)}, Kustomization={len(kss)})")
    elif bad:
        bs = ", ".join(bad); print(f"ERROR|Objetos GitOps sin Ready/revision: {bs}")
    else: print(f"PASS|4/4 controladores Ready y {len(grs)} GitRepository + {len(kss)} Kustomization reconciliados con revision activa")

elif kind == "mongo":
    op_set = set(x for x in sys.argv[2].split(",") if x)
    pods_doc, cr_phase = jload(sys.argv[3]), sys.argv[4]
    lines = [x.strip() for x in sys.stdin.read().splitlines() if x.strip()]
    pods = [p for p in ((pods_doc or {}).get("items") or []) if pod_ready(p) and len(p.get("status", {}).get("containerStatuses") or []) >= 2]
    nodes = {p["spec"].get("nodeName") for p in pods if p.get("spec", {}).get("nodeName") in op_set}
    prim, sec, sets, ok_rs = 0, 0, set(), (len(lines) == 3 and len(op_set) >= 3)
    for ln in lines:
        d = jload(ln)
        if not d or d.get("hosts") != 3 or d.get("badMembers", 1) != 0 or d.get("okPing") != 1:
            ok_rs = False; continue
        sets.add(d.get("setName", ""))
        if d.get("isWritablePrimary"): prim += 1
        elif d.get("secondary"): sec += 1
    if cr_phase == "Running" and len(pods) == 3 and len(nodes) == 3 and ok_rs and prim == 1 and sec == 2 and len(sets) == 1:
        print("PASS|ReplicaSet Running en los 3 nodos operativos: 1 Primary + 2 Secondaries sanos")
    else:
        print(f"ERROR|phase={cr_phase}, pods_2de2={len(pods)}/3, nodos_op={len(nodes)}/3, primary={prim}, secondary={sec}")

elif kind == "redis":
    op_set = set(x for x in sys.argv[2].split(",") if x)
    pods_doc, pong, repl_ok = jload(sys.argv[3]), sys.argv[4].strip(), sys.argv[5].strip()
    s_raw = sys.stdin.read()
    pods = [p for p in ((pods_doc or {}).get("items") or []) if pod_ready(p) and len(p.get("status", {}).get("containerStatuses") or []) >= 2]
    nodes = {p["spec"].get("nodeName") for p in pods if p.get("spec", {}).get("nodeName") in op_set}
    lines = [x.strip() for x in s_raw.splitlines() if x.strip()]
    kv = dict(zip(lines[0::2], lines[1::2])) if len(lines) % 2 == 0 else {}
    flags, slaves, sents = kv.get("flags", "?"), kv.get("num-slaves", "0"), kv.get("num-other-sentinels", "0")
    pong_s = pong or "?"
    if len(op_set) >= 3 and len(pods) == 3 and len(nodes) == 3 and pong == "PONG" and repl_ok == "2" and flags == "master" and slaves == "2" and sents == "2":
        print("PASS|3 pods (2/2 Ready) en los 3 nodos operativos, PING=PONG, connected_slaves=2 y 3 sentinels activos")
    else:
        print(f"ERROR|pods={len(pods)}/3, nodos_op={len(nodes)}/3, PING={pong_s}, connected_slaves={repl_ok}, flags={flags}, sentinels_otros={sents}")

elif kind == "rabbit":
    op_set = set(x for x in sys.argv[2].split(",") if x)
    pods_doc, all_ready, q_cnt = jload(sys.argv[3]), sys.argv[4], int(sys.argv[5])
    cs_doc = jload(sys.stdin.read())
    pods = [p for p in ((pods_doc or {}).get("items") or []) if pod_ready(p)]
    nodes = {p["spec"].get("nodeName") for p in pods if p.get("spec", {}).get("nodeName") in op_set}
    run_n = len((cs_doc or {}).get("running_nodes") or [])
    alarms = len((cs_doc or {}).get("alarms") or [])
    parts = len((cs_doc or {}).get("partitions") or [])
    if len(op_set) >= 3 and all_ready == "True" and len(pods) == 3 and len(nodes) == 3 and run_n == 3 and alarms == 0 and parts == 0 and q_cnt >= 1:
        print(f"PASS|AllReplicasReady=True, 3 nodos operativos, 3 running_nodes, 0 alarmas/particiones y {q_cnt} cola(s) quorum/durables")
    else:
        print(f"ERROR|AllReplicasReady={all_ready}, pods={len(pods)}/3, nodos_op={len(nodes)}/3, running={run_n}, alarms={alarms}, parts={parts}, colas_durables={q_cnt}")

elif kind == "app":
    op_set = set(x for x in sys.argv[2].split(",") if x)
    rc_rev, out_rev = int(sys.argv[3]), sys.argv[4]
    items = (jload(sys.stdin.read()) or {}).get("items") or []
    dep = {i["metadata"]["name"]: i.get("status", {}).get("readyReplicas", 0) for i in items if i.get("kind") == "Deployment"}
    jobs = {i["metadata"]["name"]: i.get("status", {}).get("succeeded", 0) for i in items if i.get("kind") == "Job"}
    w_nodes = {i["spec"].get("nodeName") for i in items if i.get("kind") == "Pod" and pod_ready(i) and i.get("metadata", {}).get("labels", {}).get("app") == "web" and i["spec"].get("nodeName") in op_set}
    a_nodes = {i["spec"].get("nodeName") for i in items if i.get("kind") == "Pod" and pod_ready(i) and i.get("metadata", {}).get("labels", {}).get("app") == "api" and i["spec"].get("nodeName") in op_set}
    wk_ready = sum(1 for i in items if i.get("kind") == "Pod" and pod_ready(i) and i.get("metadata", {}).get("labels", {}).get("app") == "worker")
    seed_ok = jobs.get("catalog-seed-v1", 0)
    amqp_ok = (rc_rev == 0 and "202 dos veces; una reseña visible" in out_rev)
    if len(op_set) >= 3 and dep.get("web", 0) >= 3 and dep.get("api", 0) >= 3 and wk_ready >= 1 and seed_ok >= 1 and len(w_nodes) == 3 and len(a_nodes) == 3 and amqp_ok:
        print("PASS|web=3/3 y api=3/3 en los 3 nodos operativos, worker Ready, seed Complete e idempotencia AMQP verificada")
    else:
        print(f"ERROR|web_nodos={len(w_nodes)}/3, api_nodos={len(a_nodes)}/3, worker_pods={wk_ready}, seed={seed_ok}, review_rc={rc_rev}")

elif kind == "failover":
    glob_base, ses_utc, ses_us = sys.argv[2], sys.argv[3], int(sys.argv[4])
    op_set = set(x for x in sys.argv[5].split(",") if x)
    live_https_ok = (sys.argv[6] == "1")
    cand_dirs = sorted(glob.glob(os.path.join(glob_base, "resiliencia-*")))
    found = {}
    for d in cand_dirs:
        if not os.path.isdir(d) or mtime_us(d) < ses_us:
            continue
        for cf in sorted(glob.glob(os.path.join(d, "*.csv"))):
            esc = os.path.basename(cf)[:-4]
            if esc in ESCENARIOS_REQ and mtime_us(cf) >= ses_us:
                found[esc] = (d, cf)
    if not found:
        req_s = ",".join(ESCENARIOS_REQ)
        print(f"PENDIENTE|0/{len(ESCENARIOS_REQ)} escenarios ejecutados en esta sesion (previstos: {req_s})")
        sys.exit(0)
    ok_list, err_list, miss_list = [], [], [e for e in ESCENARIOS_REQ if e not in found]
    if len(op_set) < 3:
        err_list.append(f"nodos_operativos_actuales={len(op_set)}/3")
    if not live_https_ok:
        err_list.append("HTTPS_final_readyz_o_deep_no_200")
    for esc in ESCENARIOS_REQ:
        if esc not in found:
            continue
        d, cf = found[esc]
        rf = os.path.join(d, esc + "-resumen.txt")
        pf = os.path.join(d, esc + "-pods-despues.txt")
        af = os.path.join(d, esc + "-accion.json")
        lf = os.path.join(d, esc + "-ejecucion.log")
        if not all(os.path.isfile(x) and mtime_us(x) >= ses_us for x in (rf, pf, af, lf)):
            err_list.append(esc + "(sin-evidencia-de-accion-o-archivos-incompletos)")
            continue
        act = jload(open(af, encoding="utf-8", errors="replace").read())
        log_txt = open(lf, encoding="utf-8", errors="replace").read()
        res_txt = open(rf, encoding="utf-8", errors="replace").read()
        csv_sha_real = hashlib.sha256(open(cf, "rb").read()).hexdigest()
        if not act or act.get("escenario") != esc or act.get("run_id") != os.path.basename(d) or int(act.get("inicio_epoch_us", 0)) < ses_us or act.get("csv_sha256") != csv_sha_real:
            err_list.append(esc + "(json-desvinculado-de-ejecucion-actual)")
            continue
        if act.get("rc_accion") != 0 or act.get("resultado") != "PASS":
            err_list.append(esc + "(accion-no-ejecutada-o-RESULTADO!=PASS)")
            continue
        if "RECUPERADO: servicio HTTPS sano" not in log_txt and "RECUPERADO: servicio sano" not in log_txt:
            err_list.append(esc + "(log-sin-confirmacion-de-recuperacion)")
            continue
        if ("RESULTADO " + esc + ": PASS") not in log_txt or "Sondas con fallo durante el escenario:" not in res_txt:
            err_list.append(esc + "(resumen-sin-PASS)")
            continue
        # Comprobar evidencia real de mutacion/falla segun tipo de escenario
        act_verified = False
        uid_re = re.compile(r"^[0-9a-fA-F-]{8,}$")
        if esc == "pod-api":
            pre_u = str(act.get("pre_uid", ""))
            post_u = str(act.get("post_uid", ""))
            pre_set = set(str(x) for x in (act.get("pre_uids") or []) if x)
            vic = str(act.get("target", ""))
            rep_pod = str(act.get("replacement_pod", ""))
            del_logged = (vic != "" and ("pod \"" + vic + "\" deleted" in log_txt or ("pod/" + vic + " deleted") in log_txt))
            act_verified = bool(
                vic and rep_pod and rep_pod != vic and act.get("victim_gone") is True
                and uid_re.match(pre_u) and uid_re.match(post_u)
                and pre_u in pre_set and len(pre_set) >= 3 and post_u not in pre_set and del_logged
            )
        elif esc in ("pod-galera", "pod-mongo", "pod-rabbit"):
            pre_u = str(act.get("pre_uid", ""))
            post_u = str(act.get("post_uid", ""))
            vic = str(act.get("target", ""))
            del_logged = (vic != "" and ("pod \"" + vic + "\" deleted" in log_txt or ("pod/" + vic + " deleted") in log_txt))
            act_verified = bool(act.get("victim_gone") is True and vic and uid_re.match(pre_u) and uid_re.match(post_u) and pre_u != post_u and del_logged)
        elif esc == "redis-failover":
            mb = str(act.get("master_before", "")).strip()
            ma = str(act.get("master_after", "")).strip()
            act_verified = bool(mb and ma and mb != ma)
        elif esc == "nodo-agente":
            tgt = str(act.get("target", "")).strip()
            ev_cnt = int(act.get("evicted_or_recreated", 0))
            act_verified = bool(
                tgt and act.get("drained") is True and act.get("uncordoned") is True
                and act.get("node_ready_schedulable") is True and ev_cnt >= 1
                and "drained" in log_txt and "uncordoned" in log_txt
            )
        if not act_verified:
            err_list.append(esc + "(sin-efecto-real-de-falla-comprobado)")
            continue
        rows = []
        with open(cf, "r", encoding="utf-8") as fh:
            rd = csv.reader(fh)
            hdr = next(rd, [])
            for r in rd:
                if len(r) >= 3 and r[0].strip().isdigit():
                    rows.append((int(r[0].strip()), r[1].strip(), r[2].strip()))
        if hdr != ["t_rel_s", "codigo_readyz", "codigo_deep"] or len(rows) < 6 or (rows[-1][0] - rows[0][0]) < 4:
            err_list.append(esc + "(CSV-invalido-o-corto)")
            continue
        ini_ok = all(x[1] == "200" and x[2] == "200" for x in rows[:2])
        fin_ok = all(x[1] == "200" and x[2] == "200" for x in rows[-3:])
        fails = sum(1 for x in rows if x[1] != "200" or x[2] != "200")
        max_fails = 2 if esc == "pod-api" else max(1, int(len(rows) * 0.6))
        pods_bad, seen_prefixes, nodes_after = False, set(), set()
        req_pref = ("galera-0", "galera-1", "galera-2", "reviews-0", "reviews-1", "reviews-2", "cache-node-0", "cache-node-1", "cache-node-2", "broker-server-0", "broker-server-1", "broker-server-2", "web-", "api-", "worker-", "sql-proxy-")
        with open(pf, "r", encoding="utf-8") as pfh:
            for idx, pl in enumerate(pfh):
                if idx == 0 or not pl.strip(): continue
                cols = pl.split()
                if len(cols) < 7: continue
                p_name, p_ready, p_stat, p_node = cols[0], cols[1], cols[2], cols[6]
                if p_stat == "Completed": continue
                sp = p_ready.split("/")
                if p_stat != "Running" or len(sp) != 2 or sp[0] != sp[1] or int(sp[0]) < 1:
                    pods_bad = True; break
                if p_node in op_set:
                    nodes_after.add(p_node)
                for rp in req_pref:
                    if p_name.startswith(rp): seen_prefixes.add(rp)
        svc_ok = (not pods_bad and len(seen_prefixes) == len(req_pref) and len(nodes_after) >= 3)
        rec_s = act.get("recuperado_s", "?")
        if ini_ok and fin_ok and fails <= max_fails and svc_ok:
            ok_list.append(f"{esc}(fallos={fails}/{len(rows)},rec={rec_s}s)")
        else:
            err_list.append(f"{esc}(ini200={ini_ok},fin200x3={fin_ok},fallos={fails}/{len(rows)},svcs3n={svc_ok})")
    if err_list:
        es = ", ".join(err_list); print(f"ERROR|Fallos en escenarios de failover: {es}")
    elif miss_list:
        oks = ", ".join(ok_list); ms = ", ".join(miss_list)
        print(f"PENDIENTE|Superados {len(ok_list)}/{len(ESCENARIOS_REQ)} ({oks}); faltan ejecutar en esta sesion: {ms}")
    else:
        oks = ", ".join(ok_list)
        print(f"PASS|6/6 escenarios verificados con accion real, recuperacion HTTPS 200 y 3 nodos sanos: {oks}")

elif kind == "backup":
    bak_dir = sys.argv[2]
    for rf in ("catalog.sql.gz", "reviews.archive.gz", "rabbit.json", "SHA256SUMS"):
        fp = os.path.join(bak_dir, rf)
        if not os.path.isfile(fp) or os.path.getsize(fp) < 40:
            print(f"ERROR|Archivo de respaldo ausente o vacio: {rf}"); sys.exit(0)
    try:
        for gf in ("catalog.sql.gz", "reviews.archive.gz"):
            with gzip.open(os.path.join(bak_dir, gf), "rb") as gfh:
                if len(gfh.read(64)) < 16:
                    print(f"ERROR|Contenido descomprimido vacio en {gf}"); sys.exit(0)
        rj = json.load(open(os.path.join(bak_dir, "rabbit.json"), encoding="utf-8"))
        if "queues" not in rj:
            print("ERROR|rabbit.json sin clave queues"); sys.exit(0)
    except Exception as ex:
        print(f"ERROR|Respaldo corrupto: {type(ex).__name__}"); sys.exit(0)
    print("OK|Respaldo logico integro y no vacio")

elif kind == "win":
    win_dir = sys.argv[2]
    expected = {"frontend": 1, "api": 3, "rendimiento": 30}
    runs = {k: [] for k in expected}

    for rf in glob.glob(os.path.join(win_dir, "*", "resumen.txt")):
        folder = os.path.basename(os.path.dirname(rf))
        category = folder.split("-", 1)[0]
        if category not in expected:
            continue

        cf = os.path.join(os.path.dirname(rf), "mediciones.csv")
        try:
            with open(cf, newline="", encoding="utf-8-sig") as f:
                rows = list(csv.DictReader(f))

            valid = (
                len(rows) == expected[category]
                and all(
                    r.get("HTTP") == "200"
                    and r.get("OK", "").lower() == "true"
                    for r in rows
                )
            )
            timestamp = max(r["UTC"] for r in rows)
        except (OSError, ValueError, KeyError):
            valid = False
            timestamp = ""

        runs[category].append((timestamp, valid, folder))

    missing = [k for k, v in runs.items() if not v]
    if missing:
        print("PENDIENTE|Faltan pruebas Windows: " + ",".join(missing))
        sys.exit(0)

    latest = {k: max(v, key=lambda x: x[0]) for k, v in runs.items()}
    failed_latest = [k for k, v in latest.items() if not v[1]]

    total = sum(len(v) for v in runs.values())
    historical_failures = sum(
        not entry[1] for v in runs.values() for entry in v
    )

    if failed_latest:
        print("ERROR|Último ensayo fallido: " + ",".join(failed_latest))
    else:
        print(
            f"PASS|Último ensayo de frontend/API/rendimiento aprobado; "
            f"{total} corridas registradas; "
            f"{historical_failures} corrida(s) anterior(es) con fallos "
            f"conservadas como evidencia"
        )

PY
py_eval() { python3 -c "$PY_EVAL_CODE" "$@"; }

echo "=== Recolección verificada (${MODO}) · Sesión: ${SESION_DIR} · Etapa: $(basename "$ETAPA_DIR") ==="

# 1. Nodos K3s operativos
F01="$ETAPA_DIR/01-nodos-k3s-ready.txt"
cab "Estado operativo e identidad de nodos K3s" "kubectl get nodes -o wide && k3s-actualizar-ip-lan.sh detectar" "$F01"
{ kubectl get nodes -o wide; echo; kubectl top nodes 2>&1 || true; echo; bash "$ROOT/scripts/k3s-actualizar-ip-lan.sh" detectar; } >> "$F01" 2>&1
nodes_json="$(kubectl get nodes -o json 2>/dev/null || true)"
IFS='|' read -r st_nodos n_op n_total op_csv det_nodos < <(printf '%s' "$nodes_json" | py_eval nodos)
n_op="${n_op:-0}"; n_total="${n_total:-0}"; op_csv="${op_csv:-}"
reg_ev "E-01" "01-nodos-k3s-ready.txt" "${st_nodos:-ERROR}" "${det_nodos:-sin lectura}"

# 2. Pods esperados y contenedores Ready
F02="$ETAPA_DIR/02-pods-por-nodo.txt"
cab "Pods esperados y estado Ready de contenedores por nodo" "kubectl get pods -A -o wide" "$F02"
kubectl get pods -A -o wide >> "$F02" 2>&1
pods_all_json="$(kubectl get pods -A -o json 2>/dev/null || true)"
IFS='|' read -r st_pods det_pods < <(printf '%s' "$pods_all_json" | py_eval pods "$op_csv")
reg_ev "E-02" "02-pods-por-nodo.txt" "${st_pods:-ERROR}" "${det_pods:-sin lectura}"

# 3. MetalLB y Traefik
F05="$ETAPA_DIR/05-metallb-y-traefik.txt"
cab "MetalLB IPAddressPool, L2Advertisement y Servicio Traefik" "kubectl -n metallb-system get pods,ipaddresspools,l2advertisements && svc/traefik" "$F05"
{ kubectl -n metallb-system get pods -o wide; echo; kubectl -n metallb-system get ipaddresspools,l2advertisements -o wide; echo; kubectl -n kube-system get svc traefik -o wide; } >> "$F05" 2>&1
vip_svc="$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"
pool_ip="$(kubectl -n metallb-system get ipaddresspool lab -o jsonpath='{.spec.addresses[0]}' 2>/dev/null | cut -d/ -f1 || true)"
l2_pool="$(kubectl -n metallb-system get l2advertisement lab -o jsonpath='{.spec.ipAddressPools[0]}' 2>/dev/null || true)"
spk_ready="$(kubectl -n metallb-system get daemonset metallb-speaker -o jsonpath='{.status.numberReady}' 2>/dev/null || echo 0)"
ctrl_ready="$(kubectl -n metallb-system get deploy metallb-controller -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)"
IFS='|' read -r st_mlb det_mlb < <(py_eval metallb "$n_op" "$vip_svc" "$pool_ip" "$l2_pool" "${spk_ready:-0}" "${ctrl_ready:-0}" "$INGRESS_MODO" </dev/null)
reg_ev "E-05" "05-metallb-y-traefik.txt" "${st_mlb:-ERROR}" "${det_mlb:-sin lectura}"

out_png="$(CAPTURAS_DIR="$CAPT_DIR" bash "$ROOT/scripts/capturar-pantalla.sh" "${MODO}-${RUN_ID}-${n_op}de3" 0 --opcional 2>&1 || true)"
if [[ "$out_png" == Captura\ guardada:* ]]; then reg_ev "PNG-${MODO}" "../capturas/" "PASS" "$out_png"
else reg_ev "PNG-${MODO}" "../capturas/" "PENDIENTE_PNG" "$out_png"; fi

INDICE="$ETAPA_DIR/INDICE-EVIDENCIAS.md"
if [[ "$MODO" == "iniciar" ]]; then
  {
    printf '# Índice de Evidencias — Apertura de Sesión\n\n- **Sesión:** `%s` (inicio UTC: `%s`)\n- **Etapa única:** `%s` · **Nodos operativos:** `%s/3`\n\n| Código | Archivo | Estado Verificado | Comprobación Semántica |\n|---|---|---|---|\n' "$(basename "$SESION_DIR")" "$SESION_INICIO_UTC" "$(basename "$ETAPA_DIR")" "$n_op"
    printf '%s\n' "${REGISTRO[@]}"
  } > "$INDICE"
  printf '%s\t%s\t%s\n' "$STAMP_UTC" "$MODO" "$INDICE" >> "$SESION_DIR/HISTORIAL-ETAPAS.log"
  echo "Apertura registrada en: $ETAPA_DIR (al cerrar ejecute: bash $0 finalizar \"$SESION_DIR\")"
  exit 0
fi

# 4. Malla inter-nodo DNS + TCP + HTTP
F03="$ETAPA_DIR/03-malla-internodo.txt"
cab "Malla sin privilegios DNS + TCP + HTTP entre nodos" "bash tests/lan-k3s/probar-pods-entre-nodos.sh" "$F03"
bash "$ROOT/tests/lan-k3s/probar-pods-entre-nodos.sh" >> "$F03" 2>&1
rc_malla=$?
pares_ok="$(grep -cE 'OK[[:space:]]+OK[[:space:]]+OK[[:space:]]*$' "$F03" || true)"
pares_esp=$(( n_op > 1 ? n_op * (n_op - 1) : 2 ))
if (( rc_malla != 0 || pares_ok < pares_esp )); then
  reg_ev "E-03" "03-malla-internodo.txt" "ERROR" "Malla falló (rc=${rc_malla}, pares OK=${pares_ok}/${pares_esp})"
elif (( n_op >= 3 && pares_ok >= 6 )); then
  reg_ev "E-03" "03-malla-internodo.txt" "PASS" "Malla completa en los 3 nodos operativos: ${pares_ok}/6 pares DNS=OK TCP=OK HTTP=OK"
else
  reg_ev "E-03" "03-malla-internodo.txt" "PENDIENTE" "Malla sana en ${n_op} nodos (${pares_ok} pares OK); faltan los 6 pares de 3 nodos operativos"
fi

# 5. HTTPS estricto con CA real (sin -k) y comprobación de datos sembrados
F04="$ETAPA_DIR/04-https-tls-estricto.txt"
cab "HTTPS y verificación estricta de cadena TLS (sin -k)" "openssl x509 + curl --cacert $CA_FILE --resolve catalog.lab.test:${INGRESS_PORT}:${INGRESS_IP}" "$F04"
tls_ok=1
if [[ ! -s "$CA_FILE" ]] || ! openssl x509 -in "$CA_FILE" -noout -subject -ext basicConstraints -sha256 -fingerprint >> "$F04" 2>&1; then tls_ok=0
elif ! openssl x509 -in "$CA_FILE" -noout -ext basicConstraints 2>/dev/null | grep -q "CA:TRUE"; then tls_ok=0
elif ! openssl x509 -in "$CA_FILE" -noout -subject 2>/dev/null | grep -q "Laboratorio Sistemas Distribuidos CA"; then tls_ok=0; fi
declare -A HTTP_C=() SSL_V=()
alive_ok=0; ready_ok=0; deep_ok=0; cheap_ok=0; html_ok=0
for r in / /api/healthz /api/readyz /api/health/deep /api/products/cheapest?nocache=1; do
  btmp="$(mktemp)"
  mc="$(curl --disable -sS --max-time 6 --cacert "$CA_FILE" --resolve "catalog.lab.test:${INGRESS_PORT}:${INGRESS_IP}" -o "$btmp" -w '%{http_code}|%{ssl_verify_result}' "${INGRESS_URL}${r}" 2>>"$F04" || echo '000|99')"
  HTTP_C["$r"]="${mc%|*}"; SSL_V["$r"]="${mc#*|}"
  echo "GET ${r} -> HTTP=${HTTP_C[$r]} ssl_verify_result=${SSL_V[$r]}" >> "$F04"
  if [[ "${HTTP_C[$r]}" == "200" && "${SSL_V[$r]}" == "0" ]]; then
    case "$r" in
      /) grep -qi "<html" "$btmp" && html_ok=1 ;;
      /api/healthz) python3 -c 'import json,sys; assert json.load(open(sys.argv[1])).get("alive") is True' "$btmp" 2>/dev/null && alive_ok=1 ;;
      /api/readyz) python3 -c 'import json,sys; assert json.load(open(sys.argv[1])).get("ready") is True' "$btmp" 2>/dev/null && ready_ok=1 ;;
      /api/health/deep) cat "$btmp" >> "$F04"; echo >> "$F04"; python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d.get("sql") is True and d.get("mongo") is True and d.get("cache") is True' "$btmp" 2>/dev/null && deep_ok=1 ;;
      /api/products/cheapest?nocache=1) python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert isinstance(d, list) and len(d) > 0 and all(isinstance(p, dict) and p.get("sku") and p.get("price") is not None for p in d)' "$btmp" 2>/dev/null && cheap_ok=1 ;;
    esac
  fi
  rm -f "$btmp"
done
live_https_full=0
(( tls_ok == 1 && html_ok == 1 && alive_ok == 1 && ready_ok == 1 && deep_ok == 1 && cheap_ok == 1 )) && live_https_full=1
if (( tls_ok == 0 || html_ok == 0 )) || [[ "${HTTP_C[/]}" != "200" || "${SSL_V[/]}" != "0" ]]; then
  reg_ev "E-04" "04-https-tls-estricto.txt" "ERROR" "Fallo TLS o HTML en / (HTTP=${HTTP_C[/]:-000}, ssl_verify_result=${SSL_V[/]:-?}) vía ${INGRESS_MODO}"
elif kubectl -n catalog get deploy api >/dev/null 2>&1; then
  if (( live_https_full == 1 && n_op >= 3 )); then
    reg_ev "E-04" "04-https-tls-estricto.txt" "PASS" "TLS estricto ssl_verify_result=0 y datos reales verificados en /, healthz, readyz, deep y cheapest?nocache=1 vía ${INGRESS_MODO}"
  elif (( live_https_full == 1 )); then
    reg_ev "E-04" "04-https-tls-estricto.txt" "PENDIENTE" "Endpoints HTTPS/TLS responden en ${n_op} nodos; requiere 3 nodos operativos"
  else
    reg_ev "E-04" "04-https-tls-estricto.txt" "ERROR" "API desplegada con fallo funcional (alive=${alive_ok}, ready=${ready_ok}, deep=${deep_ok}, cheapest_sql=${cheap_ok})"
  fi
else
  reg_ev "E-04" "04-https-tls-estricto.txt" "PENDIENTE" "TLS estricto válido en demo (HTTP 200, ssl_verify_result=0 vía ${INGRESS_MODO}); catálogo completo pendiente"
fi

# 6. FluxCD
F06="$ETAPA_DIR/06-fluxcd-gitops.txt"
cab "Controladores FluxCD y reconciliaciones activas" "flux check + GitRepository/Kustomization" "$F06"
{ command -v flux >/dev/null && flux check 2>&1 || echo "flux CLI ausente"; echo; flux get sources git -A 2>&1 || true; echo; flux get kustomizations -A 2>&1 || true; } >> "$F06"
flux_bundle="$(python3 - <<'PY'
import json, subprocess
def kj(*a):
    try: return json.loads(subprocess.check_output(["kubectl", *a, "-o", "json"], stderr=subprocess.DEVNULL)).get("items", [])
    except Exception: return []
print(json.dumps({"deps": kj("-n", "flux-system", "get", "deploy"), "grs": kj("-n", "flux-system", "get", "gitrepository"), "kss": kj("-n", "flux-system", "get", "kustomization")}))
PY
)"
IFS='|' read -r st_flux det_flux < <(printf '%s' "$flux_bundle" | py_eval flux)
if [[ "$st_flux" == "PASS" ]] && ! grep -q "all checks passed" "$F06"; then st_flux="ERROR"; det_flux="flux check no superó todas las comprobaciones"; fi
reg_ev "E-06" "06-fluxcd-gitops.txt" "${st_flux:-ERROR}" "${det_flux:-sin lectura}"

# 7. MariaDB Galera + MaxScale + datos SQL replicados
F09="$ETAPA_DIR/09-mariadb-galera.txt"
if ! kubectl -n catalog get mariadb galera >/dev/null 2>&1; then
  cab "MariaDB Galera (3 réplicas + MaxScale)" "mariadb/galera ausente" "$F09"
  echo "PENDIENTE: mariadb/galera aún no desplegado en catalog." >> "$F09"
  reg_ev "E-09" "09-mariadb-galera.txt" "PENDIENTE" "MariaDB Galera aún no desplegado en catalog"
else
  cab "MariaDB Galera (wsrep + conteo SQL replicado en galera-0..2)" "SHOW STATUS wsrep + COUNT(catalog.products)" "$F09"
  kubectl -n catalog get mariadb,maxscale,pods -l app.kubernetes.io/instance=galera -o wide >> "$F09" 2>&1
  gal_ok=1
  mdb_r="$(kubectl -n catalog get mariadb galera -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
  mxs_r="$(kubectl -n catalog get maxscale sql-proxy -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
  gal_n="$(kubectl -n catalog get pods -l app.kubernetes.io/instance=galera -o json 2>/dev/null | python3 -c 'import json,sys; op=set(x for x in sys.argv[1].split(",") if x); items=json.load(sys.stdin).get("items",[]); ok=[p["spec"].get("nodeName") for p in items if not p.get("metadata",{}).get("deletionTimestamp") and p.get("status",{}).get("phase")=="Running" and all(c.get("ready") for c in (p.get("status",{}).get("containerStatuses") or [{}])) and p["spec"].get("nodeName") in op]; print(len(set(ok)) if len(ok)==3 else 0)' "$op_csv")"
  [[ "$mdb_r" == "True" && "$mxs_r" == "True" && "${gal_n:-0}" -eq 3 && "$n_op" -ge 3 ]] || gal_ok=0
  rows_ref=""
  for p in galera-0 galera-1 galera-2; do
    echo "== $p ==" >> "$F09"
    out_g="$(kubectl -n catalog exec "$p" -c mariadb -- sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -uroot -N -e "SHOW STATUS WHERE Variable_name IN (\"wsrep_cluster_size\",\"wsrep_cluster_status\",\"wsrep_local_state_comment\",\"wsrep_ready\"); SELECT \"products_count\", COUNT(*) FROM catalog.products;"' 2>>"$F09" || true)"
    echo "$out_g" >> "$F09"
    cnt_p="$(echo "$out_g" | awk -F'\t' '$1=="products_count"{print $2}')"
    [[ -z "$rows_ref" ]] && rows_ref="$cnt_p"
    [[ -n "$cnt_p" && "$cnt_p" == "$rows_ref" ]] || gal_ok=0
    echo "$out_g" | awk -F'\t' '$1=="wsrep_cluster_size"&&$2=="3"{a=1} $1=="wsrep_cluster_status"&&$2=="Primary"{b=1} $1=="wsrep_local_state_comment"&&$2=="Synced"{c=1} $1=="wsrep_ready"&&$2=="ON"{d=1} END{exit !(a&&b&&c&&d)}' || gal_ok=0
  done
  if (( gal_ok == 1 )) && [[ "${rows_ref:-0}" -ge 1 ]]; then
    reg_ev "E-09" "09-mariadb-galera.txt" "PASS" "Galera 3/3 nodos operativos (wsrep=3/Primary/Synced/ON), MaxScale Ready y ${rows_ref} productos replicados"
  elif (( gal_ok == 1 )); then
    reg_ev "E-09" "09-mariadb-galera.txt" "PENDIENTE" "Clúster Galera sincronizado (wsrep=3), pero tabla catalog.products aún con 0 filas (falta seed)"
  else
    reg_ev "E-09" "09-mariadb-galera.txt" "ERROR" "Galera/MaxScale no válido (mdb=${mdb_r:-?}, maxscale=${mxs_r:-?}, nodos_op=${gal_n:-0}/3, filas=${rows_ref:-?})"
  fi
fi

# 8. MongoDB ReplicaSet
F10="$ETAPA_DIR/10-mongodb-replicaset.txt"
if ! kubectl -n catalog get mongodbcommunity reviews >/dev/null 2>&1; then
  cab "MongoDB ReplicaSet (reviews)" "mongodbcommunity/reviews ausente" "$F10"
  echo "PENDIENTE: mongodbcommunity/reviews aún no desplegado en catalog." >> "$F10"
  reg_ev "E-10" "10-mongodb-replicaset.txt" "PENDIENTE" "MongoDB ReplicaSet aún no desplegado en catalog"
else
  cab "MongoDB ReplicaSet (db.hello + rs.status en reviews-0..2)" "mongosh db.hello() y rs.status() en los 3 miembros" "$F10"
  kubectl -n catalog get mongodbcommunity/reviews,pods -l app=reviews-svc -o wide >> "$F10" 2>&1
  mpods_json="$(kubectl -n catalog get pods -l app=reviews-svc -o json 2>/dev/null || echo '{}')"
  mphase="$(kubectl -n catalog get mongodbcommunity reviews -o jsonpath='{.status.phase}' 2>/dev/null || echo '?')"
  pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.MONGO_PASSWORD}' 2>/dev/null | base64 -d || true)"
  hellos=""
  for p in reviews-0 reviews-1 reviews-2; do
    echo "== $p ==" >> "$F10"
    hj="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i "$p" -c mongod -- sh -c 'IFS= read -r PW; mongosh --quiet -u catalog -p "$PW" --authenticationDatabase admin --eval "const h=db.hello(); const p=db.getSiblingDB(\"catalog\").runCommand({ping:1}); JSON.stringify({setName:h.setName,isWritablePrimary:!!h.isWritablePrimary,secondary:!!h.secondary,hosts:(h.hosts||[]).length,badMembers:(h.hosts||[]).length===3?0:1,okPing:p.ok===1?1:0})"' 2>>"$F10" | tail -n 1 || true)"
    echo "$hj" >> "$F10"; hellos="${hellos}${hj}"$'\n'
  done
  unset pw
  IFS='|' read -r st_m det_m < <(printf '%s' "$hellos" | py_eval mongo "$op_csv" "$mpods_json" "$mphase")
  reg_ev "E-10" "10-mongodb-replicaset.txt" "${st_m:-ERROR}" "${det_m:-sin lectura}"
fi

# 9. Redis HA + Sentinel
F11="$ETAPA_DIR/11-redis-sentinel.txt"
if ! kubectl -n catalog get statefulset cache-node >/dev/null 2>&1; then
  cab "Redis HA + Sentinel" "statefulset/cache-node ausente" "$F11"
  echo "PENDIENTE: statefulset/cache-node aún no desplegado en catalog." >> "$F11"
  reg_ev "E-11" "11-redis-sentinel.txt" "PENDIENTE" "Redis HA + Sentinel aún no desplegado en catalog"
else
  cab "Redis HA + Sentinel (PING + INFO replication + sentinel master)" "redis-cli ping, info replication y sentinel master" "$F11"
  kubectl -n catalog get pods -l app.kubernetes.io/name=redis -o wide >> "$F11" 2>&1
  rpods_json="$(kubectl -n catalog get pods -l app.kubernetes.io/name=redis -o json 2>/dev/null || echo '{}')"
  pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.REDIS_PASSWORD}' 2>/dev/null | base64 -d || true)"
  pong="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i cache-node-0 -c redis -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli --raw -p 6379 ping' 2>>"$F11" | tr -d '\r\n' || true)"
  s_raw="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i cache-node-0 -c sentinel -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli --raw -p 26379 sentinel master cachemaster' 2>>"$F11" || true)"
  repl_ok="0"
  for rp in cache-node-0 cache-node-1 cache-node-2; do
    inf="$(printf '%s\n' "$pw" | kubectl -n catalog exec -i "$rp" -c redis -- sh -c 'IFS= read -r REDISCLI_AUTH; export REDISCLI_AUTH; redis-cli --raw -p 6379 info replication' 2>/dev/null | tr -d '\r' || true)"
    if echo "$inf" | grep -q "^role:master"; then
      repl_ok="$(echo "$inf" | awk -F: '$1=="connected_slaves"{print $2; exit}')"
      break
    fi
  done
  unset pw
  echo "PING=$pong connected_slaves=${repl_ok:-0}" >> "$F11"; echo "$s_raw" >> "$F11"
  IFS='|' read -r st_r det_r < <(printf '%s' "$s_raw" | py_eval redis "$op_csv" "$rpods_json" "$pong" "${repl_ok:-0}")
  reg_ev "E-11" "11-redis-sentinel.txt" "${st_r:-ERROR}" "${det_r:-sin lectura}"
fi

# 10. RabbitMQ Cluster
F12="$ETAPA_DIR/12-rabbitmq-cluster.txt"
if ! kubectl -n catalog get rabbitmqcluster broker >/dev/null 2>&1; then
  cab "RabbitMQ Cluster (3 réplicas Quorum)" "rabbitmqcluster/broker ausente" "$F12"
  echo "PENDIENTE: rabbitmqcluster/broker aún no desplegado en catalog." >> "$F12"
  reg_ev "E-12" "12-rabbitmq-cluster.txt" "PENDIENTE" "RabbitMQ Cluster aún no desplegado en catalog"
else
  cab "RabbitMQ Cluster (cluster_status + colas durables)" "rabbitmq-diagnostics cluster_status + list_queues" "$F12"
  kubectl -n catalog get rabbitmqcluster broker -o wide >> "$F12" 2>&1
  kubectl -n catalog get pods -l app.kubernetes.io/name=broker -o wide >> "$F12" 2>&1
  qpods_json="$(kubectl -n catalog get pods -l app.kubernetes.io/name=broker -o json 2>/dev/null || echo '{}')"
  all_ready="$(kubectl -n catalog get rabbitmqcluster broker -o jsonpath='{.status.conditions[?(@.type=="AllReplicasReady")].status}' 2>/dev/null || true)"
  cs_json="$(kubectl -n catalog exec broker-server-0 -c rabbitmq -- rabbitmq-diagnostics -q cluster_status --formatter json 2>>"$F12" || echo '{}')"
  q_list="$(kubectl -n catalog exec broker-server-0 -c rabbitmq -- rabbitmqctl -q list_queues name type durable messages 2>>"$F12" || true)"
  echo "$cs_json" >> "$F12"; echo >> "$F12"; echo "$q_list" >> "$F12"
  q_cnt="$(echo "$q_list" | awk '$3=="true"{c++} END{print c+0}')"
  IFS='|' read -r st_q det_q < <(printf '%s' "$cs_json" | py_eval rabbit "$op_csv" "$qpods_json" "$all_ready" "$q_cnt")
  reg_ev "E-12" "12-rabbitmq-cluster.txt" "${st_q:-ERROR}" "${det_q:-sin lectura}"
fi

# 11. Aplicación completa e idempotencia AMQP
F13="$ETAPA_DIR/13-aplicacion-e-idempotencia.txt"
if ! kubectl -n catalog get deploy api >/dev/null 2>&1; then
  cab "Aplicación Catálogo e Idempotencia AMQP" "deploy/api ausente" "$F13"
  echo "PENDIENTE: aplicación del catálogo aún no desplegada en catalog." >> "$F13"
  reg_ev "E-13" "13-aplicacion-e-idempotencia.txt" "PENDIENTE" "Aplicación web/api/worker/seed aún no desplegada en catalog"
else
  cab "Aplicación Catálogo en 3 nodos e Idempotencia AMQP" "kubectl get deploy,job,pods + scripts/k3s-review-test.sh" "$F13"
  kubectl -n catalog get deploy,job,pods,svc,ingress,pvc -o wide >> "$F13" 2>&1
  out_rev="$(env BASE_URL="$INGRESS_URL" LAB_VIP="$INGRESS_IP" CURL_CA_BUNDLE="$CA_FILE" bash "$ROOT/scripts/k3s-review-test.sh" 2>&1)"
  rc_rev=$?
  echo "k3s-review-test.sh (rc=$rc_rev): $out_rev" >> "$F13"
  app_json="$(kubectl -n catalog get deploy,job,pods -o json 2>/dev/null || echo '{}')"
  IFS='|' read -r st_app det_app < <(printf '%s' "$app_json" | py_eval app "$op_csv" "$rc_rev" "$out_rev")
  reg_ev "E-13" "13-aplicacion-e-idempotencia.txt" "${st_app:-ERROR}" "${det_app:-sin lectura}"
fi

# 12. Failover: exige TODOS los 6 escenarios + evidencia de acción real ejecutada + recuperación HTTPS
F14="$ETAPA_DIR/14-failover-sesion-actual.txt"
cab "Auditoría de los 6 escenarios de failover con evidencia de acción ejecutada" "results/resiliencia-* posteriores a SESION_INICIO_UTC=${SESION_INICIO_UTC}" "$F14"
res_glob="${RESILIENCIA_GLOB_DIR:-$ROOT/results}"
for cand in $(ls -1dt "$res_glob"/resiliencia-* 2>/dev/null || true); do
  for af in "$cand"/*-accion.json; do
    [[ -f "$af" ]] && { echo "=== $(basename "$cand")/$(basename "$af") ===" >> "$F14"; cat "$af" >> "$F14"; echo >> "$F14"; }
  done
done
IFS='|' read -r st_fo det_fo < <(py_eval failover "$res_glob" "$SESION_INICIO_UTC" "$SESION_INICIO_EPOCH_NS" "$op_csv" "$live_https_full" </dev/null)
echo "Dictamen failover: $st_fo — $det_fo" >> "$F14"
reg_ev "E-14" "14-failover-sesion-actual.txt" "${st_fo:-ERROR}" "${det_fo:-sin lectura}"

# 13. Persistencia PVC en 3 nodos y respaldos no vacíos verificados con SHA-256
F15="$ETAPA_DIR/15-persistencia-y-respaldos.txt"
cab "Persistencia PVC en 3 nodos y respaldos verificados" "kubectl get pvc,pv + galera-verificar-respaldos.sh + respaldo lógico íntegro" "$F15"
{ kubectl get sc; echo; kubectl -n catalog get pvc -o wide 2>&1 || true; echo; bash "$ROOT/scripts/galera-verificar-respaldos.sh"; } >> "$F15" 2>&1
rc_gal_bak=$?
bak_sesion=""
for b in $(ls -1dt "${BACKUPS_GLOB_DIR:-$ROOT/backups}"/k3s-* 2>/dev/null || true); do
  bm_us="$(python3 -c 'import os,sys; print(int(os.stat(sys.argv[1]).st_mtime_ns//1000))' "$b" 2>/dev/null || echo 0)"
  if (( bm_us >= SESION_INICIO_EPOCH_NS )) && [[ -s "$b/SHA256SUMS" ]]; then bak_sesion="$b"; break; fi
done
pvc_info="$(kubectl -n catalog get pvc -o json 2>/dev/null | python3 -c 'import json,sys; op=set(x for x in sys.argv[1].split(",") if x); items=json.load(sys.stdin).get("items",[]); b=[i for i in items if i.get("status",{}).get("phase")=="Bound"]; nb=[i for i in items if i.get("status",{}).get("phase")!="Bound"]; nds={i.get("metadata",{}).get("annotations",{}).get("volume.kubernetes.io/selected-node","") for i in b}; nds={x for x in nds if x in op}; print(f"{len(b)}|{len(nb)}|{len(nds)}")' "$op_csv")"
IFS='|' read -r pvc_bound pvc_nonbound pvc_nodes <<<"${pvc_info:-0|0|0}"
rc_lbak=99; bak_int_st="PENDIENTE"
if [[ -n "$bak_sesion" ]]; then
  echo "=== Respaldo lógico de esta sesión: $(basename "$bak_sesion") ===" >> "$F15"
  (cd "$bak_sesion" && sha256sum -c SHA256SUMS) >> "$F15" 2>&1
  rc_lbak=$?
  IFS='|' read -r bak_int_st bak_int_det < <(py_eval backup "$bak_sesion" </dev/null)
  echo "$bak_int_st: $bak_int_det" >> "$F15"
else
  echo "PENDIENTE: sin respaldo lógico backups/k3s-* en esta sesión." >> "$F15"
fi
if (( rc_gal_bak != 0 || pvc_nonbound > 0 || (rc_lbak != 99 && rc_lbak != 0) )) || [[ "$bak_int_st" == "ERROR" ]]; then
  reg_ev "E-15" "15-persistencia-y-respaldos.txt" "ERROR" "Fallo en respaldos o PVCs (galera_rc=${rc_gal_bak}, non_bound=${pvc_nonbound}, sha_rc=${rc_lbak}, integridad=${bak_int_st})"
elif (( n_op >= 3 && pvc_bound >= 12 && pvc_nodes >= 3 && rc_lbak == 0 )) && [[ "$bak_int_st" == "OK" ]]; then
  reg_ev "E-15" "15-persistencia-y-respaldos.txt" "PASS" "${pvc_bound} PVCs Bound en los 3 nodos operativos + respaldos Galera OK + respaldo lógico íntegro"
else
  reg_ev "E-15" "15-persistencia-y-respaldos.txt" "PENDIENTE" "Respaldos Galera OK; PVCs Bound=${pvc_bound}/12 en ${pvc_nodes}/3 nodos, respaldo de sesión=${bak_int_st}"
fi

# 14. Evidencias de cliente Windows 11 PowerShell (Daniela)
F16="$ETAPA_DIR/16-cliente-windows-daniela.txt"
WIN_DIR="$SESION_DIR/windows-daniela-${RUN_ID}"
[[ -n "${WIN_EVIDENCIAS_DIR:-}" && -d "${WIN_EVIDENCIAS_DIR}" ]] && { mkdir "$WIN_DIR"; cp -rn "${WIN_EVIDENCIAS_DIR}"/. "$WIN_DIR"/; }
cab "Pruebas HTTPS desde Windows PowerShell (Probar-Catalogo.ps1)" "resumen.txt + mediciones.csv en $WIN_DIR" "$F16"
for rf in "$WIN_DIR"/resumen.txt "$WIN_DIR"/*/resumen.txt; do [[ -f "$rf" ]] && { echo "=== $rf ===" >> "$F16"; cat "$rf" >> "$F16"; }; done
IFS='|' read -r st_win det_win < <(py_eval win "$WIN_DIR" </dev/null)
if [[ "$st_win" == "PASS" ]] && (( n_op < 3 )); then st_win="PENDIENTE"; det_win="${det_win} (requiere 3 nodos operativos con laptop de Daniela)"; fi
echo "$st_win: $det_win" >> "$F16"
reg_ev "E-16" "16-cliente-windows-daniela.txt" "${st_win:-ERROR}" "${det_win:-sin lectura}"

# 15. Métricas finales y capturas PNG reales
F17="$ETAPA_DIR/17-recursos-y-eventos.txt"
cab "Métricas finales de nodos/pods y eventos Warning" "kubectl top nodes/pods + events Warning" "$F17"
{ kubectl top nodes 2>&1 || true; echo; kubectl top pods -A --sort-by=memory 2>&1 | head -40 || true; echo; kubectl get events -A --field-selector type=Warning --sort-by=.lastTimestamp 2>&1 | tail -25 || true; } >> "$F17"
reg_ev "E-17" "17-recursos-y-eventos.txt" "INFO" "Métricas y eventos finales registrados"

png_cnt="$(find "$CAPT_DIR" "$WIN_DIR" -maxdepth 3 -type f -iname '*.png' -size +1024c 2>/dev/null | wc -l)"
if (( png_cnt > 0 )); then reg_ev "PNG-Sesion" "../capturas/*.png" "PASS" "${png_cnt} captura(s) PNG reales no vacías en la sesión"
else reg_ev "PNG-Sesion" "../capturas/" "PENDIENTE_PNG" "0 PNG en esta sesión; capturar desde interfaz gráfica Windows/Ubuntu"; fi

{
  printf '# Registro Verificado de Evidencias — Sesión Presencial\n\n- **Sesión:** `%s` (inicio UTC: `%s`)\n- **Etapa única:** `%s` · **Equipo:** `%s`\n- **Nodos operativos:** `%s/%s` · **Ingreso HTTPS:** `%s`\n\n| Código | Archivo | Estado Verificado | Comprobación Semántica |\n|---|---|---|---|\n' "$(basename "$SESION_DIR")" "$SESION_INICIO_UTC" "$(basename "$ETAPA_DIR")" "$(hostname)" "$n_op" "$n_total" "$INGRESS_MODO"
  printf '%s\n' "${REGISTRO[@]}"
} > "$INDICE"
printf '%s\t%s\t%s\n' "$STAMP_UTC" "$MODO" "$INDICE" >> "$SESION_DIR/HISTORIAL-ETAPAS.log"

if grep -rInE 'BEGIN (RSA |EC |OPENSSH |PRIVATE )?KEY|MARIADB_ROOT_PASSWORD=[^$]|MONGO_PASSWORD=[^$]|REDIS_PASSWORD=[^$]|K10[0-9a-f]{50,}|https?://[^/[:space:]]+:[^/@[:space:]]+@|\$2[aby]\$[0-9]{2}\$' "$ETAPA_DIR" >/dev/null 2>&1; then
  echo "ERROR CRÍTICO: patrón sensible detectado en $ETAPA_DIR; revisar antes de compartir." >&2
  exit 1
fi
echo "Recolección '${MODO}' completada sin sobrescribir archivos. Índice: $INDICE"
