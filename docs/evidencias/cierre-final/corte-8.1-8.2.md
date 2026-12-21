> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== REQUISITOS 8.1 y 8.2 — CORTE Y RESILIENCIA ===

1. Estado de Docker Compose (solo lectura):
   - scripts/diagnostico-compose-lectura.sh reporta variables requeridas ausentes en .env (CATALOG_DB_PASSWORD, MARIADB_ROOT_PASSWORD, MONGO_ROOT_PASSWORD, REDIS_PASSWORD).
   - Galera de Compose permanece detenido; no se arranca a ciegas para no interferir con la entrega del lunes.
   - Bloqueo 8.1: no existe DNS ponderado ni Compose activo en este checkout; 8.1 se mantiene Parcial.

2. Comparativa operativa Compose vs K3s:
   - Compose: un solo host, HAProxy/Keepalived, sin operadores ni escalado automático.
   - K3s: 3 nodos (catalog-server-1, k3s-agent-edgar, catalog-agent-daniela), MetalLB VIP + Traefik TLS, operadores Galera/MongoDB/RabbitMQ, Redis Sentinel, HPA/PDB, NetworkPolicies por capa y observabilidad LGTM+OTel.

3. Resiliencia 8.2:
   - Aprobados previamente: 5 escenarios de failover de servicios y reincorporación de Galera-2 con los mismos PVC.
   - Bloqueo 8.2: los 20 PVC usan local-path (7 en catalog-agent-daniela, 7 en catalog-server-1, 6 en k3s-agent-edgar) sin VolumeSnapshot; no se provoca caída de nodo con PV sin copia íntegra restaurable.
```
