#!/usr/bin/env bash
# Prueba de una política candidata con datos ficticios. Sin red ni volúmenes existentes.
set -euo pipefail
umask 077
suffix="$(openssl rand -hex 4)"
sql="catalog-sql-priv-$suffix"
redis="catalog-redis-priv-$suffix"
sql_started=false
redis_started=false
cleanup() {
  if [[ $redis_started == true ]]; then docker stop --time 10 "$redis" >/dev/null; fi
  if [[ $sql_started == true ]]; then docker stop --time 10 "$sql" >/dev/null; fi
}
trap cleanup EXIT
export MARIADB_ROOT_PASSWORD="$(openssl rand -hex 20)"
export SQL_FIXTURE_PASSWORD="$(openssl rand -hex 20)"
export REDISCLI_AUTH="$(openssl rand -hex 20)"
docker run -d --rm --name "$sql" --network none --memory 512m --cpus 1 --pull never \
  --tmpfs /var/lib/mysql:rw,size=256m -e MARIADB_ROOT_PASSWORD -e SQL_FIXTURE_PASSWORD mariadb:11.4.5 >/dev/null
sql_started=true
for _ in $(seq 1 35); do
  if docker exec "$sql" sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -uroot -e "SELECT 1"' >/dev/null 2>&1; then break; fi
  sleep 1
done
docker exec -i "$sql" sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb -uroot' <<SQL
CREATE DATABASE catalog;
CREATE TABLE catalog.products (sku VARCHAR(20));
INSERT INTO catalog.products VALUES ('FIXTURE');
CREATE DATABASE private_fixture;
CREATE TABLE private_fixture.hidden (id INT);
CREATE USER 'reader'@'localhost' IDENTIFIED BY '$SQL_FIXTURE_PASSWORD';
GRANT SELECT ON catalog.products TO 'reader'@'localhost';
SQL
sql_read() {
  docker exec "$sql" sh -c 'MYSQL_PWD="$SQL_FIXTURE_PASSWORD" exec mariadb -ureader -NB -e "$1"' _ "$1"
}
[[ "$(sql_read 'SELECT sku FROM catalog.products')" == FIXTURE ]]
sql_read "SHOW GLOBAL STATUS LIKE 'Uptime'" | grep -q Uptime
if sql_read 'SELECT id FROM private_fixture.hidden' >/dev/null 2>&1; then exit 1; fi
if sql_read 'CREATE TABLE catalog.denied (id INT)' >/dev/null 2>&1; then exit 1; fi
echo 'PASS MariaDB: SELECT en products y estado; lectura externa y DDL rechazados'

docker run -d --rm --name "$redis" --network none --memory 96m --cpus 0.5 --pull never \
  redis:7.4-alpine redis-server --save "" --appendonly no >/dev/null
redis_started=true
for _ in $(seq 1 12); do
  if docker exec "$redis" redis-cli ping 2>/dev/null | grep -q PONG; then break; fi
  sleep 1
done
docker exec "$redis" redis-cli ACL SETUSER cache on ">$REDISCLI_AUTH" 'resetkeys' \
  '~store:products:*' -@all +get +set +del +ping +info | grep -qx OK
cache() { docker exec -e REDISCLI_AUTH "$redis" redis-cli --user cache "$@"; }
[[ "$(cache SET store:products:cheapest sample EX 60)" == OK ]]
[[ "$(cache GET store:products:cheapest)" == sample ]]
[[ "$(cache DEL store:products:cheapest)" == 1 ]]
[[ "$(cache INFO stats)" == *keyspace_hits* ]]
[[ "$(cache GET private:fixture)" == *NOPERM* ]]
[[ "$(cache CONFIG GET maxmemory)" == *NOPERM* ]]
echo 'PASS Redis: caché y métricas permitidas; clave externa y CONFIG rechazados'
