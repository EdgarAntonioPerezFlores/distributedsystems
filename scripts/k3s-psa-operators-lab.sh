#!/usr/bin/env bash
# Read operator pod shapes from the selected cluster. Submit only dry runs to a separate K3s API.
set -euo pipefail
if [[ $# -gt 0 && ( $# -ne 1 || $1 != --candidate ) ]]; then
  echo 'Uso: KUBECONFIG=... bash scripts/k3s-psa-operators-lab.sh [--candidate]' >&2
  exit 2
fi
: "${KUBECONFIG:?Selecciona el clúster fuente para lectura}"
umask 077
lab="catalog-psa-operators-$$"
image=rancher/k3s:v1.33.5-k3s1
available=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
(( available >= 3100000 ))
docker image inspect "$image" >/dev/null
docker network create "$lab" >/dev/null
trap 'docker rm -f "$lab" >/dev/null 2>&1 || true; docker network rm "$lab" >/dev/null 2>&1 || true' EXIT
docker run -d --pull never --name "$lab" --hostname "$lab" --network "$lab" \
  --privileged --memory 1536m --cpus 1.25 \
  --tmpfs /var/lib/rancher/k3s:rw,size=512m --tmpfs /var/lib/kubelet:rw,size=32m \
  --tmpfs /var/lib/cni:rw,size=16m --tmpfs /var/log:rw,size=64m \
  "$image" server --disable-agent --disable=traefik,servicelb,metrics-server,coredns,local-storage >/dev/null
k() {
  docker exec -i "$lab" kubectl --kubeconfig=/etc/rancher/k3s/k3s.yaml --request-timeout=6s "$@"
}
for attempt in {1..34}; do
  if k get --raw /readyz >/dev/null 2>&1; then break; fi
  sleep 1
done
if ! k get --raw /readyz >/dev/null; then docker logs --tail 16 "$lab" >&2; exit 1; fi
levels=(restricted)
if [[ $# -eq 0 ]]; then levels+=(privileged); fi
for level in "${levels[@]}"; do
  k create namespace "psa-$level" >/dev/null
  k label namespace "psa-$level" "pod-security.kubernetes.io/enforce=$level" \
    pod-security.kubernetes.io/enforce-version=v1.33 >/dev/null
  k create serviceaccount psa-fixture -n "psa-$level" >/dev/null
done

python3 - "$lab" "${1:-baseline}" <<'PY'
import collections
import json
import re
import subprocess
import sys

def call(command, **kwargs):
    return subprocess.run(command, text=True, capture_output=True, timeout=10, **kwargs)

def lab_submit(level, index, spec):
    fixture = {
        "apiVersion": "v1", "kind": "Pod",
        "metadata": {"name": f"shape-{index}", "namespace": f"psa-{level}"},
        "spec": {**spec, "serviceAccountName": "psa-fixture", "automountServiceAccountToken": False},
    }
    return call(["docker", "exec", "-i", sys.argv[1], "kubectl", "--kubeconfig=/etc/rancher/k3s/k3s.yaml",
                 "--request-timeout=6s", "create", "--dry-run=server", "-f", "-"], input=json.dumps(fixture))

def family(ns, name):
    if ns == "operators" and "mariadb" in name:
        return "controlador-mariadb"
    if ns == "rabbitmq-system" and "operator" in name:
        return "controlador-rabbitmq"
    if ns == "catalog" and "operator" in name and ("mongo" in name or "community" in name):
        return "controlador-mongodb"
    if ns == "catalog":
        return next((p.rstrip("-") for p in ("galera-","reviews-","cache-node-","broker-server-","sql-proxy-")
                     if name.startswith(p)), None)

def shape(pod):
    spec = pod["spec"]
    for key in ("nodeName", "serviceAccount", "serviceAccountName", "ephemeralContainers"):
        spec.pop(key, None)
    spec["automountServiceAccountToken"] = False
    # These overrides remove app data and do not affect Restricted's security checks.
    for container in spec["containers"] + spec.get("initContainers", []):
        for key in ("env", "envFrom", "command", "args", "lifecycle", "livenessProbe", "readinessProbe", "startupProbe"):
            container.pop(key, None)
    return spec

def prepare_candidate(spec):
    context = spec.setdefault("securityContext", {})
    context.setdefault("seccompProfile", {"type": "RuntimeDefault"})
    for container in spec["containers"] + spec.get("initContainers", []):
        security = container.setdefault("securityContext", {})
        security["allowPrivilegeEscalation"] = False
        security["runAsNonRoot"] = True
        capabilities = security.setdefault("capabilities", {})
        capabilities["drop"] = sorted(set(capabilities.get("drop", [])) | {"ALL"})
    # Keep UID, capability additions and volume types visible to admission.

candidate = sys.argv[2] == "--candidate"
if not candidate:
    negative = lab_submit("restricted", "negative", {
        "containers": [{"name": "probe", "image": "busybox:1.37.0", "securityContext": {"privileged": True}}],
    })
    assert negative.returncode and "violates PodSecurity" in negative.stderr

fixtures = []
for namespace in ("operators", "rabbitmq-system", "catalog"):
    rows = call(["kubectl", "--request-timeout=7s", "-n", namespace, "get", "pods", "-o", "json"], check=True)
    for pod in json.loads(rows.stdout)["items"]:
        key = family(namespace, pod["metadata"]["name"])
        if key and pod["status"].get("phase") == "Running":
            fixtures.append((key, shape(pod)))
assert len({key for key, _ in fixtures}) >= 7, "No se verificó el conjunto previsto de operadores y cargas"

counts = collections.defaultdict(collections.Counter)
reasons = collections.defaultdict(set)
for i, (name, spec) in enumerate(fixtures):
    if candidate:
        prepare_candidate(spec)
    else:
        accepted = lab_submit("privileged", i, spec)
        assert accepted.returncode == 0, accepted.stderr
    result = lab_submit("restricted", i, spec)
    if result.returncode == 0:
        counts[name]["admitidos"] += 1
    else:
        assert "violates PodSecurity" in result.stderr, result.stderr
        counts[name]["rechazados"] += 1
        for reason in ("allowPrivilegeEscalation", "unrestricted capabilities", "runAsNonRoot", "runAsUser", "seccompProfile", "restricted volume types", "privileged", "host namespaces"):
            if re.search(re.escape(reason), result.stderr):
                reasons[name].add(reason)
for name, count in sorted(counts.items()):
    print(name, f'{count["admitidos"]} admitidos, {count["rechazados"]} rechazados',
          ", ".join(sorted(reasons[name])), flush=True)
print("Modo:", sys.argv[2], "| Pods evaluados:",len(fixtures), "| Admisión dry-run exclusivamente.", flush=True)
PY
