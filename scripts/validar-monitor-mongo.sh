#!/usr/bin/env bash
set -uo pipefail
umask 077
root="$HOME/distributedsystems/backups"
src="$root/cierre-compose-NIflIp3B"
here=$(cd "$(dirname "$0")" && pwd) || exit 1
out=$(mktemp -d "$root/validacion-monitor-mongo-XXXXXXXX") || exit 1
exec > >(tee "$out/operacion.txt") 2>&1
echo "Directorio privado: $out"
date -Is
monitor(){
  local name=distributed-ha-lab-nagios-1 state http
  state=$(docker inspect -f '{{.State.Status}}' "$name") || return 1
  if [[ $state == exited ]]; then docker start "$name" >/dev/null || return 1; fi
  docker top "$name" -eo pid,comm > "$out/nagios-procesos.txt" || return 1
  http=$(curl --noproxy '*' -sS -o /dev/null --max-time 4 -w '%{http_code}' http://127.0.0.1:8088/nagios/) || http=000
  echo "$http" > "$out/nagios-http.txt"
  docker exec "$name" sh -c 'for dir in /service /etc/service /var/service; do if test -d "$dir"; then ls "$dir"; fi; done; test ! -f /opt/nagios/var/nagios.log || tail -40 /opt/nagios/var/nagios.log' > "$out/nagios.privado.log" 2>&1
  docker exec -i "$name" sh -s < "$here/comprobar-nagios.sh" > "$out/nagios-config.txt" 2>&1 || return 1
  case "$http" in 200|401) docker update --restart=unless-stopped "$name" >/dev/null;; *) return 1;; esac
}
restore(){
  (cd "$src" && sha256sum -c mongo.sha256) || return 1
  local image target='' healthy=0
  image=$(docker inspect -f '{{.Image}}' distributed-ha-lab-mongo1-1) || return 1
  target=$(docker run -d --rm --pull never --network none --user "$(id -u):$(id -g)" --env HOME=/tmp --cap-drop ALL --read-only --tmpfs /tmp:mode=1777 --tmpfs /data/db:rw,size=512m,mode=1777 --tmpfs /data/configdb:rw,size=32m,mode=1777 --memory=900m --cpus=1 --entrypoint mongod "$image" --dbpath /data/db --bind_ip 127.0.0.1 --nounixsocket --wiredTigerCacheSizeGB 0.25) || return 1
  printf '%s\n' "$target" > "$out/contenedor-temporal.txt"
  temp="$target"
  for i in {1..30}; do
    if docker exec "$target" mongosh --quiet --eval 'quit(db.adminCommand({ping:1}).ok===1?0:1)' >/dev/null 2>&1; then healthy=1;break;fi
    sleep 1
  done
  if (( !healthy )); then docker logs "$target" >"$out/motor-temporal.log" 2>&1; return 1; fi
  docker exec -i "$target" mongorestore --archive --gzip --nsInclude='store_reviews.product_reviews' --stopOnError < "$src/mongo.archive.gz" >"$out/restauracion.log" 2>&1 || return 1
  local query='const c=db.getSiblingDB("store_reviews").product_reviews; c.find().sort({_id:1}).forEach(x=>print(EJSON.stringify(x,null,0,{relaxed:false})))'
  docker exec "$target" mongosh --quiet --eval "$query" > "$out/restaurado.privado" || return 1
  local primary='' n role
  for n in 1 2 3; do
    role=$(docker exec "distributed-ha-lab-mongo$n-1" mongosh --quiet --eval 'print(db.hello().isWritablePrimary ? "PRIMARY" : "OTRO")') || return 1
    if [[ $role == PRIMARY ]]; then primary="distributed-ha-lab-mongo$n-1"; fi
  done
  [[ -n $primary ]] || return 1
  docker exec "$primary" mongosh --quiet --eval "const auth=db.getSiblingDB('admin').auth(process.env.MONGO_INITDB_ROOT_USERNAME,process.env.MONGO_INITDB_ROOT_PASSWORD);if(!(auth===1||auth===true||auth.ok===1))quit(2);$query" > "$out/origen.privado" || return 1
  wc -l "$out/restaurado.privado" > "$out/conteo.txt"
  [[ $(wc -l < "$out/restaurado.privado") == 3 ]] || return 1
  cmp -s "$out/origen.privado" "$out/restaurado.privado" || { echo 'El origen actual y el respaldo difieren; revisar si hubo escrituras posteriores'; return 1; }
  echo 'Tres reseñas restauradas y comparadas con el primario.'
}
temp=''
cleanup(){ if [[ -n $temp ]]; then docker stop -t 45 "$temp" >/dev/null || echo 'Revisar el contenedor temporal registrado'; fi; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
rc=0
if monitor; then echo 'Nagios OK'; else echo 'Nagios pendiente. Diagnóstico guardado'; rc=1; fi
if restore; then echo 'Restauración MongoDB OK'; else echo 'Restauración MongoDB pendiente'; rc=1; fi
date -Is > "$out/fin.txt"
exit "$rc"
