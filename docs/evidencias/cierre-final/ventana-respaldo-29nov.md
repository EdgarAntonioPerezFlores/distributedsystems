> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Ventana de respaldo UTC: 2026-11-29T04:54:26Z

Mimir (observability/mimir-data, catalog-server-1). Bloques TSDB publicados, sin copiar head, WAL ni estado restante.
mimir-bloques.tar.gpg: OK
manifiesto.txt: OK
Mimir: 2 bloques,  6 archivos SHA-256, 12864387 muestras declaradas.
Índices TSDB leídos con promtool: 2.
Muestras representativas leídas en almacenamiento aislado: 169

Redis. Se copiaron exclusivamente las bases cerradas RDB del AOF, con hashes de fuente y manifiesto estables durante cada lectura. Siguieron activos los incrementos AOF.
Base RDB cifrada: cache-node-0 (catalog-agent-daniela)
Base RDB cifrada: cache-node-1 (catalog-server-1)
Base RDB cifrada: cache-node-2 (k3s-agent-edgar)
manifiesto.tsv: OK
Bases Redis descifradas: 3, contenidos distintos: 3.
[offset 88] Checksum OK
Redis cargó la base histórica y respondió PING; claves vigentes: 0.

Galera. Único intento autorizado en galera-1 (catalog-server-1). Cifrado recibido con SHA-256 correcto. La extracción falló.
XBStream: True bytes: 64661728
Metadatos identificables: {'xtrabackup_checkpoints': False, 'xtrabackup_info': False, 'xtrabackup_galera_info': False}
[00] 2026-11-29 04:51:24 xb_stream_read_chunk(): my_read() failed.
El conjunto se marcó no recuperable y no se repitió la captura.

Cobertura cifrada por PV, verificada en D:. Cuatro PV con nuevos artefactos parciales y 0/21 copias íntegras comprobadas.
PASS Nodos 3/3 Ready
PASS Galera Synced 3 Primary
PASS HTTPS NodePort portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
21/21 PVC Bound. VIP dio 503 en la primera verificación y luego HTTP 200 en portada, health y productos. Traefik 1/1, API y web 3/3 endpoints Ready.
```
