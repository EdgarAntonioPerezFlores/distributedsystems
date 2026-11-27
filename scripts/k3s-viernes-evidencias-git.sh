#!/usr/bin/env bash
# Orquestador integral de evidencias reales, auditoría completa del repositorio y publicación en dos fases (preparar -> push autorizado).
# Modos:
#   bash scripts/k3s-viernes-evidencias-git.sh iniciar
#   bash scripts/k3s-viernes-evidencias-git.sh importar-windows <RUTA_CARPETA_DANIELA>
#   bash scripts/k3s-viernes-evidencias-git.sh finalizar
#   bash scripts/k3s-viernes-evidencias-git.sh auditar
#   bash scripts/k3s-viernes-evidencias-git.sh preparar <ruta1> [ruta2...]
#   bash scripts/k3s-viernes-evidencias-git.sh preparar --todo --confirmar-todo
#   bash scripts/k3s-viernes-evidencias-git.sh commit -m "<mensaje>" [--png-revisados] [--aprobar-ejemplos]
#   bash scripts/k3s-viernes-evidencias-git.sh push [--aprobar-ejemplos] --confirmar
# Seguridad: audita TODOS los archivos publicables (sin excluir ningún script), el índice Git y origin/main..HEAD;
# falla ante errores de lectura (sin falsos PASS); reporta referencias de IA/prompts/agentes sin ocultarlas;
# exige rutas explícitas en preparar, revisión visual de PNG y autorización separada antes del push.
set -euo pipefail
set -o noclobber

ROOT="${REPO_OVERRIDE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
: "${KUBECONFIG:=$HOME/.kube/catalog-dev}"
export KUBECONFIG
export PATH="$HOME/.local/bin:$PATH"

BASE_SESIONES="${EVIDENCIAS_BASE_DIR:-$ROOT/docs/evidencias/sesiones}"
PUNTERO_SESION="$BASE_SESIONES/SESION-ACTIVA.path"

id_unico() {
  printf '%s-%s-%s' "$(date -u +%Y%m%dT%H%M%SZ)" "$(date -u +%N | cut -c1-6)" "$$"
}

sesion_activa_obligatoria() {
  [[ -s "$PUNTERO_SESION" ]] || { echo "ERROR: no existe sesión activa. Ejecute primero: bash $0 iniciar" >&2; exit 1; }
  local sdir
  sdir="$(cat "$PUNTERO_SESION")"
  [[ -d "$sdir" ]] || { echo "ERROR: el directorio de sesión activa no existe ($sdir)" >&2; exit 1; }
  printf '%s' "$sdir"
}

