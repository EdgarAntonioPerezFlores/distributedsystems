#!/usr/bin/env bash
# Prepara o actualiza la configuración declarativa en /etc/rancher/k3s/config.yaml,
# KUBECONFIG o la VIP de MetalLB al cambiar de red (ej. casa -> universidad),
# respaldando cualquier archivo previo con modo 0600, sin reinstalar K3s ni borrar certificados.
# Por seguridad opera en MODO SIMULACIÓN a menos que se pase --confirmar.
#
# Uso:
#   bash scripts/k3s-actualizar-ip-lan.sh detectar
#   sudo bash scripts/k3s-actualizar-ip-lan.sh server <INTERFAZ_LAN> [NOMBRE_NODO] [IP_EXPLICITA] [--confirmar]
#   sudo bash scripts/k3s-actualizar-ip-lan.sh agent  <INTERFAZ_LAN> <IP_SERVIDOR> [NOMBRE_NODO] [IP_EXPLICITA] [--confirmar]
#   KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh kubeconfig <NUEVA_IP_SERVIDOR> [NOMBRE_CLUSTER] [--confirmar]
#   KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh vip <NUEVA_LAB_VIP> <CIDR_SUBRED_LAN> [--confirmar]
set -euo pipefail
umask 077

confirm_flag=""
args=()
for arg in "$@"; do
  if [[ "$arg" == "--confirmar" ]]; then
    confirm_flag="--confirmar"
  else
    args+=("$arg")
  fi
done
set -- "${args[@]}"

role="${1:?Uso: $0 detectar|server|agent|kubeconfig|vip ... [--confirmar]}"
iface="${2:-}"

detect_ip() {
  ip -4 -o addr show dev "$1" | awk 'split($4,a,"/") {print a[1]; exit}'
}

backup_config() {
  local cfg="/etc/rancher/k3s/config.yaml"
  if test -s "$cfg"; then
    local bak="${cfg}.bak-$(date -u +%Y%m%dT%H%M%SZ)"
    cp -p "$cfg" "$bak"
    chmod 600 "$bak"
    echo "Respaldo creado: $bak"
  fi
}

existing_yaml_val() {
  local key="$1" cfg="/etc/rancher/k3s/config.yaml"
  if [[ -r "$cfg" ]]; then
    awk -F': *' -v k="$key" '$1==k {gsub(/["'\'']/, "", $2); print $2; exit}' "$cfg"
  fi
}

case "$role" in
  detectar)
    echo "=== Detección de Red LAN e Integridad K3s (Solo Lectura) ==="
    python3 - "${KUBECONFIG:-$HOME/.kube/catalog-dev}" <<'PY'
import ipaddress, json, os, re, subprocess

def sh(cmd):
    try:
        return subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True).strip()
    except Exception:
        return ""

raw_addr = sh(["ip", "-4", "-o", "addr", "show", "up"])
candidates = []
for line in raw_addr.splitlines():
    parts = line.split()
    if len(parts) < 4:
        continue
    dev, cidr = parts[1], parts[3]
    if re.match(r"^(lo|docker\d*|br-.*|cni\d*|flannel.*|veth.*|virbr.*)$", dev):
        continue
    ip_str = cidr.split("/")[0]
    note = "VirtualBox NAT (no enrutable en LAN)" if cidr.startswith("10.0.2.") else "Candidata LAN"
    print(f"  Interfaz activa: {dev:12} CIDR={cidr:18} ({note})")
    if not cidr.startswith("10.0.2."):
        candidates.append((dev, ip_str, str(ipaddress.ip_interface(cidr).network)))

gw = sh(["ip", "route", "show", "default"])
if gw:
    print(f"  Ruta por defecto: {gw}")

