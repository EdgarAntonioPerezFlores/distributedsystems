#!/usr/bin/env bash
# Respaldo lógico no destructivo del namespace catalog (SQL, MongoDB y definiciones RabbitMQ).
# Si SQL_TOOLS_POD y MONGO_TOOLS_POD están definidos, usa esos pods auxiliares; de lo contrario
# respalda directamente desde galera-0, reviews-0 y broker-server-0 sin exponer contraseñas en argv.
set -euo pipefail
: "${KUBECONFIG:?}"
kubectl get nodes >/dev/null 2>&1 || { echo 'Error: clúster no alcanzable con KUBECONFIG' >&2; exit 1; }
umask 077; out="backups/k3s-$(date -u +%Y%m%dT%H%M%SZ)"; mkdir -p backups; mkdir "$out"

if [[ -n "${SQL_TOOLS_POD:-}" ]]; then
  kubectl -n catalog exec "$SQL_TOOLS_POD" -- mariadb-dump --defaults-extra-file=/auth/backup.cnf --single-transaction --skip-lock-tables catalog | gzip > "$out/catalog.sql.gz"
else
  kubectl -n catalog exec galera-0 -c mariadb -- sh -ec 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb-dump -uroot --single-transaction --skip-lock-tables catalog' | gzip > "$out/catalog.sql.gz"
fi

if [[ -n "${MONGO_TOOLS_POD:-}" ]]; then
  kubectl -n catalog exec "$MONGO_TOOLS_POD" -- sh -ec 'mongodump --uri="$MONGO_BACKUP_URI" --db=catalog --gzip --archive' > "$out/reviews.archive.gz"
else
  pw="$(kubectl -n catalog get secret catalog-auth -o jsonpath='{.data.MONGO_PASSWORD}' | base64 -d)"
  printf '%s\n' "$pw" | kubectl -n catalog exec -i reviews-0 -c mongod -- sh -ec 'IFS= read -r PW; exec mongodump --quiet --username=catalog --password="$PW" --authenticationDatabase=admin --db=catalog --gzip --archive' > "$out/reviews.archive.gz"
  unset pw
fi

kubectl -n catalog exec broker-server-0 -c rabbitmq -- rabbitmqctl -q export_definitions /tmp/catalog-definitions.json
kubectl -n catalog exec broker-server-0 -c rabbitmq -- cat /tmp/catalog-definitions.json > "$out/rabbit.json"
kubectl -n catalog exec broker-server-0 -c rabbitmq -- rm -f /tmp/catalog-definitions.json
gzip -t "$out/catalog.sql.gz" "$out/reviews.archive.gz"
python3 - "$out/rabbit.json" <<'PY'
import json,sys
assert 'queues' in json.load(open(sys.argv[1]))
PY
(cd "$out" && sha256sum catalog.sql.gz reviews.archive.gz rabbit.json > SHA256SUMS)
echo "Respaldo lógico verificado en: $out (0600; contiene datos sensibles, mantener fuera de Git)."
