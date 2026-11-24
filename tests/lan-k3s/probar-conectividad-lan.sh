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

# El rol corresponde al destino. Antes de instalar, un puerto cerrado es esperable.
case "$role" in
  server) nc -z -w 3 "$target_ip" 6443 && echo '6443/TCP accesible' || echo '6443/TCP sin conexión' ;;
  agent) echo 'El agente no expone la API en 6443' ;;
  *) echo 'Rol esperado: server o agent' >&2; exit 2 ;;
esac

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
echo "Confirmar UDP en ambos sentidos mediante captura en el receptor o tráfico entre pods en nodos distintos."

echo ""
echo "============================================================"
echo "  Diagnóstico de conectividad finalizado."
echo "============================================================"
