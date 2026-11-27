# Plan Operativo de Pruebas Presenciales K3s en Red Local (LAN)

> **Auditoría LAN del 23 de noviembre.** Para el encuentro rigen los bloqueos, límites de capacidad y verificaciones de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Las validaciones previas corresponden a sus revisiones históricas.

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Autores:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano  
**Objetivo:** Guía de ejecución paso a paso para la sesión presencial de conexión, despliegue y pruebas del clúster de tres nodos.

> [!IMPORTANT]
> Esta guía se ejecuta **únicamente cuando ambas computadoras estén conectadas a la misma red local física**. La ruta Helm y el instalador actuales necesitan Internet. Para trabajar sin conexión hace falta preparar y ensayar un paquete completo. No utiliza Tailscale ni túneles externos.

---

## 1. Inventario de Hardware y Asignación de Roles

| Equipo Físico | Sistema Operativo | Entorno de Ejecución | Rol K3s Asignado | IP LAN Esperada |
|---|---|---|---|---|
| **Laptop Edgar** | Windows 10/11 Host | VM VirtualBox `sistemas` (Ubuntu 26.04.1 LTS, 15 GiB RAM, 4 vCPU) | **Nodo 1 (`catalog-server-1`, Control Plane)** | `192.168.1.88` (en casa) / DHCP en LAN universitaria |
| **Laptop Edgar** | Windows | VM VirtualBox `k3s-agent-edgar` en D (Ubuntu 26.04.1 LTS, 2 GiB RAM, 1 vCPU) | **Nodo 2 (`k3s-agent-edgar`, Agente Local)** | `192.168.1.91` (en casa) / IP propia enrutable en LAN |
| **Laptop Daniela** | Windows 11 Host | Ubuntu 24.04.5 LTS en WSL2 (Kernel 6.6.87.2, 7.4 GiB RAM) | **Nodo 3 (`catalog-agent-daniela`, Agente Remoto)** | Determinada por WSL2 / Windows LAN (Pendiente) |
| **Laptop Daniela** | Windows 11 Host | PowerShell 7.2+ (cliente HTTPS) | **Cliente de Pruebas HTTPS y Carga** | IP LAN de Windows de Daniela |

> [!NOTE]
> **Estado verificado antes de la sesión presencial (Bloques 1 al 9 completados con PASS en los 2 nodos de Edgar):**
> - Los nodos `catalog-server-1` (`192.168.1.88`) y `k3s-agent-edgar` (`192.168.1.91`) ya tienen K3s `v1.33.5+k3s1` instalado y `Ready`, junto con `MetalLB v0.14.9`, `cert-manager v1.17.2`, `Traefik Helm 34.4.1`, `ClusterIssuer/lab-ca-issuer`, `catalog-demo` (HTTPS `200` en VIP `192.168.1.50`), y los operadores `MariaDB Operator v0.38.1`, `MongoDB Community Operator v0.13.0` y `RabbitMQ Cluster Operator v2.12.1`.
> - Las imágenes `catalog-api:local-verify` (`12d5fa1e1f14`, `342MB`, `1000:1000`) y `catalog-web:local-verify` (`92228c107624`, `95MB`, `101:101`) fueron construidas y verificadas localmente (incluyendo `tests/events.test.mjs` con `2/2 pass` usando `amqplib` real y `nginx -t`).
> - Al cambiar de la red doméstica a la red universitaria, **no se debe reinstalar K3s**: se utiliza `scripts/k3s-actualizar-ip-lan.sh` (`server`, `kubeconfig`, `agent`, `vip`) para actualizar las direcciones IP de los nodos existentes antes de unir el tercer nodo (`catalog-agent-daniela`). Si la red universitaria bloquea ARP/L2 de MetalLB, `svc/traefik` expone NodePorts de respaldo (`80:30367/TCP` y `443:32711/TCP`).

---

## 2. Matriz de Puertos de Red Necesarios en la LAN

Antes de iniciar, comprobar que el firewall de ambos sistemas permita el tráfico en estos puertos entre las IPs de Edgar y Daniela:

| Puerto / Protocolo | Dirección de Tráfico | Propósito | Componente |
|---|---|---|---|
| **6443 / TCP** | Agentes → Servidor (Edgar) | Comunicación con Kubernetes API Server | K3s Server |
| **10250 / TCP** | Servidor ↔ Agentes | Consultas de métricas y logs de Kubelet | Kubelet |
| **8472 / UDP** | Nodos ↔ Nodos (Bidireccional) | Red overlay de pods entre computadoras | Flannel VXLAN |
| **443 / TCP** | Cliente (Daniela) → Servidor | Acceso seguro a la aplicación web y API | Traefik (HTTPS) |
| **80 / TCP** | Cliente (Daniela) → Servidor | Redirección hacia HTTPS | Traefik (HTTP Redir) |

