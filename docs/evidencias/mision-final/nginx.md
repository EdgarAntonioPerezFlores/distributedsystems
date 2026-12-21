> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
trace 49a8ca82e20acfd3cbd1b16daf8a56d9
api ping $cmd unset {}
api SELECT unset {}
api GET unset {'http.response.status_code': '200'}

Contraste directo (sin pasar por Traefik):
kubectl -n catalog port-forward deploy/web 18089:8080
GET http://127.0.0.1:18089/api/health/deep con traceparent muestreado
HTTP 200; SQL, MongoDB y caché sanos.
Las tres réplicas web usan el mismo imageID y cada una alcanzó el colector OTLP por TCP 4317.
Traza 1d09fe1c33aafab6a4a5f53f47a918d8: Tempo recibió catalog-web /api/ y api GET.
El span de API referencia al span catalog-web como padre en el acceso directo.
En el GET anterior por VIP, el span de API referencia un padre no observado en Tempo.
La diferencia no identifica por sí sola la causa de la traza incompleta desde el ingreso.
```
