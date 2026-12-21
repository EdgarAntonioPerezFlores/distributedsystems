> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Verificación UTC: 2026-11-29T04:02:12Z

Mimir se midió en el host mediante sudo du -skx. Las otras 20 mediciones se reutilizaron del inventario anterior.
Mimir 116796 KiB. Total 2098576 KiB. 0 copias físicas.
Distribución 8/6/7. D: vboxsf rw con 381 GiB libres al revisar. Se verificaron el SHA-256 del inventario cifrado nuevo y el de su manifiesto. El conjunto lógico anterior se conservó.
Galera: los tres PV de configuración tienen marcadores sensibles, incluido wsrep_sst_auth. MaxScale: journal activo, lock y passwd. Redis: los tres PV usan AOF multipart activo. No se archivaron directorios de producción.
El servidor usa ext4. Queda por confirmar un mecanismo de snapshots consistente y autorizado por nodo. Se prepararon captura, restauración aislada y segunda copia externa. No se creó la copia externa.

Estado final.
PASS Nodos 3/3 Ready
PASS Galera Synced 3 Primary
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
21/21 PVC Bound.
```
