> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
sum by (job,http_response_status_code) (rate(http_server_request_duration_count[5m])) : 3 series
{'http_response_status_code': '503', 'job': 'api'} {'http_response_status_code': '200', 'job': 'api'} {'http_response_status_code': '202', 'job': 'api'}
1000 * histogram_quantile(0.95, sum by (job,le) (rate(http_server_request_duration_bucket[5m]))) : 1 series
{'job': 'api'}
sum(rate(http_server_duration_milliseconds_count[1m])) : 0 series

histogram_quantile(0.95, sum by (le) (rate(http_server_duration_milliseconds_bucket[5m]))) : 0 series
```
