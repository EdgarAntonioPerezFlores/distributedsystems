#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 1 ]] || { echo 'Uso: bash scripts/flux-promotion-lab.sh REF-CANDIDATO' >&2; exit 2; }
: "${KUBECONFIG:?Indica explícitamente el kubeconfig con Flux}"
cd "$(dirname "$0")/.."
root=$PWD
candidate=$(git rev-parse --verify "$1^{commit}")
namespace="catalog-promotion-lab-$$"
work=$(mktemp -d)
created=false
k=(kubectl --request-timeout=15s)
cleanup() {
  if "$created"; then "${k[@]}" delete namespace "$namespace" --wait=false >/dev/null; fi
  rm -rf -- "$work"
}
trap cleanup EXIT
declare -A tags
for stage in dev prod candidate; do
  if [[ "$stage" == candidate ]]; then
    git show "$candidate:deploy/overlays/prod/kustomization.yaml" > "$work/overlay.yaml"
  else
    cp "deploy/overlays/$stage/kustomization.yaml" "$work/overlay.yaml"
  fi
  tags[$stage]=$(python3 - "$work/overlay.yaml" <<'PY'
import sys
import yaml
overlay = yaml.safe_load(open(sys.argv[1]))
tags = {image["name"]: image["newTag"] for image in overlay["images"]}
assert tags["catalog-api"] == tags["catalog-web"]
print(tags["catalog-api"])
PY
  )
  [[ "${tags[$stage]}" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]]
done
test "${tags[prod]}" != "${tags[candidate]}"
cd "$work"
git init -q -b main
git config user.name 'Catalog promotion lab'
git config user.email 'catalog-lab@example.invalid'
render() {
  cat >kustomization.yaml <<YAML
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
generatorOptions:
  disableNameSuffixHash: true
configMapGenerator:
- name: promotion
  literals:
  - version=$1
YAML
  git add kustomization.yaml
}
render "${tags[prod]}"
git commit -qm baseline
baseline=$(git rev-parse HEAD)
git branch release
render "${tags[dev]}"
git commit -qm dev-overlay
render "${tags[candidate]}"
git commit -qm candidate
dev=$(git rev-parse HEAD)
git switch -q release
git restore --source "$dev" --staged --worktree kustomization.yaml
git commit -qm "Promote candidate $candidate"
promoted=$(git rev-parse HEAD)
git revert --no-edit "$promoted" >/dev/null
rolled_back=$(git rev-parse HEAD)
git branch rollback-test
git switch -q main
git branch -f release "$baseline"
mkdir -p "$work/http/www/cgi-bin" "$work/http/repos" "$work/http/tools"
docker run --pull never --rm --memory 96m --cpus 0.25 --entrypoint /bin/sh alpine/git:v2.47.2 -ec '
  apk add -q --no-cache git-daemon >&2
  exec cat /usr/libexec/git-core/git-http-backend
' > "$work/http/tools/git-http-backend"
chmod 755 "$work/http/tools/git-http-backend"
git clone -q --bare "$work" "$work/http/repos/catalog.git"
git --git-dir="$work/http/repos/catalog.git" config http.receivepack false
cat > "$work/http/www/cgi-bin/git" <<'CGI'
#!/bin/sh
export GIT_PROJECT_ROOT=/git/repos GIT_HTTP_EXPORT_ALL=1
export GIT_EXEC_PATH="$(git --exec-path)"
exec /git/tools/git-http-backend
CGI
chmod 755 "$work/http/www/cgi-bin/git"
tar -C "$work/http" -czf "$work/repository.tgz" .
cd "$root"
"${k[@]}" create namespace "$namespace"
created=true
"${k[@]}" -n "$namespace" create configmap git-seed --from-file="$work/repository.tgz"
"${k[@]}" -n "$namespace" apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: git
  labels:
    app: promotion-git
