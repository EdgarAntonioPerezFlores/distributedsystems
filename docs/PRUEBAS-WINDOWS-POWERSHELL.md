# Pruebas del catálogo desde Windows

**Alcance vigente · Fase 5 — No requerida por indicación del profesor, 23/11/2026.** [Despliegue directo con Helm y Kustomize](DESPLIEGUE-DIRECTO.md). Las referencias a Flux documentan el plan anterior.


La prueba local de Edgar ya tiene [comandos y resultados de Compose](evidencias/2026-11-21/windows-compose/README.md). Para la prueba de K3s, Ana Daniela necesita el ZIP de esta entrega, la IPv4 real de la VIP que anuncia MetalLB, la IPv4 Tailscale del Ubuntu que la enruta y el certificado público de confianza entregado por Edgar. Confirmar con él la huella SHA-256 por otro canal. La prueba mantiene el nombre catalog.lab.test en HTTPS, SNI y Host. Una IP de Tailscale por sí sola no hace que Traefik escuche allí.

## Preparación

1. Extraer el ZIP en una carpeta de trabajo. Abrir Terminal desde Inicio. Instalar PowerShell 7 y Tailscale si faltan. El instalador puede pedir elevación una vez.
```powershell
winget install --id Microsoft.PowerShell --exact
winget install --id Tailscale.Tailscale --exact
```
Abrir una ventana nueva con `pwsh` y confirmar que `$PSVersionTable.PSVersion` muestra 7.2 o posterior.

2. Iniciar sesión en Tailscale con la cuenta invitada al laboratorio. El administrador debe aprobar el equipo. En Ubuntu verificar primero qué interfaz llega a la VIP y que HTTPS funciona con el certificado. Para la opción de router de subred, habilitar reenvío IPv4 en el router Linux autorizado, anunciar exclusivamente la VIP como ruta /32 conservando las rutas previas, aprobarla en Tailscale y permitir al usuario de Ana TCP 443 a esa VIP. Revisar las reglas existentes para evitar accesos más amplios. Windows acepta las rutas de subred por defecto. Confirmar en la consola que el router está conectado. No se necesita publicar puertos en el router de Internet. [Configuración oficial](https://tailscale.com/kb/1019/subnets).
3. Abrir **PowerShell 7** en la carpeta extraída que contiene scripts y docs. Ejecutar en esa misma ventana:
```powershell
Get-Command pwsh,curl.exe,tailscale.exe
$vip = Read-Host 'IPv4 real de Traefik accesible por la ruta aprobada'
$ubuntu = Read-Host 'IPv4 Tailscale del router Ubuntu'
$ca = Read-Host 'Ruta al certificado publico PEM verificado'
Get-FileHash -Algorithm SHA256 $ca
$p = @{Direccion=$vip; ParTailscale=$ubuntu; Certificado=$ca; NombreTLS='catalog.lab.test'}
$s = '.\scripts\windows\Probar-Catalogo.ps1'
```
Si Windows ha marcado el archivo como descargado, revisar su contenido antes de ejecutar `Unblock-File -LiteralPath $s`. No hace falta abrir la terminal como administrador.

## Ejecución

```powershell
& $s @p -Prueba conexion
& $s @p -Prueba frontend
& $s @p -Prueba api
& $s @p -Prueba disponibilidad -Muestras 60 -Intervalo 2
& $s @p -Prueba rendimiento -Muestras 120 -Intervalo 2
& $s @p -Prueba recuperacion -Muestras 300 -Intervalo 2
```
Iniciar la sexta prueba mientras el sitio esté sano. Mantener encendida la computadora Windows durante el reinicio autorizado de Ubuntu. Junto con Edgar anotar en UTC el momento del reinicio y el primer éxito estable posterior. Cada fila incluye el inicio de la solicitud y su duración. Sumar la duración para obtener la hora de respuesta. El intervalo entre el último éxito previo y el primer éxito posterior acota la interrupción observada. Una ejecución con errores debe conservarse. Comparar además los datos y los PVC desde Ubuntu.

Para GitOps seguir docs/DEMO-GITOPS.md en el main publicado. Edgar puede ejecutar la parte administrativa, o habilitar para Ana un usuario SSH previamente autorizado vía la red privada, con clave de host verificada y acceso de lectura limitado a los pods web y al objeto Flux apps. La prueba consulta kubectl en ese equipo administrador. Ejecutar una vez tras el despliegue y otra tras la reversión con su propio SHA y marca.
```powershell
$admin = Read-Host 'Usuario SSH de lectura y host conocido, usuario@equipo'
$sha = Read-Host 'SHA de 40 caracteres aplicado por Flux'
$marca = Read-Host 'Marca esperada v1 o v2'
& $s @p -Prueba gitops -Revision $sha -Marca $marca -AdministradorSSH $admin
```
Para la octava prueba, ejecutar primero con el Wi-Fi habitual. Después de la primera ejecución, cambiar únicamente el Windows de Daniela a un punto de acceso móvil. Mantener Ubuntu y el router de subred en la LAN del laboratorio.
```powershell
& $s @p -Prueba otra-red -Red 'Wi-Fi habitual'
# Cambiar la red de Windows antes de continuar
& $s @p -Prueba otra-red -Red 'Punto de acceso movil'
```
Conservar ambas carpetas. Registrar hora y red desde ambos equipos. Ocultar identificadores privados de las capturas públicas.

## Lectura de resultados

Cada ejecución crea una carpeta única en resultados. El CSV conserva errores HTTP, TLS y de transporte. La prueba de API exige respuestas semánticas de vida, preparación y salud profunda. Ante TLS inválido, comprobar el reloj, el certificado y el nombre del ingreso. Si Tailscale responde y HTTPS agota el tiempo, revisar ruta /32, permisos, VIP y Traefik. La latencia p95 corresponde a solicitudes correctas de un cliente secuencial. Para la carga concurrente del plan usar también scripts/k3s-performance.sh en condiciones comparables. Guardar la consola con el resumen y los CSV originales. En Windows usar Win+Mayús+S para capturar, sin mostrar credenciales.

## Inventario del host de VirtualBox

Edgar lo ejecuta en el Windows que aloja sistemas antes de presupuestar otras VMs. Desde la carpeta del proyecto, usar `& .\scripts\windows\Inventario-VirtualBox.ps1 -VM sistemas`. Guardar equipo.csv, discos.csv y virtualbox.txt. Cruzar las MAC de los adaptadores con las de Ubuntu antes de cambiar la red.
