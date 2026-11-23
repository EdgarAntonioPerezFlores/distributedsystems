# Capacidad y decisión de despliegue de K3s

**Alcance vigente · Fase 5 — No requerida por indicación del profesor, 23/11/2026.** [Despliegue directo con Helm y Kustomize](DESPLIEGUE-DIRECTO.md). Las referencias a Flux documentan el plan anterior.


**Universidad del Caribe · Sistemas Distribuidos · 21 de noviembre de 2026**

Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano. Entrega prevista el 30 de noviembre. Base de la migración revisada: `fec51623`. El alcance de esta etapa es planificación y diagnóstico de lectura.

## Decisión

**Mantener Compose en `sistemas` y asignar cero VMs K3s adicionales al Windows actual con la carga observada.** La segunda muestra del anfitrión registró 6.18 GiB de RAM disponible. Agregar una VM de 4 GiB dejaría aproximadamente 2.18 GiB para variaciones del host y sobrecarga de VirtualBox. Tres servidores al mínimo publicado de 2 GB cada uno consumirían unos 5.59 GiB incluso antes del SO invitado adicional, el hipervisor y las aplicaciones. El espacio libre en D permite alojar discos; la RAM y la competencia por CPU limitan el despliegue. La RAM disponible *dentro* de Ubuntu ya pertenece al invitado y no se debe sumar al saldo de Windows.

**Distribución acordada.** Edgar y Daniela utilizarán únicamente sus dos computadoras. La demostración considera dos servidores virtuales en D de Edgar y uno en C de Daniela, condicionados al margen medido en ambos Windows. Compose conserva su VM y sus datos.

## Dos computadoras disponibles para la entrega del 30 de noviembre

Edgar trabaja en Ubuntu, dentro de la VM VirtualBox `sistemas`, que ejecuta Compose. La medición directa del invitado mostró 4 vCPU, 15.11 GiB de RAM total, 8.22 GiB disponibles y 123 GiB libres en ext4. El inventario anterior de su anfitrión Windows (21 de noviembre, aproximadamente 20:57 UTC−05:00) sirve para dimensionar VMs hermanas. Sumar la memoria del invitado y del anfitrión contaría recursos dos veces.

Daniela usa Windows. Sus archivos originales [equipo.csv](evidencias/2026-11-21/inventario-daniela/equipo.csv) y [discos.csv](evidencias/2026-11-21/inventario-daniela/discos.csv) respaldan la fila de Daniela. La marca UTC de equipo.csv corresponde al 21 de noviembre a las 21:54:24 UTC−05:00.

| Anfitrión | RAM instalada / disponible | CPU lógicas | Disco libre | Uso actual |
|---|---:|---:|---|---|
| Anfitrión de la VM de Edgar | 31.86 / 6.18 GiB | 8 | D 298.76 GiB, C 17.88 GiB | Mantener la VM Compose con 16 GiB y 4 vCPU |
| Daniela | 15.19 / 1.89 GiB | 16 | C 41.52 GiB de 952.60 GiB | Cliente Windows para pruebas y posible anfitrión si alcanza los umbrales |