kc = os.sys.argv[1]
env = dict(os.environ, KUBECONFIG=kc)
if os.path.isfile(kc):
    srv_url = sh(["kubectl", "--kubeconfig", kc, "config", "view", "--minify", "-o", "jsonpath={.clusters[0].cluster.server}"])
    print(f"  KUBECONFIG ({kc}): server={srv_url or 'N/D'}")
    nodes_raw = sh(["kubectl", "--kubeconfig", kc, "get", "nodes", "-o", "json"])
    if nodes_raw:
        items = json.loads(nodes_raw).get("items", [])
        for n in items:
            nm = n["metadata"]["name"]
            nip = next((a["address"] for a in n["status"].get("addresses", []) if a["type"] == "InternalIP"), "?")
            st = next((c["status"] for c in n["status"].get("conditions", []) if c["type"] == "Ready"), "?")
            print(f"  Nodo K3s: {nm:24} InternalIP={nip:15} Ready={st}")
        vip = sh(["kubectl", "--kubeconfig", kc, "-n", "kube-system", "get", "svc", "traefik", "-o", "jsonpath={.status.loadBalancer.ingress[0].ip}"])
        np = sh(["kubectl", "--kubeconfig", kc, "-n", "kube-system", "get", "svc", "traefik", "-o", "jsonpath={.spec.ports[?(@.port==443)].nodePort}"])
        print(f"  Traefik:  LAB_VIP={vip or 'N/D':15} NodePort_HTTPS={np or '32711'}")

if candidates:
    dev, ip_str, net_cidr = candidates[0]
    print("\n--- Comandos sugeridos si cambió la red LAN ---")
    print(f"  1) Servidor:   sudo bash scripts/k3s-actualizar-ip-lan.sh server {dev} catalog-server-1 --confirmar && sudo systemctl restart k3s")
    print(f"  2) Kubeconfig: KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh kubeconfig {ip_str} default --confirmar")
    print(f"  3) Agente VM:  sudo bash scripts/k3s-actualizar-ip-lan.sh agent enp0s8 {ip_str} k3s-agent-edgar --confirmar && sudo systemctl restart k3s-agent")
    print(f"  4) MetalLB:    KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh vip <VIP_LIBRE_EN_{net_cidr}> {net_cidr} --confirmar")
    print(f"  5) Alternativa sin MetalLB L2 (NodePort): https://catalog.lab.test:32711 (apuntando a {ip_str})")
else:
    print("\n[AVISO] No se detectó interfaz LAN puenteada activa (revisar Adaptador Puente en VirtualBox o Wi-Fi).")
PY
    ;;
  server)
    [[ -n "$iface" ]] || { echo "Indica la interfaz LAN (ej. enp0s9)" >&2; exit 2; }
    node_name="${3:-catalog-server-1}"
    node_ip="${4:-$(detect_ip "$iface")}"
    [[ -n "$node_ip" ]] || { echo "Error: no se detectó IPv4 en la interfaz $iface" >&2; exit 1; }
    python3 -c 'import ipaddress,sys; ip=ipaddress.IPv4Address(sys.argv[1]); assert not (ip.is_loopback or ip.is_multicast or ip.is_unspecified)' "$node_ip"
    echo "Simulación server: nodo=$node_name interfaz=$iface nueva_ip=$node_ip"
    if [[ "$confirm_flag" != "--confirmar" ]]; then
      echo "Modo simulación (sin cambios en /etc/rancher/k3s/config.yaml). Agregue --confirmar para escribir."
      exit 0
    fi
    install -d -m 700 /etc/catalog-lan /etc/rancher/k3s
    prev_token_file="$(existing_yaml_val agent-token-file || true)"
    backup_config
    printf '%s %s %s\n' "$node_ip" "$node_name" "$node_ip" > /etc/rancher/catalog-lan-owner
    cat > /etc/rancher/k3s/audit.yaml <<'POLICY'
