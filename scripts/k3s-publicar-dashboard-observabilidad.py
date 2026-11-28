#!/usr/bin/env python3
"""Publica un dashboard separado por el túnel local de Grafana."""
import argparse
import json
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

import yaml

ROOT = Path(__file__).resolve().parents[1]
UID = "catalog-monitorizacion"
MANAGED = "catalog-monitorizacion-local"


def dashboard_source():
    stack = ROOT / "deploy/platform/observability/stack.yaml"
    with stack.open() as source:
        for manifest in yaml.safe_load_all(source):
            if (manifest and manifest["kind"] == "ConfigMap"
                    and manifest["metadata"]["name"] == "catalog-grafana"):
                return json.loads(manifest["data"]["catalog.json"])
    raise RuntimeError("No se encontró catalog-grafana")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=23000)
    parser.add_argument("--configmap-patch", action="store_true",
                        help="emite solo el parche del archivo provisionado")
    args = parser.parse_args()
    definition = dashboard_source()
    if args.configmap_patch:
        print(json.dumps({"data": {"catalog.json": json.dumps(definition)}}))
        return
    base = f"http://127.0.0.1:{args.port}"

    def request(path, data=None):
        body = None if data is None else json.dumps(data).encode()
        req = Request(base + path, body, headers={"Content-Type": "application/json"})
        with urlopen(req, timeout=7) as response:
            return json.load(response)

    definition.update(id=None, uid=UID, version=0,
                      title="Catálogo · Redis, Galera y saturación", tags=[MANAGED])
    try:
        existing = request(f"/api/dashboards/uid/{UID}")
    except HTTPError as error:
        if error.code != 404:
            raise
    else:
        old = existing["dashboard"]
        if MANAGED not in old.get("tags", []) or existing["meta"].get("provisioned"):
            raise SystemExit("El UID ya pertenece a otro dashboard")
        definition.update(id=old["id"], version=old["version"])

    saved = request("/api/dashboards/db", {"dashboard": definition, "overwrite": False})
    if saved.get("status") != "success":
        raise RuntimeError("Grafana no confirmó la publicación")
    located = request(f"/api/dashboards/uid/{UID}")["dashboard"]
    if located["panels"] != definition["panels"]:
        raise RuntimeError("Los paneles en Grafana difieren de la definición")
    print(f"PASS dashboard activo {UID}, {len(located['panels'])} paneles")


if __name__ == "__main__":
    main()
