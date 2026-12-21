> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T18:23:44Z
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
TOTAL: 20 PV de catalog
NODO: catalog-agent-daniela: 7 PV
NODO: catalog-server-1: 7 PV
NODO: k3s-agent-edgar: 6 PV
flux-system gitrepository.source.toolkit.fluxcd.io/catalog-github-repo 15h True stored
flux-system gitrepository.source.toolkit.fluxcd.io/catalog-gitops-local 2d18h True stored
flux-system kustomization.kustomize.toolkit.fluxcd.io/catalog-gitops-demo-local True Applied revision:
flux-system kustomization.kustomize.toolkit.fluxcd.io/catalog-gitops-github True Applied revision:
catalog-agent-daniela   159m    0%    2501Mi   33%
catalog-server-1        2029m   50%   8378Mi   54%
k3s-agent-edgar         295m    29%   868Mi    52%
  86G
```
