#!/usr/bin/env python3
"""Auditoría de imágenes K3s SOLO LECTURA; no certifica el arranque sin Internet."""
import argparse
import json
import subprocess
import sys
from collections import defaultdict
from pathlib import Path


def normalize(image):
    image = image.strip()
    if not image:
        return image
    if '@' in image:
        name, digest = image.split('@', 1)
    else:
        name, digest = image, ''
    parts = name.split('/')
    if len(parts) == 1:
        name = 'docker.io/library/' + name
    elif not ('.' in parts[0] or ':' in parts[0] or parts[0] == 'localhost'):
        name = 'docker.io/' + name
    for alias in ('index.docker.io/', 'registry-1.docker.io/'):
        if name.startswith(alias):
            name = 'docker.io/' + name[len(alias):]
    if name.startswith('docker.io/') and name.count('/') == 1:
        name = 'docker.io/library/' + name.removeprefix('docker.io/')
    if not digest and ':' not in name.rsplit('/', 1)[-1]:
        name += ':latest'
    return name + ('@' + digest if digest else '')


def kubectl_json(*args):
    try:
        result = subprocess.run(['kubectl', *args, '-o', 'json'],
                                capture_output=True, text=True, check=True, timeout=30)
        return json.loads(result.stdout)
    except (OSError, subprocess.CalledProcessError, subprocess.TimeoutExpired,
            json.JSONDecodeError) as exc:
        raise RuntimeError(f'Error consultando kubectl {" ".join(args)}: {exc}') from exc


def load_sources(nodes_json=None, pods_json=None):
    if bool(nodes_json) != bool(pods_json):
        raise ValueError('Use --nodes-json y --pods-json juntos')
    if nodes_json:
        return (json.loads(Path(nodes_json).read_text(encoding='utf-8')),
                json.loads(Path(pods_json).read_text(encoding='utf-8')))
    return kubectl_json('get', 'nodes'), kubectl_json('get', 'pods', '-A')


def audit(nodes, pods, all_nodes=False):
    """Sin inferir que una imagen no listada esté ausente."""
    if not isinstance(nodes.get('items'), list) or not isinstance(pods.get('items'), list):
        raise ValueError('JSON inválido: falta items de nodes/pods')
    by_node = {}
    for node in nodes['items']:
        name = node.get('metadata', {}).get('name')
        if not name:
            continue
        listed = {normalize(x) for entry in node.get('status', {}).get('images', [])
                  for x in entry.get('names', [])}
        ready = any(c.get('type') == 'Ready' and c.get('status') == 'True'
                    for c in node.get('status', {}).get('conditions', []))
        by_node[name] = {'listed': listed, 'ready': ready}
    if not by_node:
        raise ValueError('Inventario sin nodos: no es posible certificar nada')
    required = defaultdict(set)
    always = set()
    unscheduled = set()
    for pod in pods['items']:
        metadata = pod.get('metadata', {})
        spec = pod.get('spec', {})
        pod_name = f"{metadata.get('namespace', 'default')}/{metadata.get('name', '?')}"
        assigned = spec.get('nodeName')
        containers = sum((spec.get(k, []) for k in
                          ('initContainers', 'containers', 'ephemeralContainers')), [])
        for container in containers:
            img = normalize(container.get('image', ''))
            if not img:
                continue
            for target in (list(by_node) if all_nodes or not assigned else [assigned]):
                required[target].add(img)
            if not assigned:
                unscheduled.add(pod_name)
            if container.get('imagePullPolicy') == 'Always':
                always.add(f'{pod_name}: {img}')
    unlisted = [(node, img) for node, images in sorted(required.items())
                if node in by_node for img in sorted(images - by_node[node]['listed'])]
    return {'nodes': len(by_node),
            'nodes_not_ready': sorted(n for n, v in by_node.items() if not v['ready']),
            'required_references': sum(map(len, required.values())),
            'not_reported': unlisted, 'unknown_nodes': sorted(set(required) - set(by_node)),
            'always_pull': sorted(always), 'unscheduled': sorted(unscheduled)}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--nodes-json')
    p.add_argument('--pods-json')
    p.add_argument('--all-nodes', action='store_true')
    a = p.parse_args()
    try:
        data = audit(*load_sources(a.nodes_json, a.pods_json), all_nodes=a.all_nodes)
    except (RuntimeError, ValueError, OSError, json.JSONDecodeError) as exc:
        print(f'ERROR: {exc}', file=sys.stderr)
        return 2
    print(f"Nodos: {data['nodes']} | referencias imagen/nodo: {data['required_references']}")
    for node in data['nodes_not_ready']:
        print(f'NO_READY: {node}')
    for node, image in data['not_reported']:
        print(f'NO_REPORTADA_EN_CACHE: {node}\t{image}')
    for node in data['unknown_nodes']:
        print(f'NODO_NO_ENCONTRADO: {node}')
    for pod in data['unscheduled']:
        print(f'POD_SIN_NODO: {pod}')
    for item in data['always_pull']:
        print(f'PULL_ALWAYS: {item}')
    alerts = any(data[k] for k in
                 ('not_reported', 'unknown_nodes', 'nodes_not_ready', 'unscheduled', 'always_pull'))
    print('INVENTARIO: requiere revisión' if alerts else 'INVENTARIO: sin alertas visibles')
    print('AVISO: Node.status.images puede estar truncado. No-listada NO significa ausente.')
    print('AVISO: Este análisis NO prueba el arranque sin Internet. No modifica K3s.')
    return 1 if alerts else 0


if __name__ == '__main__':
    sys.exit(main())
