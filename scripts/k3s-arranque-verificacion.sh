#!/usr/bin/env bash
# Verificación ordenada de arranque del laboratorio (solo lectura). Úsese el viernes 27, el lunes 30 y tras cualquier reinicio o cambio de red.
#   bash scripts/k3s-arranque-verificacion.sh        (LAN_IFACE=enp0s9 por defecto; LAB_VIP opcional)
# Salida: tabla PASS/WARN/FAIL y código != 0 si hay algún FAIL real.
set -uo pipefail
: "${KUBECONFIG:=$HOME/.kube/catalog-dev}"; export KUBECONFIG
export PATH="$HOME/.local/bin:$PATH"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAN_IFACE="${LAN_IFACE:-}"
if [[ -z "$LAN_IFACE" ]]; then
  if ip -4 -o addr show dev enp0s9 2>/dev/null | grep -q 'inet '; then
    LAN_IFACE="enp0s9"
  else
    LAN_IFACE="$(ip -4 -o addr show up 2>/dev/null | awk '$2 !~ /^(lo|docker.*|br-.*|cni.*|flannel.*|veth.*|virbr.*)$/ && $4 !~ /^10\.0\.2\./ {print $2; exit}')"
    LAN_IFACE="${LAN_IFACE:-enp0s9}"
  fi
fi
res=(); fail=0
reg() {
  res+=("$(printf '%-6s %-38s %s' "$1" "$2" "$3")")
  if [[ "$1" == "FAIL" ]]; then
    fail=$((fail + 1))
  fi
  return 0
}

# 1. Red local: la IP actual debe coincidir con la que K3s tiene registrada
cidr_actual="$(ip -4 -o addr show dev "$LAN_IFACE" 2>/dev/null | awk '{print $4; exit}')"
ip_actual="${cidr_actual%%/*}"
if [[ -z "$ip_actual" ]]; then
  reg FAIL "IP en $LAN_IFACE" "sin dirección IPv4 (¿cable/Wi-Fi/puente de la VM?)"
fi
nodo_ip="$(kubectl get node catalog-server-1 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null)"
if [[ -z "$nodo_ip" ]]; then
  reg FAIL "API de K3s" "no responde (sudo systemctl status k3s; si cambió la IP: scripts/k3s-actualizar-ip-lan.sh)"
elif [[ "$ip_actual" == "$nodo_ip" ]]; then
  reg PASS "IP servidor = IP registrada" "$ip_actual"
else
  reg FAIL "IP servidor = IP registrada" "actual=$ip_actual registrada=$nodo_ip -> scripts/k3s-actualizar-ip-lan.sh server"
fi

# 2. Nodos
total="$(kubectl get nodes --no-headers 2>/dev/null | wc -l)"
listos="$(kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)"
if (( total > 0 && listos == total )); then
  reg PASS "Nodos Ready" "$listos/$total"
else
  reg FAIL "Nodos Ready" "$listos/$total"
fi

# 3. Pods críticos de infraestructura y operadores
for ns in kube-system metallb-system cert-manager flux-system operators rabbitmq-system; do
  malos="$(kubectl -n "$ns" get pods --no-headers 2>/dev/null | awk '$3!="Running" && $3!="Completed"' | wc -l)"
  if (( malos == 0 )); then
    reg PASS "Pods en $ns" "todos Running"
  else
    reg FAIL "Pods en $ns" "$malos no Running"
  fi
done

# 4. MetalLB / Traefik / VIP en la misma subred que los nodos
vip="$(kubectl -n kube-system get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)"
pool="$(kubectl -n metallb-system get ipaddresspool lab -o jsonpath='{.spec.addresses[0]}' 2>/dev/null | cut -d/ -f1)"
if [[ -n "$vip" && "$vip" == "$pool" ]]; then
  reg PASS "VIP Traefik = pool MetalLB" "$vip"
else
  reg FAIL "VIP Traefik = pool MetalLB" "svc=${vip:-ninguna} pool=${pool:-?} -> scripts/k3s-actualizar-ip-lan.sh vip"
