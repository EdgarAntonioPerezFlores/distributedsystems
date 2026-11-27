#!/usr/bin/env bash
# Malla de conectividad entre pods de TODOS los nodos Ready: DNS, TCP (L4) y HTTP (L7) para cada par ordenado.
# Nota de seguridad: busybox:1.37.0 compila su applet 'ping' exclusivamente con SOCK_RAW (requiere UID 0 / CAP_NET_RAW),
# por lo que para mantener los pods estrictamente sin privilegios (runAsNonRoot=true, UID 65532, readOnlyRootFilesystem=true,
# allowPrivilegeEscalation=false, drop=[ALL]) se utiliza 'nc -z' (handshake TCP sobre el túnel Flannel VXLAN 8472/UDP)
# junto con 'nslookup' (DNS) y 'wget' (HTTP con verificación de identidad del nodo destino).
# Crea un namespace temporal y lo elimina siempre (trap). Salida != 0 si algún par falla.
set -euo pipefail
: "${KUBECONFIG:?Defina KUBECONFIG}"
IMAGE="${PROBE_IMAGE:-busybox:1.37.0}"
NS="net-verify-$(date +%s)-$$"
mapfile -t NODES < <(kubectl get nodes --no-headers | awk '$2=="Ready" {print $1}')
(( ${#NODES[@]} >= 2 )) || { echo "Se requieren al menos 2 nodos Ready" >&2; exit 1; }
trap 'kubectl delete namespace "$NS" --ignore-not-found --wait=true --timeout=60s >/dev/null 2>&1 || true' EXIT
kubectl create namespace "$NS" >/dev/null
echo "=== Malla de pods entre ${#NODES[@]} nodos: ${NODES[*]} (ns ${NS}) ==="

i=0
for n in "${NODES[@]}"; do
  cat <<YAML | kubectl -n "$NS" apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata: {name: probe-$i, labels: {app: probe}}
spec:
  nodeName: $n
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 0
  securityContext:
    runAsNonRoot: true
    runAsUser: 65532
    seccompProfile: {type: RuntimeDefault}
  containers:
  - name: p
    image: $IMAGE
    imagePullPolicy: IfNotPresent
    command: ["sh","-c","echo probe-$i-on-$n > /tmp/index.html; exec httpd -f -p 8080 -h /tmp"]
    securityContext:
      readOnlyRootFilesystem: true
      allowPrivilegeEscalation: false
      capabilities: {drop: [ALL]}
    volumeMounts: [{name: tmp, mountPath: /tmp}]
  volumes: [{name: tmp, emptyDir: {}}]
YAML
  i=$((i + 1))
done
kubectl -n "$NS" wait --for=condition=Ready pod -l app=probe --timeout=240s >/dev/null

declare -a IPS
for ((i = 0; i < ${#NODES[@]}; i++)); do IPS[$i]="$(kubectl -n "$NS" get pod "probe-$i" -o jsonpath='{.status.podIP}')"; done
fallos=0
printf '%-38s %-6s %-6s %-6s\n' "ORIGEN -> DESTINO" DNS TCP HTTP
for ((a = 0; a < ${#NODES[@]}; a++)); do
  dns="OK"
  kubectl -n "$NS" exec "probe-$a" -- nslookup kubernetes.default.svc.cluster.local >/dev/null 2>&1 || { dns="FAIL"; fallos=$((fallos + 1)); }
  for ((b = 0; b < ${#NODES[@]}; b++)); do
    (( a == b )) && continue
    tcp="OK"; web="OK"
    kubectl -n "$NS" exec "probe-$a" -- nc -z -w 3 "${IPS[$b]}" 8080 >/dev/null 2>&1 || { tcp="FAIL"; fallos=$((fallos + 1)); }
    esperado="probe-$b-on-${NODES[$b]}"
    [[ "$(kubectl -n "$NS" exec "probe-$a" -- wget -qO- -T 4 "http://${IPS[$b]}:8080/" 2>/dev/null | tr -d '\r\n')" == "$esperado" ]] || { web="FAIL"; fallos=$((fallos + 1)); }
    printf '%-38s %-6s %-6s %-6s\n' "${NODES[$a]} -> ${NODES[$b]}" "$dns" "$tcp" "$web"
  done
done
if (( fallos > 0 )); then echo "RESULTADO: FAIL (${fallos} comprobaciones fallidas). Revisar UDP 8472, firewall y modo de red." >&2; exit 1; fi
echo "RESULTADO: PASS (DNS + TCP + HTTP sin privilegios entre todos los pares de nodos)"
