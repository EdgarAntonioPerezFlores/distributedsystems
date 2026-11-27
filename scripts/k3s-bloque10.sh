#!/usr/bin/env bash
# Bloque 10 — lado servidor.
#   sudo bash scripts/k3s-bloque10.sh token-servidor [ARCHIVO_SALIDA]   # escribe el token de agentes (0600) sin imprimirlo
#   bash scripts/k3s-bloque10.sh paquete-usb [DIR_SALIDA]               # prepara carpeta con scripts, lab-ca.crt y binario k3s para USB
#   bash scripts/k3s-bloque10.sh verificar                              # espera 3 nodos Ready y ejecuta las pruebas de malla
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPECTED_NODES="${EXPECTED_NODES:-3}"

case "${1:-}" in
  token-servidor)
    [[ $EUID -eq 0 ]] || { echo "Ejecutar con sudo" >&2; exit 1; }
    out="${2:-${SUDO_USER:+/home/$SUDO_USER}/agent-token.txt}"
    [[ -n "$out" && "$out" != "/agent-token.txt" ]] || { echo "Indique el archivo de salida" >&2; exit 1; }
    umask 077
    cat /var/lib/rancher/k3s/server/agent-token > "$out"
    [[ -n "${SUDO_USER:-}" ]] && chown "$SUDO_USER":"$SUDO_USER" "$out"
    chmod 0600 "$out"
    echo "Token escrito en $out (0600). Copiarlo por USB a /etc/rancher/k3s/agent-token en WSL2 y borrar este archivo después."
    ;;
  paquete-usb)
    dest="${2:-$ROOT/results/paquete-daniela-usb}"
    umask 077
    mkdir -p "$dest/windows" "$dest/wsl2"
    cp -f "$ROOT/scripts/k3s-unir-agente-daniela.sh" "$dest/wsl2/"
    cp -f "$ROOT/tests/lan-k3s/diagnostico-daniela.sh" "$ROOT/tests/lan-k3s/probar-conectividad-lan.sh" "$dest/wsl2/"
    cp -f "$ROOT/tests/lan-k3s/Diagnostico-Daniela.ps1" "$ROOT/scripts/windows/Preparar-WSL-Daniela.ps1" \
          "$ROOT/scripts/windows/Probar-Catalogo.ps1" "$ROOT/scripts/windows/Capturar-Pantalla.ps1" "$dest/windows/"
    if [[ -s /tmp/lab-ca.crt ]]; then
      cp -f /tmp/lab-ca.crt "$dest/windows/lab-ca.crt"
      cp -f /tmp/lab-ca.crt "$dest/wsl2/lab-ca.crt"
    elif [[ -n "${KUBECONFIG:-}" ]] && kubectl -n cert-manager get secret lab-ca-key-pair >/dev/null 2>&1; then
      kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > "$dest/windows/lab-ca.crt"
      cp -f "$dest/windows/lab-ca.crt" "$dest/wsl2/lab-ca.crt"
    fi
    [[ -r /usr/local/bin/k3s ]] && cp -f /usr/local/bin/k3s "$dest/wsl2/k3s-v1.33.5+k3s1-amd64" && chmod 0755 "$dest/wsl2/k3s-v1.33.5+k3s1-amd64"
    [[ -s "$ROOT/results/get-k3s-install.sh" ]] && cp -f "$ROOT/results/get-k3s-install.sh" "$dest/wsl2/get-k3s-install.sh" && chmod 0755 "$dest/wsl2/get-k3s-install.sh"
    [[ -s "$HOME/.cache/catalog-charts/redis-20.13.4.tgz" ]] && cp -f "$HOME/.cache/catalog-charts/redis-20.13.4.tgz" "$dest/wsl2/redis-20.13.4.tgz"
    if [[ ! -s "$dest/wsl2/catalog-local-images.tar" ]] && command -v docker >/dev/null 2>&1; then
      docker save catalog-api:local-verify catalog-web:local-verify -o "$dest/wsl2/catalog-local-images.tar" && chmod 0600 "$dest/wsl2/catalog-local-images.tar"
    fi
    [[ -s "$ROOT/results/catalog-datos-images.tar.gz" ]] && cp -f "$ROOT/results/catalog-datos-images.tar.gz" "$dest/wsl2/catalog-datos-images.tar.gz"
    (cd "$dest" && find windows wsl2 -type f -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
    echo "Paquete USB listo en: $dest (sin secretos; el agent-token se genera aparte con 'sudo bash $0 token-servidor')."
    ;;
  verificar)
    : "${KUBECONFIG:?Defina KUBECONFIG}"
    echo "Esperando ${EXPECTED_NODES} nodos Ready (máx. 300 s)..."
    listos=0
    for _ in $(seq 1 60); do
      listos="$({ kubectl get nodes --no-headers 2>/dev/null || true; } | awk '$2=="Ready"' | wc -l)"
      (( listos >= EXPECTED_NODES )) && break
      sleep 5
    done
    kubectl get nodes -o wide
    (( listos >= EXPECTED_NODES )) || { echo "FAIL: solo ${listos} nodos Ready (se esperaban ${EXPECTED_NODES})" >&2; exit 1; }
    EXPECTED_NODES="$EXPECTED_NODES" bash "$ROOT/tests/lan-k3s/verificar-cluster.sh"
    bash "$ROOT/tests/lan-k3s/probar-pods-entre-nodos.sh"
    echo "BLOQUE 10: PASS (${EXPECTED_NODES} nodos Ready y malla de pods verificada)"
    ;;
  *) echo "Uso: $0 token-servidor [archivo] | paquete-usb [dir] | verificar" >&2; exit 2 ;;
esac
