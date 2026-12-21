> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29
Laboratorio Docker con manager, indexer y agente Wazuh 4.14.11.
La configuración tenía indexer, vulnerability-detection e index-status habilitados.
Primer límite de arranque:
Indexer no listo durante el límite: HTTP 000
Segundo ensayo con mayor margen de arranque:
Indexer accesible en loopback: HTTP 401
El HTTP 401 confirma acceso HTTPS sin autenticación al indexer. No se observó una actualización completa del feed ni resultados CVE dentro del límite.

Último intento de cierre: Docker confirmó la caché de Wazuh 4.14.11.
El host conserva fs.inotify.max_user_instances=128, el límite documentado
cuando falló la base del escáner. Se reutilizó la evidencia del HTTP 403 de
CTI. Sin cambio autorizado de host ni acceso al feed, no se reinició la pila.
Ingesta automática y detección CVE siguen pendientes.
```
