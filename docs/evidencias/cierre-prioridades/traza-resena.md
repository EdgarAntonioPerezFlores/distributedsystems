> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28 UTC | catálogo K3s en la LAN de casa
POST /api/products/ST-001/reviews con una clave de idempotencia de laboratorio
GET /api/products/ST-001/reviews verificó una única reseña
Tempo: GET /api/traces/{traceID} para la misma solicitud

Firefox real: 161.0
Reseña: {'status': 202, 'count': 1}
OTLP navegador HTTP: [200]
trace 1866701fb77d789e85ba59546c4c8e6e
api SELECT unset {}
api POST unset {'http.response.status_code': '202'}
api publish catalog.events unset {}
catalog-browser HTTP POST unset {'http.status_code': '202'}
worker reviews.created process unset {}
worker update product_reviews unset {}

El span de catalog-web no apareció en una segunda consulta de la misma traza.
```
