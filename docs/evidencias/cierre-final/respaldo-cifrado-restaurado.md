> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29T03:53:04Z

Destino vboxsf en lectura/escritura; 381 GiB disponibles al preflight. OpenPGP, llave con modo 0700 fuera del checkout y del recurso compartido.
Cobertura: 21 PV, 20 medidos (1981780 KiB), 0 copias físicas.
Distribución: 8 servidor, 6 Edgar, 7 Daniela. La métrica kubelet de local-path reflejó el filesystem. Quedó sin medir el directorio Mimir en este inventario.
Se comprobó SHA-256 de 7 archivos cifrados y del manifiesto de fechas, tamaños e integridad.

Galera restaurado en MariaDB aislado: 12 productos.
MongoDB restaurado: 1 colecciones y 7 documentos con contenido EJSON coincidente.
[offset 174] Checksum OK
Redis respondió PING y restauró 0 claves vigentes en DB 0.
RabbitMQ definiciones restauradas: 9 colas. Mensajes fuera de alcance.
Galera: catálogo InnoDB, 3 PV de datos con cobertura lógica del servicio; metadatos Galera y 3 PV de configuración fuera de alcance.
MongoDB: snapshot del catálogo, 3 PV de datos con cobertura lógica del servicio; 3 PV de logs fuera de alcance.
Redis: una réplica RDB, cobertura de datos lógicos de 3 PV; estado Sentinel y ACL fuera de alcance.
RabbitMQ: definiciones para el servicio de 3 PV; mensajes y volúmenes íntegros fuera de alcance.
Otros: 2 PV MaxScale y 1 PV Mimir sin copia de datos. No se tomó ninguna copia física de PV en caliente.

Hardening observado en pods activos.
app contenedores: 7 non-root explícito: 7 raíz solo lectura: 7
datos contenedores: 23 non-root explícito: 20 raíz solo lectura: 12

GitHub tras el merge.
GET main y protección HTTP 200: protected=true, check obligatorio, SHA cfc26c37c39ae0d59fb4155dbab5b5402819330a
GET catalog-apply HTTP 200: DanielaFernandez21, prevent_self_review=true, can_admins_bypass=false, protected_branches=true, custom_branch_policies=false.
GET ejecuciones del workflow Terraform HTTP 200: total_count = 0
PR #4 fusionado. PR #3 abierto en borrador.
GHCR candidate: HTTP 404 para API y web; release.yml publica sha, semver y versión de ejecución, no emite candidate.
Cosign verificó 1.0.12 por digest en API y web con emisor GitHub Actions y release.yml.

Arranque final.
PASS Nodos 3/3 Ready
PASS PVC del catálogo 20/20 Bound
PASS Galera Synced 3 Primary
PASS RabbitMQ check_running
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
PASS HTTPS NodePort portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
Inventario final: 21/21 PVC Bound contando observability/mimir-data.
```
