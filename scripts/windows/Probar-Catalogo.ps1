#Requires -Version 5.1
[CmdletBinding()]
param(
  [Parameter(Mandatory)][ValidateSet('conexion','frontend','api','disponibilidad','rendimiento','recuperacion','otra-red')][string]$Prueba,
  [Parameter(Mandatory)][ipaddress]$Direccion,
  [Parameter(Mandatory)][string]$Certificado,
  [string]$NombreTLS = 'catalog.lab.test',
  [ValidateRange(1,65535)][int]$Puerto = 443,
  [ValidateRange(1,3600)][int]$Muestras = 30,
  [ValidateRange(1,60)][int]$Intervalo = 2,
  [string]$Red,
  [ipaddress]$ParTailscale,
  [string]$Salida = '.\resultados'
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
if ($NombreTLS -notmatch '^[a-zA-Z0-9.-]+$' -or $Direccion.AddressFamily -ne 'InterNetwork') {throw 'Indica un nombre TLS valido y la IPv4 accesible del ingreso.'}
$ca = (Resolve-Path $Certificado).Path
$curl = (Get-Command curl.exe).Source
$id = [guid]::NewGuid().ToString('N')
$dir = New-Item -ItemType Directory -Path (Join-Path $Salida "$Prueba-$id") -Force
$csv = Join-Path $dir.FullName 'mediciones.csv'
$map = '{0}:{1}:{2}' -f $NombreTLS,$Puerto,$Direccion
$urlBase = if ($Puerto -eq 443) { "https://$NombreTLS" } else { "https://${NombreTLS}:$Puerto" }
$failed = 0
if ($Prueba -eq 'otra-red' -and !$Red) {throw 'Describe la red cliente con -Red.'}
if ($Prueba -in @('conexion','otra-red')) {
  if (!$ParTailscale) {throw 'Indica la IPv4 Tailscale de Ubuntu con -ParTailscale.'}
  $vpn = & tailscale.exe ping --c 3 $ParTailscale.IPAddressToString 2>&1
  $exitVpn = $LASTEXITCODE
  $vpn | Out-File (Join-Path $dir.FullName 'tailscale.txt')
  if ($exitVpn -ne 0) {Write-Warning "Tailscale ping fallo ($exitVpn)"; $failed++}
}
$paths = switch ($Prueba) {
 'api' {@('/api/healthz','/api/readyz','/api/health/deep')}
 'rendimiento' {'/api/products/cheapest'}
 'recuperacion' {'/api/health/deep'}
 default {'/'}
}
$count = if ($Prueba -in @('disponibilidad','rendimiento','recuperacion')) {$Muestras} else {1}
for ($i=1; $i -le $count; $i++) {
 foreach ($ruta in $paths) {
  $utc = [datetime]::UtcNow.ToString('o')
  $body = Join-Path $dir.FullName 'respuesta.tmp'
  $errfile = Join-Path $dir.FullName 'curl-error.tmp'
  $stats = & $curl --disable --silent --show-error --noproxy '*' --connect-timeout 4 --max-time 8 --cacert $ca --resolve $map -o $body -w '%{http_code},%{time_total}' "$urlBase$ruta" 2>$errfile
  $rc = $LASTEXITCODE
  $parts = "$stats".Split(',')
  $ok = $rc -eq 0 -and $parts[0] -eq '200'
  $msg = if (!$ok) {"curl=$rc HTTP=$($parts[0]) " + (Get-Content $errfile -Raw -ErrorAction SilentlyContinue)} else {''}
  if ($ok) {
   try {
    $raw = Get-Content $body -Raw
    $ok = switch ($ruta) {
      '/' {$raw -match '(?i)<html\b'}
      '/api/healthz' {($raw | ConvertFrom-Json).alive -eq $true}
      '/api/readyz' {($raw | ConvertFrom-Json).ready -eq $true}
      '/api/health/deep' {$j=$raw | ConvertFrom-Json; $j.sql -eq $true -and $j.mongo -eq $true -and $j.cache -eq $true}
      default { $null -ne (ConvertFrom-Json -InputObject $raw) }
    }
    if (!$ok) {$msg='Contenido inesperado'}
   } catch {$ok=$false;$msg=$_.Exception.Message}
  }
  $ms = if ($parts.Count -eq 2) {1000*[double]::Parse($parts[1],[cultureinfo]::InvariantCulture)} else {$null}
  [pscustomobject]@{UTC=$utc;Red=$Red;Direccion="$Direccion";HostTLS=$NombreTLS;Ruta=$ruta;HTTP=$parts[0];ms=$ms;OK=$ok;Error=$msg} | Export-Csv $csv -Append -NoTypeInformation
  if (!$ok) {$failed++;Write-Warning "$utc $ruta $msg"}
 }
 if ($i -lt $count) {Start-Sleep -Seconds $Intervalo}
}
$r = @(Import-Csv $csv)
$t = @($r | Where-Object OK -eq 'True' | ForEach-Object {[double]$_.ms} | Sort-Object)
$p95 = if ($t.Count) {$t[[int][math]::Ceiling(.95*$t.Count)-1]} else {'sin muestras correctas'}
"HTTP correctas=$($t.Count) fallidas=$($r.Count-$t.Count) p95_ms=$p95 fallos_totales=$failed CSV=$csv" | Tee-Object -FilePath (Join-Path $dir.FullName 'resumen.txt')
if ($failed) {exit 1}
