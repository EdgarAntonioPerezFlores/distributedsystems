> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T07:30:59Z
/k3d-catalog-etcd-agentless-server-0 running=true
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
/catalog-etcd-peer-1 running=true
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
/catalog-etcd-peer-2 running=true
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
Miembros etcd registrados en un solo cluster: 3
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
catalog-ha-proof-k3d-catalog-etcd-agentless-server-0-1795851072: OK
configmap/etcd-before created
Servidor-aislado-detenido=2026-11-28T07:31:16Z
configmap/etcd-during created
Servidor aislado en ejecución: false
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
NAME          PHASE
etcd-before   before
etcd-during   server-stopped
[+]etcd ok
[+]etcd-readiness ok
readyz check passed
configmap/etcd-after created
NAME          PHASE
etcd-before   before
etcd-during   server-stopped
etcd-after    server-recovered
2026-11-28T07:31:53Z
```
