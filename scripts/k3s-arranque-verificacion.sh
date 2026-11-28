#!/usr/bin/env bash
# Comprueba la instalación existente sin modificar el clúster.
set -eu
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/catalog-dev}"
export PATH="$HOME/.local/bin:$PATH"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec python3 - "$root" "$@" <<'PY'
import argparse
import base64
import ipaddress
import json
import os
from pathlib import Path
import subprocess
import tempfile

parser = argparse.ArgumentParser(description="Verificación de entrega desde el servidor K3s")
parser.add_argument("root", type=Path, help=argparse.SUPPRESS)
parser.add_argument("--nodeport", action="store_true", help="prueba solo la ruta alternativa HTTPS")
args = parser.parse_args()
failed = False


def report(ok, label, detail="", *, warning=False):
    global failed
    failed |= not ok and not warning
    print(f"{'PASS' if ok else 'WARN' if warning else 'FAIL'} {label} {detail}".rstrip())


def run(command):
    return subprocess.run(command, capture_output=True, text=True, timeout=20, check=True).stdout


def kube(*command):
    return run(["kubectl", "--request-timeout=8s", *command])


def resources(*command):
    return json.loads(kube(*command, "-o", "json"))


def https(address, port, ca):
    hostname = "catalog.lab.test"
    common = ["curl", "--disable", "--fail", "--silent", "--show-error", "--max-time", "5",
              "--noproxy", hostname, "--cacert", str(ca),
              "--resolve", f"{hostname}:{port}:{address}"]
    base = f"https://{hostname}:{port}"
    if "<html" not in run([*common, base + "/"]).lower():
        raise ValueError("la portada no devolvió HTML")
    health = json.loads(run([*common, base + "/api/health/deep"]))
    if any(health.get(key) is not True for key in ("sql", "mongo", "cache")):
        raise ValueError("SQL, MongoDB o Redis sin confirmar")
    products = json.loads(run([*common, base + "/api/products/cheapest"]))
    if not isinstance(products, list) or not products:
        raise ValueError("la consulta de productos no devolvió una lista con datos")
    return len(products)


