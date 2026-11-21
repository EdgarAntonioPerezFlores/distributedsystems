#!/usr/bin/env bash
# Comprobaciones independientes de Compose. Conserva resultados incluso si falla una.
set -uo pipefail
umask 077
scripts_dir=$(cd "$(dirname "$0")" && pwd) || exit 1
cd "$HOME/distributedsystems" || exit 1
dest=$(mktemp -d "$PWD/backups/cierre-compose-XXXXXXXX") || exit 1
exec > >(tee "$dest/operacion.txt") 2>&1
echo "Evidencia privada: $dest"
date -Is
docker info --format '{{.ServerVersion}}' || exit 1
failed=0
start_existing(){
  local name="distributed-ha-lab-$1-1" status
  status=$(docker inspect -f '{{.State.Status}}' "$name") || return 1
  case $status in running) ;; exited|created) docker start "$name" >/dev/null || return 1;; *) echo "$name: $status"; return 1;; esac
}
web(){
  start_existing web1 || return 1
  for i in {1..12}; do
    if docker exec distributed-ha-lab-web1-1 wget -q -T 3 -O - http://127.0.0.1/ > "$dest/web1.html" && grep -Eiq '<html([ >])' "$dest/web1.html"; then return 0; fi
    sleep 2
  done
  return 1
}
nagios(){
  start_existing nagios || return 1
  local name=distributed-ha-lab-nagios-1
  for i in {1..20}; do
    if docker exec -i "$name" sh -s < "$scripts_dir/comprobar-nagios.sh" >"$dest/nagios-config.txt" 2>"$dest/nagios.error"; then
      http=$(curl --noproxy '*' -sS -o /dev/null --max-time 4 -w '%{http_code}' http://127.0.0.1:8088/nagios/) || http=000
      echo "$http" > "$dest/nagios-http.txt"
      case $http in 200|401) docker update --restart=unless-stopped "$name" >/dev/null && return 0;; esac
    fi
    sleep 2
  done
  docker logs --tail 60 "$name" > "$dest/nagios.privado.log" 2>&1
  return 1
}
mongo(){
  local primary='' name h
  for n in 1 2 3; do
    name="distributed-ha-lab-mongo$n-1"
    h=$(docker exec "$name" mongosh --quiet --eval 'print(db.hello().isWritablePrimary ? "PRIMARY" : "OTRO")') || return 1
    if [[ $h == PRIMARY ]]; then [[ -z $primary ]] || return 1; primary=$name; fi
  done
  [[ -n $primary ]] || return 1
  docker exec "$primary" mongosh --quiet --eval 'const a=db.getSiblingDB("admin"); const auth=a.auth(process.env.MONGO_INITDB_ROOT_USERNAME,process.env.MONGO_INITDB_ROOT_PASSWORD); if(!(auth===1||auth===true||auth.ok===1)) quit(2);const m=rs.status().members;print(JSON.stringify(m.map(x=>({miembro:x.name,estado:x.stateStr,salud:x.health}))));if(m.length!==3||m.some(x=>x.health!==1)||m.filter(x=>x.stateStr==="PRIMARY").length!==1||m.filter(x=>x.stateStr==="SECONDARY").length!==2) quit(3)' > "$dest/mongo.json" || return 1
  docker exec "$primary" bash -o pipefail -ec 'mongosh --nodb --quiet --eval "print(JSON.stringify({password:process.env.MONGO_INITDB_ROOT_PASSWORD}))" | mongodump --config=/dev/stdin --host=127.0.0.1 --username="$MONGO_INITDB_ROOT_USERNAME" --authenticationDatabase=admin --oplog --archive --gzip' > "$dest/mongo.archive.gz.partial" 2>"$dest/mongo-dump.privado.log" || return 1
  gzip -t "$dest/mongo.archive.gz.partial" && mv "$dest/mongo.archive.gz.partial" "$dest/mongo.archive.gz" || return 1
  (cd "$dest" && sha256sum mongo.archive.gz > mongo.sha256 && sha256sum -c mongo.sha256)
}
sentinel(){
  local n
  for n in 1 2 3; do
    docker exec "distributed-ha-lab-sentinel$n-1" sh -ec 'REDISCLI_AUTH="$REDIS_PASSWORD" exec redis-cli --raw -p 26379 SENTINEL CKQUORUM cachemaster' > "$dest/sentinel$n.txt" && grep -q '^OK' "$dest/sentinel$n.txt" || return 1
  done
}
entrada(){
  curl --noproxy '*' -fsS --max-time 8 http://127.0.0.1/api/health/deep > "$dest/api.json" &&
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert all(d.get(k) is True for k in ("sql","mongo","cache"))' "$dest/api.json"
}
for check in web nagios mongo sentinel entrada; do
  if "$check"; then echo "$check OK"; else echo "$check PENDIENTE"; failed=1; fi
done
docker stats --no-stream --format '{{.Name}} {{.MemUsage}} {{.CPUPerc}}' > "$dest/recursos.txt" || failed=1
date -Is > "$dest/fin.txt"
exit "$failed"
