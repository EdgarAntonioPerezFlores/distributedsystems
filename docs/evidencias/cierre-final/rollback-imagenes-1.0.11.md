> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29T05:25:49Z
Overlay prod local: web, API y worker renderizaron 1.0.11, con marcadores Flux conservados.
api 1.0.11 HTTP 200 sha256:99aff25ef7009178c0f9b3ba993d5ffc19db8433a1fcf1220d9c724f161725cb linux/amd64
web 1.0.11 HTTP 200 sha256:bcd7d0c94ccda9c830d549c944f7208255ae81a71b111069b4dbbf2a3d909a06 linux/amd64
Cosign verificó los dos digests de 1.0.11 con GitHub Actions y release.yml. La firma de 1.0.12 se reutilizó.
baseline web HTTP 200 portada y catalog.js sha256:bcd7d0c94ccda9c830d549c944f7208255ae81a71b111069b4dbbf2a3d909a06
promotion web HTTP 200 portada y catalog.js sha256:3d811c7eb42a2d850cbc6408954bdefe9b2db8441bfe13b84662793dfdbcf4b9
rollback web HTTP 200 portada y catalog.js sha256:bcd7d0c94ccda9c830d549c944f7208255ae81a71b111069b4dbbf2a3d909a06
El ensayo web usó Docker sin red ni puertos publicados. El API y el worker se verificaron por manifiesto y firma; no se hizo prueba de integración de sus dependencias.
El ensayo previo de ramas y reconciliación Flux se conserva. El cambio de overlay queda local. El PR #3 permaneció intacto y no hubo despliegue productivo.

Estado después del ensayo aislado.
PASS Nodos 3/3 Ready
PASS Galera Synced 3 Primary
PASS RabbitMQ check_running
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
21/21 PVC Bound, incluida la observabilidad.

Última verificación de requisitos previos: la API de GitHub confirmó que el
PR #3 sigue abierto, en borrador y sin fusión. Su diff conserva API y web
1.0.12. Se reutilizaron las firmas, los digests y la reversión web 1.0.11 ya
verificados. Quedan la aprobación y una referencia recuperable de las cargas
vigentes, además de reconciliación de producción. Sin despliegue ni cambios al PR.
```
