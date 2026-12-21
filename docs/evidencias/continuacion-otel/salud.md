> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T19:47:47Z
PASS Nodos 3/3 Ready
FAIL catalog/galera 2/3 Ready
PASS PVC del catálogo 20/20 Bound
FAIL Galera Synced 2 Primary
PASS RabbitMQ check_running
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: FAIL
TOTAL: 20 PV de catalog
NODO: catalog-agent-daniela: 7 PV
NODO: catalog-server-1: 7 PV
NODO: k3s-agent-edgar: 6 PV
galera   2/3   22h
[('agent', True, 2, 'running'), ('mariadb', False, 10, 'running')]
{"sql":true,"mongo":true,"cache":true}
Quay Always: 10

La prueba SSH no interactiva hacia Edgar rechazó las credenciales disponibles. Galera-2 conserva sus PVC y registra fallos de startup. No se forzó un bootstrap ni se cambió el almacenamiento. La causa queda pendiente de comprobar desde consola.
```