apiVersion: audit.k8s.io/v1
kind: Policy
rules:
- level: Metadata
POLICY
    token_line=""
    if [[ -n "$prev_token_file" ]]; then
      token_line="agent-token-file: \"$prev_token_file\""
    elif test -s /etc/catalog-lan/agent-secret; then
      token_line='agent-token-file: "/etc/catalog-lan/agent-secret"'
    fi
    {
      echo "node-name: \"$node_name\""
      echo "node-ip: \"$node_ip\""
      echo "advertise-address: \"$node_ip\""
      echo "flannel-iface: \"$iface\""
      echo "disable:"
      echo "  - servicelb"
      echo "  - traefik"
      echo "secrets-encryption: true"
      [[ -n "$token_line" ]] && echo "$token_line"
      echo "tls-san:"
      echo "  - \"$node_ip\""
      echo "  - \"$node_name\""
      echo "  - \"catalog.lab.test\""
      echo "kube-apiserver-arg:"
      echo "  - \"audit-policy-file=/etc/rancher/k3s/audit.yaml\""
      echo "  - \"audit-log-path=/var/lib/rancher/k3s/server/logs/audit.log\""
      echo "  - \"audit-log-maxbackup=3\""
      echo "  - \"audit-log-maxsize=50\""
    } > /etc/rancher/k3s/config.yaml
    chmod 600 /etc/rancher/k3s/config.yaml
    echo "Configuración de servidor escrita en /etc/rancher/k3s/config.yaml para $node_name ($node_ip en $iface)."
    echo "Ejecute manualmente para aplicar: sudo systemctl restart k3s"
    ;;
  agent)
    [[ -n "$iface" ]] || { echo "Indica la interfaz LAN del agente (ej. enp0s8 o eth0)" >&2; exit 2; }
    server_ip="${3:?Indica la IPv4 LAN actual del servidor K3s}"
    node_name="${4:-$(hostname -s)}"
    node_ip="${5:-$(detect_ip "$iface")}"
    [[ -n "$node_ip" ]] || { echo "Error: no se detectó IPv4 en la interfaz $iface" >&2; exit 1; }
    python3 -c 'import ipaddress,sys
for raw in sys.argv[1:]:
    ip=ipaddress.IPv4Address(raw)
    assert not (ip.is_loopback or ip.is_multicast or ip.is_unspecified)' "$server_ip" "$node_ip"
    echo "Simulación agent: nodo=$node_name interfaz=$iface nueva_ip=$node_ip -> server=https://$server_ip:6443"
    if [[ "$confirm_flag" != "--confirmar" ]]; then
      echo "Modo simulación (sin cambios en /etc/rancher/k3s/config.yaml). Agregue --confirmar para escribir."
      exit 0
    fi
    install -d -m 700 /etc/catalog-lan /etc/rancher/k3s
    prev_tok="$(existing_yaml_val token-file || true)"
    if [[ -z "$prev_tok" ]]; then
      if [[ -f /etc/rancher/k3s/agent-token ]]; then
        prev_tok="/etc/rancher/k3s/agent-token"
      else
        prev_tok="/etc/catalog-lan/agent-token"
      fi
    fi
    backup_config
    printf '%s %s %s\n' "$server_ip" "$node_name" "$node_ip" > /etc/rancher/catalog-lan-owner
    cat > /etc/rancher/k3s/config.yaml <<CFG
