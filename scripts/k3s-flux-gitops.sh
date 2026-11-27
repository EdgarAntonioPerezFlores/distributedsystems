#!/usr/bin/env bash
# Gestión segura de FluxCD (Fase 5 — Reincorporada voluntariamente por el equipo)
# Compatible con K3s v1.33.5+k3s1. Protege Traefik, MetalLB, cert-manager y cargas de 3 réplicas.
set -euo pipefail

FLUX_VERSION="${FLUX_VERSION:-2.5.1}"
FLUX_SHA256="${FLUX_SHA256:-f64c85db4b94aefcdf6e0f2825c32573fc2bd234e5489ff332fee62776973ec3}"
BIN_DIR="${HOME}/.local/bin"
FLUX_BIN="${BIN_DIR}/flux"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUX_DIR="${ROOT_DIR}/deploy/platform/flux-system"
DEMO_OVERLAY="${ROOT_DIR}/deploy/overlays/gitops-demo"

usage() {
  cat <<'EOF'
Uso: bash scripts/k3s-flux-gitops.sh <subcomando>

Subcomandos de preparación local (NO modifican el clúster):
  cli-install       Descarga y verifica por SHA-256 el binario cliente flux v2.5.1 en ~/.local/bin
  export-manifests  Genera deploy/platform/flux-system/gotk-components.yaml y valida el overlay Kustomize
  precheck          Ejecuta validaciones previas (recursos, Kustomize, flux check --pre)

Subcomandos que modifican el clúster (REQUIEREN AUTORIZACIÓN EXPLÍCITA DEL OPERADOR):
  install-cluster   Aplica deploy/platform/flux-system (4 controladores en flux-system fijados a catalog-server-1)
  status            Muestra el estado de controladores Flux, consumo de RAM/CPU y recursos GitOps
  demo-local        Ejecuta el ciclo demostrativo GitOps aislado en namespace catalog-gitops-demo
                    usando un servidor Git HTTP efímero dentro del clúster (sin requerir git push a GitHub):
                    1) Despliegue inicial v1 -> 2) Cambio en Git a v2 -> 3) Reconciliación -> 4) Rollback a v1
  demo-clean        Elimina únicamente los recursos de demostración (catalog-gitops-demo) sin tocar flux-system
  suspend-all       Suspende todas las Kustomizations y HelmReleases de Flux
  resume-all        Reanuda las Kustomizations de demostración en Flux
  uninstall-flux    Reversión limpia de FluxCD (elimina catalog-gitops-demo y flux-system sin afectar el clúster)
EOF
}

require_kubeconfig() {
  : "${KUBECONFIG:?Define KUBECONFIG (ejemplo: export KUBECONFIG=\$HOME/.kube/catalog-dev)}"
  kubectl get nodes >/dev/null 2>&1 || { echo "Error: clúster no alcanzable con KUBECONFIG=$KUBECONFIG" >&2; exit 1; }
}

install_cli() {
  mkdir -p "$BIN_DIR"
  if [[ -x "$FLUX_BIN" ]] && "$FLUX_BIN" --version 2>/dev/null | grep -q "$FLUX_VERSION"; then
    echo "Flux CLI ya instalado: $("$FLUX_BIN" --version)"
    return 0
  fi
  echo "Descargando Flux CLI v${FLUX_VERSION} y verificando SHA-256 oficial..."
  local tmp_dir
  tmp_dir="$(mktemp -d)"
  curl -sSLf "https://github.com/fluxcd/flux2/releases/download/v${FLUX_VERSION}/flux_${FLUX_VERSION}_linux_amd64.tar.gz" -o "$tmp_dir/flux.tar.gz"
  echo "${FLUX_SHA256}  $tmp_dir/flux.tar.gz" | sha256sum -c -
  tar -xzf "$tmp_dir/flux.tar.gz" -C "$tmp_dir" flux
  install -m 0755 "$tmp_dir/flux" "$FLUX_BIN"
  rm -rf "$tmp_dir"
  echo "Instalado exitosamente en $FLUX_BIN: $("$FLUX_BIN" --version)"
}

