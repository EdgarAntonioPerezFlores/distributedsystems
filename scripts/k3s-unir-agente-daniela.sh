#!/usr/bin/env bash
# Bloque 10 — Une catalog-agent-daniela (Ubuntu 24.04 en WSL2) al clúster como agente K3s.
# Ejecutar DENTRO de la distribución WSL2 de Daniela, como root. Simulación por defecto.
#   sudo bash scripts/k3s-unir-agente-daniela.sh <IP_SERVIDOR> <IP_LAN_DE_ESTE_NODO> [--confirmar]
# El token se lee de TOKEN_FILE (por defecto /etc/rancher/k3s/agent-token, modo 0600); nunca se pasa por argv.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K3S_VERSION="${K3S_VERSION:-v1.33.5+k3s1}"
NODE_NAME="${NODE_NAME:-catalog-agent-daniela}"
TOKEN_FILE="${TOKEN_FILE:-/etc/rancher/k3s/agent-token}"
K3S_LOCAL_BIN="${K3S_LOCAL_BIN:-$SCRIPT_DIR/k3s-${K3S_VERSION}-amd64}"
K3S_INSTALL_SCRIPT="${K3S_INSTALL_SCRIPT:-$SCRIPT_DIR/get-k3s-install.sh}"
SERVER_IP="${1:?Uso: sudo bash $0 <IP_SERVIDOR> <IP_LAN_NODO> [--confirmar]}"
NODE_IP="${2:?Uso: sudo bash $0 <IP_SERVIDOR> <IP_LAN_NODO> [--confirmar]}"
CONFIRMAR="${3:-}"
fallos=0
ok()   { echo "  [OK]    $*"; }
bad()  { echo "  [FALLO] $*" >&2; fallos=$((fallos + 1)); }
warn() { echo "  [AVISO] $*"; }

echo "=== Preflight de catalog-agent-daniela (K3s ${K3S_VERSION}) ==="
[[ $EUID -eq 0 ]] && ok "ejecutando como root" || bad "se requiere root (sudo)"
[[ "$(systemctl is-system-running 2>/dev/null || true)" =~ ^(running|degraded)$ ]] && ok "systemd activo" || bad "systemd no está activo (habilitar [boot] systemd=true en /etc/wsl.conf y reiniciar WSL)"
[[ -f /sys/fs/cgroup/cgroup.controllers ]] && ok "cgroups v2" || bad "cgroups v2 no disponible"
python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1]); ipaddress.IPv4Address(sys.argv[2])' "$SERVER_IP" "$NODE_IP" 2>/dev/null && ok "direcciones IPv4 válidas" || bad "IP inválida"

IFACE="$(ip -4 -o addr | awk -v ip="$NODE_IP" '$4 ~ "^"ip"/" {print $2; exit}')"
if [[ -n "$IFACE" ]]; then
  ok "la IP ${NODE_IP} pertenece a la interfaz ${IFACE}"
  CIDR="$(ip -4 -o addr show dev "$IFACE" | awk -v ip="$NODE_IP" '$4 ~ "^"ip"/" {print $4; exit}')"
  python3 - "$SERVER_IP" "$CIDR" <<'PY' && ok "servidor y nodo comparten subred (${CIDR})" || bad "servidor fuera de la subred ${CIDR}: WSL2 en modo NAT no es alcanzable desde la LAN; usar networkingMode=mirrored"
import ipaddress, sys
net = ipaddress.ip_interface(sys.argv[2]).network
sys.exit(0 if ipaddress.ip_address(sys.argv[1]) in net else 1)
PY
else
  bad "la IP ${NODE_IP} no está asignada a ninguna interfaz de WSL2 (con NAT, WSL2 usa 172.x; activar mirrored en .wslconfig)"
fi

if command -v wslinfo >/dev/null 2>&1; then
  modo="$(wslinfo --networking-mode 2>/dev/null || echo desconocido)"
  [[ "$modo" == "mirrored" ]] && ok "modo de red WSL: mirrored" || warn "modo de red WSL: ${modo} (se recomienda mirrored)"
