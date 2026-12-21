> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
UTC: 2026-11-28T20:51:51Z
PASS Nodos 3/3 Ready
PASS IP del servidor 192.0.2.88
PASS catalog/web 3/3 Ready
PASS catalog/api 3/3 Ready
PASS catalog/worker 1/1 Ready
PASS catalog/galera 3/3 Ready
PASS catalog/sql-proxy 2/2 Ready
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
PASS PVC del catálogo 20/20 Bound
PASS Galera Synced 3 Primary
PASS RabbitMQ check_running
Windows  VIP=192.0.2.50  NodePort=192.0.2.88:32711
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
SSH servidor: active
  Traefik:  LAB_VIP=192.0.2.50    NodePort_HTTPS=32711
PASS IPv4 del servidor en enp0s9: 192.0.2.88 (192.0.2.0/24)
  NodePort HTTPS: catalog.lab.test:32711 en 192.0.2.88
HTTPS NodePort con CA y hostname:
{"sql":true,"mongo":true,"cache":true}
k3s-20261127T215755Z
catalog.sql.gz: OK
reviews.archive.gz: OK
rabbit.json: OK
gzip=OK
k3s-20261127T235650Z
catalog.sql.gz: OK
reviews.archive.gz: OK
rabbit.json: OK
gzip=OK
API snapshots:
StorageClass:
rancher.io/local-path
reviews-svc 3 endpoints; Ready: 3
Nodos: catalog-agent-daniela, catalog-server-1, k3s-agent-edgar
Precarga: PASS sintaxis Bash y fallo de inventario simulado sin mutaciones.
```