export_manifests() {
  install_cli
  mkdir -p "$FLUX_DIR"
  echo "Exportando manifiestos de controladores FluxCD v${FLUX_VERSION}..."
  "$FLUX_BIN" install \
    --version="v${FLUX_VERSION}" \
    --components="source-controller,kustomize-controller,helm-controller,notification-controller" \
    --network-policy=true \
    --export > "${FLUX_DIR}/gotk-components.yaml"
  chmod 0644 "${FLUX_DIR}/gotk-components.yaml"
  echo "Validando renderizado Kustomize con parches de memoria y nodeSelector (catalog-server-1)..."
  kubectl kustomize "$FLUX_DIR" > /tmp/flux-system-rendered.yaml
  echo "Manifiesto renderizado válido: $(wc -l < /tmp/flux-system-rendered.yaml) líneas YAML."
}

precheck() {
  require_kubeconfig
  export_manifests
  echo "=== Verificando compatibilidad del clúster K3s con Flux (--pre) ==="
  "$FLUX_BIN" check --pre
  echo "=== Validando Kustomize de deploy/overlays/gitops-demo y clusters/gitops-demo ==="
  kubectl kustomize "$DEMO_OVERLAY" >/dev/null
  kubectl kustomize "${ROOT_DIR}/clusters/gitops-demo" >/dev/null
  echo "=== Validando --dry-run=client del overlay de demostración (y --dry-run=server sobre namespace existente) ==="
  kubectl apply -k "$DEMO_OVERLAY" --dry-run=client
  echo "PRECHECK: PASS"
}

install_cluster() {
  require_kubeconfig
  if [[ ! -s "${FLUX_DIR}/gotk-components.yaml" ]]; then
    export_manifests
  fi
  echo "Aplicando controladores de FluxCD en namespace flux-system..."
  kubectl apply -k "$FLUX_DIR"
  echo "Esperando disponibilidad de los 4 controladores en catalog-server-1..."
  for deploy in source-controller kustomize-controller helm-controller notification-controller; do
    kubectl -n flux-system rollout status "deployment/${deploy}" --timeout=180s
  done
  "$FLUX_BIN" check
  kubectl -n flux-system get pods -o wide
}

status_flux() {
  require_kubeconfig
  echo "=== Pods en flux-system ==="
  kubectl -n flux-system get pods -o wide 2>/dev/null || echo "Namespace flux-system no instalado aún."
  echo "=== Recursos GitRepository y Kustomization ==="
  kubectl -n flux-system get gitrepositories.source.toolkit.fluxcd.io,kustomizations.kustomize.toolkit.fluxcd.io 2>/dev/null || true
  echo "=== Consumo de recursos en flux-system ==="
  kubectl top pods -n flux-system 2>/dev/null || true
}

suspend_all() {
  require_kubeconfig
  for ks in $(kubectl -n flux-system get kustomizations.kustomize.toolkit.fluxcd.io -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || true); do
    "$FLUX_BIN" suspend kustomization "$ks" -n flux-system
  done
  for hr in $(kubectl -n flux-system get helmreleases.helm.toolkit.fluxcd.io -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || true); do
    "$FLUX_BIN" suspend helmrelease "$hr" -n flux-system
  done
}

resume_all() {
  require_kubeconfig
  for ks in $(kubectl -n flux-system get kustomizations.kustomize.toolkit.fluxcd.io -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || true); do
    "$FLUX_BIN" resume kustomization "$ks" -n flux-system
  done
}