---

## 3. Protocolo de Ejecución Paso a Paso

---

### Fase 0: Conexión Física y Diagnóstico Previo

#### Paso 0.1: Conectar a la misma red local
1. Conectar ambas laptops al mismo router Wi-Fi o switch Ethernet del laboratorio.
2. **Advertencia:** Si se usa una red Wi-Fi universitaria o corporativa que tenga activado el "Aislamiento de Clientes" (AP Isolation), los equipos no podrán comunicarse entre sí. En tal caso, utilizar una red compartida por cable o una red Wi-Fi de prueba sin aislamiento.

#### Paso 0.2: Diagnóstico del host de Edgar
* **Equipo:** Laptop Edgar
* **Terminal:** Terminal de Ubuntu en VirtualBox (`sistemas`)
* **Comando:**
  ```bash
  REPO_ROOT="${REPO_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
  cd "$REPO_ROOT"
  bash tests/lan-k3s/diagnostico-edgar.sh
  ```
* **Resultado Esperado:** Imprime versión del SO, vCPUs, RAM disponible (>8 GiB), estado libre de los puertos 6443 y 8472, y la IP LAN asignada (ejemplo en `enp0s9`: `192.168.1.X`).
* **Anotar:** La IP LAN de Edgar: `IP_EDGAR=_________________`
* **Qué hacer si falla:** Si los puertos 6443 están ocupados, verificar con `ss -tulpn | grep 6443` qué proceso lo utiliza.

#### Paso 0.3: Diagnóstico de Windows 11 de Daniela
* **Equipo:** Laptop Daniela
* **Terminal:** Windows PowerShell (ejecutar como Administrador)
* **Comando:**
  ```powershell
  cd \ruta\hacia\checkout-k3s\tests\lan-k3s
  .\Diagnostico-Daniela.ps1
  ```
* **Resultado Esperado:** Muestra edición de Windows 11, RAM disponible (>4 GiB), estado de WSL2 y adaptadores de red.
* **Anotar:** La IP LAN de Windows de Daniela: `IP_DANIELA_WIN=_________________`

#### Paso 0.4: Diagnóstico de Ubuntu WSL2 de Daniela
* **Equipo:** Laptop Daniela
* **Terminal:** Terminal de Ubuntu en WSL2
* **Comando:**
  ```bash
  cd /ruta/hacia/checkout-k3s/tests/lan-k3s
  bash diagnostico-daniela.sh
  ```
* **Resultado Esperado:** Muestra kernel Linux `6.6.87.2`, `systemd estado: running`, `cgroups v2 activo` y la IP de la interfaz `eth0`.
* **Anotar:** La IP de WSL2: `IP_DANIELA_WSL=_________________`

#### Paso 0.5: Comprobación de Conectividad Bidireccional
* **Equipo:** Laptop Daniela (WSL2)
* **Comando:**
  ```bash
  bash probar-conectividad-lan.sh $IP_EDGAR server
  ```
* **Equipo:** Laptop Edgar (Ubuntu)
* **Comando:**
  ```bash
  bash tests/lan-k3s/probar-conectividad-lan.sh $IP_DANIELA_WSL agent
  ```
* **Resultado Esperado:** Ping exitoso con 0% de pérdida de paquetes.
* **Qué hacer si falla:** Si el ping falla, revisar rutas y reglas específicas de Windows, Hyper-V y Ubuntu. ICMP por sí solo no acredita VXLAN.

---

### Fases 1 y 2. Preparar e incorporar los tres nodos

Seguir los criterios y la secuencia de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Autorizar la instalación únicamente después de demostrar el aislamiento del segundo entorno y las rutas entre las tres IP de nodo. El perfil presencial se encuentra en `infra/terraform-lan`. El perfil original de tres servidores se conserva en `infra/terraform`.

1. En cada Linux comprobar IP e interfaz, claves públicas del host SSH por canal presencial, systemd, machine-id distinto, cgroups v2 y disco persistente. Desde el administrador verificar SSH con clave y sudo no interactivo a los tres equipos. Comprobar que SSH a la IP de Daniela abre Ubuntu WSL. Reservar las direcciones en DHCP. El perfil instala software dentro de Linux; preparar los entornos por separado.
2. Desde la raíz del checkout, en Bash, preparar un directorio privado de estado exclusivo del piloto. En futuras sesiones reutilizar el mismo directorio y revisar los cambios de código antes de actualizar su copia.