**Decisión actual.** Cero VMs locales nuevas con las mediciones disponibles. El perfil oficial por servidor parte de dos núcleos y 2 GB para K3s y sus componentes empaquetados. Para la demostración proponemos tres servidores Linux con etcd, cada uno con 2 vCPU, 4 GiB de RAM y 30 GiB de SSD. Son 6 vCPU asignadas, 12 GiB y 90 GiB de disco en total, antes de los anfitriones. Es un presupuesto de prueba para ingreso, GitOps y una web pequeña. El plan académico pide tres *servidores*. Un servidor y dos agentes permitirían ensayar scheduling, pero tendrían un único plano de control. [Requisitos K3s](https://docs.k3s.io/installation/requirements) · [Quórum de etcd](https://docs.k3s.io/datastore/ha-embedded).

### Opción local condicionada a nuevas mediciones

Reservar por política de laboratorio 4 GiB de RAM disponible para cada Windows, 0.5 GiB adicionales por VM para VirtualBox y 20 GiB libres en el volumen anfitrión tras presupuestar los discos completos. Son supuestos conservadores, no mínimos del proveedor. Incluir aparte el tamaño real de imágenes de instalación, snapshots o copias que se guarden en el mismo volumen.

| Reparto | RAM libre necesaria antes de crear VMs | RAM adicional que liberar | Disco libre necesario | Disco adicional que liberar |
|---|---:|---:|---:|---:|
| Edgar, D: catalog-0 y catalog-1 | 13 GiB | 6.82 GiB | 80 GiB | 0 GiB en D |
| Daniela, C: catalog-2 | 8.5 GiB | 6.61 GiB | 50 GiB | 8.48 GiB en C |

Con las dos VMs, Edgar tendría 8 vCPU asignadas entre Compose y K3s frente a 8 procesadores lógicos físicos reportados por Windows. Medir CPU, paginación, espacio y latencia del catálogo bajo uso habitual antes y durante un piloto autorizado. Si para alcanzar el objetivo hay que reducir la VM Compose o aparece paginación sostenida o degradación de la API, descartar ese reparto. Confirmar SSD, LAN cableada común y direcciones estables antes de asignar nodos. Con etcd de tres miembros hacen falta dos votos. La caída de Daniela deja dos servidores en Edgar; la caída de Edgar deja uno. La continuidad de ingreso depende además de las réplicas, los endpoints y dónde viven los datos.

### Continuidad del proyecto en los dos equipos

Si las nuevas mediciones siguen por debajo del umbral, avanzar con IaC, pruebas de CI y preparación de la ruta mínima de Flux. Dejar el despliegue pendiente. Para medir, cerrar solo las aplicaciones prescindibles durante la demostración y mantener la VM Compose encendida. Repetir el inventario con las aplicaciones de clase abiertas y conservar las muestras por host.

**Comprobaciones realizadas en Ubuntu.** En el sistema de archivos de la VM, `systemctl --root=/ is-enabled docker.service` devolvió `enabled`. La configuración efectiva del checkout Compose pasó `docker compose config --quiet`. Galera 1–3, Mongo 1–3 y Redis 1–3 declaran `unless-stopped` y volúmenes para sus directorios de datos. Los volúmenes de Redis no cambian su política de caché sin persistencia. La verificación previa del catálogo y de las réplicas figura en [Resultados](RESULTADOS.md). Falta demostrar el arranque de la VM desde Windows y registrar si hubo intervención manual hasta recuperar el catálogo.

| Momento | Procedimiento |
|---|---|
| Antes del cierre programado | Guardar el trabajo, anotar la hora, el identificador de arranque de Ubuntu y la salud del catálogo. Verificar una copia recuperable fuera del disco virtual y registrar cuándo se tomó. Mantener el checkout, el archivo local de entorno y los nombres de los volúmenes. |
| Apagado | Usar el apagado normal de Ubuntu y esperar a que VirtualBox muestre la VM apagada antes de apagar Windows. Evitar forzar el apagado, borrar volúmenes o detener manualmente contenedores con política unless-stopped. Un corte eléctrico puede impedir un cierre limpio. |
| Siguiente encendido | Arrancar Windows y comprobar si VirtualBox inicia sistemas automáticamente. Si se inicia a mano, anotarlo. En Ubuntu registrar un nuevo boot ID con `cat /proc/sys/kernel/random/boot_id`, comprobar `systemctl is-active docker`, ejecutar `docker compose ps -a` desde el proyecto y consultar `curl -fsS --max-time 10 http://127.0.0.1/api/health/deep`. Medir el tiempo hasta que SQL, MongoDB y caché devuelvan true. |
| Aceptación de datos | Verificar los 12 productos por miembro Galera, los estados Primary/Synced y tamaño 3, un primario Mongo con dos secundarios y tres reseñas, y un maestro Redis con dos réplicas enlazadas y quórum Sentinel. Si Galera pierde quórum, conservar los volúmenes y registrar estado y logs de los tres miembros antes de decidir la recuperación. Evitar un bootstrap forzado o ejecutar scripts de primera instalación. |
| Futuro K3s | Con dos servidores en Edgar, si este host se apaga el plano de control pierde mayoría. Tras su retorno verificar tres nodos Ready, salud de etcd, SHA de Flux, HTTPS de Traefik y el hash de un marcador persistente. Custodiar snapshots de etcd, el token y copias independientes de los datos de PVC. |

### Perfil mínimo preparado en el repositorio

Para el futuro laboratorio aislado, el valor Terraform `environment = "demo"` selecciona [clusters/demo](../clusters/demo/stages.yaml). Flux reconciliará una [web estática](../deploy/overlays/demo/web.yaml) en `catalog-demo`. La página está en Git; una modificación de [index.html](../deploy/overlays/demo/index.html) cambia el nombre generado del ConfigMap y la plantilla del pod. Las peticiones del contenedor son 10m de CPU y 8 MiB de RAM; pertenecen únicamente a la web. El perfil omite los dos controladores extra de automatización de imágenes y conserva los controladores base de Flux.

**Validación sin clúster.** En un entorno con las herramientas disponibles, ejecutar `kubectl kustomize deploy/overlays/demo` y `bash scripts/validar-iac.sh`. Platform CI también renderiza el overlay demo. El directorio flux-system del bootstrap lo genera el proveedor cuando se autorice la instalación. Esta etapa solo prepara archivos.

**Aceptación futura.** Usar exclusivamente los tres nodos dedicados, con kubeconfig y estado Terraform propios. Seleccionar demo en la copia privada de las variables antes del primer bootstrap. El instalador conserva Traefik y desactiva ServiceLB. Para una prueba local se podrá usar `kubectl -n kube-system port-forward svc/traefik 8443:443` y consultar desde esa misma máquina `curl --resolve catalog.lab.test:8443:127.0.0.1 --cacert ca.crt https://catalog.lab.test:8443/`. Requiere un certificado para catalog.lab.test y el secreto TLS catalog-demo-tls en catalog-demo, provistos por separado. Para Daniela hará falta además un ingreso alcanzable y resolución privada del nombre. Registrar salud de `flux get kustomizations -A`, SHA aplicado y contenido HTTPS antes y después de un cambio de versión en Git. La página puede reconstruirse desde Git después de un reinicio; comprobar los datos persistentes requiere una prueba separada con PVC.

### Alcance y aceptación por etapas

| Etapa | Acción posterior a autorización | Evidencia reproducible |
|---|---|---|
| CI y Terraform | Correr en un runner alojado las comprobaciones de formato, validación, lint y manifiestos. Preparar aprovisionamiento para el destino elegido. El módulo actual instala sobre IP accesibles por SSH; crear máquinas exige un módulo o procedimiento de provisión explícito. | Guardar SHA, enlace a la ejecución y resumen saneado del plan. Un apply revisado y un segundo plan sin cambios acreditan la parte aplicada. |
| Tres servidores | Instalar en máquinas aisladas y confirmar nombre, IP y disco de cada miembro. Mantener el tráfico, redes, volúmenes y credenciales de Compose independientes. | Guardar `kubectl get nodes -o wide`, `etcdctl member list` y `etcdctl endpoint health --cluster` con certificados locales del servidor; registrar tres miembros sanos. |
| Ingreso y GitOps | Seleccionar el perfil demo y verificar Traefik y la versión de la web estática. El perfil dev enlaza operadores, datos, colas y observabilidad. | Cambiar la versión en Git; registrar el SHA reconciliado con `flux get kustomizations -A` y la versión servida por HTTPS desde PowerShell. Guardar salida de Actions, respuesta y hora. |
| Recuperación | Crear un PVC de prueba con un marcador y registrar hash, volumen y nodo. Con autorización reiniciar un invitado por vez y esperar su recuperación antes del siguiente. Ensayar después el reinicio ordenado completo en otra ventana. | Antes y después comparar nodos Ready, quórum, SHA de Flux, HTTP 200 y hash del marcador. Registrar tiempo e intervenciones. Con almacenamiento local probar el retorno del mismo disco; un reinicio de VM y la pérdida del host son pruebas distintas. |
| Cargas posteriores | Medir uso y requests tras cada fase. Si hay margen, probar RabbitMQ único con worker y mensaje persistente, u OTel con una petición trazada. | Registrar entrega y procesamiento o ID de traza. Aplazar RabbitMQ de tres miembros, las bases replicadas y LGTM/Wazuh completos hasta dimensionar memoria, CPU y PVC. Usar datos de ensayo y respaldos restaurados en volúmenes nuevos. |

La pila presupuestada con margen exige **36.80–55.63 GiB de RAM agregada con Wazuh central**, además de verificar almacenamiento y colocación por nodo. El perfil completo de referencia figura más adelante. Compose sigue siendo la plataforma comprobada para Galera, MongoDB y Redis. Mantener el catálogo en su endpoint actual y validar su salud antes y después de cualquier piloto. Aprobar por separado la conectividad y la provisión en los dos anfitriones antes de instalar.

## Recursos medidos

| Ámbito | Evidencia del 21 de noviembre | Interpretación |
|---|---|---|
| Windows físico, inventario comunicado por el equipo | 31.86 GiB totales, 5.59 GiB disponibles, 8 procesadores lógicos. C libre 17.65 GiB; D libre 299.18 GiB | 26.27 GiB no disponibles en esa captura. Falta una serie de CPU y RAM de Windows durante carga; se recomienda repetir con sus aplicaciones habituales abiertas. |
| Windows físico, segunda medición comunicada por Edgar, aproximadamente 20:57 UTC−05:00 | 31.86 GiB instalados, 6.18 GiB disponibles, 8 procesadores lógicos. Espacio libre en C de 17.88 GiB y en D de 298.76 GiB | Aumento de 0.59 GiB de RAM disponible frente al primer inventario. Faltan 9.82 GiB para asignar los 16 GiB del perfil base, incluso antes de reservar margen para Windows. El inventario de Daniela figura en la evaluación de los dos equipos. |
| Ubuntu, muestra 18:20:45–18:20:53 UTC−05:00 | 4 vCPU; 15.11 GiB totales, 6.49 GiB usados, 8.62 GiB disponibles; 668 KiB de swap ocupados sobre 4 GiB | El valor disponible incluye caché recuperable. En otra muestra a las 17:43 había 8.94 GiB disponibles. |
| CPU Ubuntu | `vmstat`, ocho intervalos de un segundo, ignorando la primera línea histórica: media de usuario+sistema 46 %, máximo 86 %; carga 1/5/15 min 3.35 / 1.99 / 1.91 | Medición breve con el laboratorio en funcionamiento. Hace falta una serie sostenida para dimensionar picos y capacidad del host físico. |
| Disco Ubuntu | `/dev/sda2` ext4: 163.46 GiB de sistema de archivos, 34.11 GiB usados, 122.44 GiB disponibles | La cifra anterior de 127 ya no describe el saldo actual. El espacio libre del invitado y el del VDI en D son capas diferentes. |
| Docker, muestra del kernel a las 18:20 | 33 cgroups de contenedor; 1.85 GiB de memoria contabilizada, 1.41 GiB restando `inactive_file`. Delta de CPU en 8.068 s: 59.68 % de un núcleo, equivalente al 14.92 % de cuatro vCPU | Son dos vistas de la misma memoria. Las cifras ya forman parte del consumo de Ubuntu. No sumarlas a la RAM usada del invitado. |
| Huella Docker en disco a las 19:27 | 26 imágenes, 6.937 GB; 30 volúmenes, 2.961 GB; caché de compilación, 548.6 MB | 33 contenedores activos de 40. Los respaldos del proyecto también ocupan ext4. |

[Medición de Ubuntu y del kernel](evidencias/capacidad-20261121/medicion-ubuntu.json) · [Muestra por contenedor](evidencias/capacidad-20261121/contenedores-cgroups.csv).

### Docker por componente

Última muestra nominal de `docker stats`, 17:15, 33 contenedores. La CPU se expresa como porcentaje de un núcleo. Esta muestra y la agregada del kernel se tomaron en momentos distintos.

| Componente | Contenedores | Memoria MiB | CPU % |
|---|---:|---:|---:|
| MongoDB | 3 | 544.5 | 3.95 |
| MariaDB Galera | 3 | 423.8 | 1.10 |
| API | 3 | 297.0 | 1.92 |
| HAProxy | 7 | 245.3 | 1.35 |
| Nagios | 1 | 112.9 | 16.06 |
| Sondas Galera | 3 | 38.2 | 0.08 |
| Frontend | 3 | 15.4 | 0.27 |
| Redis | 3 | 14.2 | 2.28 |
| Sentinel | 3 | 13.6 | 3.49 |
| Keepalived | 4 | 3.9 | 1.06 |
| **Total** | **33** | **1708.7** | **31.56** |

[Salida nominal de Docker](evidencias/capacidad-20261121/docker-stats-1715.txt).

## Comprobación directa de las 19:27 UTC−05:00

Los tres Galera reportaron Primary, Synced, tamaño 3, el mismo UUID y 12 productos cada uno. Mongo2 era el primario; mongo1 y mongo3 eran secundarios sanos. Las tres reseñas coincidieron con el contenido canónico del respaldo restaurado. Redis3 era el maestro y ambos enlaces de réplica estaban activos. Los tres Sentinel confirmaron quórum. DB 0 tenía cero claves en los tres miembros: la clave de catálogo estaba ausente en esta muestra. Se desconoce cuándo o por qué quedó vacía la caché.

Docker informó 33 contenedores activos, con 1457.4 MiB sumados y 35.03 % de un núcleo (8.76 % de las cuatro vCPU en esa lectura). Se confirmaron la salida preferida por NAT en enp0s3 y la ruta directa a la LAN Wi-Fi por enp0s9. La recomendación para el host Windows actual sigue siendo cero VMs adicionales mientras Compose permanezca en paralelo.

[Evidencia de la terminal Ubuntu](evidencias/capacidad-20261121/preflight-1927.json).

## Datos y protección

- **Galera.** Los tres miembros originales alcanzaron Primary/Synced, tamaño 3, UUID común; sus 12 productos coincidieron con el respaldo. A las 17:21:50 las tres sondas devolvieron HTTP 200 desde Nagios. Hoy se recalcularon las sumas de los tres archivos físicos y del dump lógico: los cuatro coincidieron. Se conservan las copias y el contenedor histórico de recuperación.
- **MongoDB.** Un primario y dos secundarios sanos en la comprobación de las 17:15. A las 17:19:34 se verificó la restauración aislada de las tres reseñas y la comparación de contenido con el primario. Se revalidó el SHA-256 del archivo. Falta probar el arranque y la integridad del replica set completo tras reinicio.
- **Redis.** Los tres Sentinel acreditaron quórum y la API pudo usar la caché. Esas pruebas no identifican una clave persistida. La configuración Compose contiene `save ""`, `appendonly no`, límite 128 MB y política `allkeys-lru`; la entrada de catálogo puede expirar o ser desalojada. La replicación puede conservarla durante un fallo parcial. Tras apagar todos los miembros se debe prever la reconstrucción desde SQL. Si el requisito académico exige conservar claves Redis tras apagado total, proponer persistencia AOF/RDB y PVC, presupuesto de I/O y prueba de restauración en un entorno separado antes de autorizar cambios al actual.
- **Límite de esta sesión.** El kernel permitió tomar CPU y memoria Docker en vivo. El socket Docker denegó las consultas de aplicación y el acceso a netlink estaba restringido. La ejecución de las 19:27 desde la terminal normal de Ubuntu completó estas consultas. Para repetirlas, `python3 scripts/preflight-capacidad.py` relee wsrep y filas, compara las reseñas con la restauración verificada, consulta roles, DBSIZE, quórum y la huella del valor de `store:products:cheapest`. Un valor ausente se registra como ausente. No se escribe una clave artificial. El resultado privado queda en `~/distributedsystems/backups/preflight-k3s-*/resultado.json`.

Continuar usando el checkout Compose y sus volúmenes actuales; el checkout K3s tiene sus propios nombres, almacenamiento, secretos y estado Terraform. Antes de importar datos, hacer copia actual, comprobar checksum, restaurar en destino vacío y comparar contenido. Guardar otra copia cifrada en un medio independiente autorizado; los respaldos actuales comparten disco físico con la VM. [Evidencias de restauración](RECUPERACION-COMPOSE-2026-11-21.md).

## Memoria de los componentes K3s

GiB para **el clúster completo**. La columna de planificación es una reserva de laboratorio antes de mediciones, no un límite impuesto ni una garantía. La base de K3s ya empaqueta componentes de red; se desglosan a efectos conservadores. Con Wazuh hay que renderizar el overlay real: puede usar más réplicas y RAM que la instalación compacta de referencia.

| Componente | Réplicas o alcance | RAM de planificación (GiB) | Procedencia |
|---|---:|---:|---|
| Ubuntu Server y servicios del huésped | 3 × 0.75–1 | 2.25–3 | Estimación para invitados sin escritorio |
| K3s, etcd y servicios base | 3 × 1.5–2 | 4.5–6 | Reserva de proceso aparte del SO. Mínimo del fabricante para el servidor completo: 2 núcleos y 2 GB por nodo antes de cargas |
| Traefik | 1–2 | 0.125–0.25 | Estimación para el ingreso de laboratorio; para continuidad de ingreso probar dos réplicas en nodos distintos |
| Flux CD | controladores instalados | 0.375–0.75 | Estimación; medir en reconciliación y render de Helm |
| MetalLB, cert-manager y operadores | conjunto | 0.75–1.5 | Estimación que depende de versiones y webhooks |
| MariaDB Galera | 3 × 0.5–1 | 1.5–3 | Compose medido: 423.8 MiB en conjunto; reservar SST y buffers |
| MaxScale | 2 | 0.25–0.5 | Estimación adicional |
| MongoDB y agente de operador | 3 × 0.75–1.25 | 2.25–3.75 | Compose medido: 544.5 MiB; configurar caché y comprobar procesos auxiliares |
| Redis + Sentinel | 3 pods como hipótesis del chart | 0.75–1.5 | Incluir procesos Sentinel y replicación; confirmar manifiesto renderizado |
| RabbitMQ | 3 × 2 | 6 | CR sin override; el operador documenta 2 GiB y 1 CPU de request por pod, 2 CPU de límite |
| Web, API, worker | 3 + 3 + 1 | 0.656–1.5 | Request declarado 672 MiB / 700m; límite agregado 2688 MiB / 7 CPU. Job de siembra añade 96 MiB/100m mientras dure |
| OpenTelemetry | gateway y 3 agentes | 0.5–1 | Requests declarados 512 MiB / 200m; límites agregados 2 GiB / 8 CPU |
| Grafana, Loki y Tempo dentro de LGTM | 1 paquete | 1–2 | Request conjunto 1 GiB, límite 3 GiB. Contarlos juntos evita sumar Grafana dos veces |
| Mimir separado | 1 | 0.25–1 | Request 256 MiB, límite 2 GiB. PVC 4 GiB |
| Wazuh agentes | 3 | 0.281–0.75 | 96 MiB request y 256 MiB límite por agente |
| Wazuh manager, indexer y dashboard | centrales | 8–12 | Referencia compacta oficial de 1–25 agentes: 4 vCPU, **8 GiB** y 50 GB; 12 GiB es una hipótesis de laboratorio, no un máximo del overlay |

**Suma de planificación:** 29.44–44.50 GiB con Wazuh central; 21.44–32.50 GiB si los centrales se alojan aparte. Añadir 25 % como margen inicial para rollouts, cachés y picos da **36.80–55.63 GiB**, o **26.80–40.63 GiB** sin los centrales. El Job, HPA y almacenamiento de trazas pueden elevar el pico; confirmar la carga por nodo y límites antes de promover una fase. Terraform CLI, GitHub Actions alojado y Nagios externo no se presupuestan como pods del clúster.

PVC explícitos para Galera, RabbitMQ y Mimir: **22 GiB** antes de Redis, Mongo, Wazuh y retención. El chart Redis declara 2 GiB por réplica. Validar el tamaño efectivo de cada PVC y comprobar dónde quedan los dos miembros supervivientes tras perder un nodo. En la configuración observada LGTM no tiene PVC de datos; Mimir sí. Para conservar dashboards no declarados, logs y trazas tras recreación del pod, dimensionar retención y almacenamiento persistente antes de afirmar que se preservan.

[Manifiestos de aplicaciones](../deploy/base/apps.yaml) · [Datos](../deploy/platform/data/resources.yaml) · [Observabilidad](../deploy/platform/observability/stack.yaml) · [RabbitMQ Operator](https://www.rabbitmq.com/kubernetes/operator/using-operator) · [Wazuh quickstart](https://documentation.wazuh.com/current/quickstart.html).

## Referencia para la pila completa

El dimensionamiento anterior de 4 vCPU, 16 GiB y 100 GiB por servidor (base), o 6 vCPU, 24 GiB y 120 GiB (completo), sirve para estimar la brecha respecto a la demostración ligera. En el reparto 2+1 se posponen las cargas que no quepan. Los dos inventarios ya están disponibles. Solo procede repetir una medición si cambia la carga o el espacio antes del piloto.

## Dos redes y un nombre TLS

**Red interna.** El inventario real indica NAT en adaptador 1, puente Ethernet Realtek en 2 y puente Wi-Fi Intel en 3. En la última tabla de rutas de Ubuntu, enp0s3 tenía 10.0.2.15 y ruta predeterminada métrica 100; enp0s9 tenía 192.168.1.88 y la LAN 192.168.1.0/24, métrica 101. enp0s8 figuraba UP sin IPv4. En la lectura actual Linux informa enlace en las tres interfaces; falta validar IP efectiva, MAC, cable y switch desde los equipos candidatos. Dejar intacta la red actual. Para el nuevo clúster, preferir Ethernet puente en una LAN común con DHCP reservado por MAC o direcciones asignadas, NTP y una VIP libre fuera del pool. Probar Wi-Fi puente sólo si permite tráfico entre clientes y anuncia correctamente la VIP. NAT sirve para salida; repetir 10.0.2.15 en VMs NAT independientes no aporta tres endpoints alcanzables.

Por cada par de nodos validar API 6443/TCP, etcd 2379–2380/TCP, kubelet 10250/TCP, VXLAN 8472/UDP si se usa Flannel VXLAN y speakers MetalLB 7946/TCP+UDP. Comprobar además DNS entre pods y conectividad entre pods en distintos nodos; una conexión TCP no valida UDP. Seleccionar explícitamente la IP y la interfaz Flannel si hay varias NIC. El instalador fija `--node-ip` y desactiva ServiceLB; revisar `--flannel-iface` por host. Separar la VIP del ingreso de un endpoint estable de administración K3s, incluido en los SAN del certificado de la API. El instalador actual usa la IP del primer servidor para la unión; ensayar administración desde otro servidor si éste cae.

**Cliente Windows en otra red.** Mantener el ingreso privado con Traefik, host y certificado `catalog.lab.test`. Usar un router Tailscale aprobado con acceso LAN a la VIP reservada. Anunciar sólo esa `/32`, permitir a Ana TCP 443 y verificar que su cliente acepta la ruta. El script envía SNI y Host correctos mediante `curl.exe --resolve` y comprueba confianza con `--cacert`. También se puede resolver el nombre en DNS privado hacia la VIP. La dirección de Wi-Fi de la compañera puede cambiar sin editar el ingreso. MagicDNS identifica al router y no emite por sí mismo el certificado de `catalog.lab.test`. Evitar solapamientos con redes domésticas y comprobar desde un punto móvil. Comprobar que la ACL excluye bases, paneles y API administrativa. Dar servicio a Windows desde una tailnet no transporta las tramas L2 que MetalLB usa en la LAN. [Routers de subred Tailscale](https://tailscale.com/kb/1019/subnets) · [Guía PowerShell del proyecto](PRUEBAS-WINDOWS-POWERSHELL.md).

## Implantación, recuperación y pruebas de aceptación

| Etapa | Acción después de disponer de recursos y autorización | Prueba para avanzar |
|---|---|---|
| 0 · Proteger y medir | Conservar Compose, obtener copia cifrada fuera de la VM, inventariar candidatos en carga ordinaria. Reservar IP y VIP con el administrador | Hash y restauración aislada; CPU/RAM/disco del host y huésped; matriz de conectividad entre pares; sin presión sostenida de swap ni control de disco saturado |
| 1 · Tres servidores | Provisionar tres Ubuntu dedicados por Terraform, etcd integrado y almacenamiento configurado. Habilitar el servicio K3s | Tres servidores Ready, tres miembros etcd sanos; snapshot etcd verificable, token de servidor custodiado; tiempos y uso de SSD; no introducir datos reales |
| 2 · Ingreso y GitOps | Traefik, MetalLB, cert-manager y Flux. Escalonar en Git antes del bootstrap: en dev, datos, colas y observabilidad pueden comenzar al terminar operadores | VIP anunciada por la LAN, cadena TLS válida, fuentes y reconciliaciones Ready con SHA registrado; segundo nodo puede recibir tráfico |
| 3 · Datos y aplicaciones | Operadores, PVC, Galera/MaxScale, Mongo y Redis; después RabbitMQ, web/API/worker y Job de muestra en un destino nuevo | Consultas wsrep, rs.status, quórum Sentinel y colas; PVC y distribución real; POST idempotente y lectura posterior. Medir `kubectl top nodes/pods`, requests y capacidad restante |
| 4 · Observabilidad y seguridad | OTel, LGTM, Mimir y posteriormente Wazuh si caben su overlay renderizado y almacenamiento de índices | Una petición correlacionada en traza/log/métrica. Agente Wazuh por nodo y evento benigno recibido; medir p95 y disco durante carga, sin OOM ni pods Pending por recursos |
| 5 · Windows entre redes | Tailscale en router y Windows, aprobación de ruta y permisos, certificado público verificado | Dos pruebas desde redes distintas con TLS, mismo nombre y CSV fechado. Registrar que el router vuelve a anunciar la ruta después de arrancar y que la identidad sigue vigente |
| 6 · Fallo y recuperación | Con autorización y backups externos ensayar por separado reinicio de un invitado, caída de un host y apagado ordenado de todo el laboratorio | Registrar hora, boot ID, nodos y endpoints, quórum, SHA Flux, UID PVC/PV, 12 productos y reseñas de control antes/después, claves Redis según política, mensajes persistentes y tiempo hasta HTTP 200 estable. Comparar valor lógico y documentar intervención manual |
| 7 · Entrega hasta 30/11 | Ejecutar demo GitOps y reversión aprobada, adjuntar evidencias reales de Windows y Ubuntu, documentar limitaciones | Revisión de main con el plan del profesor; publicación sólo con autorización. Si faltan hosts presentar la validación alcanzada y enumerar los criterios pendientes |

**Arranque.** Windows debe arrancar antes que VirtualBox; configurar el autoarranque de las VMs en el host es una decisión separada. Dentro de cada invitado verificar `systemctl is-enabled k3s` y `systemctl is-active k3s`; en el router hacer lo mismo para `tailscaled`. Comprobar también el acceso tras renovación o expiración de identidad y un segundo router si se requiere tolerancia a la pérdida del primero. Tras volver la mayoría de etcd, verificar que los controladores reponen Traefik y aplicaciones, Flux vuelve a leer Git y sus dependencias quedan Ready. Un servicio systemd activo no demuestra que una base de datos esté íntegra. Un snapshot etcd conserva estado del clúster; los datos de PVC requieren sus propios respaldos. Con local-path, volver a disponer del disco del nodo o restaurar en un volumen nuevo puede ser necesario. Ante pérdida de quórum detener la promoción y aplicar el runbook de cada base; conservar los originales.

**Autorizaciones pendientes.** Asignar los equipos físicos y su presupuesto; crear o redimensionar VMs; cambiar adaptadores, DHCP, rutas o firewall; reservar VIP y habilitar el router Tailscale con su política; aprobar destino externo de backups; instalar K3s, integrar Flux con GitHub y desplegar por etapas; decidir persistencia de Redis y de la telemetría; aprobar cada parada, reinicio, prueba de fallo y futuro cambio de tráfico. Esta etapa no ejecuta ninguna de esas operaciones.
