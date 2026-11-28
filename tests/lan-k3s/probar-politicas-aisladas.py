#!/usr/bin/env python3
"""Verifica una matriz por capa con sondas descartables, sin seleccionar pods del catálogo."""
import json
import os
import subprocess
import time
from uuid import uuid4

PORTS = {"ingress": 8080, "web": 8080, "api": 8080, "worker": 8080,
         "data": 3306, "queues": 5672, "operator": 9443, "otel": 4317}
FLOWS = {
    "ingress": ("web",), "web": ("api", "otel"),
    "api": ("data", "queues", "otel"), "worker": ("data", "queues", "otel"),
    "operator": ("data", "queues"),
}
DENIED = (("ingress", "data"), ("web", "data"), ("web", "queues"),
          ("api", "web"), ("worker", "web"), ("data", "api"),
          ("queues", "worker"), ("otel", "data"), ("operator", "web"))
NS = "net-matrix-" + uuid4().hex[:10]


def kube(*args, **opts):
    return subprocess.run(["kubectl", "--request-timeout=30s", *args], text=True,
                          check=True, capture_output=True, **opts).stdout


def apply(items):
    kube("-n", NS, "apply", "-f", "-", input=json.dumps(
        {"apiVersion": "v1", "kind": "List", "items": items}))


def selector(role):
    return {"matchLabels": {"tier": role}}


def tcp(role):
    return [{"protocol": "TCP", "port": PORTS[role]}]


def policy(name, role=None, **rules):
    return {"apiVersion": "networking.k8s.io/v1", "kind": "NetworkPolicy",
            "metadata": {"name": name}, "spec": {"podSelector": selector(role) if role else {},
            "policyTypes": ["Ingress", "Egress"], **rules}}


def probe(src, *cmd):
    result = subprocess.run(["kubectl", "--request-timeout=10s", "-n", NS, "exec", src,
                             "--", *cmd], capture_output=True, text=True)
    if result.returncode == 0:
        return True
    if "command terminated with exit code 1" not in result.stderr:
        raise RuntimeError(f"Sonda no ejecutada en {src}: {result.stderr.strip()}")
    return False


def main():
    if not os.environ.get("KUBECONFIG"):
        raise SystemExit("Define KUBECONFIG explícitamente")
    kube("create", "namespace", NS)
    try:
        kube("label", "namespace", NS, "pod-security.kubernetes.io/enforce=restricted")
        apply([{"apiVersion": "v1", "kind": "Pod", "metadata": {"name": role,
                "labels": {"tier": role}}, "spec": {
                    "nodeSelector": {"kubernetes.io/hostname": os.getenv("PROBE_NODE", "catalog-server-1")},
                    "automountServiceAccountToken": False, "terminationGracePeriodSeconds": 0,
                    "securityContext": {"runAsNonRoot": True, "runAsUser": 65532,
                                        "seccompProfile": {"type": "RuntimeDefault"}},
                    "containers": [{"name": "probe", "image": "busybox:1.37.0",
                                    "imagePullPolicy": "Never",
                                    "command": ["httpd", "-f", "-p", str(port)],
                                    "readinessProbe": {"tcpSocket": {"port": port}},
                                    "resources": {"requests": {"cpu": "5m", "memory": "8Mi"},
                                                  "limits": {"cpu": "50m", "memory": "32Mi"}},
                                    "securityContext": {"readOnlyRootFilesystem": True,
                                                        "allowPrivilegeEscalation": False,
                                                        "capabilities": {"drop": ["ALL"]}}}]}}
               for role, port in PORTS.items()])
        kube("-n", NS, "wait", "--for=condition=Ready", "pod", "--all", "--timeout=28s")
        pods = json.loads(kube("-n", NS, "get", "pods", "-o", "json"))["items"]
        ips = {p["metadata"]["name"]: p["status"]["podIP"] for p in pods}

        def connect(src, dst):
            return probe(src, "nc", "-z", "-w", "2", ips[dst], str(PORTS[dst]))

        if not connect("web", "data"):
            raise RuntimeError("Línea base web → datos fallida")
        dns = {"to": [{"namespaceSelector": {"matchLabels": {
            "kubernetes.io/metadata.name": "kube-system"}}, "podSelector": {"matchLabels": {
                "k8s-app": "kube-dns"}}}],
            "ports": [{"protocol": proto, "port": 53} for proto in ("TCP", "UDP")]}
        policies = [policy("default-deny")]
        for role in PORTS:
            incoming = [src for src, targets in FLOWS.items() if role in targets]
            policies.append(policy(role, role, ingress=[{"from": [
                {"podSelector": selector(src)} for src in incoming], "ports": tcp(role)}] if incoming else [],
                egress=[dns] + [{"to": [{"podSelector": selector(dst)}], "ports": tcp(dst)}
                                for dst in FLOWS.get(role, ())]))
        apply(policies)
        time.sleep(5)
        failed = 0
        for role in PORTS:
            actual = probe(role, "nslookup", "kubernetes.default.svc.cluster.local")
            print(f"{'PASS' if actual else 'FAIL'} {role} → DNS")
            failed += not actual
        for expected, flows in ((True, [(s, d) for s, ds in FLOWS.items() for d in ds]),
                                (False, DENIED)):
            for src, dst in flows:
                actual = connect(src, dst)
                print(f"{'PASS' if actual == expected else 'FAIL'} {src} → {dst}: "
                      f"{'permitido' if actual else 'bloqueado'} (esperado: "
                      f"{'permitido' if expected else 'bloqueado'})")
                failed += actual != expected
        if failed:
            raise SystemExit(f"FAIL {failed} comprobaciones")
    finally:
        kube("delete", "namespace", NS, "--wait=false")
        kube("wait", "--for=delete", f"namespace/{NS}", "--timeout=90s")
        print("Namespace temporal eliminado")
    print("PASS matriz aislada y admisión PSA restricted de las sondas")


if __name__ == "__main__":
    main()
