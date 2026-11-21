#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$HOME/distributedsystems"
out=$(mktemp -d "$PWD/backups/sondas-nagios-XXXXXXXX")
echo "Evidencia: $out"
exec > >(tee "$out/operacion.txt") 2>&1
date -Is
dc=(docker compose -p distributed-ha-lab -f docker-compose.yml)
monitor=distributed-ha-lab-nagios-1
probe(){
  docker exec "$monitor" /opt/nagios/libexec/check_http -H "galera$1" -p 9200 -u /health -t 6
}
failed=0
for n in 1 2 3; do
  if probe "$n" >"$out/n$n.antes" 2>&1; then echo "galera$n OK desde Nagios"; continue; fi
  cat "$out/n$n.antes"
  member=distributed-ha-lab-galera$n-1
  docker inspect -f '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{end}}' "$member" > "$out/n$n.sql"
  healthy=$(cat "$out/n$n.sql")
  if [[ $n == 1 || ${1:-} != --reparar || $healthy != 'running healthy' ]] || ! grep -qi 'refused' "$out/n$n.antes"; then
    echo "galera$n: revisar el diagnóstico"; failed=1; continue
  fi
  sleep 2
  if probe "$n" >"$out/n$n.segunda" 2>&1; then echo "galera$n OK al repetir"; continue; fi
  if ! grep -qi 'refused' "$out/n$n.segunda"; then failed=1; continue; fi
  "${dc[@]}" up -d --no-deps --no-build --pull never --force-recreate "galera-check$n"
  for i in {1..12}; do
    if probe "$n" >"$out/n$n.despues" 2>&1; then break; fi
    sleep 2
  done
  if probe "$n" >"$out/n$n.final" 2>&1; then echo "galera$n OK tras recrear la sonda"; else cat "$out/n$n.final"; failed=1; fi
done
date -Is > "$out/fin.txt"
exit "$failed"
