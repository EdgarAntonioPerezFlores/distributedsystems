> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Eviction aceptada para galera-2; sin force, sin cambios en PVC
PASS solo se recreó galera-2; los 20 PVC conservan UID, PV y Bound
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
```
