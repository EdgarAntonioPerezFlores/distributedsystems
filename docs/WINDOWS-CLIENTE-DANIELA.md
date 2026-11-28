# Cliente HTTPS desde Windows en LAN

Las pruebas locales se hicieron en casa con la laptop nueva de Edgar, usada como sustituta de la de Daniela. Consulta las [mediciones registradas](RESULTADOS.md#cierre-k3s). Usa la [guía de encendido](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md) para comprobar una instalación existente.

1. Usar PowerShell 7.2 o superior y curl.exe. En Ubuntu, esperar Certificate Ready, exportar únicamente tls.crt del Secret lab-ca-key-pair y calcular SHA-256 del archivo. Entregar la CA pública y comparar en persona con Get-FileHash antes de confiar en ella. Conservar claves privadas y kubeconfig en Ubuntu.
2. Leer EXTERNAL-IP de kube-system/traefik y confirmar que coincide con la VIP reservada. Para el navegador, asociar esa VIP con catalog.lab.test en hosts e importar la CA pública verificada en Cert:\CurrentUser\Root. Para las pruebas con curl, el script establece la resolución y la CA para cada petición.
3. Desde la raíz del checkout, indicar la VIP real y la ruta local de la CA. El catálogo completo debe estar listo.

~~~powershell
$vip = Read-Host 'VIP confirmada de Traefik'
$ca = (Resolve-Path .\lab-ca.crt).Path
foreach ($modo in 'frontend','api','rendimiento') {
  .\scripts\windows\Probar-Catalogo.ps1 -Prueba $modo -Direccion $vip -Certificado $ca -Muestras 20 -Salida .\results
  if ($LASTEXITCODE -ne 0) { throw "Falló $modo" }
}
~~~

El cliente registra códigos, contenido, latencias y CSV. Revisar el p95 de rendimiento frente a 200 ms y conservar también el número de fallos. Para el navegador comprobar la redirección de http://catalog.lab.test a HTTPS y el nombre del certificado. Repetir tras el reinicio autorizado, comprobando datos de ensayo y PVC.
