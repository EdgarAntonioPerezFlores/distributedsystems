> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== APPLY deploy/base/access.yaml ===
middleware.traefik.io/throttle unchanged
middleware.traefik.io/writer-auth unchanged
ingressroute.traefik.io/catalog-writes unchanged
networkpolicy.networking.k8s.io/web-isolation configured
networkpolicy.networking.k8s.io/api-isolation configured
networkpolicy.networking.k8s.io/worker-isolation configured
networkpolicy.networking.k8s.io/seed-isolation configured
networkpolicy.networking.k8s.io/galera-isolation created
networkpolicy.networking.k8s.io/sql-proxy-isolation created
networkpolicy.networking.k8s.io/reviews-isolation created
NAME                  POD-SELECTOR                                                           AGE
api                   app=api                                                                23h
api-isolation         app=api                                                                23h
cache                 app.kubernetes.io/instance=cache,app.kubernetes.io/name=redis          24h
galera-isolation      app.kubernetes.io/instance=galera,app.kubernetes.io/name=mariadb       0s
reviews-isolation     app=reviews-svc                                                        0s
seed-isolation        app=seed                                                               23h
sql-proxy-isolation   app.kubernetes.io/instance=sql-proxy,app.kubernetes.io/name=maxscale   0s
web                   app=web                                                                23h
web-isolation         app=web                                                                23h
worker-isolation      app=worker                                                             23h
=== PROBES FROM WEB (expect DENY to data, ALLOW to api:8080 & otel:4317) ===
ALLOW web -> api:8080
ALLOW web -> otel.observability.svc.cluster.local:4317
DENY web -> sql-proxy:3306
DENY web -> galera:3306
DENY web -> reviews-svc:27017
DENY web -> broker:5672
DENY web -> cache:6379
DENY web -> mimir.observability.svc.cluster.local:9009
=== PROBES FROM API (expect ALLOW to data) ===
OK
ALLOW api -> sql-proxy:3306
OK
ALLOW api -> galera:3306
OK
ALLOW api -> reviews-svc:27017
OK
ALLOW api -> broker:5672
OK
ALLOW api -> cache:6379
OK
ALLOW api -> otel.observability.svc.cluster.local:4318
=== GALERA & HEALTH CHECK ===
{"sql":true,"mongo":true,"cache":true}
ALLOW worker -> sql-proxy:3306
ALLOW worker -> reviews-svc:27017
ALLOW worker -> broker:5672
ALLOW worker -> cache:6379
ALLOW worker -> otel.observability.svc.cluster.local:4318
{"sql":true,"mongo":true,"cache":true}
=== APPLY FIXED deploy/base/access.yaml ===
middleware.traefik.io/throttle unchanged
middleware.traefik.io/writer-auth unchanged
ingressroute.traefik.io/catalog-writes unchanged
networkpolicy.networking.k8s.io/web-isolation configured
networkpolicy.networking.k8s.io/api-isolation configured
networkpolicy.networking.k8s.io/worker-isolation configured
networkpolicy.networking.k8s.io/seed-isolation configured
networkpolicy.networking.k8s.io/galera-isolation configured
networkpolicy.networking.k8s.io/sql-proxy-isolation configured
networkpolicy.networking.k8s.io/reviews-isolation configured
networkpolicy.networking.k8s.io/broker-isolation created
NAME                  POD-SELECTOR                                                           AGE
api                   app=api                                                                23h
api-isolation         app=api                                                                23h
broker-isolation      app.kubernetes.io/name=broker,app.kubernetes.io/part-of=rabbitmq       0s
cache                 app.kubernetes.io/instance=cache,app.kubernetes.io/name=redis          24h
galera-isolation      app.kubernetes.io/instance=galera,app.kubernetes.io/name=mariadb       91s
reviews-isolation     app=reviews-svc                                                        91s
seed-isolation        app=seed                                                               23h
sql-proxy-isolation   app.kubernetes.io/instance=sql-proxy,app.kubernetes.io/name=maxscale   91s
web                   app=web                                                                23h
web-isolation         app=web                                                                23h
worker-isolation      app=worker                                                             23h
ALLOW api -> broker:5672
ALLOW worker -> broker:5672
DENY web -> broker:5672
=== OPERATORS & REPLICAS HEALTH ===
mariadb-operator-5d4cb9794b-wmspp                   1/1   Running   3 (26h ago)   3d20h
mariadb-operator-cert-controller-6cb88b6b88-lskjp   1/1   Running   3 (26h ago)   3d20h
mariadb-operator-webhook-5ddd49c694-ttbkc           1/1   Running   3 (26h ago)   3d20h
rabbitmq-cluster-operator-84ddb46464-7wzx2   1/1   Running   4 (13h ago)   3d20h
False galera-0
reviews-0   2/2   Running   0     13h
reviews-1   2/2   Running   0     24h
reviews-2   2/2   Running   0     24h
{"sql":true,"mongo":true,"cache":true}
```