try:
    nodes = {n["metadata"]["name"]: n["status"] for n in resources("get", "nodes")["items"]}
    names = {"catalog-server-1", "k3s-agent-edgar", "catalog-agent-daniela"}
    ready = {name for name, status in nodes.items() if any(
        cond["type"] == "Ready" and cond["status"] == "True" for cond in status["conditions"]
    )}
    report(names <= ready, "Nodos", f"{len(ready & names)}/3 Ready")
    server_ip = next((a["address"] for a in nodes.get("catalog-server-1", {}).get(
        "addresses", []) if a["type"] == "InternalIP"), "")
    addresses = json.loads(run(["ip", "-j", "-4", "addr", "show", "up"]))
    iface = os.environ.get("LAN_IFACE")
    local = next((ipaddress.ip_interface(f'{a["local"]}/{a["prefixlen"]}')
                  for link in addresses if not iface or link["ifname"] == iface
                  for a in link.get("addr_info", []) if a["local"] == server_ip), None)
    report(local is not None, "IP del servidor", server_ip or "InternalIP sin confirmar")

    for ns, expected in {
        "catalog": {"web": 3, "api": 3, "worker": 1, "galera": 3, "sql-proxy": 2,
                    "reviews": 3, "cache-node": 3, "broker-server": 3},
        "flux-system": {"source-controller": 1, "kustomize-controller": 1,
                        "helm-controller": 1, "notification-controller": 1},
        "kube-system": {"traefik": 1},
        "metallb-system": {"metallb-controller": 1, "metallb-speaker": None},
    }.items():
        workloads = {w["metadata"]["name"]: w for w in
                     resources("-n", ns, "get", "deploy,sts,ds")["items"]}
        for name, replicas in expected.items():
            workload = workloads.get(name, {})
            status = workload.get("status", {})
            count = status.get("numberReady" if workload.get("kind") == "DaemonSet"
                               else "readyReplicas", 0)
            if replicas is None:
                replicas = status.get("desiredNumberScheduled", 0)
            report(replicas > 0 and count == replicas, f"{ns}/{name}", f"{count}/{replicas} Ready")

    claims = resources("-n", "catalog", "get", "pvc")["items"]
    bound = sum(c["status"].get("phase") == "Bound" and bool(c["spec"].get("volumeName"))
                for c in claims)
    report(bound == len(claims) == 20, "PVC del catálogo", f"{bound}/{len(claims)} Bound")

    try:
        galera = kube("-n", "catalog", "exec", "galera-0", "-c", "mariadb", "--", "sh", "-c",
                      'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -uroot -N -e '
                      '"SHOW STATUS WHERE Variable_name IN (\'wsrep_cluster_size\',\'wsrep_cluster_status\','
                      '\'wsrep_local_state_comment\')"')
        state = dict(line.split("\t", 1) for line in galera.splitlines())
        report(state == {"wsrep_cluster_size": "3", "wsrep_cluster_status": "Primary",
                         "wsrep_local_state_comment": "Synced"}, "Galera",
               " ".join(state.values()))
    except (subprocess.SubprocessError, ValueError):
        report(False, "Galera", "consulta wsrep fallida")
    try:
        kube("-n", "catalog", "exec", "broker-server-0", "-c", "rabbitmq", "--",
             "rabbitmq-diagnostics", "-q", "check_running")
        report(True, "RabbitMQ", "check_running")
    except subprocess.SubprocessError:
        report(False, "RabbitMQ", "check_running falló")

    traefik = resources("-n", "kube-system", "get", "svc", "traefik")
    vip = os.environ.get("LAB_VIP") or next(
        (entry.get("ip") for entry in traefik.get("status", {}).get("loadBalancer", {}).get("ingress", [])
         if entry.get("ip")), "")
    port = next((p.get("nodePort") for p in traefik["spec"]["ports"] if p["port"] == 443), None)
    print(f"Windows  VIP={vip or 'sin asignar'}  NodePort={server_ip or '?'}:{port or '?'}")
    with tempfile.TemporaryDirectory(prefix="catalog-ca-") as temporary:
        setting = os.environ.get("CURL_CA_BUNDLE")
        candidates = [Path(setting)] if setting else [Path("/tmp/lab-ca.crt"),
                                                       args.root / "results/lab-ca.crt"]
        ca = next((path for path in candidates if path.is_file() and path.stat().st_size), None)
        if setting and ca is None:
            raise ValueError("CURL_CA_BUNDLE no apunta a un certificado legible")
        if ca is None:
            ca = Path(temporary) / "lab-ca.crt"
            ca.write_bytes(base64.b64decode(kube("-n", "cert-manager", "get", "secret",
                                                "lab-ca-key-pair", "-o",
                                                "jsonpath={.data.tls\\.crt}"), validate=True))
        endpoints = []
        if not args.nodeport:
            endpoints.append(("VIP", vip, 443))
        endpoints.append(("NodePort", server_ip if local else "", port))
        for label, address, target_port in endpoints:
            try:
                if not address or not target_port:
                    raise ValueError("ruta sin asignar")
                count = https(str(ipaddress.IPv4Address(address)), target_port, ca)
                report(True, f"HTTPS {label}", f"portada, SQL/MongoDB/Redis y {count} productos")
                break
            except (subprocess.SubprocessError, ValueError) as error:
                detail = error.stderr.strip() if isinstance(error, subprocess.CalledProcessError) else str(error)
                report(False, f"HTTPS {label}", detail, warning=label == "VIP")
except subprocess.CalledProcessError as error:
    report(False, "Consulta de arranque", error.stderr.strip())
except (subprocess.SubprocessError, OSError, KeyError, ValueError) as error:
    report(False, "Consulta de arranque", str(error))

print("ARRANQUE: FAIL" if failed else "ARRANQUE: OK")
raise SystemExit(int(failed))
PY
