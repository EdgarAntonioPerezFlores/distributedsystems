#!/usr/bin/env python3
"""Inventario de PV del catálogo. Solo lectura, sin verificar respaldos.

Uso: kubectl get pv -o json | python3 scripts/k3s-pv-inventory.py
"""
from collections import Counter
import json
import sys


def nodes(spec):
    found = set()
    terms = (spec.get("nodeAffinity", {}).get("required", {})
             .get("nodeSelectorTerms", []))
    for term in terms:
        for expr in term.get("matchExpressions", []):
            if expr.get("key") == "kubernetes.io/hostname" and expr.get("operator") == "In":
                found.update(expr.get("values", []))
    return sorted(found) or ["no identificado"]


def inventory(data):
    entries = []
    for pv in data["items"]:
        spec = pv.get("spec", {})
        claim = spec.get("claimRef", {})
        if claim.get("namespace") != "catalog":
            continue
        entries.append({
            "pv": pv.get("metadata", {}).get("name", "?"),
            "claim": claim.get("name", "?"),
            "phase": pv.get("status", {}).get("phase", "?"),
            "nodes": nodes(spec),
            "reclaim": spec.get("persistentVolumeReclaimPolicy", "?"),
        })
    return sorted(entries, key=lambda entry: (",".join(entry["nodes"]), entry["claim"]))


def main():
    try:
        data = json.load(sys.stdin)
        if not isinstance(data, dict) or not isinstance(data.get("items"), list):
            raise ValueError("Se esperaba el JSON de kubectl get pv")
        entries = inventory(data)
    except (ValueError, TypeError, KeyError) as exc:
        sys.exit(f"FAIL: JSON de PV inválido: {exc}")
    counts = Counter()
    print("PV\tPVC\tESTADO\tNODO\tRECLAIM")
    for entry in entries:
        print(f'{entry["pv"]}\t{entry["claim"]}\t{entry["phase"]}\t'
              f'{",".join(entry["nodes"])}\t{entry["reclaim"]}')
        for node in entry["nodes"]:
            counts[node] += 1
    print(f"TOTAL: {len(entries)} PV de catalog")
    for node, count in sorted(counts.items()):
        print(f"NODO: {node}: {count} PV")
    print("RESPALDOS: no verificados con este inventario.")
    print("No apagar ni retirar nodos hasta comprobar copia recuperable y acceso a VirtualBox.")


if __name__ == "__main__":
    main()
