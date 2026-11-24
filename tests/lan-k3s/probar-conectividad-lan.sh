#!/usr/bin/env bash
# Comprobación de conectividad LAN entre nodos K3s (Edgar y Daniela)
# Uso: bash probar-conectividad-lan.sh <IP_DESTINO> [TIPO_NODO: server|agent]
set -euo pipefail

target_ip="${1:?Indica la IP del nodo destino (ejemplo: bash probar-conectividad-lan.sh 192.168.1.X)}"
role="${2:-server}"

echo "============================================================"
echo "  Prueba de Conectividad LAN para Clúster K3s"
echo "  Destino: $target_ip (Rol esperado: $role)"
echo "  Fecha UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

# 1. ICMP Ping básico
echo ""
echo "[1/4] Prueba ICMP Ping a $target_ip..."
if ping -c 3 -W 2 "$target_ip"; then
  echo "  -> Ping: ÉXITO. Hay conectividad L3 directa en la LAN."
else
  echo "  -> Ping: FALLO. Posible aislamiento de clientes Wi-Fi (AP Isolation) o firewall bloqueando ICMP." >&2
fi

# 2. Prueba de API K3s (puerto 6443/TCP)
echo ""
echo "[2/4] Prueba de puerto 6443/TCP (API Server K3s)..."
if curl --silent --show-error --connect-timeout 4 --insecure "https://$target_ip:6443/livez" >/dev/null 2>&1; then
  echo "  -> Puerto 6443: ÉXITO. Servidor K3s accesible y respondiendo en HTTPS."
elif nc -z -w 3 "$target_ip" 6443 2>/dev/null; then
  echo "  -> Puerto 6443: TCP ABIERTO (servidor iniciando o livez pendiente)."
else
  echo "  -> Puerto 6443: NO ALCANZABLE. Si el destino es el servidor K3s, comprueba que el servicio k3s esté activo y el firewall permita 6443/TCP."
fi

# 3. Prueba de Kubelet (puerto 10250/TCP)
echo ""
echo "[3/4] Prueba de puerto 10250/TCP (Kubelet)..."
if nc -z -w 3 "$target_ip" 10250 2>/dev/null; then
  echo "  -> Puerto 10250: TCP ABIERTO."
else
  echo "  -> Puerto 10250: CERRADO o no alcanzable (normal si K3s todavía no está iniciado en el nodo destino)."
fi

# 4. Verificación de Flannel VXLAN (puerto 8472/UDP)
echo ""
echo "[4/4] Verificación de requisitos Flannel VXLAN (8472/UDP)..."
echo "  Nota: Flannel usa 8472/UDP para la red overlay entre pods de distintos nodos."
echo "  Comprueba que no existan reglas iptables/UFW bloqueando UDP 8472 entre ambas IPs."
if command -v nc >/dev/null 2>&1; then
  if nc -z -u -w 2 "$target_ip" 8472 2>/dev/null; then
    echo "  -> Puerto 8472/UDP: sin rechazo ICMP inmediato."
  fi
fi

echo ""
echo "============================================================"
echo "  Diagnóstico de conectividad finalizado."
echo "============================================================"
