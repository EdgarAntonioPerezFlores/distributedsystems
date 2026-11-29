#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 0 ]] || { echo 'Uso: bash scripts/redis-acl-rollback-lab.sh' >&2; exit 2; }
lab="catalog-redis-rollback-$$"
docker run --pull never -d --name "$lab" --network none --memory 96m --cpus 0.25 redis:7.4-alpine >/dev/null
trap 'docker rm -fv "$lab" >/dev/null' EXIT
docker exec -i "$lab" sh -s <<'REDIS'
set -eu
for attempt in 1 2 3 4 5; do
  if [ "$(redis-cli ping)" = PONG ]; then break; fi
  sleep 1
done
legacy=$(cat /proc/sys/kernel/random/uuid)
candidate=$(cat /proc/sys/kernel/random/uuid)
admin() { REDISCLI_AUTH=$legacy redis-cli --no-auth-warning "$@"; }
app() { REDISCLI_AUTH=$candidate redis-cli --no-auth-warning --user catalog-app "$@"; }

test "$(redis-cli ACL SETUSER default resetpass ">$legacy")" = OK
test "$(admin SET catalog:probe before)" = OK
test "$(admin ACL SETUSER catalog-app on ">$candidate" '~catalog:*' '-@all' '+get' '+set')" = OK
test "$(app GET catalog:probe)" = before
test "$(app SET catalog:probe during)" = OK
test "$(admin GET catalog:probe)" = during
printf 'Transición ACL: clientes anterior y nuevo coexistieron y leyeron los mismos datos.\n'

test "$(admin ACL DELUSER catalog-app)" = 1
denied=$(app GET catalog:probe 2>&1 || true)
case "$denied" in
  *WRONGPASS*NOAUTH*) ;;
  *) echo 'El usuario revocado no produjo el rechazo esperado' >&2; exit 1 ;;
esac
test "$(admin GET catalog:probe)" = during
test "$(admin SET catalog:probe restored)" = OK
test "$(admin GET catalog:probe)" = restored
printf 'Rollback ACL: usuario nuevo rechazado y cliente anterior operativo con datos conservados.\n'
REDIS