spec:
  automountServiceAccountToken: false
  nodeSelector:
    node-role.kubernetes.io/control-plane: "true"
  securityContext:
    runAsNonRoot: true
    runAsUser: 65532
    runAsGroup: 65532
    fsGroup: 65532
    seccompProfile:
      type: RuntimeDefault
  initContainers:
  - name: install-httpd
    image: busybox:1.37.0
    imagePullPolicy: Never
    command:
    - /bin/sh
    - -ec
    - |
      mkdir /git/runtime
      cp /bin/busybox /lib/*.so* /git/runtime/
      tar -xzf /seed/repository.tgz -C /git
    securityContext:
      readOnlyRootFilesystem: true
      allowPrivilegeEscalation: false
      capabilities:
        drop: ["ALL"]
    resources:
      requests: {cpu: 10m, memory: 8Mi}
      limits: {cpu: 100m, memory: 64Mi}
    volumeMounts:
    - name: git
      mountPath: /git
    - name: seed
      mountPath: /seed
      readOnly: true
  containers:
  - name: http
    image: alpine/git:v2.47.2
    imagePullPolicy: Never
    command: ["/git/runtime/ld-linux-x86-64.so.2", "--library-path", "/git/runtime",
              "/git/runtime/busybox", "httpd", "-f", "-vv", "-p", "8080", "-h", "/git/www"]
    ports:
    - name: http
      containerPort: 8080
    readinessProbe:
      tcpSocket:
        port: http
      periodSeconds: 2
    securityContext:
      readOnlyRootFilesystem: true
      allowPrivilegeEscalation: false
      capabilities:
        drop: ["ALL"]
    resources:
      requests: {cpu: 10m, memory: 16Mi}
      limits: {cpu: 100m, memory: 64Mi}
    volumeMounts:
    - name: git
      mountPath: /git
  volumes:
  - name: git
    emptyDir:
      sizeLimit: 8Mi
  - name: seed
    configMap:
      name: git-seed
---
apiVersion: v1
kind: Service
metadata:
  name: git
spec:
  selector:
    app: promotion-git
  ports:
  - port: 8080
    targetPort: http
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: git
spec:
  podSelector:
    matchLabels:
      app: promotion-git
  policyTypes: [Ingress, Egress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: flux-system
      podSelector:
        matchLabels:
          app: source-controller
    ports:
    - port: 8080
      protocol: TCP
---
apiVersion: v1
kind: ServiceAccount
metadata:
  name: reconcile
automountServiceAccountToken: false
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: reconcile
rules:
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get","list","watch","create","patch","update","delete"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: reconcile
subjects:
- kind: ServiceAccount
  name: reconcile
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: reconcile
YAML
if ! "${k[@]}" -n "$namespace" wait --for=condition=Ready pod/git --timeout=45s; then
  "${k[@]}" -n "$namespace" get pod git -o wide >&2
  "${k[@]}" -n "$namespace" logs git -c http --tail=10 >&2 || true
  exit 1
fi
if ! "${k[@]}" -n "$namespace" exec git -c http -- git ls-remote http://127.0.0.1:8080/cgi-bin/git/catalog.git; then
  "${k[@]}" -n "$namespace" logs git -c http --tail=30 >&2
  exit 1
fi
for stage in dev prod; do
  branch=main
  [[ "$stage" != prod ]] || branch=release
  "${k[@]}" -n "$namespace" apply -f - <<YAML
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: $stage
spec:
  interval: 10s
  url: http://git.$namespace.svc.cluster.local:8080/cgi-bin/git/catalog.git
  ref:
    branch: $branch
---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: $stage
spec:
  interval: 10s
  path: ./
  namePrefix: $stage-
  prune: true
  deletionPolicy: Orphan
  serviceAccountName: reconcile
  targetNamespace: $namespace
  sourceRef:
    kind: GitRepository
    name: $stage
YAML
done
assert_revision() {
  local stage=$1 commit=$2 version=$3 got actual
  for attempt in {1..25}; do
    got=$("${k[@]}" -n "$namespace" get kustomization "$stage" -o jsonpath='{.status.lastAppliedRevision}')
    actual=$("${k[@]}" -n "$namespace" get configmap "$stage-promotion" -o jsonpath='{.data.version}' --ignore-not-found)
    if [[ "$got" == *@sha1:"$commit" && "$actual" == "$version" ]]; then
      printf '%s %s version=%s\n' "$stage" "$got" "$actual"
      return 0
    fi
    sleep 2
  done
  "${k[@]}" -n "$namespace" get pods,endpointslices,gitrepositories,kustomizations
  "${k[@]}" -n "$namespace" logs git -c http --tail=20 >&2
  return 1
}
release() {
  "${k[@]}" -n "$namespace" exec git -c http -- git --git-dir=/git/repos/catalog.git update-ref refs/heads/release "$1" "$2"
}
printf 'Candidato del repositorio: %s\n' "$candidate"
assert_revision dev "$dev" "${tags[candidate]}"
assert_revision prod "$baseline" "${tags[prod]}"
release "$promoted" "$baseline"
assert_revision prod "$promoted" "${tags[candidate]}"
release "$rolled_back" "$promoted"
assert_revision prod "$rolled_back" "${tags[prod]}"
assert_revision dev "$dev" "${tags[candidate]}"
