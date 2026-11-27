#!/usr/bin/env bash
# Run against the new cluster only, before allowing client traffic.
set -euo pipefail
: "${KUBECONFIG:?Select the lab kubeconfig}" "${LAB_VIP:?IPv4 reserved outside DHCP}"
python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$LAB_VIP"
kubectl get nodes >/dev/null 2>&1 || { echo 'Error: clúster no alcanzable con KUBECONFIG' >&2; exit 1; }
kubectl get nodes -o json | python3 -c 'import json,sys
if any(a["address"] == sys.argv[1] for n in json.load(sys.stdin)["items"] for a in n["status"]["addresses"]):
    sys.exit("La VIP coincide con un nodo")' "$LAB_VIP"
kubectl get nodes -l catalog-lan-l2=true -o name | grep . >/dev/null || { echo 'Falta un nodo con L2 comprobada y etiqueta catalog-lan-l2=true' >&2; exit 1; }
kubectl create namespace catalog --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace catalog-demo --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace observability --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl get secret catalog-auth -n catalog >/dev/null 2>&1; then
  umask 077
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  for key in DB_ROOT_PASSWORD DB_PASSWORD MONGO_PASSWORD REDIS_PASSWORD; do openssl rand -hex 24 | tr -d '\n' > "$tmp/$key"; done
  kubectl -n catalog create secret generic catalog-auth --from-file="$tmp"
fi
if ! kubectl -n catalog get secret catalog-writers >/dev/null 2>&1; then
  : "${CATALOG_WRITER_PASSWORD:?Define la contraseña del usuario writer}"
  printf '%s\n' "$CATALOG_WRITER_PASSWORD" | htpasswd -niB writer | kubectl -n catalog create secret generic catalog-writers --from-file=users=/dev/stdin
fi
kubectl wait --for=condition=Available deploy/cert-manager-webhook -n cert-manager --timeout=180s
kubectl wait --for=condition=Available deploy/metallb-controller -n metallb-system --timeout=180s
cat <<YAML | kubectl apply -f -
apiVersion: metallb.io/v1beta1
kind: IPAddressPool
metadata: {name: lab, namespace: metallb-system}
spec: {addresses: ["$LAB_VIP/32"]}
---
apiVersion: metallb.io/v1beta1
kind: L2Advertisement
metadata: {name: lab, namespace: metallb-system}
spec:
  ipAddressPools: [lab]
  nodeSelectors:
  - matchLabels: {catalog-lan-l2: "true"}
---
# Jerarquía de CA de laboratorio (ClusterIssuer) para emitir certificados independientes en catalog y catalog-demo
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata: {name: lab-selfsigned-bootstrap}
spec: {selfSigned: {}}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: lab-ca, namespace: cert-manager}
spec:
  isCA: true
  commonName: "Laboratorio Sistemas Distribuidos CA"
  secretName: lab-ca-key-pair
  issuerRef: {name: lab-selfsigned-bootstrap, kind: ClusterIssuer}
---
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata: {name: lab-ca-issuer}
spec:
  ca:
    secretName: lab-ca-key-pair
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: catalog-tls, namespace: catalog}
spec:
  secretName: catalog-tls
  dnsNames:
  - catalog.lab.test
  issuerRef: {name: lab-ca-issuer, kind: ClusterIssuer}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: catalog-demo-tls, namespace: catalog-demo}
spec:
  secretName: catalog-demo-tls
  dnsNames:
  - catalog.lab.test
  issuerRef: {name: lab-ca-issuer, kind: ClusterIssuer}
YAML
kubectl -n cert-manager wait --for=condition=Ready certificate/lab-ca --timeout=180s
kubectl -n catalog wait --for=condition=Ready certificate/catalog-tls --timeout=180s
kubectl -n catalog-demo wait --for=condition=Ready certificate/catalog-demo-tls --timeout=180s
