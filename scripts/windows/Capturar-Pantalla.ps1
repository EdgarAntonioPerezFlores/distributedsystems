# Captura de pantalla etiquetada para las evidencias (Windows PowerShell 5.1 / PowerShell 7+). Guarda PNG real con fecha UTC y equipo.
#   .\Capturar-Pantalla.ps1 -Etiqueta "01-tres-nodos-ready" [-RetardoSegundos 5] [-Destino ..\evidencias-daniela\capturas] [-Opcional]
# Soporta escalado DPI de Windows 11 (125%/150%) para no recortar la pantalla. Si no hay sesión interactiva, registra PENDIENTE_PNG.
#Requires -Version 5.1
[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$Etiqueta,
  [ValidateRange(0, 120)][int]$RetardoSegundos = 5,
  [string]$Destino,
  [switch]$Opcional
)
$ErrorActionPreference = 'Stop'
if (-not $Destino) {
  $repoDocs = Join-Path $PSScriptRoot '..\..\docs\evidencias\capturas'
  if (Test-Path (Join-Path $PSScriptRoot '..\..\docs')) {
    $Destino = $repoDocs
  } else {
    $Destino = Join-Path $PSScriptRoot '..\evidencias-daniela\capturas'
  }
}
New-Item -ItemType Directory -Force -Path $Destino | Out-Null
$seguro = ($Etiqueta -replace '[^A-Za-z0-9_-]', '-')
$stamp = [datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ')

if (-not [Environment]::UserInteractive) {
  $msg = "PENDIENTE_PNG ($seguro): sesion Windows no interactiva en $($env:COMPUTERNAME); conservar logs reales."
  Add-Content -Path (Join-Path $Destino 'PENDIENTES-PNG.txt') -Value "$stamp $msg"
  if ($Opcional) { Write-Warning $msg; return }
  throw $msg
}

try {
  if (-not ('Win32.DpiHelper' -as [type])) {
    Add-Type -Namespace Win32 -Name DpiHelper -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();' -ErrorAction SilentlyContinue | Out-Null
  }
  [void][Win32.DpiHelper]::SetProcessDPIAware()
} catch {}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
if ($RetardoSegundos -gt 0) { Write-Host "Capturando en $RetardoSegundos s (deje visible la ventana objetivo)..."; Start-Sleep -Seconds $RetardoSegundos }
$b = [System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
try {
  $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
  $archivo = Join-Path (Resolve-Path $Destino).Path ("{0}-{1}-{2}.png" -f $stamp, $env:COMPUTERNAME, $seguro)
  $bmp.Save($archivo, [System.Drawing.Imaging.ImageFormat]::Png)
  Write-Host "Captura guardada: $archivo ($($b.Width)x$($b.Height))"
} finally {
  $g.Dispose()
  $bmp.Dispose()
}
