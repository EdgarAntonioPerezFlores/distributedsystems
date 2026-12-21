> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 11: VALIDACION --DRY-RUN=SERVER DE REDIS HA + SENTINEL (3 REPLICAS, CHART BITNAMI 20.13.4) ===
Fecha UTC: 2026-11-26T02:42:42Z
networkpolicy.networking.k8s.io/cache created (server dry run)
poddisruptionbudget.policy/cache-node created (server dry run)
serviceaccount/cache created (server dry run)
configmap/cache-configuration created (server dry run)
configmap/cache-health created (server dry run)
configmap/cache-scripts created (server dry run)
service/cache-headless created (server dry run)
service/cache created (server dry run)
statefulset.apps/cache-node created (server dry run)
```
