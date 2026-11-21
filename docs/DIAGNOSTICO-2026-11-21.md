# Diagnóstico de la VM sistemas · 21 de noviembre de 2026

## Estado a las 17:08

Los tres miembros Galera originales están sincronizados, el catálogo recuperó sus 12 productos y las dos IP virtuales permiten acceder al frontend y a la API profunda desde Ubuntu. Ver [resultados y tiempos](RECUPERACION-COMPOSE-2026-11-21.md) y [capacidad para K3s](CAPACIDAD-K3S.md).

## Actualización de las 16:17 (UTC−05:00)

Galera2 y Galera3 llegaron a verse entre sí, pero sus registros muestran NON_PRIM y fracaso al formar una vista primaria. Ambos llevaban 23 reinicios y la consulta SQL devolvió ERROR 2002. Galera1 y el contenedor histórico galera-recuperacion estaban detenidos, ambos con el mismo volumen galera1-data y política de reinicio no. El estado histórico de tres miembros del 26 de octubre no autoriza seleccionar galera1 para bootstrap. Preservar primero el volumen inactivo y después los otros dos en condiciones controladas. Se requiere autorización para detener servicios. Verificar restaurabilidad sobre copias aisladas.

Los cuatro Keepalived alcanzaron 26 reinicios; cada proceso sale con código 0 tras informar daemon is already running. Comprobar PID y proceso en su namespace antes de preparar la corrección. Nagios tiene política de reinicio no y logs de octubre con conflicto del pidfile de rsyslog; web1 tiene unless-stopped. Ambos figuran detenidos con salida 255 y OOMKilled=false. Falta identificar la causa exacta de sus salidas. Los volúmenes anónimos de configuración e históricos de Nagios también requieren protección.

## Actualización de las 16:13:58 (UTC−05:00)

La terminal de Ubuntu registró 26 imágenes (6.937 GB), 40 contenedores (29 activos según docker system df), 30 volúmenes (2.916 GB) y 548.6 MB de caché. Hay 10 GiB de RAM disponibles y 127 GiB libres en el sistema de archivos principal. La ruta por defecto preferida sale por enp0s3 (10.0.2.15, métrica 100); la red 192.168.1.0/24 llega directamente por enp0s9 (192.168.1.88). El modo de cada adaptador se confirma en VirtualBox.

Galera1, galera-check1, web1 y Nagios figuran con salida 255. Galera2 y Galera3 están en health: starting. Los cuatro Keepalived reinician con salida 0. MongoDB y Redis tienen tres contenedores healthy cada uno. Las tres API y dos frontends están en ejecución. Quedan por medir respuesta HTTP, rol de cada miembro MongoDB, quórum de Sentinel y componente primario de Galera.

La captura lista dos contenedores del servicio galera1, incluido galera-recuperacion (salida histórica 139). La primera versión del recolector pasó varios IDs como un único argumento a docker inspect e interrumpió la captura antes de consultar wsrep. La carpeta de esta ejecución contiene únicamente diagnostico.txt. La versión corregida inspecciona cada ID por separado, conserva un log por contenedor, consulta SQL sólo en miembros activos y admite la ruta del proyecto como primer argumento. Prueba de regresión con Docker simulado aprobada. El acceso en vivo al socket sigue denegado desde la sesión de Codex.

## Primera inspección desde Codex

| Área | Resultado medido | Decisión |
|---|---|---|
| Sistema | ed-VirtualBox, Ubuntu 26.04.1 LTS, kernel 7.0.0-43-generic | El valor de Ubuntu configurado en VirtualBox es independiente del sistema instalado |
| Recursos | 4 vCPU, 15 GiB RAM, 10 GiB disponibles, swap 4 GiB sin uso. /dev/sda2 ext4 con 127 GiB disponibles | No provisionar con el presupuesto de RAM libre como única referencia |
| Compose | CLI Docker 29.9.2, Compose 5.6.1. 35 servicios válidos, validación estática y pruebas focalizadas de selección SQL y wsrep aprobadas | API del daemon inaccesible desde la sesión. Consumo Docker, contenedores, health y volúmenes actuales pendientes |
| Reinicios | Journal del arranque anterior alcanzó System Shutdown. El 21 de noviembre Docker arrancó a las 15:58 y comenzó a restaurar contenedores; avisos de fsverity y limpieza de nftables | Los avisos no identifican por sí mismos la causa de fallos en Galera, Keepalived, web1 o Nagios |
| Red | enp0s3, enp0s8 y enp0s9 con enlace up | Faltan ruta efectiva e identificación por MAC con VBoxManage showvminfo sistemas en Windows; no inferir NAT o puente del nombre |
| Git | main local f018537; main remoto fec51623, migracion-k3s 741e5840 ya integrada, tres commits por detrás del main remoto | La guía del proyecto indica separar el checkout K3s del Compose activo. Preparar el main remoto en otra carpeta. Aplicar allí el parche tras git apply --check. No se requiere mezclar ramas |
| Datos históricos | Tres tar de Galera de 249 entradas cada uno contienen ibdata1 y grastate.dat. Archivo de MongoDB de 656 bytes. Cuatro gzip íntegros; contenido de tabla tar legible. 32 archivos protegidos y comparados por SHA-256 | Copia privada en work/resguardo-fkipxB con SHA256SUMS. Misma unidad física. Aún falta copia actual en un medio independiente y ensayo lógico en destino aislado |
| Evidencias locales | Dos sesiones del 26 de octubre registran Primary, Synced y tamaño 3, con 20 pruebas aprobadas, dos avisos cada una | Estado histórico. El script local incluye detención de web1. Dockerfile.backup conserva la variante previa de gestión de PID |
| Código remoto | Terraform, Flux, manifiestos de aplicación/datos, RabbitMQ, OpenTelemetry/LGTM y Wazuh ya tienen trabajo publicado. CI 44681072806 aprobada y trabajos de publicación en 44681065484 | En el equipo faltan despliegue, validación de quórum, alertas, escritura asíncrona y mediciones del catálogo completo |
| Herramientas | k3s, kubectl, Terraform, Flux, Tailscale y PowerShell ausentes del PATH de diagnóstico | Windows, SSH de lectura del clúster, HTTPS y reinicio sin ensayar |
| Acceso | Permiso solicitado y concedido para el repo y Docker. El ejecutor falló al montar el socket; un segundo ejecutor pudo leer archivos pero no abrir Docker ni escribir en el repo | Entregar parche verificable. Ejecutar el diagnóstico de lectura en la terminal Ubuntu con acceso normal al daemon |

