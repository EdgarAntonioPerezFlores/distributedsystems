#!/usr/bin/env bash
set -euo pipefail
umask 077
root=${1:-"$HOME/distributedsystems/backups"}
src=distributed-ha-lab-galera1-1
vol=distributed-ha-lab_galera1-data
mountpoint=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/bitnami/mariadb"}}{{.Name}}{{end}}{{end}}' "$src")
[[ $mountpoint == "$vol" ]] || { echo "Montaje diferente del diagnosticado" >&2; exit 1; }
check_idle() {
  local ids
  ids=$(docker ps -q --filter "volume=$vol") || return 1
  [[ -z $ids ]] || { echo "Hay un contenedor activo sobre el volumen. Copia suspendida." >&2; return 1; }
}
check_idle
mkdir -p "$root"
dest=$(mktemp -d "$root/galera1-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
echo "Destino privado: $dest"
cd "$dest"
date -u -Is > inicio.txt
docker cp -a "$src:/bitnami/mariadb/." - | gzip -1 > galera1.tar.gz.partial
check_idle
gzip -t galera1.tar.gz.partial
tar -tzf galera1.tar.gz.partial > inventario.txt
for required in grastate.dat ibdata1; do
  grep -Eq "^(\./)?data/${required//./\\.}$" inventario.txt || { echo "Falta $required. Revisar el archivo parcial." >&2; exit 1; }
done
state=$(grep -E '^(\./)?data/grastate\.dat$' inventario.txt)
tar -xOzf galera1.tar.gz.partial -- "$state" | awk '/^(uuid|seqno|safe_to_bootstrap):/' > estado-guardado.txt
mv galera1.tar.gz.partial galera1.tar.gz
sha256sum galera1.tar.gz > SHA256SUMS
sha256sum -c SHA256SUMS
date -u -Is > fin.txt
echo "Copia verificada: $dest"
