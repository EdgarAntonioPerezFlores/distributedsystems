> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
PASS ingress → DNS
PASS web → DNS
PASS api → DNS
PASS worker → DNS
PASS data → DNS
PASS queues → DNS
PASS operator → DNS
PASS otel → DNS
PASS ingress → web: permitido (esperado: permitido)
PASS web → api: permitido (esperado: permitido)
PASS web → otel: permitido (esperado: permitido)
PASS api → data: permitido (esperado: permitido)
PASS api → queues: permitido (esperado: permitido)
PASS api → otel: permitido (esperado: permitido)
PASS worker → data: permitido (esperado: permitido)
PASS worker → queues: permitido (esperado: permitido)
PASS worker → otel: permitido (esperado: permitido)
PASS operator → data: permitido (esperado: permitido)
PASS operator → queues: permitido (esperado: permitido)
PASS ingress → data: bloqueado (esperado: bloqueado)
PASS web → data: bloqueado (esperado: bloqueado)
PASS web → queues: bloqueado (esperado: bloqueado)
PASS api → web: bloqueado (esperado: bloqueado)
PASS worker → web: bloqueado (esperado: bloqueado)
PASS data → api: bloqueado (esperado: bloqueado)
PASS queues → worker: bloqueado (esperado: bloqueado)
PASS otel → data: bloqueado (esperado: bloqueado)
PASS operator → web: bloqueado (esperado: bloqueado)

La espera original de 28 s venció. La consulta posterior confirmó que el namespace temporal ya no existía.
```
