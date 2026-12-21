> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Verificación de entrega UTC: 2026-11-29T03:11:03Z

4.4 | main remota 1d3f00e, protegida. PR #4 abierto, PR #3 en borrador.
API autenticada: check obligatorio, catálogo con DanielaFernandez21, sin autoaprobación ni bypass administrativo y solo ramas protegidas.
Plan: 1 to add, 0 to change, 0 to destroy.
Plan verificado: solo terraform_data.review_probe, proveedor integrado, estado local vacío.
Sonda manual inocua preparada localmente. El job protegido solo ejecuta echo. Sin dispatch ni comentario en los PR existentes.

4.3 | GitHub Actions: presencia de AWS_REGION, STATE_BUCKET y STATE_ROLE_ARN.
/actions/variables HTTP 200 []
/environments/catalog-plan/variables HTTP 404
/environments/catalog-apply/variables HTTP 200 []

5.2 | Consulta de manifiestos GHCR.
api candidate HTTP 404
api 1.0.12 HTTP 200 sha256:30ada0007d41dc425f0aa29845b8f056dd6bec250579f7d55362e2df82ddeab2 linux/amd64
web candidate HTTP 404
web 1.0.12 HTTP 200 sha256:3d811c7eb42a2d850cbc6408954bdefe9b2db8441bfe13b84662793dfdbcf4b9 linux/amd64
Referencias vigentes del catálogo:
web catalog-web:local-verify
api catalog-api:local-verify
worker catalog-api:local-verify

7.1 y 7.2 | El límite fs.inotify.max_user_instances del host era 128.
2026/11/28 22:01:29 wazuh-modulesd:vulnerability-scanner: INFO: Starting vulnerability_scanner module.
2026/11/28 22:01:29 wazuh-modulesd:database: CRITICAL: Couldn't init inotify: Too many open files.
2026/11/28 22:02:19 wazuh-modulesd:vulnerability-scanner: INFO: Starting vulnerability_scanner module.
2026/11/28 22:02:20 wazuh-modulesd:database: CRITICAL: Couldn't init inotify: Too many open files.
CTI consulta fallida: HTTPError 403
La consulta CTI solo pidió metadatos. No se verificaron CVE detectados por el manager.

7.6 | Redis 7.4 en contenedor desechable, sin red ni puertos publicados.
Transición ACL: clientes anterior y nuevo coexistieron y leyeron los mismos datos.
Rollback ACL: usuario nuevo rechazado y cliente anterior operativo con datos conservados.

8.2 | Auditoría de cobertura de respaldos.
PV Bound: 20. Conjuntos con manifiesto SHA256SUMS revisados: 3.
Respaldos lógicos SQL/MongoDB/definiciones RabbitMQ: 2. Conjuntos de etcd: 1.
PV con copia identificable por PV en estos manifiestos: 0/20.
Alcance: directorio local backups/. Se reutilizó la verificación anterior de integridad y restauración lógica.
NODO: catalog-agent-daniela: 7 PV
NODO: catalog-server-1: 7 PV
NODO: k3s-agent-edgar: 6 PV

Salud de entrega.
PASS Nodos 3/3 Ready
PASS PVC del catálogo 20/20 Bound
PASS Galera Synced 3 Primary
PASS RabbitMQ check_running
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK

Componentes Kubernetes.
PASS catalog/reviews 3/3 Ready
PASS catalog/cache-node 3/3 Ready
PASS catalog/broker-server 3/3 Ready
PASS flux-system/source-controller 1/1 Ready
PASS flux-system/kustomize-controller 1/1 Ready
PASS flux-system/helm-controller 1/1 Ready
PASS flux-system/notification-controller 1/1 Ready
PASS kube-system/traefik 1/1 Ready
PASS metallb-system/metallb-controller 1/1 Ready
PASS metallb-system/metallb-speaker 3/3 Ready
```
