#!/bin/sh
# Ejecutar dentro del contenedor Nagios. Lee la configuración efectiva y el estado publicado.
set -eu
cfg=/opt/nagios/etc/nagios.cfg
core=/opt/nagios/bin/nagios
"$core" -v "$cfg"
value() { awk -F= -v key="$1" '$1 ~ "^[[:space:]]*" key "[[:space:]]*$" {s=substr($0,index($0,"=")+1);gsub(/^[[:space:]]+|[[:space:]]+$/,"",s);v=s} END{print v}' "$cfg"; }
status=$(value status_file)
[ -n "$status" ] || status=/opt/nagios/var/status.dat
lock=$(value lock_file)
printf 'status_file=%s\nlock_file=%s\n' "$status" "$lock"
test -s "$status"
pid=$(awk -F= '$1 ~ /^[[:space:]]*nagios_pid$/ {print $2;exit}' "$status")
case "$pid" in ''|*[!0-9]*) echo 'status.dat sin PID de Nagios' >&2; exit 1;; esac
test "$(cat "/proc/$pid/comm")" = nagios
now=$(date +%s)
updated=$(stat -c %Y "$status")
interval=$(value status_update_interval)
case "$interval" in ''|*[!0-9]*) interval=10;; esac
age=$((now-updated))
printf 'PID de Nagios=%s edad_status_seg=%s\n' "$pid" "$age"
test "$age" -ge 0 && test "$age" -le $((3*interval+30))
