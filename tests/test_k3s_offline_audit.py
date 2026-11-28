"""Pruebas locales del auditor de imágenes; no acceden a Kubernetes."""
import importlib.util
from pathlib import Path
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/k3s-offline-audit.py'
spec = importlib.util.spec_from_file_location('k3s_offline_audit', SCRIPT)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


def node(name, names, ready=True):
    return {'metadata': {'name': name},
            'status': {'images': [{'names': names}],
                       'conditions': [{'type': 'Ready',
                                       'status': 'True' if ready else 'False'}]}}


def pod(name, image, host='n1', pull='IfNotPresent'):
    return {'metadata': {'name': name, 'namespace': 'catalog'},
            'spec': {'nodeName': host,
                     'containers': [{'name': 'main', 'image': image,
                                     'imagePullPolicy': pull}]}}


class OfflineAuditTests(unittest.TestCase):
    def test_normalizacion_docker_y_digest(self):
        self.assertEqual(mod.normalize('busybox:1.37.0'),
                         'docker.io/library/busybox:1.37.0')
        self.assertEqual(mod.normalize('quay.io/mongo/x@sha256:123'),
                         'quay.io/mongo/x@sha256:123')

    def test_imagen_reportada_y_ready(self):
        report = mod.audit({'items': [node('n1', ['docker.io/library/busybox:1.37.0'])]},
                           {'items': [pod('p', 'busybox:1.37.0')]})
        self.assertFalse(report['not_reported'])
        self.assertFalse(report['nodes_not_ready'])

    def test_traefik_docker_hub_sin_espacio_de_nombres(self):
        for registry in ('docker.io', 'index.docker.io', 'registry-1.docker.io'):
            with self.subTest(registry=registry):
                report = mod.audit(
                    {'items': [node('n1', ['docker.io/library/traefik:v3.3.4'])]},
                    {'items': [pod('traefik', f'{registry}/traefik:v3.3.4')]},
                )
                self.assertFalse(report['not_reported'])
        self.assertEqual(mod.normalize('quay.io/traefik:v3.3.4'), 'quay.io/traefik:v3.3.4')

    def test_no_reportada_no_ready_y_pull_always(self):
        report = mod.audit({'items': [node('n1', ['busybox:1.37.0'], False)]},
                           {'items': [pod('p', 'quay.io/mongodb/agent:1', pull='Always')]})
        self.assertEqual(len(report['not_reported']), 1)
        self.assertEqual(report['nodes_not_ready'], ['n1'])
        self.assertEqual(len(report['always_pull']), 1)

    def test_todos_los_nodos_y_nodo_desconocido(self):
        nodes = {'items': [node('n1', ['busybox:1.37.0']), node('n2', [])]}
        report = mod.audit(nodes, {'items': [pod('p', 'busybox:1.37.0')]}, all_nodes=True)
        self.assertEqual(report['not_reported'],
                         [('n2', 'docker.io/library/busybox:1.37.0')])
        self.assertEqual(mod.audit(nodes, {'items': [pod('p', 'busybox:1.37.0', 'n3')]})
                         ['unknown_nodes'], ['n3'])

    def test_no_nodos_error(self):
        with self.assertRaises(ValueError):
            mod.audit({'items': []}, {'items': []})

    def test_pod_no_programado(self):
        report = mod.audit({'items': [node('n1', ['busybox:1.37.0'])]},
                           {'items': [pod('p', 'busybox:1.37.0', host=None)]})
        self.assertEqual(report['unscheduled'], ['catalog/p'])


if __name__ == '__main__':
    unittest.main()