```bash
umask 077
lab="$HOME/.local/state/catalog-lan-1s2a"
mkdir -p "$(dirname "$lab")"
mkdir -m 700 "$lab" && cp infra/terraform-lan/{main.tf,install.sh,lab.tfvars.example} "$lab/"
cd "$lab"
cp -n lab.tfvars.example lab.tfvars
# Editar lab.tfvars con las tres IP, usuarios, interfaces y nombres confirmados.
terraform init -input=false
terraform validate
terraform plan -input=false -var-file=lab.tfvars -out=presencial.tfplan
terraform show -no-color presencial.tfplan
```

3. En estado nuevo esperar cuatro altas de terraform_data (comprobación previa, servidor y dos agentes), cero modificaciones y cero bajas. Revisar nombres, interfaces, IP y versión antes de autorizar la ejecución presencial del plan guardado. El plan local no establece SSH. Durante la instalación el perfil espera Ready en el servidor antes de unir agentes. El token específico de agentes viaja por SSH y queda legible solo por root en cada nodo.
4. En el Ubuntu servidor obtener una copia privada del kubeconfig para el resto de las pruebas, después de la instalación autorizada. Desde ese mismo Ubuntu: `mkdir -p -m 700 ~/.kube && (umask 077; sudo cat /etc/rancher/k3s/k3s.yaml > ~/.kube/catalog-dev)`. Conservarlo fuera de Git.

#### Paso 2.3: Verificar la presencia de los tres nodos
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  export KUBECONFIG="$HOME/.kube/catalog-dev"  # copia privada, legible solo por el operador
  bash tests/lan-k3s/verificar-cluster.sh
  ```
* **Resultado Esperado:**
  ```
  NAME                    STATUS   ROLES                  AGE   VERSION
  catalog-server-1        Ready    control-plane,master   5m    v1.33.5+k3s1
  k3s-agent-edgar   Ready    <none>                 2m    v1.33.5+k3s1
  catalog-agent-daniela   Ready    <none>                 1m    v1.33.5+k3s1
  Nodos totales: 3 | Nodos Ready: 3
  ```

---

### Fase 3: Despliegue de Ingreso y Jerarquía de Certificados (CA Local)

#### Paso 3.1: Desplegar MetalLB y Cert-Manager
* **Equipo:** Laptop Edgar
* **Terminal:** Ubuntu
* **Comandos:**
  ```bash
  # 1. Instalar MetalLB y Cert-Manager mediante Helm
  bash scripts/k3s-helm.sh ingreso

  # 2. Configurar la VIP y generar la jerarquía de CA local
  read -rp "IPv4 reservada fuera de DHCP para Traefik: " LAB_VIP
  export LAB_VIP
  read -rp "Nombre del nodo con puente L2 comprobado: " NODO_L2
  kubectl label node "$NODO_L2" catalog-lan-l2=true --overwrite
  read -rsp "Contraseña privada de writer: " CATALOG_WRITER_PASSWORD; echo
  export CATALOG_WRITER_PASSWORD
  bash scripts/k3s-prepare.sh
  unset CATALOG_WRITER_PASSWORD
  ```
* **Resultado Esperado:**
  * Se genera la Autoridad Certificadora `lab-ca` en el clúster.
  * Se emite el certificado TLS de servidor `catalog-tls` firmado por `lab-ca`.

#### Paso 3.2: Exportar el Certificado Raíz para Daniela
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  # Ejecutar desde una carpeta privada fuera del repositorio
  # Exportar únicamente el certificado público de la CA desde el namespace cert-manager (nunca la clave privada tls.key)
  kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > /tmp/lab-ca.crt
  chmod 0644 /tmp/lab-ca.crt
  sha256sum /tmp/lab-ca.crt
  ```
* **Suma SHA-256 verificada del certificado actual (`CN=Laboratorio Sistemas Distribuidos CA`):**
  `911f03a28b127a8a252bd05a0bed7bfb1923468639a22edd11b41fa22bd238e7`
* **Acción:** Copiar `/tmp/lab-ca.crt` a la laptop de Daniela mediante memoria USB o transferencia local.

---

### Fase 3.5 (Mejora Voluntaria): Demostración GitOps con FluxCD (Fase 5 Reincorporada por Decisión del Equipo)

