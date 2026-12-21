> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 04: INGRESO HTTPS CON TRAEFIK Y VALIDACION TLS REAL CON LAB-CA.CRT ===
Fecha UTC: 2026-11-26T02:42:30Z
911f03a28b127a8a252bd05a0bed7bfb1923468639a22edd11b41fa22bd238e7  /tmp/lab-ca.crt
subject=CN=Laboratorio Sistemas Distribuidos CA
issuer=CN=Laboratorio Sistemas Distribuidos CA
notBefore=Nov 25 01:03:17 2026 GMT
notAfter=Feb 23 01:03:17 2027 GMT

--- Redirección HTTP -> HTTPS (308 Permanent Redirect) ---
HTTP/1.1 301 Moved Permanently
Location: https://catalog.lab.test/
Date: Thu, 26 Nov 2026 02:42:30 GMT
Content-Length: 17

--- Respuesta HTTPS 200 con validación TLS estricta (--cacert /tmp/lab-ca.crt) ---
HTTP/2 200
accept-ranges: bytes
content-type: text/html
date: Thu, 26 Nov 2026 02:42:30 GMT
etag: "6b0667eb-9c"
last-modified: Wed, 25 Nov 2026 04:45:31 GMT
content-length: 156

<!doctype html>
<html lang="es"><meta charset="utf-8"><title>Catálogo de laboratorio</title><h1>Catálogo de laboratorio</h1><p>Versión demo-1</p></html>
```
