#!/usr/bin/env bash
# Cierre ordenado y arranque tras ese cierre para la VM sistemas.
set -euo pipefail
umask 077
cd "${CATALOG_COMPOSE_DIR:-/home/ed/distributedsystems}"
project=distributed-ha-lab
dir=${STATE_DIRECTORY:-/var/lib/catalogo-ciclo}
mkdir -p "$dir"
exec 9>"$dir/ciclo.lock"
flock -n 9 || exit 1
marker=$dir/cierre-verificado
seed=catalogo-semilla-cierre
node() { echo "$project-galera$1-1"; }
volume() { echo "${project}_galera$1-data"; }
fail() { echo "$*" >&2; exit 1; }
status() {
  docker exec "$1" sh -ec 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb --connect-timeout=3 -h127.0.0.1 -uroot -NB -e "SHOW GLOBAL STATUS"' |
    awk -v size="$2" -v uuid="${3:-}" '{v[$1]=$2}
      END {if(v["wsrep_cluster_status"]!="Primary" || v["wsrep_cluster_size"]!=size ||
        v["wsrep_local_state_comment"]!="Synced" || v["wsrep_ready"]!="ON" ||
        v["wsrep_connected"]!="ON" || (uuid!="" && v["wsrep_cluster_state_uuid"]!=uuid)) exit 1;
        print v["wsrep_cluster_state_uuid"]}'
}
ready() {
  for ((i=0;i<90;i++)); do
    if status "$1" "$2" "$3" >/dev/null 2>&1; then return 0; fi
    sleep 2
  done
  fail "Tiempo agotado: verificar $1 antes de continuar."
}
for n in 1 2 3; do
  id=$(node "$n")
  mount=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/bitnami/mariadb"}}{{.Name}}{{end}}{{end}}' "$id")
  [[ $mount == "$(volume "$n")" ]] || fail "Montaje inesperado: $id"
done
saved() {
  docker run --rm --pull never --network none --read-only -v "$(volume 2):/origen:ro" alpine:3.21 cat /origen/data/grastate.dat |
    awk '/^uuid:/{u=$2} /^seqno:/{s=$2} /^safe_to_bootstrap:/{b=$2} END{if(s!~/^[0-9]+$/ || b!="1" || u=="")exit 1; print u,s}'
}
case "${1:-}" in
  stop)
    [[ ! -e $marker ]] || fail 'Revisar el marcador del cierre anterior.'
    uuid=$(status "$(node 2)" 3)
    for n in 1 3; do status "$(node "$n")" 3 "$uuid" >/dev/null; done
    for pair in '1 2' '3 1'; do
      read -r n size <<< "$pair"
      docker stop --timeout -1 "$(node "$n")"
      ready "$(node 2)" "$size" "$uuid"
    done
    docker stop --timeout -1 "$(node 2)"
    state=$(saved)
    [[ ${state% *} == "$uuid" ]] || fail 'UUID distinto tras el cierre.'
    printf '%s\n' "$state" > "$marker.tmp"
    mv "$marker.tmp" "$marker"
    ;;
  start)
    if [[ ! -f $marker ]]; then
      uuid=$(status "$(node 2)" 3) || fail 'Sin cierre verificado ni clúster sano. Requiere diagnóstico.'
      for n in 1 3; do status "$(node "$n")" 3 "$uuid" >/dev/null; done
      exit 0
    fi
    for n in 1 2 3; do
      users=$(docker ps -q --filter "volume=$(volume "$n")")
      [[ -z $users ]] || fail 'Un volumen ya está en uso.'
    done
    [[ $(saved) == "$(cat "$marker")" ]] || fail 'El estado guardado cambió.'
    read -r uuid seq < "$marker"
    docker image inspect alpine:3.21 >/dev/null
    node_image=$(docker inspect -f '{{.Image}}' "$(node 2)")
    compose_image=$(docker compose -p "$project" config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["services"]["galera2"]["image"])')
    [[ $(docker image inspect -f '{{.Id}}' "$compose_image") == "$node_image" ]] || fail 'La imagen definida por Compose cambió.'
    img=$(docker inspect -f '{{.Config.Image}}' "$(node 2)")
    [[ $(docker image inspect -f '{{.Id}}' "$img") == "$(docker inspect -f '{{.Image}}' "$(node 2)")" ]] || fail 'La imagen local cambió.'
    # La opción --rm de Compose desactiva la política de reinicio de la semilla.
    docker compose -p "$project" run -d --rm --no-deps --use-aliases --pull never --name "$seed" \
      -e MARIADB_GALERA_CLUSTER_BOOTSTRAP=yes -e MARIADB_GALERA_FORCE_SAFETOBOOTSTRAP=no galera2
    ready "$seed" 1 "$uuid"
    docker start "$(node 1)"
    ready "$(node 1)" 2 "$uuid"
    docker start "$(node 3)"
    ready "$(node 3)" 3 "$uuid"
    ready "$(node 1)" 3 "$uuid"
    docker stop --timeout -1 "$seed"
    ready "$(node 1)" 2 "$uuid"
    ready "$(node 3)" 2 "$uuid"
    docker start "$(node 2)"
    for n in 1 2 3; do ready "$(node "$n")" 3 "$uuid"; done
    mv "$marker" "$dir/ultimo-cierre-recuperado"
    ;;
  *) fail 'Uso: galera-ciclo-vm.sh start|stop' ;;
esac
