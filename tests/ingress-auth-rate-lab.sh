#!/usr/bin/env bash
# Solo se ejecuta en un clúster desechable de CI. No utilizar contra catalog.
set -euo pipefail
[[ "${ISOLATED_RUNNER:-}" == "yes" ]] || {
  echo "Requiere ISOLATED_RUNNER=yes en un clúster desechable" >&2; exit 2;
}
kubectl create ns catalog
kubectl -n catalog create deployment whoami --image=traefik/whoami:v1.11.0 --port=80
kubectl -n catalog expose deployment whoami --port=80 --target-port=80
kubectl -n catalog rollout status deploy/whoami --timeout=240s
# Contraseña efímera exclusiva del runner.
htpasswd -nbB -C 4 test-user test-password > /tmp/catalog-users-ci
kubectl -n catalog create secret generic catalog-writers --from-file=users=/tmp/catalog-users-ci
rm -f /tmp/catalog-users-ci
python3 - <<'PY' | kubectl -n catalog apply -f -
import yaml
from pathlib import Path

docs = list(yaml.safe_load_all(Path("deploy/base/access.yaml").read_text()))
selected = []
for obj in docs:
    if obj["kind"] == "Middleware" and obj["metadata"]["name"] in {"throttle", "writer-auth"}:
        if obj["metadata"]["name"] == "throttle":
            # Threshold deliberately reduced ONLY for this isolated lab.
            assert obj["spec"]["rateLimit"] == {"average": 1000, "burst": 2000}
            obj["spec"]["rateLimit"] = {"average": 1, "burst": 1}
        selected.append(obj)
    elif obj["kind"] == "IngressRoute" and obj["metadata"]["name"] == "catalog-writes":
        obj["spec"]["entryPoints"] = ["web"]
        obj["spec"].pop("tls", None)
        obj["spec"]["routes"][0]["services"] = [{"name": "whoami", "port": 80}]
        selected.append(obj)
assert len(selected) == 3
print(yaml.safe_dump_all(selected))
PY
url="http://catalog.lab.test:18080/api/health"
common=(--noproxy '*' --silent --show-error --max-time 5 --resolve 'catalog.lab.test:18080:127.0.0.1' -o /dev/null -w '%{http_code}' -X POST)
status=""
for _ in $(seq 1 40); do
  status=$(curl "${common[@]}" "$url" || true)
  [[ "$status" == 401 ]] && break
  sleep 2
done
[[ "$status" == 401 ]] || { echo "Auth esperaba 401; obtuvo $status" >&2; exit 1; }
sleep 2
status=$(curl "${common[@]}" --user test-user:test-password "$url")
[[ "$status" == 200 ]] || { echo "Auth válida esperaba 200; obtuvo $status" >&2; exit 1; }
throttled=0
for _ in $(seq 1 10); do
  status=$(curl "${common[@]}" --user test-user:test-password "$url")
  if [[ "$status" == 429 ]]; then throttled=1; break; fi
done
[[ "$throttled" == 1 ]] || { echo "No se observó HTTP 429" >&2; exit 1; }
echo 'PASS: Traefik 401 sin credenciales, 200 autenticado y 429 por límite en clúster aislado'