auditar_repositorio_completo() {
  local modo_ruta="${1:-}" exigir_ejemplos="${2:-0}"
  python3 - "$ROOT" "$modo_ruta" "$exigir_ejemplos" <<'PY'
import hashlib, os, re, struct, subprocess, sys

root, extra_dir, exigir_ej = sys.argv[1], sys.argv[2], (sys.argv[3] == "1")
os.chdir(root)

# Patrones originales intactos; ningún archivo ni script se excluye del escaneo y jamás se imprime el valor hallado.
SECRET_PATTERNS = [
    ("clave_privada_pem", re.compile(rb"BEGIN (?:RSA |EC |OPENSSH |PGP |DSA |ENCRYPTED )?PRIVATE" + rb" KEY")),
    ("password_explicito", re.compile(rb"(?:MARIADB_ROOT|MYSQL_ROOT|MONGO|REDIS|RABBITMQ_DEFAULT)_" + rb"PASSWORD=[^|'\"\\\s)\];]{3,}")),
    ("kubeconfig_key_data", re.compile(rb"client-key-" + rb"data:\s*[A-Za-z0-9+/=]{16,}")),
    ("k3s_cluster_token", re.compile(rb"K10[0-9a-f]{40,}::" + rb"server:[A-Za-z0-9]+")),
    ("github_token", re.compile(rb"(?:ghp" + rb"_[A-Za-z0-9]{20,}|github_pat" + rb"_[A-Za-z0-9_]{20,})")),
    ("gitlab_aws_token", re.compile(rb"(?:glpat" + rb"-[A-Za-z0-9_-]{20,}|AKIA" + rb"[0-9A-Z]{16})")),
    ("auth_header_real", re.compile(rb"Authorization:\s*(?:Basic|Bearer)\s+[A-Za-z0-9._/+=-]{16,}")),
]

EXAMPLE_OR_EXPR_VAL_RE = re.compile(
    rb"^(?:change-this-[A-Za-z0-9_-]+|changeme[A-Za-z0-9_-]*|\$\{?[A-Za-z_][A-Za-z0-9_]*\}?|\[\^\$\]?|<[^>]+>)$",
    re.IGNORECASE,
)

FORBIDDEN_NAME_RE = re.compile(
    r"(^|/)(?:[^/]*token[^/]*|[^/]*\.key|[^/]*\.pem|[^/]*\.p12|[^/]*\.pfx|[^/]*netrc[^/]*"
    r"|[^/]*kubeconfig[^/]*|[^/]*\.secret|\.env(?:\..+)?|SESION-META\.env|SESION-ACTIVA\.path"
    r"|RELEVO-CODEX.*|CONTINUACION-PRIVADA.*|AUDITORIA-PENDIENTE.*)$",
    re.IGNORECASE,
)
ALLOWED_EXACT_NAMES = {".env.example"}

AI_REPORT_RE = re.compile(
    r"(chatgpt|openai|codex|gemini|claude|anthropic|antigravity|copilot"
    r"|co-authored-by|subagent|\bprompt(?:s|ing)?\b|\bagentes?\s+ia\b|generad[oa]s?\s+(?:con|por)\s+ia|generated\s+by\s+ai"
    r"|relevo-codex|continuacion-privada|auditoria-pendiente|\.gemini/|\.codex/)",
    re.IGNORECASE,
)

def scan_blob_lines(blob, source_id, errors_out, manual_out):
    for lineno, raw_line in enumerate(blob.splitlines(), 1):
        loc = f"{source_id}:{lineno}"
        for label, rx in SECRET_PATTERNS:
            for m in rx.finditer(raw_line):
                if label == "password_explicito":
                    val = m.group(0).split(b"=", 1)[1]
                    if EXAMPLE_OR_EXPR_VAL_RE.match(val):
                        manual_out.append(f"  [revisión-manual:{label}] {loc}")
                        continue
                errors_out.append(f"Secreto detectado (categoría={label}) en {loc}")
                return

def run_git(*args):
    p = subprocess.run(["git", *args], capture_output=True)
    if p.returncode != 0:
        sys.stderr.write(f"ERROR git {' '.join(args)}: {p.stderr.decode('utf-8', 'replace')}\n")
        sys.exit(1)
    return p.stdout

errors = []
manual_reviews = []
ai_hits = []
png_inventory = []

# 1. TODOS los archivos publicables (tracked + untracked no ignorados), sin excluir ningún script
raw_files = run_git("ls-files", "-z", "--cached", "--others", "--exclude-standard")
rel_files = sorted(set(x.decode("utf-8", "surrogateescape") for x in raw_files.split(b"\x00") if x))

if extra_dir:
    if not os.path.exists(extra_dir):
        errors.append(f"Ruta solicitada inexistente: {extra_dir}")
    else:
        for r, _, fs in os.walk(extra_dir):
            for f in sorted(fs):
                rel_files.append(os.path.join(r, f))

checked_files = 0
for rel in rel_files:
    base = os.path.basename(rel)
    if base not in ALLOWED_EXACT_NAMES and FORBIDDEN_NAME_RE.search(rel):
        errors.append(f"Archivo prohibido/privado en conjunto publicable: {rel}")
        continue
    full = rel if os.path.isabs(rel) else os.path.join(root, rel)
    if os.path.islink(full) and not os.path.exists(full):
        errors.append(f"Enlace simbólico roto: {rel}")
        continue
    if not os.path.exists(full):
        continue
    try:
        with open(full, "rb") as fh:
            data = fh.read()
    except OSError as exc:
        errors.append(f"ERROR DE LECTURA (sin falso PASS) en {rel}: {exc}")
        continue
    checked_files += 1

    scan_blob_lines(data, rel, errors, manual_reviews)

    if rel.lower().endswith(".png"):
        if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
            errors.append(f"PNG inválido o corrupto: {rel}")
        else:
            w, h = struct.unpack(">II", data[16:24])
            if w < 10 or h < 10:
                errors.append(f"Dimensiones PNG inválidas ({w}x{h}): {rel}")
            sha = hashlib.sha256(data).hexdigest()[:16]
            png_inventory.append((rel, w, h, len(data), sha))
        continue

    if b"\x00" not in data[:4096]:
        if re.search(rb"^(?:<{7}|={7}|>{7})(?: |\r?$)", data, re.M):
            errors.append(f"Marcador de conflicto Git detectado en {rel}")
        txt = data.decode("utf-8", "replace")
        for lineno, line in enumerate(txt.splitlines(), 1):
            m_ai = AI_REPORT_RE.search(line)
            if m_ai:
                ai_hits.append(f"  [archivo] {rel}:{lineno}: ({m_ai.group(0)}) {line.strip()[:120]}")

# 2. Auditar el índice Git (staged: git diff --cached)
staged_names = [x.decode("utf-8", "surrogateescape") for x in run_git("diff", "--cached", "--name-only", "-z").split(b"\x00") if x]
for srel in staged_names:
    if os.path.basename(srel) not in ALLOWED_EXACT_NAMES and FORBIDDEN_NAME_RE.search(srel):
        errors.append(f"Archivo prohibido preparado en staging: {srel}")

staged_diff = run_git("diff", "--cached")
cur_idx_file = "indice-git"
idx_line_no = 0
for line in staged_diff.splitlines():
    if line.startswith(b"+++ b/"):
        cur_idx_file = "staged:" + line[6:].decode("utf-8", "replace")
        idx_line_no = 0
    elif line.startswith(b"+") and not line.startswith(b"+++"):
        idx_line_no += 1
        scan_blob_lines(line[1:], f"{cur_idx_file}:+{idx_line_no}", errors, manual_reviews)

# 3. Auditar commits pendientes (origin/main..HEAD) si existe origin/main
has_origin = subprocess.run(["git", "rev-parse", "--verify", "origin/main"], capture_output=True).returncode == 0
pending_cnt = 0
if has_origin:
    revs = run_git("rev-list", "origin/main..HEAD").decode("utf-8").splitlines()
    pending_cnt = len(revs)
    meta_out = run_git("log", "origin/main..HEAD", "--format=COMMIT %h | %an <%ae> | %cn <%ce> | %s%n%b").decode("utf-8", "replace")
    for line in meta_out.splitlines():
        m_ai = AI_REPORT_RE.search(line)
        if m_ai:
            ai_hits.append(f"  [commit-meta] {line.strip()[:130]}")
    diff_pending = run_git("log", "-p", "origin/main..HEAD")
    cur_commit = "?"
    cur_cfile = "?"
    c_line = 0
    for raw_l in diff_pending.splitlines():
        if raw_l.startswith(b"commit "):
            cur_commit = raw_l.split()[1][:8].decode("utf-8", "replace")
        elif raw_l.startswith(b"+++ b/"):
            cur_cfile = raw_l[6:].decode("utf-8", "replace")
            c_line = 0
        elif raw_l.startswith(b"+") and not raw_l.startswith(b"+++"):
            c_line += 1
            scan_blob_lines(raw_l[1:], f"commit:{cur_commit}:{cur_cfile}:+{c_line}", errors, manual_reviews)
            txt_l = raw_l[1:].decode("utf-8", "replace")
            m_ai = AI_REPORT_RE.search(txt_l)
            if m_ai:
                ai_hits.append(f"  [commit-diff {cur_commit}:{cur_cfile}] ({m_ai.group(0)}) {txt_l.strip()[:100]}")

print("=== AUDITORÍA INTEGRAL DEL REPOSITORIO ===")
print(f"Archivos publicables leídos: {checked_files} | Staged: {len(staged_names)} | Commits pendientes (origin/main..HEAD): {pending_cnt}")
print(f"--- Coincidencias de revisión manual sin mostrar valores ({len(manual_reviews)}) ---")
if manual_reviews:
    for mr in manual_reviews[:40]:
        print(mr)
else:
    print("  (ninguna)")
print(f"--- Coincidencias informativas IA / prompts / agentes ({len(ai_hits)}, reportadas sin ocultar procedencia) ---")
if ai_hits:
    for h in ai_hits[:45]:
        print(h)
    if len(ai_hits) > 45:
        print(f"  ... ({len(ai_hits) - 45} coincidencias adicionales)")
else:
    print("  (ninguna)")

print(f"--- Inventario de imágenes PNG para revisión visual manual ({len(png_inventory)}) ---")
for rel, w, h, sz, sha in png_inventory:
    print(f"  - {rel} ({w}x{h}, {sz} bytes, sha256={sha}...)")

if errors:
    sys.stderr.write("\nAUDITORIA_INTEGRAL: FAIL\n")
    for e in errors:
        sys.stderr.write(f"  [ERROR] {e}\n")
    sys.exit(1)

if exigir_ej and manual_reviews:
    sys.stderr.write(
        f"\nBLOQUEO PREVENTIVO: existen {len(manual_reviews)} coincidencia(s) de revisión manual (ejemplos/expresiones); "
        "revise archivo:línea arriba y agregue --aprobar-ejemplos si confirma que son seguras.\n"
    )
    sys.exit(1)

chk_ws = subprocess.run(["git", "diff", "--check"], capture_output=True, text=True)
chk_idx = subprocess.run(["git", "diff", "--cached", "--check"], capture_output=True, text=True)
if chk_ws.returncode != 0 or chk_idx.returncode != 0:
    sys.stderr.write(f"\nAUDITORIA_INTEGRAL: FAIL (git diff --check)\n{chk_ws.stdout}{chk_idx.stdout}\n")
    sys.exit(1)

print("AUDITORIA_INTEGRAL: PASS (100% archivos leídos sin exclusiones, 0 secretos reales, formato Git limpio)")
PY
}

