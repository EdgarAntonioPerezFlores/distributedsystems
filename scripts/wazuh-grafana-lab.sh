#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 0 ]] || { echo 'Uso: bash scripts/wazuh-grafana-lab.sh' >&2; exit 2; }
: "${KUBECONFIG:?Indica explícitamente el kubeconfig con Grafana y Loki}"
cd "$(dirname "$0")/.."
umask 077
work=$(mktemp -d)
forward=
cleanup() {
  if [[ -n "$forward" ]]; then kill "$forward" 2>/dev/null || true; fi
  rm -rf -- "$work"
}
trap cleanup EXIT
kubectl -n observability port-forward --address 127.0.0.1 deployment/lgtm :3000 :3100 >"$work/forward.log" 2>&1 &
forward=$!
for attempt in {1..15}; do
  grafana=$(sed -nE 's/^Forwarding from 127\.0\.0\.1:([0-9]+) -> 3000$/\1/p' "$work/forward.log")
  loki=$(sed -nE 's/^Forwarding from 127\.0\.0\.1:([0-9]+) -> 3100$/\1/p' "$work/forward.log")
  [[ -z "$grafana" || -z "$loki" ]] || break
  sleep 1
done
[[ -n "$grafana" && -n "$loki" ]] || { cat "$work/forward.log" >&2; exit 1; }
bash scripts/wazuh-webhook-lab.sh "http://127.0.0.1:$loki" | tee "$work/alert.log"
alert=$(sed -nE 's/^Wazuh alert ([0-9]+\.[0-9]+), rule 100101, level 8$/\1/p' "$work/alert.log")
[[ "$alert" =~ ^[0-9]+[.][0-9]+$ ]]
python3 - "$grafana" "$alert" <<'PY'
import json
import sys
import time
from urllib.parse import urlencode
from urllib.request import urlopen

port, alert_id = sys.argv[1:]
path = f"http://127.0.0.1:{port}/api/datasources/proxy/uid/loki/loki/api/v1/query_range"
query = '{job="wazuh",environment="catalog-webhook-lab"} |= "' + alert_id + '"'
start = time.time_ns() - 180 * 10**9

for attempt in range(10):
    params = urlencode({"query": query, "start": start, "end": time.time_ns(), "limit": 20})
    with urlopen(f"{path}?{params}", timeout=6) as response:
        data = json.load(response)
    count = sum(
        1 for stream in data["data"]["result"] for _, line in stream["values"]
        if (event := json.loads(line))["id"] == alert_id and event["rule"]["id"] == "100101"
    )
    if count:
        assert count == 1, count
        print(f"Grafana datasource loki HTTP 200: 1 alerta Wazuh {alert_id}, regla 100101")
        break
    time.sleep(2)
else:
    sys.exit("Grafana no devolvió la alerta Wazuh con el ID observado en el receptor")
PY
