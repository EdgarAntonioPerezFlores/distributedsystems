#!/usr/bin/env bash
# Laboratorio aislado de 3 servidores K3s con etcd embebido y kubelet.
# No modifica el clúster operativo ni sus 20 PVC. Comparte un único host físico.
set -euo pipefail
NET="k3s-ha3-lab"
TOKEN="ha3labtoken-$(date +%s)"
IMG="rancher/k3s:v1.33.5-k3s1"
KCFG=$(mktemp /tmp/k3s-ha3-kubeconfig.XXXXXX)
cleanup() {
  docker rm -f k3s-ha-s1 k3s-ha-s2 k3s-ha-s3 >/dev/null 2>&1 || true
  docker network rm "$NET" >/dev/null 2>&1 || true
  rm -f "$KCFG"
}
trap cleanup EXIT

docker network create "$NET" >/dev/null
docker run -d --name k3s-ha-s1 --hostname k3s-ha-s1 --privileged --network "$NET" \
  -e K3S_TOKEN="$TOKEN" "$IMG" server --cluster-init --snapshotter=native --disable=traefik,servicelb \
  --tls-san=k3s-ha-s1 >/dev/null

for i in $(seq 1 30); do
  if docker exec k3s-ha-s1 k3s kubectl get nodes >/dev/null 2>&1; then break; fi
  sleep 2
done

docker run -d --name k3s-ha-s2 --hostname k3s-ha-s2 --privileged --network "$NET" \
  -e K3S_TOKEN="$TOKEN" "$IMG" server --server https://k3s-ha-s1:6443 --snapshotter=native --disable=traefik,servicelb >/dev/null
docker run -d --name k3s-ha-s3 --hostname k3s-ha-s3 --privileged --network "$NET" \
  -e K3S_TOKEN="$TOKEN" "$IMG" server --server https://k3s-ha-s1:6443 --snapshotter=native --disable=traefik,servicelb >/dev/null

echo "=== ESPERANDO 3/3 SERVIDORES K3s READY ==="
for i in $(seq 1 45); do
  ready=$(docker exec k3s-ha-s1 k3s kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"{c++} END{print c+0}')
  if [ "$ready" -eq 3 ]; then break; fi
  sleep 2
done
if [ "${ready:-0}" -ne 3 ]; then
  docker exec k3s-ha-s1 k3s kubectl get nodes -o wide || true
  docker logs --tail 15 k3s-ha-s2 2>&1 || true
  exit 1
fi
docker exec k3s-ha-s1 k3s kubectl get nodes -o wide

echo "=== ESCRITURA INICIAL Y SERVICIO DE PRUEBA ==="
docker exec k3s-ha-s1 k3s kubectl create configmap ha-test --from-literal=estado=inicial
docker exec k3s-ha-s1 k3s kubectl create service clusterip ha-svc --tcp=80:80

echo "=== PERDIDA DE k3s-ha-s3 (2/3 QUORUM) ==="
docker stop k3s-ha-s3 >/dev/null
sleep 4
docker exec k3s-ha-s1 k3s kubectl get cm ha-test -o jsonpath='{.data.estado}{"\n"}'
docker exec k3s-ha-s1 k3s kubectl create configmap ha-test-quorum --from-literal=estado=con-caida-s3
docker exec k3s-ha-s2 k3s kubectl get svc ha-svc --no-headers

echo "=== REINCORPORACION DE k3s-ha-s3 (3/3 READY) ==="
docker start k3s-ha-s3 >/dev/null
for i in $(seq 1 30); do
  ready=$(docker exec k3s-ha-s1 k3s kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"{c++} END{print c+0}')
  if [ "$ready" -eq 3 ]; then break; fi
  sleep 2
done
docker exec k3s-ha-s1 k3s kubectl get nodes -o wide
docker exec k3s-ha-s3 k3s kubectl get cm ha-test ha-test-quorum --no-headers
echo "HA_3_SERVERS_LAB: PASS (sin tolerancia a caída de host físico único)"