server: "https://$server_ip:6443"
token-file: "$prev_tok"
node-name: "$node_name"
node-ip: "$node_ip"
flannel-iface: "$iface"
CFG
    chmod 600 /etc/rancher/k3s/config.yaml
    echo "Configuración de agente escrita en /etc/rancher/k3s/config.yaml para $node_name ($node_ip en $iface -> https://$server_ip:6443, token-file=$prev_tok)."
    echo "Ejecute manualmente para aplicar: sudo systemctl restart k3s-agent"
    ;;
  kubeconfig)
    : "${KUBECONFIG:?Define KUBECONFIG con la ruta del archivo kubeconfig privado}"
    [[ -n "$iface" ]] || { echo "Indica la nueva IPv4 del servidor K3s" >&2; exit 2; }
    new_server_ip="$iface"
    expected_cluster="${3:-default}"
    test -f "$KUBECONFIG" && test -r "$KUBECONFIG" || { echo "Error: KUBECONFIG no existe o no es legible ($KUBECONFIG)" >&2; exit 1; }
    python3 -c 'import ipaddress,sys; ip=ipaddress.IPv4Address(sys.argv[1]); assert not (ip.is_loopback or ip.is_multicast or ip.is_unspecified)' "$new_server_ip"
    if [[ "$confirm_flag" != "--confirmar" ]]; then
      echo "Modo simulación kubeconfig: se actualizaría el clúster '$expected_cluster' en $KUBECONFIG a https://${new_server_ip}:6443. Agregue --confirmar para escribir."
      exit 0
    fi
    bak="${KUBECONFIG}.bak-$(date -u +%Y%m%dT%H%M%SZ)"
    tmp=$(mktemp "${KUBECONFIG}.tmp.XXXXXXXX")
    chmod 600 "$tmp"
    cp -p "$KUBECONFIG" "$bak"
    chmod 600 "$bak"
    cleanup_kubeconfig() {
      local rc=$?
      rm -f "$tmp"
      if (( rc != 0 )) && [[ -f "$bak" ]]; then
        cp -p "$bak" "$KUBECONFIG"
        chmod 600 "$KUBECONFIG"
        echo "Error detectado: se restauró KUBECONFIG desde el respaldo $bak" >&2
      fi
      exit "$rc"
    }
    trap cleanup_kubeconfig EXIT
    python3 - "$KUBECONFIG" "$tmp" "$expected_cluster" "$new_server_ip" <<'PY'
import os, re, sys, yaml
src, dst, cluster_name, new_ip = sys.argv[1:5]
with open(src, "r", encoding="utf-8") as f:
    data = yaml.safe_load(f)
if not isinstance(data, dict) or data.get("kind") != "Config":
    sys.exit("Error: KUBECONFIG no tiene estructura kind: Config válida")
clusters = data.get("clusters") or []
target = [c for c in clusters if isinstance(c, dict) and c.get("name") == cluster_name]
if len(target) != 1:
    sys.exit(f"Error: no se encontró un único clúster '{cluster_name}' en KUBECONFIG")
c_obj = target[0].get("cluster") or {}
old_server = c_obj.get("server", "")
if not re.match(r"^https://[0-9.]+:6443$", old_server):
    sys.exit(f"Error: endpoint actual inesperado en '{cluster_name}': {old_server}")
if not c_obj.get("certificate-authority-data") and not c_obj.get("certificate-authority"):
    sys.exit(f"Error: el clúster '{cluster_name}' carece de autoridad certificadora")
c_obj["server"] = f"https://{new_ip}:6443"
fd = os.open(dst, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(fd, "w", encoding="utf-8") as out:
    yaml.safe_dump(data, out, sort_keys=False)
PY
    if command -v kubectl >/dev/null 2>&1; then
      kubectl --kubeconfig="$tmp" config view --raw >/dev/null
    fi
    mv "$tmp" "$KUBECONFIG"
    chmod 600 "$KUBECONFIG"
    trap - EXIT
    echo "Kubeconfig actualizado en el clúster '$expected_cluster' a https://${new_server_ip}:6443 (respaldo 0600: $bak)."
    ;;
  vip)
    : "${KUBECONFIG:?Define KUBECONFIG con la ruta del archivo kubeconfig privado}"
    [[ -n "$iface" ]] || { echo "Indica la nueva LAB_VIP" >&2; exit 2; }
    new_vip="$iface"
    lan_cidr="${3:?Indica el CIDR de la subred LAN (ej. 192.168.1.0/24)}"
    test -f "$KUBECONFIG" && test -r "$KUBECONFIG" || { echo "Error: KUBECONFIG no existe o no es legible ($KUBECONFIG)" >&2; exit 1; }
    tmp_nodes=$(mktemp)
    chmod 600 "$tmp_nodes"
    trap 'rm -f "$tmp_nodes"' EXIT
    kubectl get nodes -o json > "$tmp_nodes"
    python3 - "$new_vip" "$lan_cidr" "$tmp_nodes" <<'PY'
