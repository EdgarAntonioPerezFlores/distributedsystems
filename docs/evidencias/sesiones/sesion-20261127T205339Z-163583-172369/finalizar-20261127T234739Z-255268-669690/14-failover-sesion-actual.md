> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Auditoría de los 6 escenarios de failover con evidencia de acción ejecutada
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:49:07Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: results/resiliencia-* posteriores a SESION_INICIO_UTC=20261127T205339Z

=== resiliencia-20261127T224303Z-781730-475438/pod-rabbit-accion.json ===
{
  "run_id": "resiliencia-20261127T224303Z-781730-475438",
  "escenario": "pod-rabbit",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:43:04Z",
  "fin_utc": "2026-11-27T22:44:49Z",
  "inicio_epoch_us": 1795819384326491,
  "fin_epoch_us": 1795819489191515,
  "csv_sha256": "c127fb031f72bd58bd7681a7f46c29a1cda99fd7285b10175ce72fb7002c70db",
  "target": "broker-server-1",
  "pre_uid": "16c2455e-2a26-4f0b-ad1c-37f423117f11",
  "post_uid": "21f1f08c-3d65-419a-83f1-2b3a02ef4c7b",
  "replacement_pod": "broker-server-1",
  "pre_uids": [
    "16c2455e-2a26-4f0b-ad1c-37f423117f11"
  ],
  "victim_gone": true,
  "master_before": "",
  "master_after": "",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 0
}
=== resiliencia-20261127T223329Z-314558-447978/redis-failover-accion.json ===
{
  "run_id": "resiliencia-20261127T223329Z-314558-447978",
  "escenario": "redis-failover",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:33:30Z",
  "fin_utc": "2026-11-27T22:33:45Z",
  "inicio_epoch_us": 1795818811069785,
  "fin_epoch_us": 1795818825123434,
  "csv_sha256": "8a890cd9e09ccc3ae421844f1a00f968a21aac372921a0baa780a01e3723a064",
  "target": "cachemaster",
  "pre_uid": "",
  "post_uid": "",
  "replacement_pod": "",
  "pre_uids": [],
  "victim_gone": false,
  "master_before": "cache-node-0.cache-headless.catalog.svc.cluster.local",
  "master_after": "cache-node-1.cache-headless.catalog.svc.cluster.local",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 0
}
=== resiliencia-20261127T221640Z-473370-398406/pod-mongo-accion.json ===
{
  "run_id": "resiliencia-20261127T221640Z-473370-398406",
  "escenario": "pod-mongo",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:16:41Z",
  "fin_utc": "2026-11-27T22:17:23Z",
  "inicio_epoch_us": 1795817801308432,
  "fin_epoch_us": 1795817843533556,
  "csv_sha256": "3f5a51c4f3e7f7adf4aa05e12c53beaa9dcb441ea9339e28a9bfaaa13946d5ce",
  "target": "reviews-0",
  "pre_uid": "bef3f6c1-c79c-4f0a-8fd6-4cf885c9dad7",
  "post_uid": "2c5da9bd-b40f-4ffe-a594-e74d8870164f",
  "replacement_pod": "reviews-0",
  "pre_uids": [
    "bef3f6c1-c79c-4f0a-8fd6-4cf885c9dad7"
  ],
  "victim_gone": true,
  "master_before": "",
  "master_after": "",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 3
}
=== resiliencia-20261127T220941Z-900051-376636/pod-galera-accion.json ===
{
  "run_id": "resiliencia-20261127T220941Z-900051-376636",
  "escenario": "pod-galera",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:09:42Z",
  "fin_utc": "2026-11-27T22:10:47Z",
  "inicio_epoch_us": 1795817382548579,
  "fin_epoch_us": 1795817447312310,
  "csv_sha256": "207fd72d66068473e1501aa8ae43175383587930ed94bf943a37fdbb23af5bd6",
  "target": "galera-1",
  "pre_uid": "d83b4820-f4ac-45b3-93be-2dabbec9abc7",
  "post_uid": "0462892d-73de-436a-975f-b605babbf9bb",
  "replacement_pod": "galera-1",
  "pre_uids": [
    "d83b4820-f4ac-45b3-93be-2dabbec9abc7"
  ],
  "victim_gone": true,
  "master_before": "",
  "master_after": "",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 3
}
=== resiliencia-20261127T220154Z-478598-354116/pod-api-accion.json ===
{
  "run_id": "resiliencia-20261127T220154Z-478598-354116",
  "escenario": "pod-api",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:01:54Z",
  "fin_utc": "2026-11-27T22:02:28Z",
  "inicio_epoch_us": 1795816914969334,
  "fin_epoch_us": 1795816948454676,
  "csv_sha256": "1cdcf8b250098ea46608e5ce2901b85a14f2e02813eb0c2447971eef14beebc0",
  "target": "api-684c4b5544-kvgjn",
  "pre_uid": "4b06c951-0e65-4daf-8bae-dedbacc568d6",
  "post_uid": "9a1a9c2d-192f-43a4-8f9c-def53e22a758",
  "replacement_pod": "api-684c4b5544-vwwjx",
  "pre_uids": [
    "488c9799-8a65-40f8-b1d3-13c3a7853b0d",
    "4b06c951-0e65-4daf-8bae-dedbacc568d6",
    "8eae61f7-226a-46a3-a9ac-f30605fe5f87"
  ],
  "victim_gone": true,
  "master_before": "",
  "master_after": "",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 2
}
=== resiliencia-20261127T220053Z-881708-350589/pod-api-accion.json ===
{
  "run_id": "resiliencia-20261127T220053Z-881708-350589",
  "escenario": "pod-api",
  "rc_accion": 0,
  "codigo_salida": 0,
  "resultado": "PASS",
  "motivo_fallo": "",
  "inicio_utc": "2026-11-27T22:00:54Z",
  "fin_utc": "2026-11-27T22:01:19Z",
  "inicio_epoch_us": 1795816854396188,
  "fin_epoch_us": 1795816879398463,
  "csv_sha256": "ee164fd077bff71161157ebb2f27867f5f1f5f771b1ea00e57f80d3912081d64",
  "target": "api-684c4b5544-cv7m8",
  "pre_uid": "fe2e7446-3204-4b1e-a48d-99dbd48c9b69",
  "post_uid": "8eae61f7-226a-46a3-a9ac-f30605fe5f87",
  "replacement_pod": "api-684c4b5544-xvwkd",
  "pre_uids": [
    "488c9799-8a65-40f8-b1d3-13c3a7853b0d",
    "4b06c951-0e65-4daf-8bae-dedbacc568d6",
    "fe2e7446-3204-4b1e-a48d-99dbd48c9b69"
  ],
  "victim_gone": true,
  "master_before": "",
  "master_after": "",
  "drained": false,
  "uncordoned": false,
  "node_ready_schedulable": true,
  "evicted_or_recreated": 0,
  "recuperado_s": 3
}
Dictamen failover: PENDIENTE — Superados 5/6 (pod-api(fallos=0/29,rec=2s), pod-galera(fallos=0/53,rec=3s), pod-mongo(fallos=0/36,rec=3s), redis-failover(fallos=0/12,rec=0s), pod-rabbit(fallos=0/89,rec=0s)); faltan ejecutar en esta sesion: nodo-agente
```