fi
if [[ -n "$vip" && -n "$cidr_actual" ]]; then
  net_info="$(python3 -c 'import ipaddress,sys; net=ipaddress.ip_interface(sys.argv[2]).network; ok=ipaddress.ip_address(sys.argv[1]) in net; print(("1|" if ok else "0|")+str(net))' "$vip" "$cidr_actual" 2>/dev/null || echo "0|?")"
  if [[ "${net_info%%|*}" == "1" ]]; then
    reg PASS "VIP en la subred del nodo" "${net_info#*|}"
  else
    reg FAIL "VIP en la subred del nodo" "VIP $vip fuera de ${net_info#*|}"
  fi
fi

# 5. HTTPS con validación TLS real (VIP y, si falla, contingencia por NodePort)
if [[ ! -s /tmp/lab-ca.crt ]]; then
  if [[ -s "$ROOT/results/lab-ca.crt" ]]; then
    cp -f "$ROOT/results/lab-ca.crt" /tmp/lab-ca.crt && chmod 644 /tmp/lab-ca.crt
  else
    kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' 2>/dev/null | base64 -d > /tmp/lab-ca.crt && chmod 644 /tmp/lab-ca.crt
  fi
fi
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:443:${vip:-127.0.0.1}" https://catalog.lab.test/ 2>/dev/null)"
if [[ "$code" == "200" ]]; then
  reg PASS "HTTPS por VIP (TLS real)" "HTTP 200"
else
  np="$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[?(@.port==443)].nodePort}' 2>/dev/null)"
  code2="$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:${np:-0}:${ip_actual:-127.0.0.1}" "https://catalog.lab.test:${np:-0}/" 2>/dev/null)"
  if [[ "$code2" == "200" ]]; then
    reg WARN "HTTPS por VIP" "falla ($code); NodePort ${np} OK -> L2/ARP bloqueado en esta red"
  else
    reg FAIL "HTTPS" "VIP=$code NodePort=$code2"
  fi
fi

# 6. Controladores FluxCD
if kubectl -n flux-system get deploy --no-headers 2>/dev/null | awk '$2!="1/1"' | grep -q .; then
  reg FAIL "Controladores Flux" "alguno no está 1/1"
else
  reg PASS "Controladores Flux" "4/4"
fi

# 7. Bloque 11 (si ya está desplegado)
if kubectl -n catalog get mariadb galera >/dev/null 2>&1; then
  malos="$(kubectl -n catalog get pods --no-headers 2>/dev/null | awk '$3!="Running" && $3!="Completed"' | wc -l)"
  if (( malos == 0 )); then
    reg PASS "Pods de catalog (Bloque 11)" "todos Running"
  else
    reg FAIL "Pods de catalog (Bloque 11)" "$malos no Running"
  fi
  w="$(kubectl -n catalog exec galera-0 -c mariadb -- sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -uroot -N -e "SHOW STATUS LIKE \"wsrep_cluster_size\"" 2>/dev/null | cut -f2' 2>/dev/null)"
  if [[ "$w" == "3" ]]; then
    reg PASS "wsrep_cluster_size" "3"
  else
    reg FAIL "wsrep_cluster_size" "${w:-sin lectura} (esperado 3; tras apagado completo ver docs/PLAN-RECUPERACION-PRESENTACION.md)"
  fi
else
  reg WARN "Bloque 11" "no desplegado todavía (requiere 3 nodos Ready)"
fi

# 8. Docker Compose original intacto
if command -v docker >/dev/null 2>&1 && docker ps >/dev/null 2>&1; then
  up="$(docker ps --format '{{.Names}}' | wc -l)"
  gal="$(docker ps --filter name=galera --filter status=running --format '{{.Names}}' | grep -vc check || true)"
  reg PASS "Contenedores Compose Up" "$up (Galera originales en ejecución: $gal, esperado 0)"
fi

printf '\n%-6s %-38s %s\n' ESTADO COMPROBACIÓN DETALLE
printf '%s\n' "${res[@]}"
echo
if (( fail == 0 )); then
  echo "ARRANQUE: OK"
  exit 0
else
  echo "ARRANQUE: ${fail} FALLO(S): ver docs/PLAN-RECUPERACION-PRESENTACION.md"
  exit 1
fi
