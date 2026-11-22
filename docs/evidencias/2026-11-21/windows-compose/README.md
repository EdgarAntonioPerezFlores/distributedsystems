# Catálogo desde Windows PowerShell · 21 de noviembre de 2026

**Plataforma:** Docker Compose en Ubuntu VirtualBox (`sistemas`). **Cliente:** Windows anfitrión, fuera de la VM, en la misma LAN. **Trayecto:** `192.168.1.70 → 192.168.1.88:80`, HTTP. Edgar reportó la ejecución y la apertura del catálogo en el navegador. Los dos archivos adjuntos conservan las respuestas exportadas por PowerShell. La hora exacta y las cabeceras HTTP no figuran en esos archivos.

| Comprobación | Resultado | Evidencia |
|---|---|---|
| Conexión TCP al puerto 80 | `TcpTestSucceeded : True` | Salida reportada por Edgar; captura pendiente |
| Navegación a `http://192.168.1.88/` | El navegador de Windows abrió el catálogo | Observación reportada; captura pendiente |
| `GET /api/health/deep` | SQL, MongoDB y caché respondieron `true` | [Respuesta de salud](salud-servicios.json) |
| `GET /api/products/cheapest?nocache=1` | Consulta exitosa reportada; `Count=10`, diez SKU distintos entre ST-001 y ST-010, precios de 3.49 a 21.99 en orden ascendente | [Respuesta del catálogo](consulta-productos.json) |

La respuesta exportada del catálogo guarda las filas en `value` y los precios como cadenas decimales. El endpoint limita la consulta a diez productos; en la recuperación de Compose se contaron doce filas en la base. El parámetro `nocache=1` solicita omitir Redis, y el Compose local tiene `ENABLE_LAB_TESTS=true`. Para documentar la ruta seguida en una repetición, guardar también la cabecera `x-request-trace`. La muestra de salud indica disponibilidad de Redis, independientemente de si la consulta de productos usa la caché.

## Repetir desde el Windows anfitrión

Comandos equivalentes para reproducir las cuatro pruebas con las direcciones observadas. Si cambia la dirección del invitado, actualizar `$base` y el destino TCP.

```powershell
$base = 'http://192.168.1.88'
Test-NetConnection -ComputerName 192.168.1.88 -Port 80
Start-Process "$base/"
Invoke-RestMethod "$base/api/health/deep"
$consulta = Invoke-WebRequest -UseBasicParsing "$base/api/products/cheapest?nocache=1"
$consulta.StatusCode
$consulta.Headers['x-request-trace']
$consulta.Content | ConvertFrom-Json
```

## Capturas por incorporar

Guardar aquí las imágenes originales y añadir enlaces cuando existan. Nombres previstos:

- `powershell-conectividad-api.png` — consola con IP de origen y destino, puerto, resultado TCP y respuesta de salud.
- `navegador-catalogo.png` — catálogo abierto, con dirección visible.
- `powershell-productos.png` — consulta sin caché, estado HTTP, cabecera de traza si está disponible y productos.

La prueba de Daniela desde otra red, con Tailscale y HTTPS de Traefik, corresponde a una ejecución futura de K3s.

## Integridad de los originales

- `salud-servicios.json` — SHA-256 `00b081ed38ef5437920c9cef6703bb54729512670158b37b253c5a73aa920d48`
- `consulta-productos.json` — SHA-256 `9c0fdfe8cff44924e423e73e2d4a0512742b2a448f66b091e8d12959e798c845`