## Protección antes de instalar

Recoger el estado vivo con scripts/diagnostico-compose-lectura.sh. Revisar exit code, OOMKilled, tiempos de parada, política de reinicio y los cuatro tipos de log. Para Galera cruzar UUID, tamaño del componente, Synced, ready y connected. Si hay un Primary sano, hacer dump lógico desde ese miembro; comprobar integridad gzip, suma y restauración en un destino vacío. Si no se identifica Primary, preservar datadirs y registros antes de elegir recuperación. El script histórico de backup sólo cubre la base store. Inventariar todas las bases, usuarios, definiciones y grants, replica set MongoDB, volúmenes Redis/Sentinel, configuraciones Nagios, configuración del proyecto y secretos por separado. Un tar en caliente de un datadir no garantiza consistencia. No reemplazar los datos locales con el Job que siembra el catálogo de muestra.

## Capacidad y distribución

Para HA de control se necesitan tres Ubuntu con red privada estable, un voto etcd por servidor y mayoría de dos. Para resistir la pérdida de cualquier computadora se necesitan tres dominios físicos independientes. El diseño publicado provisiona hosts existentes, no VMs. Mantener sistemas para Compose conforme a su guía y preparar tres servidores dedicados cuando el equipo confirme los hosts. Dos computadoras con reparto 2+1 permiten demostrar caída del nodo minoritario; la pérdida del host doble elimina el quórum.

Como base de planificación, el mínimo publicado de 2 núcleos y 2 GB por servidor suma 6 núcleos asignados y 6 GB antes de cargas. La VM actual tiene 4 vCPU. En el host de 32 GB, la VM ocupa 16 GB asignados y Windows también necesita memoria. Falta medir el host antes de presupuestar tres VMs. El disco con 127 GiB libres está dentro del invitado. Es distinto del espacio utilizable para nuevos VDI en Windows.

Por etapa, contabilizar en cada nodo las réplicas por componente multiplicadas por sus requests de CPU/memoria, los pods de cada DaemonSet y la capacidad de PVC, reservando margen para SO, etcd, rollout y pérdida de un nodo. Para charts obtener valores efectivos de operadores y pods generados. Validar límites, uso estable y picos en las pruebas. Empezar con K3s/etcd, Traefik y Flux; después apps y dependencias de datos en el orden GitOps publicado; medir de nuevo antes de LGTM y Wazuh. Un bootstrap que reconcilie todo el árbol a la vez requiere escalonar sus Kustomizations antes de ejecutarlo. No hay medición que sustente correr toda la plataforma junto a Compose en esta VM.

Validar entre pares 2379–2380/TCP para etcd, acceso al servidor 6443/TCP, 10250/TCP para kubelet y 8472/UDP si se usa Flannel VXLAN. Verificar además 7946/TCP y UDP para speakers de MetalLB y un segmento L2 compatible con la VIP. No ensayar VIP L2 a través de una VPN enrutada entre nodos de redes domésticas diferentes. Tailscale para el cliente remoto resuelve un problema distinto.

[Plan oficial](https://github.com/tuxtter/distributedsystems/blob/main/PLATFORM-MIGRATION-PLAN.md) · [Requisitos K3s](https://docs.k3s.io/installation/requirements) · [Estado publicado](https://github.com/EdgarAntonioPerezFlores/distributedsystems/blob/fec51623cc02072e0bd6c366cfac8935a6e319de/docs/ESTADO-PARCIAL-3.md)
