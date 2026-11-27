#!/usr/bin/env bash
# Ejecutado solo por los provisioners del perfil LAN. SSH usa las claves del operador.
set -euo pipefail
mapfile -t rows < <(python3 -c 'import json,os
for n in json.loads(os.environ["NODES"]):
    print(n["name"], n["ip"], n["user"], n["iface"])')
(( ${#rows[@]} >= 2 && ${#rows[@]} <= 3 ))
read -r _ server user _ <<< "${rows[0]}"
origin="$user@$server"
ssh_cmd=(ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=8)
is_local_ip() {
  ip -4 -o addr show | awk 'split($4,a,"/") {print a[1]}' | grep -Fxq "$1"
}
run_target() {
  local target_user="$1" target_ip="$2"
  shift 2
  if is_local_ip "$target_ip"; then
    bash -s -- "$@"
  else
    "${ssh_cmd[@]}" "$target_user@$target_ip" bash -s -- "$@"
  fi
}
if [[ "$1" == preflight ]]; then
  ids=()
  for row in "${rows[@]}"; do
    read -r name ip user iface <<< "$row"
    id=$(run_target "$user" "$ip" "$iface" "$ip" "$server" "$name" <<'REMOTE'
set -eu -o pipefail
as_root() { if [[ $EUID -eq 0 ]]; then "$@"; else sudo -n "$@"; fi; }
as_root true
test "$(ps -p 1 -o comm=)" = systemd
test -r /sys/fs/cgroup/cgroup.controllers
ip -4 -o addr show dev "$1" | awk -v ip="$2" 'split($4,a,"/") && a[1]==ip {found=1} END {exit !found}'
if command -v k3s >/dev/null || as_root test -e /etc/rancher/k3s || as_root test -e /var/lib/rancher/k3s; then
  as_root grep -Fxq "$3 $4 $2" /etc/rancher/catalog-lan-owner
fi
cat /etc/machine-id
REMOTE
)
    [[ "$id" =~ ^[a-f0-9]{32}$ ]]
    for prior in "${ids[@]}"; do [[ "$id" != "$prior" ]] || { echo 'Identidad de nodo duplicada' >&2; exit 1; }; done
    ids+=("$id")
  done
  exit 0
fi
[[ "$1" =~ ^[012]$ ]]
read -r name ip user iface <<< "${rows[$1]}"
dst="$user@$ip"
if [[ "$1" != 0 ]]; then
  if is_local_ip "$server"; then
    if [[ $EUID -eq 0 ]]; then token=$(cat /var/lib/rancher/k3s/server/agent-token); else token=$(sudo -n cat /var/lib/rancher/k3s/server/agent-token); fi
  else
    token=$("${ssh_cmd[@]}" "$origin" 'sudo -n cat /var/lib/rancher/k3s/server/agent-token')
  fi
  [[ -n "$token" ]]
  printf '%s\n' "$token" | "${ssh_cmd[@]}" "$dst" 'umask 077 && sudo -n install -d -m700 /etc/catalog-lan && sudo -n install -m600 /dev/stdin /etc/catalog-lan/agent-token'
fi
run_target "$user" "$ip" "$1" "$ip" "$name" "$iface" "$server" "$VERSION" <<'REMOTE'
set -euo pipefail
as_root() { if [[ $EUID -eq 0 ]]; then "$@"; else sudo -n "$@"; fi; }
as_root install -d -m700 /etc/catalog-lan /etc/rancher/k3s
if as_root test -s /etc/rancher/k3s/config.yaml; then
  as_root cp -p /etc/rancher/k3s/config.yaml "/etc/rancher/k3s/config.yaml.bak-$(date -u +%Y%m%dT%H%M%SZ)"
fi
printf '%s %s %s\n' "$5" "$3" "$2" | as_root tee /etc/rancher/catalog-lan-owner >/dev/null
if [[ "$1" == 0 ]]; then
  as_root tee /etc/rancher/k3s/audit.yaml >/dev/null <<'POLICY'
apiVersion: audit.k8s.io/v1
kind: Policy
rules:
- level: Metadata
POLICY
  as_root sh -ec 'umask 077; f=/etc/catalog-lan/agent-secret; if ! test -s "$f"; then openssl rand -hex 32 > "$f.tmp" && mv "$f.tmp" "$f"; fi'
  as_root tee /etc/rancher/k3s/config.yaml >/dev/null <<CFG
node-name: "$3"
node-ip: "$2"
advertise-address: "$2"
flannel-iface: "$4"
disable:
  - servicelb
  - traefik
secrets-encryption: true
agent-token-file: "/etc/catalog-lan/agent-secret"
tls-san:
  - "$2"
  - "$3"
  - "catalog.lab.test"
kube-apiserver-arg:
  - "audit-policy-file=/etc/rancher/k3s/audit.yaml"
  - "audit-log-path=/var/lib/rancher/k3s/server/logs/audit.log"
  - "audit-log-maxbackup=3"
  - "audit-log-maxsize=50"
CFG
  role_arg="server"
else
  as_root tee /etc/rancher/k3s/config.yaml >/dev/null <<CFG
server: "https://$5:6443"
token-file: "/etc/catalog-lan/agent-token"
node-name: "$3"
node-ip: "$2"
flannel-iface: "$4"
CFG
  role_arg="agent"
fi
installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl -fsSL https://get.k3s.io -o "$installer"
as_root env INSTALL_K3S_VERSION="$6" sh "$installer" "$role_arg"
REMOTE
run_target "$user" "$server" "$name" <<'REMOTE'
set -eu
as_root() { if [[ $EUID -eq 0 ]]; then "$@"; else sudo -n "$@"; fi; }
for n in $(seq 1 90); do
  as_root k3s kubectl get node "$1" >/dev/null 2>&1 && break
  sleep 2
done
as_root k3s kubectl wait "node/$1" --for=condition=Ready --timeout=180s
REMOTE
