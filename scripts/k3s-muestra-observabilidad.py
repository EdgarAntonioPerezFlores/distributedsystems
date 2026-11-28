#!/usr/bin/env python3
"""Envía una muestra acotada de métricas reales al gateway por un túnel local."""
import argparse
import json
import subprocess
import time
from urllib.request import Request, urlopen

APP_READ = """
import mysql from 'mysql2/promise';
import Redis from 'ioredis';
import {mysqlOptions} from './db.js';
const sql=await mysql.createConnection(mysqlOptions(process.env.DB_HOST));
const [rows]=await sql.query(
  "SHOW GLOBAL STATUS WHERE Variable_name IN ('wsrep_cluster_size','wsrep_cluster_status','wsrep_local_state_comment')");
await sql.end();
const cache=new Redis({
  name:process.env.REDIS_MASTER_NAME,
  sentinels:process.env.REDIS_SENTINELS.split(',').map(s=>{
    const [host,port]=s.split(':');return {host,port:Number(port)};
  }),
  password:process.env.REDIS_PASSWORD,sentinelPassword:process.env.REDIS_PASSWORD,
  retryStrategy:()=>null,sentinelRetryStrategy:()=>null,commandTimeout:2500,
});
cache.on('error',()=>{});
try {
  const info=await cache.info('stats');
  const stats=Object.fromEntries(info.split(/\\r?\\n/).filter(line=>line.startsWith('keyspace_'))
    .map(line=>{const [key,val]=line.split(':');return [key,Number(val)];}));
  console.log(JSON.stringify({stats,wsrep:Object.fromEntries(rows.map(x=>[x.Variable_name,x.Value]))}));
} finally {cache.disconnect();}
"""


def kube(*args, data=None):
    cmd = ["kubectl", "--request-timeout=8s", *args]
    return subprocess.run(cmd, input=data, check=True, capture_output=True, text=True,
                          timeout=16).stdout


def cpu_in_millicores(value):
    return float(value[:-1]) if value.endswith("m") else 1000 * float(value)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=19418, help="puerto local de OTLP HTTP")
    parser.add_argument("--node", default="catalog-server-1", help="nodo con una réplica lista de API")
    args = parser.parse_args()
    timestamp = str(time.time_ns())
    metrics = {}

    def gauge(name, value, **labels):
        metrics.setdefault("catalog_lab_" + name, []).append({
            "timeUnixNano": timestamp, "asDouble": value,
            "attributes": [{"key": tag, "value": {"stringValue": label}}
                           for tag, label in labels.items()],
        })

    api_pods = json.loads(kube("-n", "catalog", "get", "pods", "-l", "app=api",
                               "--field-selector", f"spec.nodeName={args.node}", "-o", "json"))["items"]
    api = next((pod["metadata"]["name"] for pod in api_pods
                if any(c["type"] == "Ready" and c["status"] == "True"
                       for c in pod["status"].get("conditions", []))), None)
    if not api:
        raise SystemExit("No hay una réplica lista de API en el nodo seleccionado")
    app = json.loads(kube("-n", "catalog", "exec", "-i", api, "--",
                          "node", "--input-type=module", data=APP_READ))
    hits = app["stats"]["keyspace_hits"]
    misses = app["stats"]["keyspace_misses"]
    if hits + misses:
        gauge("redis_hit_percent", 100 * hits / (hits + misses))
    wsrep = app["wsrep"]
    gauge("galera_members", int(wsrep["wsrep_cluster_size"]))
    gauge("galera_synced", int(wsrep["wsrep_cluster_status"] == "Primary"
                               and wsrep["wsrep_local_state_comment"] == "Synced"))
    for line in kube("top", "nodes", "--no-headers").splitlines():
        name, _, cpu, _, memory = line.split()
        if cpu.endswith("%") and memory.endswith("%"):
            gauge("node_cpu_percent", int(cpu[:-1]), node=name)
            gauge("node_memory_percent", int(memory[:-1]), node=name)
    # Agrupa por carga estable para evitar una serie nueva con cada réplica recreada.
    pods = json.loads(kube("-n", "catalog", "get", "pods", "-o", "json"))["items"]
    owners = {}
    for pod in pods:
        parent = next((owner for owner in pod["metadata"].get("ownerReferences", [])
                       if owner.get("controller")), None)
        if not parent or parent["kind"] not in {"ReplicaSet", "StatefulSet"}:
            continue
        name = parent["name"].rsplit("-", 1)[0] if parent["kind"] == "ReplicaSet" else parent["name"]
        cpu_limits = [c["resources"]["limits"]["cpu"] for c in pod["spec"]["containers"]
                      if c.get("resources", {}).get("limits", {}).get("cpu")]
        if len(cpu_limits) == len(pod["spec"]["containers"]):
            owners[pod["metadata"]["name"]] = (name, sum(map(cpu_in_millicores, cpu_limits)))
    cpu_percent = {}
    for line in kube("-n", "catalog", "top", "pods", "--no-headers").splitlines():
        pod, cpu, _ = line.split()
        if pod in owners:
            name, maximum = owners[pod]
            if maximum > 0:
                cpu_percent[name] = max(cpu_percent.get(name, 0), 100 * cpu_in_millicores(cpu) / maximum)
    for name, percent in sorted(cpu_percent.items()):
        gauge("workload_cpu_max_percent", percent, workload=name)

    payload = {"resourceMetrics": [{"resource": {"attributes": [
        {"key": "service.name", "value": {"stringValue": "catalog-health-sampler"}}
    ]}, "scopeMetrics": [{"metrics": [{"name": name, "gauge": {"dataPoints": points}}
                                       for name, points in metrics.items()]}]}]}
    req = Request(f"http://127.0.0.1:{args.port}/v1/metrics", json.dumps(payload).encode(),
                  headers={"Content-Type": "application/json"})
    with urlopen(req, timeout=8) as response:
        reply = json.load(response)
        if int(reply.get("partialSuccess", {}).get("rejectedDataPoints", 0)):
            raise RuntimeError("El gateway rechazó parte de la muestra")
    for name, points in sorted(metrics.items()):
        print(f"{name}: {len(points)} series, muestra real")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(f"Falló una consulta de kubectl (exit {error.returncode})") from None
    except subprocess.TimeoutExpired:
        raise SystemExit("Una consulta de kubectl superó el tiempo de espera") from None
