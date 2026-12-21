> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T15:20:39Z
NAME                    STATUS   ROLES                  AGE     VERSION
catalog-agent-daniela   Ready    <none>                 18h     v1.33.5+k3s1
catalog-server-1        Ready    control-plane,master   3d18h   v1.33.5+k3s1
k3s-agent-edgar         Ready    <none>                 3d18h   v1.33.5+k3s1
NAME                                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/api                           3/3     3            3           17h
deployment.apps/mongodb-kubernetes-operator   1/1     1            1           3d14h
deployment.apps/web                           3/3     3            3           17h
deployment.apps/worker                        1/1     1            1           17h

NAME                             READY   AGE
statefulset.apps/broker-server   3/3     17h
statefulset.apps/cache-node      3/3     18h
statefulset.apps/galera          3/3     18h
statefulset.apps/reviews         3/3     18h
statefulset.apps/reviews-arb     0/0     18h
statefulset.apps/sql-proxy       2/2     18h
PVC catálogo: {'Bound': 20}
{"sql":true,"mongo":true,"cache":true}
RabbitMQ on node rabbit@broker-server-0.broker-nodes.catalog is fully booted and running
```
