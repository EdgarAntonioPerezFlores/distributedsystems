#Requires -Version 5.1
[CmdletBinding()]
param(
  [string]$Iso,
  [string]$Puente,
  [switch]$Crear
)
$ErrorActionPreference = 'Stop'
$vm = 'k3s-agent-edgar'
$base = 'D:\VirtualBox VMs'
$folder = Join-Path $base $vm
$disk = Join-Path $folder "$vm.vdi"
$cmd = Get-Command VBoxManage.exe -ErrorAction SilentlyContinue
$exe = if ($cmd) { $cmd.Source } else { Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe' }
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'VirtualBox no localizado. Solicitar autorizacion antes de instalar software.' }
function Invoke-VBox([string[]]$Arguments) {
  $output = & $exe @Arguments
  if ($LASTEXITCODE -ne 0) { throw "Fallo VBoxManage $($Arguments[0]). Revisar el estado; conservar archivos existentes." }
  $output
}
Write-Host "VirtualBox $(Invoke-VBox @('--version'))"
$original = @(Invoke-VBox @('showvminfo','sistemas','--machinereadable'))
if ($original -notcontains 'VMState="running"') { throw 'La medicion requiere sistemas encendida.' }
$bridges = @(foreach ($line in $original) {
  if ($line -match '^nic(\d+)="bridged"$') {
    $pattern = '^bridgeadapter' + $Matches[1] + '="(.+)"$'
    foreach ($item in $original) { if ($item -match $pattern) { $Matches[1] } }
  }
})
Write-Host "Puentes de sistemas: $($bridges -join ', ')"
if (!$Iso) {
  $roots = @((Join-Path $env:USERPROFILE 'Downloads'), 'D:\', 'D:\ISO', 'D:\ISOs')
  $found = @(foreach ($r in $roots) {
    if (Test-Path -LiteralPath $r) { Get-ChildItem -LiteralPath $r -Filter 'ubuntu-*-live-server-amd64.iso' -File | Select-Object -ExpandProperty FullName }
  })
  if ($found.Count -eq 1) { $Iso = $found[0] }
  else { $found | Write-Host; throw 'Indicar -Iso con la ruta local de Ubuntu Server amd64. Si falta, solicitar autorizacion para descargar.' }
}
$file = Get-Item -LiteralPath $Iso
if ($file.PSIsContainer -or $file.Name -notmatch '^ubuntu-[0-9.]+-live-server-amd64\.iso$') { throw 'Se espera la imagen oficial de Ubuntu Server amd64 con su nombre de distribucion.' }
$stream = $file.OpenRead()
try {
  $stream.Position = 32768
  $descriptor = New-Object byte[] 2048
  if ($stream.Read($descriptor,0,2048) -ne 2048 -or [Text.Encoding]::ASCII.GetString($descriptor,1,5) -ne 'CD001') { throw 'ISO sin descriptor ISO9660 reconocido.' }
} finally { $stream.Dispose() }
Write-Host "ISO: $($file.FullName) SHA256: $((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)"
if (!(Test-Path 'D:\')) { throw 'Unidad D ausente.' }
if ((Get-PSDrive D).Free -lt 16000000000) { throw 'Espacio insuficiente en D.' }
if (!$Crear) { Write-Host 'Inventario completado. Para crear, usar -Crear y el nombre del puente de sistemas.'; return }
if (!$Puente -and $bridges.Count -eq 1) { $Puente = $bridges[0] }
if (!$Puente -or $bridges -notcontains $Puente) { throw 'Elegir -Puente entre los puentes mostrados de sistemas.' }
$vms = @(Invoke-VBox @('list','vms'))
if (($vms -match '^"k3s-agent-edgar" ') -or (Test-Path -LiteralPath $folder)) { throw 'Nombre o carpeta existente. Revisar antes de continuar; no se reemplazan.' }
& (Join-Path $PSScriptRoot 'Vigilar-MemoriaVM.ps1') -Fase Antes
Invoke-VBox @('createvm','--name',$vm,'--ostype','Ubuntu_64','--basefolder',$base,'--register')
Invoke-VBox @('modifyvm',$vm,'--memory','2048','--cpus','1','--nic1','nat','--nic2','bridged','--bridgeadapter2',$Puente,'--boot1','dvd','--boot2','disk')
Invoke-VBox @('createmedium','disk','--filename',$disk,'--sizebyte','16000000000','--format','VDI','--variant','Standard')
Invoke-VBox @('storagectl',$vm,'--name','SATA','--add','sata','--controller','IntelAhci')
Invoke-VBox @('storageattach',$vm,'--storagectl','SATA','--port','0','--device','0','--type','hdd','--medium',$disk)
Invoke-VBox @('storageattach',$vm,'--storagectl','SATA','--port','1','--device','0','--type','dvddrive','--medium',$file.FullName)
$info = @(Invoke-VBox @('showvminfo',$vm,'--machinereadable'))
foreach ($expected in @('memory=2048','cpus=1','VMState="poweroff"','nic1="nat"','nic2="bridged"',('bridgeadapter2="' + $Puente + '"'))) {
  if ($info -notcontains $expected) { throw "Configuracion pendiente de revision: $expected" }
}
Write-Host "Creada y apagada: $vm. Disco: $disk. Iniciar solo con supervision de Windows."
