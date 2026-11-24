#!/usr/bin/env bash
# Diagnóstico del entorno Ubuntu (Edgar) para K3s
# OPERACIÓN DE SOLO LECTURA. No modifica el sistema.
set -euo pipefail

echo "============================================================"
echo "  Diagnóstico de Host Ubuntu (Edgar) para Clúster K3s"
echo "  Fecha UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo ""
echo "--- [1/8] Sistema Operativo y Kernel ---"
uname -a
lsb_release -d 2>/dev/null || cat /etc/os-release | grep PRETTY_NAME

echo ""
echo "--- [2/8] CPU y Memoria RAM ---"
nproc_count=$(nproc)
echo "vCPUs lógicas: $nproc_count"
free -h

echo ""
echo "--- [3/8] Almacenamiento en Disco ---"
df -h /

echo ""
echo "--- [4/8] Interfaces de Red e IPs Asignadas ---"
ip -brief address show || ip addr show

echo ""
echo "--- [5/8] Tabla de Rutas y Salida Predeterminada ---"
ip route show

echo ""
echo "--- [6/8] Estado de Puertos Relevantes para K3s ---"
for port in 6443 10250 8472 2379 2380 80 443; do
  if ss -tuln | grep -q ":$port "; then
    echo "  - Puerto $port: EN USO"
  else
    echo "  - Puerto $port: LIBRE"
  fi
done

echo ""
echo "--- [7/8] Estado de Docker y Cgroups ---"
if command -v docker >/dev/null 2>&1; then
  docker --version
  echo "Docker corriendo: $(systemctl is-active docker 2>/dev/null || echo 'desconocido')"
else
  echo "Docker no instalado o no en PATH."
fi
if [[ -f /sys/fs/cgroup/cgroup.controllers ]]; then
  echo "Cgroups: v2 (disponible)"
else
  echo "Cgroups: v1 o híbrido"
fi

echo ""
echo "--- [8/8] Requisitos K3s ---"
swap_status=$(swapon --show 2>/dev/null || echo "")
if [[ -z "$swap_status" ]]; then
  echo "Swap: Desactivado (óptimo para K3s)"
else
  echo "Swap: Activo (K3s moderno lo soporta, pero monitorear memoria)"
fi

echo ""
echo "============================================================"
echo "  Diagnóstico completado."
echo "============================================================"
