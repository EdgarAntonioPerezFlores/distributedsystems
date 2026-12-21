> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== 1. ARRANQUE VERIFICACION ===
PASS Nodos 3/3 Ready
PASS IP del servidor 192.0.2.88
PASS catalog/web 3/3 Ready
PASS catalog/api 3/3 Ready
PASS catalog/worker 1/1 Ready
PASS catalog/galera 3/3 Ready
PASS catalog/sql-proxy 2/2 Ready
PASS catalog/reviews 3/3 Ready
PASS catalog/cache-node 3/3 Ready
FAIL catalog/broker-server 2/3 Ready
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
WARN HTTPS VIP curl: (22) The requested URL returned error: 503
PASS HTTPS NodePort portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: FAIL
=== 2. NODOS Y RECURSOS ===
NAME                    STATUS   ROLES                  AGE    VERSION        INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION                      CONTAINER-RUNTIME
catalog-agent-daniela   Ready    <none>                 26h    v1.33.5+k3s1   192.0.2.90   <none>        Ubuntu 24.04.5 LTS   6.18.58.1-microsoft-standard-WSL2   containerd://2.1.4-k3s1
catalog-server-1        Ready    control-plane,master   4d2h   v1.33.5+k3s1   192.0.2.88   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1
k3s-agent-edgar         Ready    <none>                 4d1h   v1.33.5+k3s1   192.0.2.91   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1
NAME                    CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)   
catalog-agent-daniela   173m         1%       2725Mi          36%         
catalog-server-1        1367m        34%      7431Mi          48%         
k3s-agent-edgar         409m         20%      1942Mi          57%         
=== 3. INVENTARIO 20 PV (7/7/6) ===
pvc-15cfa77e-2584-49e0-a3b9-8b6b29a42d2e	redis-data-cache-node-2	Bound	k3s-agent-edgar	Delete
pvc-32e192be-a0cb-48bc-afba-c78fc8d8b6b6	storage-galera-2	Bound	k3s-agent-edgar	Delete
TOTAL: 20 PV de catalog
NODO: catalog-agent-daniela: 7 PV
NODO: catalog-server-1: 7 PV
NODO: k3s-agent-edgar: 6 PV
RESPALDOS: no verificados con este inventario.
No apagar ni retirar nodos hasta comprobar copia recuperable y acceso a VirtualBox.
=== 4. GALERA 3/3 Y CONSISTENCIA ===
--- galera-0 ---
ERROR 1045 (28000): Access denied for user 'mysql'@'localhost' (using password: NO)
command terminated with exit code 1
--- galera-1 ---
ERROR 1045 (28000): Access denied for user 'mysql'@'localhost' (using password: NO)
command terminated with exit code 1
--- galera-2 ---
ERROR 1045 (28000): Access denied for user 'mysql'@'localhost' (using password: NO)
command terminated with exit code 1
=== 5. MONGODB, REDIS, RABBITMQ, FLUX ===
Warning: Could not access file: EACCES: permission denied, mkdir '/data/db/.mongodb'
MongoServerError: Command aggregate requires authentication
command terminated with exit code 1
NOAUTH Authentication required.

gitrepository.source.toolkit.fluxcd.io/catalog-github-repo    https://github.com/EdgarAntonioPerezFlores/distributedsystems.git                                  20h     True   stored artifact for revision 'main@sha1:313ec03277557141fadbe52f435324b053784487'
gitrepository.source.toolkit.fluxcd.io/catalog-gitops-local   http://gitops-http-server.catalog-gitops-demo.svc.cluster.local:3000/fluxdemo/catalog-gitops.git   2d23h   True   stored artifact for revision 'main@sha1:98884c6b7fb87c3fffe8b550b302f2ce915216b4'
kustomization.kustomize.toolkit.fluxcd.io/catalog-gitops-demo-local   2d23h   True   Applied revision: main@sha1:98884c6b7fb87c3fffe8b550b302f2ce915216b4
kustomization.kustomize.toolkit.fluxcd.io/catalog-gitops-github       20h     True   Applied revision: main@sha1:313ec03277557141fadbe52f435324b053784487
=== 6. HTTPS VIP Y NODEPORT ===
{"sql":true,"mongo":true,"cache":true}
{"sql":true,"mongo":true,"cache":true}
=== SEGUNDA VERIFICACION DE ESTABILIDAD POST-RECUPERACION ===
sáb 28 nov 2026 23:20:20 UTC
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
NAME                    CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)   
catalog-agent-daniela   227m         1%       2730Mi          36%         
catalog-server-1        1452m        36%      6683Mi          43%         
k3s-agent-edgar         399m         19%      1950Mi          57%         
{"sql":true,"mongo":true,"cache":true}
```
