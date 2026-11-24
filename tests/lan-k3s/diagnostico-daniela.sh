#!/usr/bin/env bash
# Diagnóstico de Ubuntu WSL2 (Daniela) para incorporación como agente K3s
# OPERACIÓN DE SOLO LECTURA. No modifica el sistema.
set -euo pipefail

echo "============================================================"
echo "  Diagnóstico de Ubuntu WSL2 (Daniela) para Agente K3s"
echo "  Fecha UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo ""
echo "--- [1/7] Kernel y Versión de Linux WSL2 ---"
uname -r
if grep -qi microsoft /proc/version; then
  echo "Entorno WSL2 confirmado: $(grep -i microsoft /proc/version | head -1)"
else
  echo "ADVERTENCIA: No parece ser un kernel de Microsoft WSL2."
fi

echo ""
echo "--- [2/7] Systemd en WSL2 ---"
if command -v systemctl >/dev/null 2>&1; then
  running=$(systemctl is-system-running 2>/dev/null || echo "iniciando")
  echo "systemd estado: $running"
else
  echo "ERROR: systemctl no encontrado. K3s agent requiere systemd."
fi

echo ""
echo "--- [3/7] Cgroups v2 ---"
if [[ -f /sys/fs/cgroup/cgroup.controllers ]]; then
  echo "Cgroups v2 activo: $(cat /sys/fs/cgroup/cgroup.controllers)"
else
  echo "ERROR: cgroups v2 no detectado en /sys/fs/cgroup/"
fi

echo ""
echo "--- [4/7] Memoria y CPU en WSL2 ---"
echo "vCPUs: $(nproc)"
free -h

echo ""
echo "--- [5/7] Almacenamiento en WSL2 ---"
df -h /

echo ""
echo "--- [6/7] Red e Interfaz eth0 en WSL2 ---"
ip -brief address show || ip addr show
echo "DNS configurado:"
cat /etc/resolv.conf | grep nameserver || true

echo ""
echo "--- [7/7] Modo de Red y Conectividad Saliente ---"
if command -v wslinfo >/dev/null; then wslinfo --networking-mode; else echo 'Modo efectivo de WSL sin verificar'; fi
default_gw=$(ip route show default | awk '{print $3}' || echo "no_encontrado")
echo "Gateway predeterminado: $default_gw"
if ping -c 1 -W 2 "$default_gw" >/dev/null 2>&1; then
  echo "Conectividad con Gateway Windows: OK"
else
  echo "ADVERTENCIA: Gateway no responde a ping (puede ser normal por firewall)."
fi

echo ""
echo "============================================================"
echo "  Diagnóstico WSL2 completado."
echo "============================================================"
