#!/usr/bin/env bash
set -euo pipefail
case $# in
  0) ;;
  1) [[ "$1" =~ ^http://127[.]0[.]0[.]1:[0-9]+$ ]] || exit 2 ;;
  *) echo "Uso: bash scripts/wazuh-webhook-lab.sh [http://127.0.0.1:PUERTO-LOKI]" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."
image=wazuh/wazuh-manager:4.14.11
lab="catalog-wazuh-webhook-$$"
docker image inspect "$image" >/dev/null
docker run -d --pull never --name "$lab" --network none --memory 768m --cpus 0.75 \
  --entrypoint /bin/sleep "$image" infinity >/dev/null
trap 'docker rm -fv "$lab" >/dev/null' EXIT
docker exec "$lab" /bin/bash -c 'bash /etc/cont-init.d/0-wazuh-init >/tmp/catalog-wazuh-init.log 2>&1 || { tail -20 /tmp/catalog-wazuh-init.log >&2; exit 1; }'
docker cp deploy/platform/wazuh/integrations/custom-catalog-webhook "$lab:/var/ossec/integrations/"
if [[ -n "${CATALOG_AUDIT_EVENT_FILE:-}" ]]; then
  docker cp "$CATALOG_AUDIT_EVENT_FILE" "$lab:/tmp/k3s-audit-projection.json"
fi
docker exec -i "$lab" /bin/bash -s <<'INNER'
set -euo pipefail
ossec=/var/ossec
cd "$ossec"
py=$ossec/framework/python/bin/python3
chown root:wazuh "$ossec/integrations/custom-catalog-webhook"
chmod 750 "$ossec/integrations/custom-catalog-webhook"
install -m 0640 -o root -g wazuh /dev/null /var/log/catalog-webhook-lab.jsonl
cat > "$ossec/etc/rules/catalog_webhook_lab.xml" <<'XML'
<group name="catalog_webhook_lab,">
  <rule id="100101" level="8">
    <decoded_as>json</decoded_as>
    <field name="catalog_event" type="pcre2">^webhook-check$</field>
    <description>Catalog Wazuh webhook validation</description>
  </rule>
  <rule id="100102" level="6">
    <decoded_as>json</decoded_as>
    <field name="kind" type="pcre2">^Event$</field>
    <field name="verb" type="pcre2">^patch$</field>
    <field name="objectRef.namespace" type="pcre2">^oidc-lab$</field>
    <field name="user.username" type="pcre2">^oidc:writer$</field>
    <description>K3s lab API change recorded in audit log</description>
  </rule>
</group>
XML
chown root:wazuh "$ossec/etc/rules/catalog_webhook_lab.xml"
chmod 640 "$ossec/etc/rules/catalog_webhook_lab.xml"
"$py" - <<'PY'
from pathlib import Path
config = Path("/var/ossec/etc/ossec.conf")
text = config.read_text()
config.write_text(text.replace("<ossec_config>", """<ossec_config>
  <integration>
    <name>custom-catalog-webhook</name>
    <hook_url>http://127.0.0.1:18880/alerts</hook_url>
    <rule_id>100101</rule_id>
    <alert_format>json</alert_format>
  </integration>
  <localfile>
    <log_format>json</log_format>
    <location>/var/log/catalog-webhook-lab.jsonl</location>
  </localfile>
  <active-response>
    <disabled>yes</disabled>
  </active-response>""", 1))
PY
cat >/tmp/catalog-webhook-receiver.py <<'PY'
from http.server import BaseHTTPRequestHandler, HTTPServer
import json

class Receiver(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/alerts":
            self.send_error(404)
            return
        alert = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if set(alert) != {"id", "rule", "timestamp"} or alert["rule"]["id"] != "100101":
            self.send_error(400)
            return
        with open("/tmp/catalog-webhook-received.jsonl", "a", encoding="utf-8") as output:
            output.write(json.dumps(alert) + "\n")
        self.send_response(204)
        self.end_headers()

HTTPServer(("127.0.0.1", 18880), Receiver).serve_forever()
PY
"$py" /tmp/catalog-webhook-receiver.py >/tmp/catalog-webhook-http.log 2>&1 &
"$ossec/bin/wazuh-integratord" -t
"$ossec/bin/wazuh-analysisd" -t
if ! "$ossec/bin/wazuh-control" start >/tmp/catalog-webhook-start.log 2>&1; then
  tail -15 /tmp/catalog-webhook-start.log >&2
  exit 1
fi
printf '%s\n' '{"catalog_event":"other"}' '{"catalog_event":"webhook-check"}' >> /var/log/catalog-webhook-lab.jsonl
for attempt in {1..40}; do
  [[ -s /tmp/catalog-webhook-received.jsonl ]] && break
  sleep 1
done
if [[ ! -s /tmp/catalog-webhook-received.jsonl ]]; then
  tail -20 "$ossec/logs/ossec.log" >&2
  tail -5 /tmp/catalog-webhook-http.log >&2
  exit 1
fi
"$py" - <<'PY'
import json
from pathlib import Path
received = [json.loads(line) for line in Path("/tmp/catalog-webhook-received.jsonl").read_text().splitlines()]
assert len(received) == 1, received
alert = received[0]
with Path("/var/ossec/logs/alerts/alerts.json").open() as log:
    source = next(row for line in log if (row := json.loads(line))["id"] == alert["id"])
assert source["data"]["catalog_event"] == "webhook-check"
assert source["rule"]["level"] == alert["rule"]["level"] == 8
print(f'Wazuh alert {alert["id"]}, rule {alert["rule"]["id"]}, level {alert["rule"]["level"]}')
PY
grep -E '"POST /alerts HTTP/1[.][01]" 204' /tmp/catalog-webhook-http.log
if [[ -s /tmp/k3s-audit-projection.json ]]; then
  cat /tmp/k3s-audit-projection.json >> /var/log/catalog-webhook-lab.jsonl
  "$py" - <<'PY'
import json
from pathlib import Path
import time

event = json.loads(Path("/tmp/k3s-audit-projection.json").read_text())
for attempt in range(20):
    with Path("/var/ossec/logs/alerts/alerts.json").open() as log:
        for line in log:
            alert = json.loads(line)
            if alert["rule"]["id"] == "100102" and alert["data"]["auditID"] == event["auditID"]:
                print("Wazuh rule 100102 ingested Kubernetes audit ID:", event["auditID"])
                raise SystemExit(0)
    time.sleep(1)
raise SystemExit("Wazuh did not ingest the K3s audit ID")
PY
fi
INNER

if [[ $# -eq 1 ]]; then
  docker exec "$lab" cat /tmp/catalog-webhook-received.jsonl |
    python3 -c '
import json
import sys
import time
alert = json.load(sys.stdin)
print(json.dumps({"streams": [{
    "stream": {"job": "wazuh", "environment": "catalog-webhook-lab"},
    "values": [[str(time.time_ns()), json.dumps(alert)]],
}]}))
' | curl --disable --silent --show-error --fail --max-time 8 \
    -H 'Content-Type: application/json' --data-binary @- -o /dev/null \
    -w 'Loki ingest HTTP %{http_code}\n' "$1/loki/api/v1/push"
fi
