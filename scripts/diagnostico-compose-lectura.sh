#!/usr/bin/env bash
# Ejecutar desde el checkout Compose. Sólo consultas.
set -euo pipefail
umask 077
cd "${1:-$(dirname "$0")/..}"
docker info --format '{{.ServerVersion}}' >/dev/null
dest=$(mktemp -d "${TMPDIR:-/tmp}/catalogo-diagnostico.XXXXXXXX")
printf '%s\n' "$dest"
exec > >(tee "$dest/diagnostico.txt") 2>&1
date -Is
cat /proc/sys/kernel/random/boot_id
git rev-parse HEAD
free -h
nproc
df -hT .
ip -br address
ip route
docker system df
docker compose ps -a
docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}'
docker compose config --volumes
services=$(docker compose config --services)
for svc in $services; do
  ids=$(docker compose ps -a -q "$svc") || { echo "No se pudo listar $svc"; continue; }
  while IFS= read -r id; do
    [[ -n $id ]] || continue
    name=$(docker inspect --format '{{.Name}}' "$id") || { echo "Contenedor no disponible: $id"; continue; }
    name=${name#/}
    docker inspect --format '{{.Name}} exit={{.State.ExitCode}} oom={{.State.OOMKilled}} start={{.State.StartedAt}} fin={{.State.FinishedAt}} reinicios={{.RestartCount}} politica={{.HostConfig.RestartPolicy.Name}} {{range .Mounts}}{{.Type}}:{{.Name}}->{{.Destination}} {{end}}' "$id" || continue
    case "$svc" in
      galera[123]|*keepalived*|web1|nagios|galera-check1|mongo-init)
        docker logs --timestamps --tail 180 "$id" >"$dest/$name.privado.log" 2>&1 || echo "Log incompleto de $name";;
    esac
    case "$svc" in
      galera[123])
        if [[ $(docker inspect --format '{{.State.Running}}' "$id") != true ]]; then
          echo "$name detenido; sin consulta wsrep"
          continue
        fi
        echo "Consulta wsrep $name"
        if ! timeout 15s docker exec "$id" sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb --connect-timeout=4 -h127.0.0.1 -uroot -NB -e "SHOW GLOBAL STATUS"' 2>"$dest/$name.sql.privado.log" |
          awk '$1 ~ /^wsrep_(cluster_status|cluster_size|cluster_state_uuid|local_state_comment|ready|connected)$/ {print; n++} END {if (!n) exit 1}'; then
          echo "$name sin respuesta wsrep verificable"
        fi;;
    esac
  done <<< "$ids"
done
echo "Logs privados en $dest. Revisar y ocultar credenciales antes de compartir."
