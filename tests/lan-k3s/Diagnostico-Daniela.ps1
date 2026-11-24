# Diagnóstico de Windows 11 (Daniela) para entorno K3s WSL2
# Compatible con Windows PowerShell 5.1 y PowerShell 7+
[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Diagnóstico de Windows 11 (Daniela) para Agente K3s WSL2" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

# 1. Información de Windows
$os = Get-CimInstance Win32_OperatingSystem
$hw = Get-CimInstance Win32_ComputerSystem
Write-Host "`n[1/6] Sistema Operativo:" -ForegroundColor Yellow
Write-Host "  Edicion:       $($os.Caption)"
Write-Host "  Version/Build: $($os.Version) (Build $($os.BuildNumber))"
Write-Host "  CPUs Logicas:  $($hw.NumberOfLogicalProcessors)"

# 2. Memoria física y disco
$ramTotalGiB = [math]::Round($hw.TotalPhysicalMemory / 1GB, 2)
$ramLibreGiB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
Write-Host "`n[2/6] Memoria Fisica y Almacenamiento:" -ForegroundColor Yellow
Write-Host "  RAM Total:       $ramTotalGiB GiB"
Write-Host "  RAM Disponible:  $ramLibreGiB GiB"

$vm = @(Get-Process -Name vmmemWSL -ErrorAction SilentlyContinue)
if ($vm.Count) {
  $workingSet = ($vm | Measure-Object WorkingSet64 -Sum).Sum
  Write-Host ("  Working set WSL (todas las distribuciones): {0:N2} GiB" -f ($workingSet / 1GB))
} else { Write-Host "  Working set de WSL sin lectura disponible." }

Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
  $libre = [math]::Round($_.FreeSpace / 1GB, 2)
  $total = [math]::Round($_.Size / 1GB, 2)
  Write-Host "  Disco $($_.DeviceID) $libre GiB libres de $total GiB"
}

# 3. Estado de WSL
Write-Host "`n[3/6] Estado de WSL:" -ForegroundColor Yellow
$wslCmd = Get-Command wsl.exe -ErrorAction SilentlyContinue
if ($wslCmd) {
  & wsl.exe --status 2>&1 | ForEach-Object { Write-Host "  $_" }
  Write-Host "`n  Distribuciones instaladas:"
  & wsl.exe -l -v 2>&1 | ForEach-Object { Write-Host "  $_" }
} else {
  Write-Host "  ERROR: wsl.exe no encontrado en PATH." -ForegroundColor Red
}

# 4. Configuración de .wslconfig
Write-Host "`n[4/6] Archivo de Configuracion .wslconfig:" -ForegroundColor Yellow
$wslconfigPath = Join-Path $env:USERPROFILE ".wslconfig"
if (Test-Path $wslconfigPath) {
  Write-Host "  Encontrado en: $wslconfigPath"
  Select-String -Path $wslconfigPath -Pattern "^\s*(networkingMode|memory|processors)\s*=" | ForEach-Object { Write-Host "    $_" }
} else {
  Write-Host "  No existe $wslconfigPath (usa configuracion por defecto: NAT)." -ForegroundColor Cyan
  Write-Host "  Recomendacion para pruebas LAN: configurar [wsl2] networkingMode=mirrored" -ForegroundColor Cyan
}

# 5. Adaptadores de Red Windows e IP LAN
Write-Host "`n[5/6] Adaptadores de Red Windows:" -ForegroundColor Yellow
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" } | ForEach-Object {
  Write-Host "  Interfaz: $($_.InterfaceAlias) - IP: $($_.IPAddress)"
}

# 6. Reglas de Firewall para K3s (puertos 6443, 10250, 8472)
Write-Host "`n[6/6] Verificacion de Puertos K3s en Firewall:" -ForegroundColor Yellow
$puertosRelevantes = @(6443, 10250, 8472)
foreach ($p in $puertosRelevantes) {
  $reglas = Get-NetFirewallPortFilter -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -eq "$p" }
  if ($reglas) {
    Write-Host "  Puerto $p tiene reglas asociadas." -ForegroundColor Green
  } else {
    Write-Host "  Puerto $p sin reglas explicitas (verificar que no sea bloqueado en LAN)." -ForegroundColor Yellow
  }
}

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host "  Diagnostico de Windows completado." -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
