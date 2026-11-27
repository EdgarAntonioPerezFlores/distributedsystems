#!/usr/bin/env bash
# Verificación de solo lectura de respaldos en frío de Galera y estado pasivo de grastate.dat.
# No inicia, detiene ni modifica contenedores ni volúmenes.
set -euo pipefail

compose_dir="${CATALOG_COMPOSE_DIR:-/home/ed/distributedsystems}"

echo "============================================================"
echo "  Verificación No Destructiva de Respaldos Galera"
echo "  Fecha UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo ""
echo "[1/3] Comprobando sumas SHA-256 en $compose_dir/backups/galera-resguardo..."
(
  cd "$compose_dir/backups/galera-resguardo"
  sha256sum -c <<'EOF'
1e8114355b7af8896ed1099cf4bfbf640fd73e7c109288daa469c7caf3677dcc  galera1.tar.gz
cca22ed0081dfc61a1c3bd79c1f3b3214fc14db67a379b9b352d3a398effbc6c  galera2.tar.gz
24a148fef7fe48304a6ff41fdc2b830492b5488d339a1deafe8dbd936d5d4b08  galera3.tar.gz
EOF
)

if [[ -d /home/ed/respaldo-galera ]]; then
  echo ""
  echo "[2/3] Comprobando sumas SHA-256 en /home/ed/respaldo-galera..."
  (
    cd /home/ed/respaldo-galera
    sha256sum -c <<'EOF'
56b415db1f83416ea82e7b0dba7c20b2e55cc6313b6aab968ec940a70a351152  galera1.tar.gz
b948a148b011b447bd8eeaf333ae1517ae4f9b5968c93aa2ad7be9417b2b0907  galera2.tar.gz
372e5fed97e2bf7612283ac145a17be1f1aa7fc6d574cada9d3d329d7131c261  galera3.tar.gz
EOF
  )
fi

if [[ -f "$compose_dir/backups/galera23-20261121T213923Z-oFgSzye2/SHA256SUMS" ]]; then
  echo ""
  echo "[2b/3] Comprobando sumas SHA-256 en galera23-20261121T213923Z-oFgSzye2..."
  (
    cd "$compose_dir/backups/galera23-20261121T213923Z-oFgSzye2"
    sha256sum -c SHA256SUMS
  )
fi

echo ""
echo "[3/3] Estado de contenedores Galera y lectura pasiva de grastate.dat (galera2)..."
docker ps -a --filter "name=distributed-ha-lab-galera" --format "table {{.Names}}\t{{.Status}}"
docker run --rm --pull never --network none --read-only \
  -v distributed-ha-lab_galera2-data:/origen:ro \
  alpine:3.21 cat /origen/data/grastate.dat

echo ""
echo "PASS: Respaldos verificados e intactos."
