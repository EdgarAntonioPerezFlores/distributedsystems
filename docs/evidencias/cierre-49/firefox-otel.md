> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Firefox real: 161.0
GET /: HTTP 200
GET /telemetry.js: HTTP 200
GET /catalog.js: HTTP 200
GET /catalog.css: HTTP 200
GET /api/products/cheapest: HTTP 503
POST /telemetry/v1/traces: HTTP 200

Reintento con captura del trace ID
Firefox real: 161.0
GET /: HTTP 200
GET /catalog.js: HTTP 200
GET /catalog.css: HTTP 200
GET /telemetry.js: HTTP 200
GET /api/products/cheapest: HTTP 200
POST /telemetry/v1/traces: HTTP 200
trace 2ccda2023b8aa5fe51e227f65f9e38f7
catalog-browser HTTP GET unset {'http.status_code': '200'}
catalog-web /api/ unset {'http.route': '/api/', 'http.status_code': '200'}
api GET unset {'http.response.status_code': '200'}
```
