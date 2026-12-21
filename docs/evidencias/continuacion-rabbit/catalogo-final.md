> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T08:28:20Z
NAME                    STATUS   ROLES                  AGE     VERSION
catalog-agent-daniela   Ready    <none>                 12h     v1.33.5+k3s1
catalog-server-1        Ready    control-plane,master   3d11h   v1.33.5+k3s1
k3s-agent-edgar         Ready    <none>                 3d11h   v1.33.5+k3s1
NAME                                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/api                           3/3     3            3           10h
deployment.apps/mongodb-kubernetes-operator   1/1     1            1           3d7h
deployment.apps/web                           3/3     3            3           10h
deployment.apps/worker                        1/1     1            1           10h

NAME                             READY   AGE
statefulset.apps/broker-server   3/3     11h
statefulset.apps/cache-node      3/3     11h
statefulset.apps/galera          3/3     11h
statefulset.apps/reviews         3/3     11h
statefulset.apps/reviews-arb     0/0     11h
statefulset.apps/sql-proxy       2/2     11h
PVC catálogo: {'Bound': 20}
{"sql":true,"mongo":true,"cache":true}
RabbitMQ on node rabbit@broker-server-0.broker-nodes.catalog is fully booted and running
```
