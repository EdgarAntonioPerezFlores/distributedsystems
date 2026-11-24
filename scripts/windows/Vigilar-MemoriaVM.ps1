#Requires -Version 5.1
[CmdletBinding()]
param(
  [Parameter(Mandatory)][ValidateSet('Antes','Vigilar')][string]$Fase,
  [string]$Salida = '.\results'
)
$ErrorActionPreference = 'Stop'
$null = New-Item -ItemType Directory -Path $Salida -Force
$csv = Join-Path $Salida ("memoria-{0}-{1}.csv" -f $Fase,[guid]::NewGuid())
Write-Host "Registro: $csv"
$inicio = [Diagnostics.Stopwatch]::StartNew()
do {
  try {
    $m = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -Property AvailableBytes
    if ($null -eq $m.AvailableBytes) { throw 'Windows no devolvio AvailableBytes' }
    $bytes = [uint64]$m.AvailableBytes
    $estado = if ($bytes -lt 4GB) { 'DETENER' }
              elseif ($Fase -eq 'Antes' -and $bytes -lt 7GB) { 'APLAZAR' }
              else { 'EN_MARGEN' }
    [pscustomobject]@{
      UTC = [datetime]::UtcNow.ToString('o')
      Fase = $Fase
      DisponibleBytes = $bytes
      DisponibleGiB = [math]::Round($bytes / 1GB, 3)
      Decision = $estado
    } | Export-Csv $csv -Append -NoTypeInformation
  } catch {
    throw "Pausar las pruebas: falta una medicion o su registro. $($_.Exception.Message)"
  }
  if ($estado -eq 'DETENER') {
    throw 'Detener las pruebas. Si la segunda VM esta encendida, solicitar autorizacion para apagarla ordenadamente.'
  }
  if ($estado -eq 'APLAZAR') { throw 'Aplazar la creacion o el inicio: se requieren 7 GiB disponibles antes del arranque.' }
  if ($Fase -eq 'Antes' -and $inicio.Elapsed.TotalSeconds -ge 60) {
    Write-Host 'Precomprobacion completada. Se requiere autorizacion antes de crear la VM.'
    return
  }
  Start-Sleep -Seconds 1
} while ($true)