> [!NOTE]
> El 23 de noviembre de 2026 el profesor indicó que la Fase 5 (GitOps con FluxCD) ya no era obligatoria. El equipo decidió reincorporarla voluntariamente tras verificar `10 GiB` de RAM disponibles en `catalog-server-1`. Los 4 controladores de FluxCD (`v2.5.1`) se fijan a `catalog-server-1` (`nodeSelector`) para no consumir memoria en `k3s-agent-edgar` ni en `catalog-agent-daniela`, y no reconcilian automáticamente las bases de datos del Bloque 11 ni reemplazan Traefik, MetalLB o cert-manager.

* **Comandos (con autorización del operador):**
  ```bash
  export KUBECONFIG="$HOME/.kube/catalog-dev"
  # 1. Verificar prechecks locales
  bash scripts/k3s-flux-gitops.sh precheck
  # 2. Instalar controladores FluxCD v2.5.1 en flux-system
  bash scripts/k3s-flux-gitops.sh install-cluster
  # 3. Ejecutar demostración GitOps aislada de 7 pasos en catalog-gitops-demo (v1 -> v2 -> rollback v1)
  bash scripts/k3s-flux-gitops.sh demo-local
  ```
* **Resultado Verificado en Etapa 1 (`PASS`):**
  * Controladores FluxCD `v2.5.1` instalados en `catalog-server-1` (`56–70 MiB` RAM) y verificados con `flux check` (`✔ all checks passed`).
  * Reconciliación automática verificada a través de los 3 commits en Gitea Smart HTTP: `4fcbc691` (`Versión gitops-demo-v1`) → `e309c1f4` (`Versión gitops-demo-v2`) → `98884c6b` (`Revert` a `Versión gitops-demo-v1`). Evidencia en `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt`.
  * Consultar también `docs/GUIA-EJECUCION-UNIVERSIDAD-30NOV.md` y `docs/MATRIZ-PRUEBAS-PRESENCIALES.md`.

---

### Fase 4: Configuración del Cliente Windows de Daniela

#### Paso 4.1: Configurar resolución DNS local (`hosts`)
* **Equipo:** Laptop Daniela
* **Terminal:** Bloc de Notas (Ejecutar como Administrador)
* **Archivo:** `C:\Windows\System32\drivers\etc\hosts`
* **Línea a agregar:**
  ```
  <VIP_METALLB>    catalog.lab.test
  ```
* **Verificación en PowerShell:**
  ```powershell
  ping catalog.lab.test
  ```
  Debe resolver a la VIP asignada a Traefik.

#### Paso 4.2: Importar la CA de Laboratorio en el Almacén de Windows
* **Equipo:** Laptop Daniela
* **Terminal:** Windows PowerShell (como Administrador)
* **Comando:**
  ```powershell
  # Comparar con la suma comunicada por Edgar en persona antes de importar
  Get-FileHash .\lab-ca.crt -Algorithm SHA256
  Import-Certificate -FilePath .\lab-ca.crt -CertStoreLocation Cert:\CurrentUser\Root
  ```
* **Resultado Esperado:** Windows ahora confía plenamente en `catalog.lab.test` sin advertencias de certificado en navegadores ni en PowerShell.

---

### Fase 5: Despliegue de la Aplicación y Servicios de Datos por Etapas

