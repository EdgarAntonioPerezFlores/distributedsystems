> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28 UTC | GitHub Actions 46180272979, k3d desechable
HelmRelease Ready en observability-lab. lgtm-data y mimir-data Bound.
19:17:34Z PASS OTLP aceptó logs, trazas y métrica
19:17:38Z PASS Grafana sano, Tempo y Loki recuperan la muestra y Mimir devuelve 49
Recreación de los Deployments LGTM/Mimir en el runner. Coincidieron UID y PV de las dos reclamaciones.
19:18:12Z PASS Grafana sano, Tempo y Loki recuperan la muestra y Mimir devuelve 49
19:18:12Z PASS datos OTLP recuperados después de recrear los pods del laboratorio
El laboratorio usó datos ficticios. El despliegue operativo conserva sus objetos y volúmenes.
```
