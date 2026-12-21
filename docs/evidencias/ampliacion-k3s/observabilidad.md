> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T06:03:06Z
NAME                    READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/lgtm    1/1     1            1           3h30m
deployment.apps/mimir   1/1     1            1           3h30m
deployment.apps/otel    1/1     1            1           3h30m

NAME                        DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR                             AGE
daemonset.apps/otel-agent   1         1         1       1            1           kubernetes.io/hostname=catalog-server-1   3h30m

NAME                               STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/mimir-data   Bound    pvc-c839b019-d063-48b7-b023-476ea25e182d   4Gi        RWO            local-path     <unset>                 3h30m
Grafana API health: database=ok
Mimir RabbitMQ targets healthy: 3
Mimir rabbitmq_queue_messages_ready series: 9
Grafana catalog-queues panels: 6
Tempo traces found: 5
Loki label keys: 4
```
