> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T05:59:28Z
NAME                    STATUS   ROLES                  AGE    VERSION
catalog-agent-daniela   Ready    <none>                 9h     v1.33.5+k3s1
catalog-server-1        Ready    control-plane,master   3d9h   v1.33.5+k3s1
k3s-agent-edgar         Ready    <none>                 3d8h   v1.33.5+k3s1
NAME                                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/api                           3/3     3            3           8h
deployment.apps/mongodb-kubernetes-operator   1/1     1            1           3d4h
deployment.apps/web                           3/3     3            3           8h
deployment.apps/worker                        1/1     1            1           8h

NAME                             READY   AGE
statefulset.apps/broker-server   3/3     8h
statefulset.apps/cache-node      3/3     8h
statefulset.apps/galera          3/3     9h
statefulset.apps/reviews         3/3     8h
statefulset.apps/reviews-arb     0/0     8h
statefulset.apps/sql-proxy       2/2     8h

NAME                                    MIN AVAILABLE   MAX UNAVAILABLE   ALLOWED DISRUPTIONS   AGE
poddisruptionbudget.policy/api          2               N/A               1                     8h
poddisruptionbudget.policy/cache-node   N/A             1                 1                     8h
poddisruptionbudget.policy/galera       50%             N/A               1                     9h
poddisruptionbudget.policy/sql-proxy    50%             N/A               1                     8h
poddisruptionbudget.policy/web          2               N/A               1                     8h
NAME               POD-SELECTOR                                                    AGE
api                app=api                                                         8h
api-isolation      app=api                                                         8h
cache              app.kubernetes.io/instance=cache,app.kubernetes.io/name=redis   8h
seed-isolation     app=seed                                                        8h
web                app=web                                                         8h
web-isolation      app=web                                                         8h
worker-isolation   app=worker                                                      8h
NAME               POD-SELECTOR   AGE
lgtm-ingest-only   app=lgtm       3s
Cuenta OTel | get pods en catalog
yes
Cuenta OTel | get secrets en catalog
no
Cuenta OTel | create deployments en catalog
no
NAME      TYPE           CLUSTER-IP     EXTERNAL-IP    PORT(S)                      AGE
traefik   LoadBalancer   10.43.236.71   192.0.2.50   80:30367/TCP,443:32711/TCP   3d7h
NAME                                  READY   STATUS    RESTARTS         AGE
metallb-controller-8474b54bc4-gqjsc   1/1     Running   3 (10h ago)      3d7h
metallb-speaker-pf57h                 4/4     Running   0                9h
metallb-speaker-r255h                 4/4     Running   25 (6h10m ago)   3d7h
metallb-speaker-rch5p                 4/4     Running   14 (10h ago)     3d7h
{"sql":true,"mongo":true,"cache":true}
PVC catalog: 20
PV catalog por fase/nodo: {('Bound', 'catalog-server-1'): 7, ('Bound', 'catalog-agent-daniela'): 7, ('Bound', 'k3s-agent-edgar'): 6}
Grafana: conexión directa rechazada desde el demo GitOps tras aplicar NetworkPolicy.
```
