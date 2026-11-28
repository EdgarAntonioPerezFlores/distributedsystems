#!/usr/bin/env python3
"""Valida 3 K3s servers Ready a partir de kubectl get nodes -o json."""
import json
import sys

def main():
    nodes = json.load(sys.stdin)["items"]
    ok_count = 0
    for node in nodes:
        name = node["metadata"]["name"]
        labels = node["metadata"].get("labels", {})
        server = any(role in labels for role in (
            "node-role.kubernetes.io/control-plane",
            "node-role.kubernetes.io/master",
            "node-role.kubernetes.io/etcd"))
        ready = any(c["type"] == "Ready" and c["status"] == "True"
                    for c in node.get("status", {}).get("conditions", []))
        ok_count += bool(server and ready)
        print(f"{'PASS' if server and ready else 'FAIL'} {name}: "
              f"server={server}, Ready={ready}")
    result = len(nodes) == 3 and ok_count == 3
    print(f"{'PASS' if result else 'FAIL'} 3 servidores con kubelet Ready: {ok_count}/3")
    return 0 if result else 1

if __name__ == "__main__":
    sys.exit(main())
