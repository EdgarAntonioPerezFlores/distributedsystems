# Inventario de solo lectura del equipo Windows que aloja la VM.
[CmdletBinding()]
param([string]$VM = 'sistemas', [string]$Salida = '.\resultados', [switch]$SoloHost)
$ErrorActionPreference = 'Stop'
$dir = New-Item -ItemType Directory -Path (Join-Path $Salida ('host-' + [guid]::NewGuid().ToString('N'))) -Force
$os = Get-CimInstance Win32_OperatingSystem
$hw = Get-CimInstance Win32_ComputerSystem
[pscustomobject]@{
 UTC = [datetime]::UtcNow.ToString('o')
 ProcesadoresLogicos = $hw.NumberOfLogicalProcessors
 RAMGiB = [math]::Round($hw.TotalPhysicalMemory / 1GB, 2)
 RAMDisponibleGiB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
} | Export-Csv (Join-Path $dir.FullName 'equipo.csv') -NoTypeInformation
Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,
 @{Name='LibreGiB';Expression={[math]::Round($_.FreeSpace/1GB,2)}},
 @{Name='TotalGiB';Expression={[math]::Round($_.Size/1GB,2)}} | Export-Csv (Join-Path $dir.FullName 'discos.csv') -NoTypeInformation
if ($SoloHost) {
  Write-Output "Inventario del candidato guardado en $($dir.FullName)"
  return
}
$cmd = Get-Command VBoxManage.exe -ErrorAction SilentlyContinue
$vbox = if ($cmd) {$cmd.Source} else {Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe'}
if (!(Test-Path $vbox)) {throw "Falta VBoxManage en este Windows. Inventario parcial en $($dir.FullName)"}
$vmInfo = & $vbox showvminfo $VM --machinereadable
if ($LASTEXITCODE -ne 0) {throw "VirtualBox no pudo consultar $VM"}
$vmInfo | Where-Object {$_ -match '^(name|memory|cpus|VMState|nic\d+|bridgeadapter\d+|hostonlyadapter\d+|cableconnected\d+|macaddress\d+)='} | Set-Content (Join-Path $dir.FullName 'virtualbox.txt')
Write-Output "Inventario guardado en $($dir.FullName)"
