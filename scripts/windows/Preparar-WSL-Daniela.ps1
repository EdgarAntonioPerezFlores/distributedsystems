# Preparación de Windows 11 + WSL2 para unirse como agente K3s (catalog-agent-daniela).
# Sin parámetros: SOLO LECTURA (diagnóstico). Con -Aplicar: respalda y escribe %USERPROFILE%\.wslconfig y crea reglas de firewall (requiere administrador).
# NO ejecuta "wsl --shutdown": hágalo manualmente después de -Aplicar.
# Compatible con Windows PowerShell 5.1 y PowerShell 7+.
[CmdletBinding()]
param([switch]$Aplicar, [int]$MemoriaGB = 4, [string]$IpServidor)

$ErrorActionPreference = 'Continue'
$build = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber
$cfg = Join-Path $env:USERPROFILE '.wslconfig'
Write-Host "== Windows build $build (mirrored requiere >= 22621 / Windows 11 22H2) =="
if ($build -lt 22621) { Write-Host '[FALLO] Windows sin soporte de networkingMode=mirrored: WSL2 NAT no es alcanzable desde la LAN.' -ForegroundColor Red }
else { Write-Host '[OK] Build compatible con mirrored' -ForegroundColor Green }

$os = Get-CimInstance Win32_OperatingSystem
$libreGB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
Write-Host "RAM libre en Windows: $libreGB GiB (suelo recomendado: 4 GiB, incluso con WSL2 iniciado)"
if ($libreGB -lt ($MemoriaGB + 2)) { Write-Host "[AVISO] RAM libre baja para asignar ${MemoriaGB} GiB a WSL2" -ForegroundColor Yellow }

Write-Host "`n== .wslconfig actual =="
if (Test-Path $cfg) { Get-Content $cfg } else { Write-Host '(no existe)' }
Write-Host "`n== WSL =="; & wsl.exe --status 2>&1; & wsl.exe -l -v 2>&1

if ($IpServidor) {
  Write-Host "`n== Conectividad hacia $IpServidor =="
  Test-NetConnection -ComputerName $IpServidor -Port 6443 | Select-Object ComputerName, RemotePort, TcpTestSucceeded | Format-List
}
Write-Host "`n== Reglas de firewall K3s existentes =="
Get-NetFirewallRule -DisplayName 'K3s-*' -ErrorAction SilentlyContinue | Select-Object DisplayName, Enabled, Direction, Action | Format-Table -AutoSize

if (-not $Aplicar) { Write-Host "`nModo lectura: ningún cambio. Use -Aplicar (PowerShell como Administrador) para configurar."; return }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Write-Host '[FALLO] -Aplicar requiere PowerShell como Administrador.' -ForegroundColor Red; return }

if (Test-Path $cfg) { Copy-Item $cfg "$cfg.bak-$(Get-Date -Format yyyyMMddTHHmmss)" }
$contenido = @"
[wsl2]
networkingMode=mirrored
memory=${MemoriaGB}GB
processors=2
swap=0

[experimental]
hostAddressLoopback=true
"@
Set-Content -Path $cfg -Value $contenido -Encoding ASCII
Write-Host "[OK] .wslconfig escrito (respaldo previo conservado)." -ForegroundColor Green

$reglas = @(
  @{N='K3s-Kubelet-10250-TCP'; P='TCP'; Port=10250},
  @{N='K3s-Flannel-VXLAN-8472-UDP'; P='UDP'; Port=8472}
)
foreach ($r in $reglas) {
  if (-not (Get-NetFirewallRule -DisplayName $r.N -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName $r.N -Direction Inbound -Protocol $r.P -LocalPort $r.Port -Action Allow -Profile Any | Out-Null
    Write-Host "[OK] Regla creada: $($r.N)" -ForegroundColor Green
  }
}
if (-not (Get-NetFirewallRule -DisplayName 'K3s-ICMPv4' -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -DisplayName 'K3s-ICMPv4' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow -Profile Any | Out-Null
}
try { Set-NetFirewallHyperVVMSetting -Name '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -DefaultInboundAction Allow; Write-Host '[OK] Firewall de Hyper-V (WSL) permite entrada.' -ForegroundColor Green }
catch { Write-Host "[AVISO] No se pudo ajustar el firewall de Hyper-V: $($_.Exception.Message)" -ForegroundColor Yellow }
Write-Host "`nSiguiente paso MANUAL: ejecute 'wsl --shutdown', abra Ubuntu y verifique con: wslinfo --networking-mode (debe decir mirrored)."
