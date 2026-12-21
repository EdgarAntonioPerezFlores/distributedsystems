> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: HTTPS y verificación estricta de cadena TLS (sin -k)
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:48:15Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: openssl x509 + curl --cacert /tmp/lab-ca.crt --resolve catalog.lab.test:443:192.0.2.50

subject=CN=Laboratorio Sistemas Distribuidos CA
X509v3 Basic Constraints: critical
    CA:TRUE
sha256 Fingerprint=65:8C:A9:55:0C:3D:6E:2F:67:AB:33:3F:24:4B:7B:4F:FD:FF:40:5A:11:0F:E1:5C:C9:D7:66:A0:C6:46:7C:19
GET / -> HTTP=200 ssl_verify_result=0
GET /api/healthz -> HTTP=200 ssl_verify_result=0
GET /api/readyz -> HTTP=200 ssl_verify_result=0
GET /api/health/deep -> HTTP=200 ssl_verify_result=0
{"sql":true,"mongo":true,"cache":true}
GET /api/products/cheapest?nocache=1 -> HTTP=200 ssl_verify_result=0
```
