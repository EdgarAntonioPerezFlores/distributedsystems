#!/usr/bin/env python3
"""Lecturas de la VM sistemas. Guarda resúmenes sin documentos ni credenciales."""
import datetime as dt
import hashlib
import json
import pathlib
import subprocess
import tempfile

def read(*args):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=25).stdout

def container(service, *cmd):
    return read("docker", "exec", "distributed-ha-lab-" + service + "-1", *cmd)

def redis(service, *args):
    return container(service, "sh", "-ec", 'REDISCLI_AUTH="$REDIS_PASSWORD" exec redis-cli --raw "$@"', "sh", *args).strip()

def measure_galera():
    states = {}
    expected = {"wsrep_cluster_status": "Primary", "wsrep_cluster_size": "3",
                "wsrep_local_state_comment": "Synced", "wsrep_ready": "ON", "wsrep_connected": "ON"}
    for n in range(1, 4):
        name = "galera" + str(n)
        lines = container(name, "sh", "-ec", 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb -h127.0.0.1 -uroot -NB -e "SHOW GLOBAL STATUS; SELECT COUNT(*) FROM store.products"').decode().splitlines()
        pairs = dict(line.split("\t", 1) for line in lines if "\t" in line)
        states[name] = {key: pairs.get(key) for key in [*expected, "wsrep_cluster_state_uuid"]}
        states[name]["filas"] = int(lines[-1])
    return {"muestra": states, "coincide_con_respaldo": all(all(s[k] == v for k, v in expected.items()) and s["filas"] == 12 and s["wsrep_cluster_state_uuid"] == "ae06cb5a-d142-11f1-856b-9aa9bd0e24f4" for s in states.values())}

def measure_mongo():
    primary = next("mongo"+str(n) for n in range(1, 4) if container("mongo"+str(n), "mongosh", "--quiet", "--eval", "print(db.hello().isWritablePrimary)").strip() == b"true")
    auth = 'const a=db.getSiblingDB("admin").auth(process.env.MONGO_INITDB_ROOT_USERNAME,process.env.MONGO_INITDB_ROOT_PASSWORD);if(!(a===1||a===true||a.ok===1))quit(2);'
    docs = container(primary, "mongosh", "--quiet", "--eval", auth+'db.getSiblingDB("store_reviews").product_reviews.find().sort({_id:1}).forEach(x=>print(EJSON.stringify(x,null,0,{relaxed:false})))')
    reference = (back/"validacion-monitor-mongo-jyHxReWc"/"restaurado.privado").read_bytes()
    members = container(primary, "mongosh", "--quiet", "--eval", auth+'print(JSON.stringify(rs.status().members.map(m=>[m.name,m.stateStr,m.health])))')
    return {"miembros": json.loads(members), "documentos": len(docs.splitlines()), "identicos_al_ensayo": docs == reference}

def measure_redis():
    nodes = {}
    key = "store:products:cheapest"
    for n in range(1, 4):
        name = "redis"+str(n)
        info = dict(x.split(":", 1) for x in redis(name, "INFO","replication").decode().splitlines() if ":" in x)
        # Una lectura atómica distingue clave ausente de valor vacío.
        value = container(name, "sh", "-ec", 'REDISCLI_AUTH="$REDIS_PASSWORD" exec redis-cli --json GET "$1"', "sh", key)
        decoded = json.loads(value)
        nodes[name] = {"rol": info.get("role"), "enlace": info.get("master_link_status"), "claves_db0": int(redis(name, "DBSIZE")), "sha256_valor": None if decoded is None else hashlib.sha256(decoded.encode()).hexdigest(), "sentinel": redis("sentinel"+str(n), "-p","26379","SENTINEL","CKQUORUM","cachemaster").decode()}
    hashes = {v["sha256_valor"] for v in nodes.values()}
    return {"nodos":nodes, "misma_clave_presente": len(hashes)==1 and None not in hashes, "clave":key}

back = pathlib.Path.home()/"distributedsystems"/"backups"
out = pathlib.Path(tempfile.mkdtemp(prefix="preflight-k3s-", dir=back))
result = {"fecha":dt.datetime.now().astimezone().isoformat()}
for name, probe in {"galera":measure_galera, "mongo":measure_mongo, "redis":measure_redis,
                    "docker_stats":lambda:read("docker","stats","--no-stream","--format","{{.Name}} {{.CPUPerc}} {{.MemUsage}}").decode().splitlines(),
                    "docker_disco":lambda:read("docker","system","df").decode().splitlines(),
                    "rutas":lambda:read("ip","-4","route").decode().splitlines()}.items():
    try:
        result[name] = probe()
    except Exception as error:
        result[name] = {"error":type(error).__name__, "codigo":getattr(error,"returncode",None)}
(out/"resultado.json").write_text(json.dumps(result, ensure_ascii=False, indent=2)+"\n")
print(out/"resultado.json")
