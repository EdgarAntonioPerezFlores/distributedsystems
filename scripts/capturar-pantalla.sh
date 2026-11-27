#!/usr/bin/env bash
# Captura de pantalla etiquetada en Ubuntu cuando existe sesión gráfica activa (X11/Wayland).
#   bash scripts/capturar-pantalla.sh <etiqueta> [segundos_de_retardo] [--opcional]
# Si no hay sesión gráfica o utilidad de captura, con --opcional devuelve 0 y registra PENDIENTE_PNG.
set -euo pipefail
opcional=0
args=()
for a in "$@"; do
  [[ "$a" == "--opcional" ]] && opcional=1 || args+=("$a")
done
set -- "${args[@]}"

etiqueta="$(printf '%s' "${1:?Uso: $0 <etiqueta> [retardo] [--opcional]}" | tr -c 'A-Za-z0-9_-' '-')"
retardo="${2:-5}"
dest="${CAPTURAS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/docs/evidencias/capturas}"
mkdir -p "$dest"

if [[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  msg="PENDIENTE_PNG (${etiqueta}): sin sesión gráfica activa en $(hostname) (DISPLAY/WAYLAND_DISPLAY vacíos). Conservar log textual real y capturar PNG desde el anfitrión con interfaz gráfica."
  (( opcional == 1 )) && { echo "$msg"; exit 0; } || { echo "$msg" >&2; exit 1; }
fi

tool=""
for cand in gnome-screenshot grim scrot import; do
  if command -v "$cand" >/dev/null 2>&1; then tool="$cand"; break; fi
done
if [[ -z "$tool" ]]; then
  msg="PENDIENTE_PNG (${etiqueta}): sin herramienta PNG instalada (gnome-screenshot/grim/scrot/import). Usar captura del sistema anfitrión o instalar gnome-screenshot."
  (( opcional == 1 )) && { echo "$msg"; exit 0; } || { echo "$msg" >&2; exit 1; }
fi

archivo="$dest/$(date -u +%Y%m%dT%H%M%SZ)-$(hostname)-${etiqueta}.png"
(( retardo > 0 )) && { echo "Capturando en ${retardo}s..."; sleep "$retardo"; }
case "$tool" in
  gnome-screenshot) gnome-screenshot -f "$archivo" ;;
  grim)             grim "$archivo" ;;
  scrot)            scrot "$archivo" ;;
  import)           import -window root "$archivo" ;;
esac
echo "Captura guardada: $archivo"