fi
nc -z -w 3 "$SERVER_IP" 6443 && ok "TCP 6443 alcanzable en ${SERVER_IP}" || bad "TCP 6443 no alcanzable en ${SERVER_IP}"
curl -sk --max-time 5 -o /dev/null -w '' "https://${SERVER_IP}:6443/cacerts" && ok "API K3s responde (/cacerts)" || bad "el servidor K3s no respondió por HTTPS"
mem_mb="$(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo)"
(( mem_mb >= 2048 )) && ok "memoria disponible ${mem_mb} MiB" || bad "memoria disponible ${mem_mb} MiB (< 2048)"
disk_gb="$(df -BG --output=avail / | tail -1 | tr -dc 0-9)"
(( disk_gb >= 10 )) && ok "disco libre ${disk_gb} GiB" || bad "disco libre ${disk_gb} GiB (< 10)"
if [[ -f "$TOKEN_FILE" ]]; then
  [[ "$(stat -c %a "$TOKEN_FILE")" == "600" ]] && ok "token presente con modo 0600" || bad "${TOKEN_FILE} debe tener modo 0600"
else
  bad "falta ${TOKEN_FILE} (copiar el token por USB; ver scripts/k3s-bloque10.sh token-servidor)"
fi
if [[ -f "$K3S_INSTALL_SCRIPT" ]] && { [[ -x /usr/local/bin/k3s ]] || [[ -f "$K3S_LOCAL_BIN" ]]; }; then
  ok "instalador K3s offline listo (${K3S_INSTALL_SCRIPT})"
else
  warn "sin instalador offline completo en ${SCRIPT_DIR}; requerirá salida HTTPS a get.k3s.io"
fi
systemctl is-active --quiet k3s-agent 2>/dev/null && warn "k3s-agent ya está activo: la instalación sería una reconfiguración"

if (( fallos > 0 )); then echo "Preflight con ${fallos} fallo(s). No se modifica nada." >&2; exit 1; fi
if [[ "$CONFIRMAR" != "--confirmar" ]]; then
  echo "Simulación completa: todo OK. Repetir con --confirmar para instalar el agente."
  exit 0
fi

echo "=== Instalando agente K3s ${K3S_VERSION} ==="
install -d -m 0700 /etc/rancher/k3s
if [[ -f /etc/rancher/k3s/config.yaml ]]; then
  cp -p /etc/rancher/k3s/config.yaml "/etc/rancher/k3s/config.yaml.bak-$(date -u +%Y%m%dT%H%M%SZ)"
fi
umask 077
cat > /etc/rancher/k3s/config.yaml <<EOF
server: "https://${SERVER_IP}:6443"
token-file: "${TOKEN_FILE}"
node-name: "${NODE_NAME}"
node-ip: "${NODE_IP}"
flannel-iface: "${IFACE}"
EOF
chmod 0600 /etc/rancher/k3s/config.yaml
if [[ ! -x /usr/local/bin/k3s && -f "$K3S_LOCAL_BIN" ]]; then
  install -m 0755 "$K3S_LOCAL_BIN" /usr/local/bin/k3s
fi
if [[ -n "${K3S_INSTALL_SCRIPT:-}" && -f "${K3S_INSTALL_SCRIPT}" && -x /usr/local/bin/k3s ]]; then
  echo "Modo offline: usando binario /usr/local/bin/k3s e instalador local ${K3S_INSTALL_SCRIPT}"
  INSTALL_K3S_SKIP_DOWNLOAD=true INSTALL_K3S_EXEC="agent" sh "${K3S_INSTALL_SCRIPT}"
else
  curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION="${K3S_VERSION}" INSTALL_K3S_EXEC="agent" sh -
fi
systemctl is-active k3s-agent
echo "Agente iniciado. En el servidor: bash scripts/k3s-bloque10.sh verificar"