#### Paso 5.1: Probar la Demo Estática Inicial
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  kubectl apply -k deploy/overlays/demo
  kubectl -n catalog-demo rollout status deployment/demo-web --timeout=120s
  kubectl -n catalog-demo port-forward svc/demo-web 18080:80  # comprobar http://127.0.0.1:18080/
  ```
* **Demo aislada:** usar port-forward del servicio demo y probar HTML localmente. Para pasar al catálogo, retirar únicamente el Ingress demo tras autorización para evitar dos rutas con el mismo host y prefijo. La prueba HTTPS LAN usa el catálogo en catalog con su Secret catalog-tls.

#### Paso 5.2: Desplegar Operadores de Datos y Redis
* **Equipo:** Laptop Edgar
* **Comandos:**
  ```bash
  # 1. Instalar operadores de MariaDB y MongoDB
  bash scripts/k3s-helm.sh operadores-datos

  # 2. Desplegar bases de datos MariaDB Galera y MongoDB ReplicaSet
  kubectl apply -k deploy/direct

  # 3. Desplegar Redis HA con Sentinel
  bash scripts/k3s-helm.sh redis
  ```
* **Verificación:** Monitorear con `kubectl -n catalog get pods -w` hasta que los pods alcancen estado `Running`.

#### Paso 5.3: Desplegar RabbitMQ y Colas
* **Equipo:** Laptop Edgar
* **Comandos:**
  ```bash
  # 1. Instalar operador de RabbitMQ
  bash scripts/k3s-helm.sh colas

  # 2. Desplegar clúster RabbitMQ y esperar quórum
  kubectl apply -k deploy/platform/queues
  kubectl -n catalog wait --for=condition=AllReplicasReady rabbitmqcluster/broker --timeout=300s
  ```

#### Paso 5.4: Desplegar Aplicación Completa (Entorno Dev)
* **Equipo:** Laptop Edgar
* **Comandos:**
  ```bash
  kubectl apply -k deploy/overlays/dev
  kubectl -n catalog rollout status deployment/web --timeout=180s
  kubectl -n catalog rollout status deployment/api --timeout=180s
  kubectl -n catalog rollout status deployment/worker --timeout=180s
  ```

---

### Fase 6: Pruebas Funcionales y Medición de Rendimiento

#### Paso 6.1: Ejecutar Pruebas Funcionales desde Windows de Daniela
* **Equipo:** Laptop Daniela
* **Terminal:** PowerShell 7.2+
* **Comando:**
  ```powershell
  cd \ruta\hacia\checkout-k3s\scripts\windows
  .\Probar-Catalogo.ps1 -Prueba api -Direccion "<VIP_METALLB>" -Certificado .\lab-ca.crt
  .\Probar-Catalogo.ps1 -Prueba rendimiento -Direccion "<VIP_METALLB>" -Certificado .\lab-ca.crt -Muestras 20
  ```
* **Resultado Esperado:**
  * Rutas `/`, `/api/healthz`, `/api/readyz`, `/api/health/deep`, `/api/products/cheapest` responden `HTTP 200`.
  * La latencia percentil p95 debe ser inferior a 200 ms.
  * El resumen debe reportar 0 fallos.

#### Paso 6.2: Prueba de Idempotencia y Procesamiento Asíncrono de Reseñas
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  bash scripts/k3s-review-test.sh
  ```
* **Resultado Esperado:** Dos peticiones POST con la misma `Idempotency-Key` devuelven `HTTP 202 Accepted`; la base de datos almacena una única reseña (deduplicación correcta).

---

### Fase 7: Recolección y Resguardo de Evidencias

* **Equipo:** Laptop Edgar
* **Terminal:** Ubuntu
* **Comando:**
  ```bash
  bash tests/lan-k3s/recolectar-evidencias.sh
  ```
* **Resultado Esperado:**
  * Se genera la carpeta `results/evidencias-lan-YYYYMMDD-HHMMSS/` conteniendo la topología, réplicas, servicios, eventos e ingress saneados.
  * Se comprueba que ningún archivo contenga secretos ni credenciales.
  * Los resultados quedan listos para respaldarse y presentarse en el informe final de entrega.


### Aceptación después de un reinicio normal autorizado

1. Antes del apagado guardar la salida del recolector, nombres y UID de PVC/PV, réplicas sanas, SKU y conteo SQL, identificadores de reseñas en Mongo y estado de Sentinel. Usar exclusivamente los datos de ensayo del clúster. Guardar la respuesta HTTPS del catálogo y hora UTC.
2. Ensayar primero un agente por vez con los demás equipos encendidos. Registrar cuando vuelve el nodo, se recuperan los pods y quedan listos los endpoints. Tras un reinicio de Windows, arrancar VirtualBox y sus VMs o iniciar la distribución WSL de Daniela. Registrar si hubo intervención manual. Dentro de cada entorno comprobar `systemctl is-enabled` y `systemctl is-active` para k3s o k3s-agent. Una unidad habilitada dentro de Linux requiere que Windows haya iniciado el entorno.
3. Repetir verificar-cluster.sh, recolectar-evidencias.sh y el cliente HTTPS desde Daniela. Comparar PVC vinculados, contenido SQL/Mongo, recuperación de las réplicas Redis y catálogo. Distinguir claves de caché con caducidad de registros persistentes. Si se autoriza después el ensayo del servidor, registrar la interrupción del plano de control y el tiempo hasta recuperar la salud profunda. El almacenamiento local depende del retorno del mismo nodo y disco.

### Comprobación UDP presencial previa a K3s

En el Linux receptor, ejecutar `sudo timeout 15 tcpdump -ni INTERFAZ 'udp dst port 8472 and src host IP_PAR'`. Durante esa ventana, en el par emisor ejecutar `printf 'prueba-lan' | nc -u -w1 IP_RECEPTOR 8472`. Sustituir los marcadores con los valores reales. Repetir invirtiendo el sentido en cada par. Guardar la captura textual y la interfaz. Esto acredita llegada de datagramas a la interfaz. Tras instalar, verificar además DNS y una petición entre pods en nodos distintos. Revisar reglas de Windows, Hyper-V y Ubuntu si falla.
