> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 09: VERIFICACION DE 8 RESPALDOS EN FRIO DE GALERA Y VALIDACION --DRY-RUN=SERVER DE MARIADB GALERA + MAXSCALE ===
Fecha UTC: 2026-11-26T02:42:38Z
============================================================
  Verificación No Destructiva de Respaldos Galera
  Fecha UTC: 2026-11-26T02:42:38Z
============================================================

[1/3] Comprobando sumas SHA-256 en /home/usuario-local/distributedsystems/backups/galera-resguardo...
galera1.tar.gz: OK
galera2.tar.gz: OK
galera3.tar.gz: OK

[2/3] Comprobando sumas SHA-256 en /home/usuario-local/respaldo-galera...
galera1.tar.gz: OK
galera2.tar.gz: OK
galera3.tar.gz: OK

[2b/3] Comprobando sumas SHA-256 en galera23-20261121T213923Z-oFgSzye2...
galera2.tar.gz: OK
galera3.tar.gz: OK

[3/3] Estado de contenedores Galera y lectura pasiva de grastate.dat (galera2)...
NAMES                                STATUS
distributed-ha-lab-galera-check1-1   Exited (255) 31 hours ago
distributed-ha-lab-galera1-1         Exited (137) 2 days ago
distributed-ha-lab-galera-check3-1   Exited (255) 31 hours ago
distributed-ha-lab-galera-check2-1   Exited (255) 31 hours ago
distributed-ha-lab-galera3-1         Exited (0) 2 days ago
distributed-ha-lab-galera2-1         Exited (0) 2 days ago
# GALERA saved state
version: 2.1
uuid:    ae06cb5a-d142-11f1-856b-9aa9bd0e24f4
seqno:   186
safe_to_bootstrap: 0

PASS: Respaldos verificados e intactos.

--- Validación --dry-run=server de deploy/direct (MariaDB Galera 3 réplicas, MaxScale 2 réplicas, MongoDB ReplicaSet 3 miembros) ---
mariadb.k8s.mariadb.com/galera created (server dry run)
maxscale.k8s.mariadb.com/sql-proxy created (server dry run)
mongodbcommunity.mongodbcommunity.mongodb.com/reviews created (server dry run)
```