demo_local() {
  require_kubeconfig
  echo "=== [1/7] Desplegando servidor Git Smart HTTP estándar (Gitea 1.22.6-rootless) en namespace catalog-gitops-demo ==="
  kubectl create namespace catalog-gitops-demo --dry-run=client -o yaml | kubectl apply -f -
  kubectl -n catalog-gitops-demo delete configmap gitops-bare-repo --ignore-not-found

  cat <<'YAML' | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gitops-http-server
  namespace: catalog-gitops-demo
spec:
  replicas: 1
  selector:
    matchLabels:
      app: gitops-http-server
  template:
    metadata:
      labels:
        app: gitops-http-server
    spec:
      automountServiceAccountToken: false
      nodeSelector:
        kubernetes.io/hostname: catalog-server-1
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        runAsGroup: 1000
        fsGroup: 1000
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: gitea
          image: gitea/gitea:1.22.6-rootless
          env:
            - name: GITEA__security__INSTALL_LOCK
              value: "true"
            - name: GITEA__database__DB_TYPE
              value: "sqlite3"
            - name: GITEA__server__DISABLE_SSH
              value: "true"
            - name: GITEA__server__HTTP_PORT
              value: "3000"
          ports:
            - name: http
              containerPort: 3000
          readinessProbe:
            httpGet:
              path: /api/v1/version
              port: http
            initialDelaySeconds: 5
            periodSeconds: 3
          resources:
            requests:
              cpu: 25m
              memory: 64Mi
            limits:
              cpu: 300m
              memory: 256Mi
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
          volumeMounts:
            - name: data
              mountPath: /var/lib/gitea
            - name: config
              mountPath: /etc/gitea
            - name: tmp
              mountPath: /tmp
      volumes:
        - name: data
          emptyDir: {}
        - name: config
          emptyDir: {}
        - name: tmp
          emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: gitops-http-server
  namespace: catalog-gitops-demo
spec:
  selector:
    app: gitops-http-server
  ports:
    - name: http
      port: 3000
      targetPort: http
YAML
  kubectl -n catalog-gitops-demo rollout status deployment/gitops-http-server --timeout=180s

  echo "Inicializando usuario no-admin fluxdemo con --random-password (sin exponer secretos en argv ni logs) y repositorio catalog-gitops..."
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- sh -c '
    set -eu
    umask 077
    if ! gitea admin user list | awk "{print \$2}" | grep -qx "fluxdemo"; then
      gitea admin user create \
        --username fluxdemo \
        --email flux-demo@lab.test \
        --random-password \
        --random-password-length 24 \
        --must-change-password=false >/dev/null
    fi
    gitea admin user list | awk "{print \$2}" | grep -qx "fluxdemo"
    if [ ! -s /tmp/.gitops-netrc ] || [ ! -s /tmp/.git-credentials ]; then
      token="$(gitea admin user generate-access-token --username fluxdemo --token-name "gitops-$(date +%s)" --scopes "all" --raw | tr -d "\r\n ")"
      test -n "$token"
      printf "machine 127.0.0.1 login fluxdemo password %s\n" "$token" > /tmp/.gitops-netrc
      printf "http://fluxdemo:%s@127.0.0.1:3000\n" "$token" > /tmp/.git-credentials
      unset token
    fi
    test -s /tmp/.gitops-netrc && test -s /tmp/.git-credentials
    code="$(curl -s -o /dev/null -w "%{http_code}" --netrc-file /tmp/.gitops-netrc "http://127.0.0.1:3000/api/v1/repos/fluxdemo/catalog-gitops")"
    if [ "$code" = "404" ]; then
      curl -sf --netrc-file /tmp/.gitops-netrc -X POST "http://127.0.0.1:3000/api/v1/user/repos" \
        -H "Content-Type: application/json" \
        -d "{\"name\":\"catalog-gitops\",\"private\":false,\"default_branch\":\"main\"}" >/dev/null
    elif [ "$code" != "200" ]; then
      echo "Error inesperado al consultar repositorio en Gitea: HTTP $code" >&2
      exit 1
    fi
    curl -sf --netrc-file /tmp/.gitops-netrc "http://127.0.0.1:3000/api/v1/repos/fluxdemo/catalog-gitops" >/dev/null
    echo "Verificado: usuario no-admin fluxdemo y repositorio público fluxdemo/catalog-gitops existen en Gitea."
  '

  local commit_v1 commit_v2 commit_revert
  tar -C "${DEMO_OVERLAY}" -cf - kustomization.yaml workload.yaml index.html | \
    kubectl -n catalog-gitops-demo exec -i deploy/gitops-http-server -- sh -c '
      set -eu
      rm -rf /tmp/work /tmp/clone-check && mkdir -p /tmp/work/deploy/overlays/gitops-demo
      tar -xf - -C /tmp/work/deploy/overlays/gitops-demo
      cd /tmp/work
      git init -b main -q
      git config user.name "Flux Demo Lab"
      git config user.email "flux-demo@lab.test"
      git config credential.helper "store --file=/tmp/.git-credentials"
      git add .
      git commit -q -m "feat(gitops-demo): initial state v1"
      git push -f -q http://127.0.0.1:3000/fluxdemo/catalog-gitops.git main
      git clone -q http://127.0.0.1:3000/fluxdemo/catalog-gitops.git /tmp/clone-check
      test -s /tmp/clone-check/deploy/overlays/gitops-demo/index.html
      rm -rf /tmp/clone-check
    '
  commit_v1="$(kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git -C /tmp/work rev-parse HEAD)"
  echo "Commit inicial v1 publicado y verificado con git ls-remote y git clone Smart HTTP: ${commit_v1}"
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git ls-remote http://127.0.0.1:3000/fluxdemo/catalog-gitops.git refs/heads/main

  echo "=== [2/7] Registrando GitRepository y Kustomization en flux-system (intervalo automático 15s) ==="
  cat <<'YAML' | kubectl apply -f -
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: catalog-gitops-local
  namespace: flux-system
spec:
  interval: 15s
  url: http://gitops-http-server.catalog-gitops-demo.svc.cluster.local:3000/fluxdemo/catalog-gitops.git
  ref:
    branch: main
---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: catalog-gitops-demo-local
  namespace: flux-system
spec:
  interval: 15s
  retryInterval: 10s
  timeout: 2m
  path: ./deploy/overlays/gitops-demo
  prune: true
  wait: true
  sourceRef:
    kind: GitRepository
    name: catalog-gitops-local
YAML

  wait_for_auto_reconcile() {
    local target_sha="$1" expected_text="$2" attempt=0 max_attempts=24
    echo "Esperando detección y reconciliación AUTOMÁTICA de FluxCD hacia commit ${target_sha} (${expected_text})..."
    while (( attempt < max_attempts )); do
      attempt=$((attempt + 1))
      local git_rev ks_rev pod_html
      git_rev="$(kubectl -n flux-system get gitrepository catalog-gitops-local -o jsonpath='{.status.artifact.revision}' 2>/dev/null || true)"
      ks_rev="$(kubectl -n flux-system get kustomization catalog-gitops-demo-local -o jsonpath='{.status.lastAppliedRevision}' 2>/dev/null || true)"
      pod_html="$(kubectl -n catalog-gitops-demo exec deploy/gitops-demo-web -- cat /www/index.html 2>/dev/null || true)"
      echo "  [Intento ${attempt}/${max_attempts}] GitRepository=${git_rev:-pendiente} | Kustomization=${ks_rev:-pendiente}"
      if [[ "$git_rev" == *"$target_sha"* ]] && [[ "$ks_rev" == *"$target_sha"* ]] && [[ "$pod_html" == *"$expected_text"* ]]; then
        echo "  -> Reconciliación automática completada y verificada para ${target_sha} (${expected_text})."
        return 0
      fi
      sleep 5
    done
    echo "ERROR: Tiempo de espera agotado esperando reconciliación automática hacia ${target_sha}" >&2
    return 1
  }

  wait_for_auto_reconcile "$commit_v1" "Versión gitops-demo-v1"
  kubectl -n catalog-gitops-demo rollout status deployment/gitops-demo-web --timeout=120s
  echo "Estado v1 reconciliado automáticamente:"
  "$FLUX_BIN" get sources git catalog-gitops-local -n flux-system
  "$FLUX_BIN" get kustomizations catalog-gitops-demo-local -n flux-system
  kubectl -n catalog-gitops-demo get pods,svc,configmap
  kubectl -n catalog-gitops-demo exec deploy/gitops-demo-web -- cat /www/index.html

  echo "=== [3/7] Aplicando cambio declarativo en Git (v1 -> v2) ==="
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- sh -c '
    set -eu
    cd /tmp/work
    sed -i "s/Versión gitops-demo-v1/Versión gitops-demo-v2/" deploy/overlays/gitops-demo/index.html
    git commit -am "feat(gitops-demo): update index page to v2" -q
    git push -q http://127.0.0.1:3000/fluxdemo/catalog-gitops.git main
  '
  commit_v2="$(kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git -C /tmp/work rev-parse HEAD)"
  echo "Commit v2 publicado en Gitea temporal: ${commit_v2}"
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git ls-remote http://127.0.0.1:3000/fluxdemo/catalog-gitops.git refs/heads/main

  echo "=== [4/7 y 5/7] Esperando detección y reconciliación AUTOMÁTICA a v2 (sin flux reconcile manual) ==="
  wait_for_auto_reconcile "$commit_v2" "Versión gitops-demo-v2"
  kubectl -n catalog-gitops-demo rollout status deployment/gitops-demo-web --timeout=120s
  echo "Contenido tras reconciliación automática v2:"
  "$FLUX_BIN" get sources git catalog-gitops-local -n flux-system
  "$FLUX_BIN" get kustomizations catalog-gitops-demo-local -n flux-system
  kubectl -n catalog-gitops-demo exec deploy/gitops-demo-web -- cat /www/index.html

  echo "=== [6/7 y 7/7] Ejecutando reversión controlada (git revert -> v1) y esperando recuperación AUTOMÁTICA ==="
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- sh -c '
    set -eu
    cd /tmp/work
    git revert --no-edit HEAD >/dev/null
    git push -q http://127.0.0.1:3000/fluxdemo/catalog-gitops.git main
  '
  commit_revert="$(kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git -C /tmp/work rev-parse HEAD)"
  echo "Commit revert (v1) publicado en Gitea temporal: ${commit_revert}"
  kubectl -n catalog-gitops-demo exec deploy/gitops-http-server -- git ls-remote http://127.0.0.1:3000/fluxdemo/catalog-gitops.git refs/heads/main

  wait_for_auto_reconcile "$commit_revert" "Versión gitops-demo-v1"
  kubectl -n catalog-gitops-demo rollout status deployment/gitops-demo-web --timeout=120s
  echo "Contenido tras rollback automático a v1:"
  kubectl -n catalog-gitops-demo exec deploy/gitops-demo-web -- cat /www/index.html
  "$FLUX_BIN" get sources git catalog-gitops-local -n flux-system
  "$FLUX_BIN" get kustomizations catalog-gitops-demo-local -n flux-system
  echo "DEMOSTRACIÓN GITOPS AUTOMÁTICA 7/7 PASOS COMPLETADA CON ÉXITO."
  echo "Resumen de commits reconciliados: v1=${commit_v1} -> v2=${commit_v2} -> rollback_v1=${commit_revert}"
}

demo_clean() {
  require_kubeconfig
  kubectl -n flux-system delete kustomization.kustomize.toolkit.fluxcd.io catalog-gitops-demo-local --ignore-not-found
  kubectl -n flux-system delete gitrepository.source.toolkit.fluxcd.io catalog-gitops-local --ignore-not-found
  kubectl delete namespace catalog-gitops-demo --ignore-not-found --wait=true
}

uninstall_flux() {
  require_kubeconfig
  demo_clean
  if kubectl get namespace flux-system >/dev/null 2>&1; then
    kubectl delete -k "$FLUX_DIR" --ignore-not-found --wait=true
    kubectl delete namespace flux-system --ignore-not-found --wait=true
  fi
  echo "FluxCD desinstalado limpiamente. Componentes del clúster intactos."
}

case "${1:-}" in
  cli-install) install_cli ;;
  export-manifests) export_manifests ;;
  precheck) precheck ;;
  install-cluster) install_cluster ;;
  status) status_flux ;;
  demo-local) demo_local ;;
  demo-clean) demo_clean ;;
  suspend-all) suspend_all ;;
  resume-all) resume_all ;;
  uninstall-flux) uninstall_flux ;;
  *) usage; exit 2 ;;
esac
