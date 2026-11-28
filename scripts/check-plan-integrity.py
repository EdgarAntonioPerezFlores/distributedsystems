#!/usr/bin/env python3
"""Comprobaciones estáticas del plan y de los perfiles Flux.

No necesita kubeconfig, credenciales de nube ni acceso al catálogo.
Ejecutar: python3 scripts/check-plan-integrity.py
"""
from pathlib import Path
import re
import sys

try:
    import yaml
except ImportError:
    sys.exit("Falta PyYAML: python3 -m pip install PyYAML==6.0.3")

ROOT = Path(__file__).resolve().parents[1]


def require(test, message):
    if not test:
        raise AssertionError(message)


def check_plan():
    main = (ROOT / "README.md").read_text(encoding="utf-8")
    plan = (ROOT / "PLATFORM-MIGRATION-PLAN.md").read_text(encoding="utf-8")
    status = (ROOT / "docs/estado-plan/README.md").read_text(encoding="utf-8")
    boxes = re.findall(r"^- \[([x ])\] ", plan, re.M)
    rows = re.findall(
        r"^\|\s+([0-8]\.\d+)\s+[^|]+\|\s+"
        r"(Realizado|Parcial|Pendiente(?: / limitación)?|Opcional)\s+\|",
        status, re.M,
    )
    require(len(boxes) == 49, "El plan debe conservar sus 49 casillas originales")
    require(len(rows) == 49, "El estado debe explicar los 49 requisitos")
    for i, (box, row) in enumerate(zip(boxes, rows), 1):
        require((box == "x") == (row[1] == "Realizado"),
                f"Estado de la casilla {i} ({row[0]}) inconsistente: {row[1]}")
    require("# Sistema distribuido de tres capas" in main,
            "Se perdió la portada del segundo parcial")
    require("docs/arquitectura.jpg" in main and
            (ROOT / "docs/arquitectura.jpg").is_file(),
            "Se perdió el diagrama original")
    require("## Implementación de la migración a K3s" in main,
            "Se perdió la sección breve de K3s")
    require("docs/estado-plan/README.md" in main,
            "Se perdió el enlace al detalle de las casillas")
    return boxes.count("x")


def check_flux(env):
    stages = list(yaml.safe_load_all(
        (ROOT / f"clusters/{env}/stages.yaml").read_text(encoding="utf-8")))
    by_name = {item["metadata"]["name"]: item for item in stages}
    expected = {
        "operators": [],
        "data": ["operators"],
        "queues": ["data"],
        "apps": ["data", "queues"],
        "observability": ["apps"],
    }
    require(len(stages) == len(expected) and set(by_name) == set(expected),
            f"{env}: etapas Flux inesperadas")
    for name, needs in expected.items():
        obj = by_name[name]
        spec = obj["spec"]
        deps = [item["name"] for item in spec.get("dependsOn", [])]
        require(deps == needs, f"{env}/{name}: dependencias {deps} != {needs}")
        require(spec.get("wait") is True, f"{env}/{name}: falta wait=true")
        require(obj.get("kind") == "Kustomization", f"{env}/{name}: kind erróneo")
        require(obj.get("apiVersion") == "kustomize.toolkit.fluxcd.io/v1",
                f"{env}/{name}: apiVersion errónea")
        require(obj["metadata"].get("namespace") == "flux-system",
                f"{env}/{name}: namespace inesperado")
        target = ROOT / spec["path"].removeprefix("./")
        require(target.is_dir(), f"{env}/{name}: falta {target}")


if __name__ == "__main__":
    try:
        checked = check_plan()
        for env in ("dev", "prod"):
            check_flux(env)
    except (AssertionError, KeyError, ValueError, yaml.YAMLError) as exc:
        sys.exit(f"FAIL: {exc}")
    print(f"PASS: 49 casillas y estados consistentes ({checked} completos)")
    print("PASS: README del segundo parcial y diagrama original")
    print("PASS: orden de dependencias Flux en dev/prod")
    print("AVISO: Estas pruebas no confirman una reconciliación real de K3s")
