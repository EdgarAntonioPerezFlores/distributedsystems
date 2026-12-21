> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Persistencia PVC en 3 nodos y respaldos verificados
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:49:08Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl get pvc,pv + galera-verificar-respaldos.sh + respaldo lógico íntegro

NAME                   PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
local-path (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   false                  3d2h

NAME                          STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE    VOLUMEMODE
data-volume-reviews-0         Bound    pvc-0f7a6728-6833-4ec3-90ed-b540d6472607   10G        RWO            local-path     <unset>                 159m   Filesystem
data-volume-reviews-1         Bound    pvc-e099cf06-1a9a-42a3-8161-8c9c0154b136   10G        RWO            local-path     <unset>                 157m   Filesystem
data-volume-reviews-2         Bound    pvc-f0f1a097-accd-41ae-bb56-cef72eb635e9   10G        RWO            local-path     <unset>                 155m   Filesystem
galera-galera-0               Bound    pvc-11f06771-6eb5-4f7b-b063-2d8d2e0b9f49   100Mi      RWO            local-path     <unset>                 170m   Filesystem
galera-galera-1               Bound    pvc-37ca3b2c-1838-4897-8514-3ba54eaa22c6   100Mi      RWO            local-path     <unset>                 170m   Filesystem
galera-galera-2               Bound    pvc-ca9c0626-01c4-4bd4-a3d3-5f2e32126358   100Mi      RWO            local-path     <unset>                 170m   Filesystem
logs-volume-reviews-0         Bound    pvc-a54a4b22-cfdb-4fa5-b2a4-9dda02c859a8   2G         RWO            local-path     <unset>                 159m   Filesystem
logs-volume-reviews-1         Bound    pvc-bd67c502-f2a8-478a-8f6d-1b0851219331   2G         RWO            local-path     <unset>                 157m   Filesystem
logs-volume-reviews-2         Bound    pvc-1218cac3-1ebf-4568-9e9f-c107755fe8da   2G         RWO            local-path     <unset>                 155m   Filesystem
persistence-broker-server-0   Bound    pvc-561d1a5f-a626-43be-af0e-3b734a38f9f4   2Gi        RWO            local-path     <unset>                 147m   Filesystem
persistence-broker-server-1   Bound    pvc-2c97e83a-d749-4d44-9892-0ceac784c178   2Gi        RWO            local-path     <unset>                 147m   Filesystem
persistence-broker-server-2   Bound    pvc-15b074c8-9e21-4766-a7d9-5b06a2bf7438   2Gi        RWO            local-path     <unset>                 147m   Filesystem
redis-data-cache-node-0       Bound    pvc-bcc27fd0-1ead-4371-a787-a8d14ac257ee   2Gi        RWO            local-path     <unset>                 150m   Filesystem
redis-data-cache-node-1       Bound    pvc-02153362-0ca7-402a-9463-e99bf457b230   2Gi        RWO            local-path     <unset>                 149m   Filesystem
redis-data-cache-node-2       Bound    pvc-15cfa77e-2584-49e0-a3b9-8b6b29a42d2e   2Gi        RWO            local-path     <unset>                 148m   Filesystem
storage-galera-0              Bound    pvc-920124ad-ea87-408a-a84e-b52bc4dc270b   4Gi        RWO            local-path     <unset>                 171m   Filesystem
storage-galera-1              Bound    pvc-42454da8-6ac8-4560-80ef-92d5d706e236   4Gi        RWO            local-path     <unset>                 170m   Filesystem
storage-galera-2              Bound    pvc-32e192be-a0cb-48bc-afba-c78fc8d8b6b6   4Gi        RWO            local-path     <unset>                 170m   Filesystem
storage-sql-proxy-0           Bound    pvc-35756d4d-5cc4-4262-8a19-8d5decc7e038   100Mi      RWO            local-path     <unset>                 159m   Filesystem
storage-sql-proxy-1           Bound    pvc-8176390b-3399-48f6-8ff6-bd654681bcf6   100Mi      RWO            local-path     <unset>                 159m   Filesystem

============================================================
  Verificación No Destructiva de Respaldos Galera
  Fecha UTC: 2026-11-27T23:49:08Z
============================================================

[1/3] Comprobando sumas SHA-256 en [respaldo local A]...
galera1.tar.gz: OK
galera2.tar.gz: OK
galera3.tar.gz: OK

[2/3] Comprobando sumas SHA-256 en [respaldo local B]...
galera1.tar.gz: OK
galera2.tar.gz: OK
galera3.tar.gz: OK

[2b/3] Comprobando sumas SHA-256 en galera23-20261121T213923Z-oFgSzye2...
galera2.tar.gz: OK
galera3.tar.gz: OK

[3/3] Estado de contenedores Galera y lectura pasiva de grastate.dat (galera2)...
NAMES                                STATUS
distributed-ha-lab-galera-check1-1   Exited (255) 3 days ago
distributed-ha-lab-galera1-1         Exited (137) 4 days ago
distributed-ha-lab-galera-check3-1   Exited (255) 3 days ago
distributed-ha-lab-galera-check2-1   Exited (255) 3 days ago
distributed-ha-lab-galera3-1         Exited (0) 4 days ago
distributed-ha-lab-galera2-1         Exited (0) 4 days ago
# GALERA saved state
version: 2.1
uuid:    ae06cb5a-d142-11f1-856b-9aa9bd0e24f4
seqno:   186
safe_to_bootstrap: 0

PASS: Respaldos verificados e intactos.
=== Respaldo lógico de esta sesión: k3s-20261127T215755Z ===
catalog.sql.gz: OK
reviews.archive.gz: OK
rabbit.json: OK
OK: Respaldo logico integro y no vacio
```