pngs_en_indice() {
  git diff --cached --name-only | grep -iE '\.png$' || true
}

case "${1:-}" in
  iniciar)
    bash "$ROOT/tests/lan-k3s/capturar-evidencias-viernes.sh" iniciar
    sdir="$(sesion_activa_obligatoria)"
    echo
    echo "Sesión única activa: $sdir"
    echo "En Windows 11 de Daniela, ejecutar pruebas y capturas PNG con:"
    echo "  .\\windows\\Probar-Catalogo.ps1 -Prueba api -Direccion <VIP_O_IP_SRV> -Certificado .\\windows\\lab-ca.crt -Salida .\\evidencias-daniela\\resultados"
    echo "  .\\windows\\Capturar-Pantalla.ps1 -Etiqueta \"16-catalogo-windows-daniela\" -RetardoSegundos 3"
    ;;
  importar-windows)
    origen="${2:?Uso: bash $0 importar-windows <RUTA_CARPETA_USB_DANIELA>}"
    [[ -d "$origen" ]] || { echo "ERROR: no existe la carpeta origen: $origen" >&2; exit 1; }
    sdir="$(sesion_activa_obligatoria)"
    auditar_repositorio_completo "$origen"
    uid="$(id_unico)"
    dest_win="$sdir/windows-daniela-${uid}"
    mkdir -m 0755 "$dest_win"
    mkdir -p "$ROOT/docs/evidencias/capturas"
    copiados=0
    while IFS= read -r -d '' f; do
      [[ -r "$f" ]] || { echo "ERROR DE LECTURA en archivo origen: $f" >&2; exit 1; }
      base="$(basename "$f" | tr -c 'A-Za-z0-9._-' '_')"
      ext_low="$(printf '%s' "${base##*.}" | tr 'A-Z' 'a-z')"
      case "$ext_low" in
        png)
          dst1="$sdir/capturas/${uid}-${base}"
          dst2="$ROOT/docs/evidencias/capturas/${uid}-${base}"
          [[ ! -e "$dst1" && ! -e "$dst2" ]] || { echo "ERROR: destino ya existe ($dst1)" >&2; exit 1; }
          cp -- "$f" "$dst1"
          cp -- "$f" "$dst2"
          copiados=$((copiados + 1))
          ;;
        csv|txt|md|json)
          dst_t="$dest_win/${uid}-${base}"
          [[ ! -e "$dst_t" ]] || { echo "ERROR: destino ya existe ($dst_t)" >&2; exit 1; }
          cp -- "$f" "$dst_t"
          copiados=$((copiados + 1))
          ;;
      esac
    done < <(find "$origen" -maxdepth 4 -type f -print0)
    (( copiados > 0 )) || { echo "ERROR: no se hallaron archivos .png/.csv/.txt/.md/.json en $origen" >&2; exit 1; }
    auditar_repositorio_completo
    echo "Importados ${copiados} archivo(s) verificados desde Windows de Daniela sin sobrescritura."
    ;;
  finalizar)
    sdir="$(sesion_activa_obligatoria)"
    bash "$ROOT/tests/lan-k3s/capturar-evidencias-viernes.sh" finalizar "$sdir"
    auditar_repositorio_completo
    ;;
  auditar)
    auditar_repositorio_completo
    git status -sb
    ;;
  preparar)
    shift
    (( $# > 0 )) || {
      echo "ERROR: 'preparar' exige rutas explícitas (ej. bash $0 preparar scripts docs deploy) o '--todo --confirmar-todo'." >&2
      exit 2
    }
    cd "$ROOT"
    auditar_repositorio_completo
    python3 -c 'import os,subprocess,sys; v="scripts/validate-static.py"; sys.exit(subprocess.call(["python3",v]) if os.path.isfile(v) else 0)'
    if [[ "${1:-}" == "--todo" ]]; then
      [[ "${2:-}" == "--confirmar-todo" && $# -eq 2 ]] || {
        echo "ERROR: para preparar todo el árbol revisado debe indicar explícitamente: bash $0 preparar --todo --confirmar-todo" >&2
        exit 2
      }
      git add -A
    else
      for a in "$@"; do
        [[ "$a" != "--todo" && "$a" != "--confirmar-todo" ]] || { echo "ERROR: no mezcle --todo con rutas sueltas" >&2; exit 2; }
      done
      git add -- "$@"
    fi
    auditar_repositorio_completo
    echo
    echo "=== LISTA EXACTA DE ARCHIVOS EN STAGING (git diff --cached --name-status) ==="
    git diff --cached --name-status
    echo
    git diff --cached --stat
    png_staged="$(pngs_en_indice)"
    if [[ -n "$png_staged" ]]; then
      echo
      echo "ATENCIÓN — PNG EN STAGING (requieren revisión visual manual y --png-revisados al hacer commit):"
      printf '  %s\n' $png_staged
    fi
    echo
    echo "Preparación completada (SIN commit ni push). Revise la lista anterior antes de hacer commit y solicitar autorización para push."
    ;;
  commit)
    shift
    mensaje=""
    png_revisados=0
    aprobar_ejemplos=0
    while (( $# > 0 )); do
      case "$1" in
        -m) mensaje="${2:?Falta texto tras -m}"; shift 2 ;;
        --png-revisados) png_revisados=1; shift ;;
        --aprobar-ejemplos) aprobar_ejemplos=1; shift ;;
        *) echo "Opción desconocida en commit: $1" >&2; exit 2 ;;
      esac
    done
    [[ -n "$mensaje" ]] || { echo "Uso: bash $0 commit -m \"<mensaje>\" [--png-revisados] [--aprobar-ejemplos]" >&2; exit 2; }
    cd "$ROOT"
    exigir_ej=$(( aprobar_ejemplos == 1 ? 0 : 1 ))
    auditar_repositorio_completo "" "$exigir_ej"
    ! git diff --cached --quiet || { echo "ERROR: no hay archivos en staging. Ejecute primero: bash $0 preparar <rutas...>" >&2; exit 1; }
    png_staged="$(pngs_en_indice)"
    if [[ -n "$png_staged" ]] && (( png_revisados != 1 )); then
      echo "BLOQUEO PREVENTIVO: hay archivos PNG en staging; revíselos visualmente y pase --png-revisados:" >&2
      printf '  %s\n' $png_staged >&2
      exit 1
    fi
    git commit -m "$mensaje"
    echo "COMMIT_LOCAL_OK: $(git rev-parse --short HEAD) (NO enviado aún a origin/main; solicite autorización antes de 'push --confirmar')"
    git rev-parse --verify origin/main >/dev/null 2>&1 && git log --oneline origin/main..HEAD || git log -n 1 --oneline
    ;;
  push)
    shift
    aprobar_ejemplos=0
    confirmar=0
    for opt in "$@"; do
      case "$opt" in
        --aprobar-ejemplos) aprobar_ejemplos=1 ;;
        --confirmar) confirmar=1 ;;
        *) echo "Opción desconocida en push: $opt" >&2; exit 2 ;;
      esac
    done
    cd "$ROOT"
    exigir_ej=$(( aprobar_ejemplos == 1 ? 0 : 1 ))
    if (( confirmar == 1 )); then
      auditar_repositorio_completo "" "$exigir_ej"
    else
      auditar_repositorio_completo "" "0"
    fi
    echo
    echo "=== COMMITS PENDIENTES DE ENVIAR A origin/main ==="
    git log --stat origin/main..HEAD
    if (( confirmar != 1 )); then
      echo "Modo verificación (SIN push). Solicite autorización y ejecute: bash $0 push [--aprobar-ejemplos] --confirmar"
      exit 0
    fi
    git push origin main
    echo "PUSH_CONFIRMADO: $(git rev-parse HEAD)"
    ;;
  *)
    sed -n '3,11p' "$0" >&2
    exit 2
    ;;
esac
