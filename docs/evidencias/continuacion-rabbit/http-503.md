> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
trace 23397a5edbe8b7ffac8282b7a7de47bd
catalog-web /api/ STATUS_CODE_ERROR {'http.route': '/api/', 'http.status_code': '503'}
api GET STATUS_CODE_ERROR {'http.response.status_code': '503', 'error.type': '503'}
api publish catalog.events unset {}
worker catalog.refresh process unset {}
worker SELECT unset {}
```
