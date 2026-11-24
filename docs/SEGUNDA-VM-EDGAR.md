# Creación del agente de Edgar en VirtualBox

Edgar comunicó 13 mediciones en 60 segundos con sistemas encendida: mínimo 7.72 GiB y máximo 7.74 GiB de 31.86 GiB físicos. D tiene 292.8 GB libres. Serie aprobada según su reporte; no se recibió su CSV. Autorizó crear k3s-agent-edgar. Desde el invitado no se pudo consultar el VirtualBox ni el almacenamiento de Windows.

1. En Windows, extraer juntos los dos scripts del kit o abrir scripts/windows del checkout. Abrir Windows PowerShell 5.1 (powershell.exe) en la carpeta extraída. El kit prueba el paso de argumentos con espacios a un proceso nativo y se detiene si falla. Ejecutar:
   ```powershell
   .\Preparar-AgenteEdgar.ps1
   ```
   El inventario consulta el ejecutable, sistemas y sus puentes. Busca la ISO en Descargas, la raíz de D y sus carpetas ISO/ISOs. Si está en otro directorio usar -Iso con la ruta completa. Comparar el hash que muestra con el SHA256SUMS oficial de la versión. Si falta la ISO o VirtualBox, detenerse y pedir autorización antes de descargar o instalar.
2. Elegir el puente Ethernet de sistemas para la LAN presencial por cable; si ambos usarán Wi-Fi, seleccionar el puente de esa misma tarjeta y comprobar que el punto de acceso permite comunicación entre clientes. La segunda NIC del agente usará DHCP en esa LAN; la primera usará NAT para salida. Durante las pruebas registrar la dirección de la NIC puente de cada VM, verificar rutas bidireccionales y usar esa NIC para Flannel. Las direcciones NAT personales de las dos VMs pueden coincidir.
3. Crear con los valores reales mostrados por el inventario:
   ```powershell
   $iso = Read-Host 'Ruta completa de la ISO local verificada'
   $puente = Read-Host 'Nombre exacto del puente de sistemas'
   .\Preparar-AgenteEdgar.ps1 -Crear -Iso $iso -Puente $puente
   ```
   El script exige otra ventana de 60 s con al menos 7 GiB por muestra. Registra el disco dinámico de 16 GB en D, 2048 MiB y 1 vCPU. Compara la suma SHA-256 del archivo de configuración de sistemas antes y después. Deja la VM nueva apagada. Si falla una operación parcial, conservar la VM y el disco para revisar la salida.
4. Para el primer arranque abrir dos consolas de Windows. En la primera ejecutar `.\Vigilar-MemoriaVM.ps1 -Fase Vigilar` y verificar que crece su CSV en results. En la segunda ejecutar `.\Vigilar-MemoriaVM.ps1 -Fase Antes`. Solo si la precomprobación termina bien y el monitor sigue activo, iniciar k3s-agent-edgar desde la interfaz de VirtualBox. Registrar hora UTC, mínimo durante el arranque y valor con ambas VMs estables. Mantener supervisión presencial también en reposo. Detener las pruebas si el monitor termina o registra menos de 4 GiB. Solicitar permiso para apagar solo el agente de forma ordenada. El monitor no apaga las VMs ni garantiza observar cambios entre muestras.
5. Para esta evaluación detenerse en la pantalla del medio de instalación. Solicitar autorización antes de instalar Ubuntu Server y de nuevo antes de instalar K3s. Registrar resultados reales en continuidad antes de avanzar.
