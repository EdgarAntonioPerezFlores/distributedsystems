> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Cierre por prioridades UTC: 2026-11-29T05:12:05Z

Red. Tres rondas espaciadas 12 segundos sobre /api/health/deep.
2026-11-29T05:04:36Z ronda 1 VIP HTTP 200
2026-11-29T05:04:36Z ronda 1 NodePort HTTP 200
2026-11-29T05:04:48Z ronda 2 VIP HTTP 200
2026-11-29T05:04:48Z ronda 2 NodePort HTTP 200
2026-11-29T05:05:00Z ronda 3 VIP HTTP 200
2026-11-29T05:05:00Z ronda 3 NodePort HTTP 200
Traefik: 0 líneas consultadas, 0 con código/patrón 503.
Flag accesslog en args: False
El 503 anterior no se reprodujo. El intervalo consultado no devolvió líneas Traefik, por lo que su origen no puede atribuirse. No se cambió red ni ingreso.

Galera. Inicio nativo 04:28:37 UTC; BLOCK_COMMIT 04:28:45; última actividad registrada 04:28:50. A las 04:28:53 kubectl websocket.go descartó el canal 1. No quedó cierre nativo ni código de salida del proceso verificable. No se observó un timeout en el registro.
XBStream: True bytes: 64661728
Metadatos identificables: {'xtrabackup_checkpoints': False, 'xtrabackup_info': False, 'xtrabackup_galera_info': False}
D: 398822024 KiB libres y staging del pod 85746568 KiB libres al medir después; el registro no contiene ENOSPC. Espacio y estado exactos durante el intento, sin telemetría histórica. Canal alternativo SPDY probado con printf. No se repitió el respaldo.

4.4. La sonda no existe en origin/main. El plan aislado y su registro 1/0/0 ya se verificaron, sin repetirlos. Revisión inocua no despachada.
1.1. El módulo de nodos instala en tres hosts SSH y requiere sudo no interactivo. La raíz actual conecta network, nodes y storage. Flux tiene módulo y pruebas separadas. Sin tres hosts desechables y destino GitOps aislado, no hubo integración real completa.

Mimir: conjunto nuevo; contenido distinto del ensayo anterior.
Mimir: 3 bloques,  9 archivos SHA-256, 14146644 muestras declaradas.
Bloques nuevos o modificados con índice legible: 1.
Muestras leídas del bloque nuevo: 10707
Se verificó en aislamiento solo el bloque añadido o modificado. El WAL y el head quedan fuera. Se preservaron las copias anteriores.
wsrep_local_state_comment	Synced
wsrep_cluster_size	3
wsrep_cluster_status	Primary
3/3 nodos Ready y 21/21 PVC Bound.
```
