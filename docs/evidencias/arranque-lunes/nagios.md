> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Nagios Core 4.5.12, contenedor catalog-k3s-nagios
Estado: running. Memoria límite: 128 MiB. Reinicio: unless-stopped. Puertos publicados: 0.
nagios -v: 3 servicios, 2 hosts, 0 errores. Dos avisos de contactos; las notificaciones están deshabilitadas.
Sondas programadas registradas en status.dat (UTC)
2026-11-28T16:15:12+00:00 OK Kubernetes API TCP: TCP OK - 0.000 second response time on k3s-api.lab.test port 6443
2026-11-28T16:15:08+00:00 OK Catalog HTTPS: HTTP OK: Status line output matched "200 OK" - 371 bytes in 0.092 second response time
2026-11-28T16:15:32+00:00 OK Certificate expiry: SSL OK - Certificate 'Unknown CN' will expire in 86 days on 2027-02-23 01:03 +0000/UTC.
```
