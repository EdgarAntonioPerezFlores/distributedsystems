> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28T18:56:57Z | Comprobación posterior al despliegue de observabilidad
bash scripts/k3s-arranque-verificacion.sh
PASS Nodos 3/3 Ready
PASS PVC del catálogo 20/20 Bound
PASS Galera Synced 3 Primary
PASS RabbitMQ check_running
PASS HTTPS VIP portada, SQL/MongoDB/Redis y 10 productos
ARRANQUE: OK
kubectl get pv -o json | python3 scripts/k3s-pv-inventory.py
TOTAL: 20 PV de catalog
NODO: catalog-agent-daniela: 7 PV
NODO: catalog-server-1: 7 PV
NODO: k3s-agent-edgar: 6 PV
GET /api/health/deep por NodePort HTTPS, CA del laboratorio:
{"sql":true,"mongo":true,"cache":true}
Auditoría offline: 10 referencias Always de MongoDB.
Promoción GitHub PR #3: abierta, borrador, sin merge.
```
