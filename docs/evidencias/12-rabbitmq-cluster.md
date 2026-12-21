> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 12: RABBITMQ CLUSTER OPERATOR v2.12.1 RUNNING, --DRY-RUN=SERVER DE BROKER (3 REPLICAS) Y PRUEBAS UNITARIAS AMQP CON AMQPLIB REAL ===
Fecha UTC: 2026-11-26T02:45:23Z
NAME                                         READY   STATUS    RESTARTS        AGE   IP           NODE               NOMINATED NODE   READINESS GATES
rabbitmq-cluster-operator-84ddb46464-7wzx2   1/1     Running   1 (4h27m ago)   25h   10.42.0.35   catalog-server-1   <none>           <none>
rabbitmqcluster.rabbitmq.com/broker created (server dry run)

--- Ejecución de tests/events.test.mjs dentro de catalog-api:local-verify con amqplib real ---
✔ el publicador espera confirmación y conserva identidad y durabilidad (4.724791ms)
✔ un rechazo del broker no se declara éxito (1.446434ms)
ℹ tests 2
ℹ suites 0
ℹ pass 2
ℹ fail 0
ℹ cancelled 0
ℹ skipped 0
ℹ todo 0
ℹ duration_ms 620.681725
```