import ipaddress, json, sys
vip = ipaddress.IPv4Address(sys.argv[1])
net = ipaddress.IPv4Network(sys.argv[2], strict=False)
nodes_path = sys.argv[3]
if vip.is_loopback or vip.is_multicast or vip.is_unspecified:
    sys.exit("Error: VIP inválida (loopback, multicast o no especificada)")
if vip not in net or vip == net.network_address or vip == net.broadcast_address:
    sys.exit(f"Error: la VIP {vip} no pertenece al rango de hosts utilizables de la subred {net}")
with open(nodes_path, "r", encoding="utf-8") as f:
    items = json.load(f).get("items") or []
if not items:
    sys.exit("Error: no se obtuvieron nodos del clúster")
for n in items:
    name = n.get("metadata", {}).get("name", "desconocido")
    for a in n.get("status", {}).get("addresses", []):
        if a.get("address") == str(vip):
            sys.exit(f"Error: la VIP {vip} coincide con la dirección del nodo {name}")
PY
    rm -f "$tmp_nodes"
    trap - EXIT
    kubectl get crd ipaddresspools.metallb.io l2advertisements.metallb.io >/dev/null 2>&1 || {
      echo "Error: los CRDs de MetalLB no están instalados en el clúster." >&2
      exit 1
    }
    kubectl -n metallb-system get deployment metallb-controller >/dev/null 2>&1 || {
      echo "Error: metallb-controller no encontrado en metallb-system." >&2
      exit 1
    }
    current_pool=""
    if kubectl -n metallb-system get ipaddresspool lab >/dev/null 2>&1; then
      current_pool=$(kubectl -n metallb-system get ipaddresspool lab -o jsonpath='{.spec.addresses[*]}')
      if ! kubectl -n metallb-system get l2advertisement lab -o jsonpath='{.spec.ipAddressPools[*]}' 2>/dev/null | grep -qw lab; then
        echo "Error: L2Advertisement 'lab' no existe o no referencia al IPAddressPool 'lab'." >&2
        exit 1
      fi
    fi
    echo "============================================================"
    echo "  Verificación Previa de VIP MetalLB"
    echo "  Subred LAN validada: $lan_cidr"
    echo "  IPAddressPool actual (lab): ${current_pool:-<no existente>}"
    echo "  Nueva VIP propuesta:        ${new_vip}/32"
    echo "  ADVERTENCIA DHCP / ARP: Que una IP no responda a ping NO garantiza"
    echo "  que esté fuera del pool DHCP. Confirme la reserva fuera de DHCP."
    echo "============================================================"
    if [[ "$confirm_flag" != "--confirmar" ]]; then
      echo "Modo simulación (sin cambios aplicados). Para autorizar y aplicar el cambio, agregue --confirmar."
      exit 0
    fi
    if [[ -n "$current_pool" ]]; then
      bak_dir="${HOME}/.local/state/catalog-lan-backups"
      mkdir -p -m 700 "$bak_dir"
      bak_file="$bak_dir/ipaddresspool-lab-$(date -u +%Y%m%dT%H%M%SZ).yaml"
      kubectl -n metallb-system get ipaddresspool lab -o yaml > "$bak_file"
      chmod 600 "$bak_file"
      echo "Respaldo de IPAddressPool anterior guardado en: $bak_file"
    fi
    cat <<YAML | kubectl apply -f -
apiVersion: metallb.io/v1beta1
kind: IPAddressPool
metadata:
  name: lab
  namespace: metallb-system
spec:
  addresses:
  - "$new_vip/32"
YAML
    echo "IPAddressPool 'lab' en metallb-system actualizado a ${new_vip}/32."
    ;;
  *)
    echo "Uso: $0 server|agent|kubeconfig|vip ... [--confirmar]" >&2
    exit 2
    ;;
esac
