#!/usr/bin/env bash
# Ejecutado solo por los provisioners del perfil LAN. SSH usa las claves del operador.
set -euo pipefail
mapfile -t rows < <(python3 -c 'import json,os
for n in json.loads(os.environ["NODES"]):
    print(n["name"], n["ip"], n["user"], n["iface"])')
[[ ${#rows[@]} == 3 ]]
read -r _ server user _ <<< "${rows[0]}"
origin="$user@$server"
ssh_cmd=(ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=8)
if [[ "$1" == preflight ]]; then
  ids=()
  for row in "${rows[@]}"; do
    read -r name ip user iface <<< "$row"
    id=$("${ssh_cmd[@]}" "$user@$ip" bash -s -- "$iface" "$ip" "$server" "$name" <<'REMOTE'
set -eu -o pipefail
sudo -n true
test "$(ps -p 1 -o comm=)" = systemd
test -r /sys/fs/cgroup/cgroup.controllers
ip -4 -o addr show dev "$1" | awk -v ip="$2" 'split($4,a,"/") && a[1]==ip {found=1} END {exit !found}'
if command -v k3s >/dev/null || sudo test -e /etc/rancher/k3s || sudo test -e /var/lib/rancher/k3s; then
  sudo grep -Fxq "$3 $4 $2" /etc/rancher/catalog-lan-owner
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
  "${ssh_cmd[@]}" "$origin" 'sudo -n cat /var/lib/rancher/k3s/server/agent-token' |
    "${ssh_cmd[@]}" "$dst" 'sudo -n install -d -m700 /etc/catalog-lan && sudo -n install -m600 /dev/stdin /etc/catalog-lan/agent-token'
fi
"${ssh_cmd[@]}" "$dst" bash -s -- "$1" "$ip" "$name" "$iface" "$server" "$VERSION" <<'REMOTE'
set -euo pipefail
sudo -n mkdir -p /etc/rancher
printf '%s %s %s\n' "$5" "$3" "$2" | sudo -n tee /etc/rancher/catalog-lan-owner >/dev/null
args=(agent --server "https://$5:6443" --token-file /etc/catalog-lan/agent-token)
if [[ "$1" == 0 ]]; then
  sudo -n install -d -m700 /etc/catalog-lan
  sudo -n sh -ec 'umask 077; f=/etc/catalog-lan/agent-secret; if ! test -s "$f"; then openssl rand -hex 32 > "$f.tmp" && mv "$f.tmp" "$f"; fi'
  args=(server --disable servicelb --secrets-encryption --advertise-address "$2" --agent-token-file /etc/catalog-lan/agent-secret)
fi
installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl -fsSL https://get.k3s.io -o "$installer"
sudo -n env INSTALL_K3S_VERSION="$6" sh "$installer" "${args[@]}" --node-name "$3" --node-ip "$2" --flannel-iface "$4"
REMOTE
"${ssh_cmd[@]}" "$origin" bash -s -- "$name" <<'REMOTE'
set -eu
for n in $(seq 1 90); do
  sudo -n k3s kubectl get node "$1" >/dev/null 2>&1 && break
  sleep 2
done
sudo -n k3s kubectl wait "node/$1" --for=condition=Ready --timeout=180s
REMOTE
