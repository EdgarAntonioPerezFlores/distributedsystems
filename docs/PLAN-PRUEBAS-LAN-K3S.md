# Plan Operativo de Pruebas Presenciales K3s en Red Local (LAN)

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Autores:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano  
**Objetivo:** Guía de ejecución paso a paso para la sesión presencial de conexión, despliegue y pruebas del clúster de tres nodos.

> [!IMPORTANT]
> Esta guía se ejecuta **únicamente cuando ambas computadoras estén conectadas a la misma red local física**. No requiere conexión a Internet una vez descargadas las imágenes y paquetes base. No utiliza Tailscale ni túneles externos.

---

## 1. Inventario de Hardware y Asignación de Roles

| Equipo Físico | Sistema Operativo | Entorno de Ejecución | Rol K3s Asignado | IP LAN Esperada |
|---|---|---|---|---|
| **Laptop Edgar** | Windows 10/11 Host | VM VirtualBox `sistemas` (Ubuntu 24.04, 16 GiB RAM, 4 vCPU) | **Nodo 1 (Servidor / Control Plane)** | Determinada por DHCP del router |
| **Laptop Edgar** | Mismo Host / VM | Contenedor/Aislamiento ligero en Ubuntu `sistemas` | **Nodo 2 (Agente K3s Local)** | IP interna o alias de interfaz |
| **Laptop Daniela** | Windows 11 Host | Ubuntu 24.04.5 LTS en WSL2 (Kernel 6.6.87.2, 7.4 GiB RAM) | **Nodo 3 (Agente K3s Remoto)** | Determinada por WSL2 / Windows LAN |
| **Laptop Daniela** | Windows 11 Host | Windows PowerShell 5.1 / 7+ (Terminal nativa) | **Cliente de Pruebas HTTPS y Carga** | IP LAN de Windows de Daniela |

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
  cd /home/ed/Documents/Codex/2026-11-21/files-pasted-by-the-user-proyecto/work/checkout-k3s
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
  bash tests/lan-k3s/probar-conectividad-lan.sh $IP_DANIELA_WIN agent
  ```
* **Resultado Esperado:** Ping exitoso con 0% de pérdida de paquetes.
* **Qué hacer si falla:** Si el ping falla, deshabilitar temporalmente el perfil de red privada en el firewall de Windows o verificar que no haya aislamiento de clientes en el punto de acceso.

---

### Fase 1: Despliegue del Servidor K3s (Nodo 1 en Edgar)

* **Equipo:** Laptop Edgar
* **Terminal:** Terminal de Ubuntu en VirtualBox
* **Precondición:** Autorización explícita del operador para instalar K3s.
* **Comando:**
  ```bash
  # Instalar K3s Server fijando la IP de la LAN para que Daniela pueda conectarse
  curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION='v1.32.5+k3s1' sh -s - server \
    --node-name "catalog-server-1" \
    --node-ip "$IP_EDGAR" \
    --bind-address "$IP_EDGAR" \
    --advertise-address "$IP_EDGAR" \
    --tls-san "catalog.lab.test" \
    --tls-san "$IP_EDGAR" \
    --disable servicelb \
    --flannel-backend "vxlan"
  ```
* **Resultado Esperado:** K3s se instala como servicio systemd y arranca.
* **Verificación:**
  ```bash
  sudo k3s kubectl get nodes -o wide
  ```
  Debe mostrar `catalog-server-1` en estado `Ready` con rol `control-plane,master`.
* **Obtener el token de unión para los agentes:**
  ```bash
  K3S_TOKEN=$(sudo cat /var/lib/rancher/k3s/server/node-token)
  echo "Token para Daniela: $K3S_TOKEN"
  ```
  > [!CAUTION]
  > Este token se comparte exclusivamente de forma privada en la sesión presencial; nunca se confirma en Git.

---

### Fase 2: Incorporación de Nodos Agente

#### Paso 2.1: Incorporar Nodo 3 (Daniela en WSL2)
* **Equipo:** Laptop Daniela
* **Terminal:** Terminal de Ubuntu WSL2
* **Comando:**
  ```bash
  # Unir el nodo WSL2 al servidor de Edgar
  curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION='v1.32.5+k3s1' K3S_URL="https://$IP_EDGAR:6443" K3S_TOKEN="$K3S_TOKEN" sh -s - agent \
    --node-name "catalog-agent-daniela" \
    --node-ip "$IP_DANIELA_WSL"
  ```
* **Resultado Esperado:** El servicio `k3s-agent` arranca e informa registro exitoso.
* **Qué hacer si falla:**
  * Si da error de conexión al puerto 6443: verificar que la IP de Edgar sea alcanzable desde WSL2 (`curl -k https://$IP_EDGAR:6443`).
  * Si WSL2 usa modo de red NAT estándar, configurar port forwarding en Windows de Daniela o usar `networkingMode=mirrored` en `.wslconfig`.

#### Paso 2.2: Incorporar Nodo 2 (Segundo nodo de Edgar)
* **Equipo:** Laptop Edgar
* **Terminal:** Terminal de Ubuntu
* **Procedimiento:**
  * Para evitar sobrecarga de una segunda VM completa (que consumiría 4+ GiB de RAM en Windows), el segundo nodo puede incorporarse como agente aislado en contenedor o mediante una instancia dedicada de K3s agent con directorio de estado independiente.
  * Comando:
    ```bash
    # Ejecutar agente local aislado apuntando al servidor
    sudo k3s agent --server "https://127.0.0.1:6443" --token "$K3S_TOKEN" --node-name "catalog-agent-edgar-2" --data-dir "/var/lib/rancher/k3s-agent-2" &
    ```

#### Paso 2.3: Verificar la presencia de los tres nodos
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  export KUBECONFIG=/etc/rancher/k3s/k3s.yaml  # o kubeconfig del usuario
  bash tests/lan-k3s/verificar-cluster.sh
  ```
* **Resultado Esperado:**
  ```
  NAME                    STATUS   ROLES                  AGE   VERSION
  catalog-server-1        Ready    control-plane,master   5m    v1.32.5+k3s1
  catalog-agent-edgar-2   Ready    <none>                 2m    v1.32.5+k3s1
  catalog-agent-daniela   Ready    <none>                 1m    v1.32.5+k3s1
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
  export LAB_VIP="$IP_EDGAR"   # Usar la IP del servidor o VIP asignada
  export CATALOG_WRITER_PASSWORD="PasswordSeguraWriter2026!"
  bash scripts/k3s-prepare.sh
  ```
* **Resultado Esperado:**
  * Se genera la Autoridad Certificadora `lab-ca` en el clúster.
  * Se emite el certificado TLS de servidor `catalog-tls` firmado por `lab-ca`.

#### Paso 3.2: Exportar el Certificado Raíz para Daniela
* **Equipo:** Laptop Edgar
* **Comando:**
  ```bash
  # Extraer la clave pública de la CA del laboratorio
  kubectl -n catalog get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > /tmp/lab-ca.crt
  echo "Certificado listo en /tmp/lab-ca.crt"
  ```
* **Acción:** Copiar `lab-ca.crt` a la laptop de Daniela mediante memoria USB o transferencia local.

---

### Fase 4: Configuración del Cliente Windows de Daniela

#### Paso 4.1: Configurar resolución DNS local (`hosts`)
* **Equipo:** Laptop Daniela
* **Terminal:** Bloc de Notas (Ejecutar como Administrador)
* **Archivo:** `C:\Windows\System32\drivers\etc\hosts`
* **Línea a agregar:**
  ```
  <IP_EDGAR>    catalog.lab.test
  ```
* **Verificación en PowerShell:**
  ```powershell
  ping catalog.lab.test
  ```
  Debe resolver a la IP de Edgar.

#### Paso 4.2: Importar la CA de Laboratorio en el Almacén de Windows
* **Equipo:** Laptop Daniela
* **Terminal:** Windows PowerShell (como Administrador)
* **Comando:**
  ```powershell
  # Importar el certificado raíz en Entidades de Certificación Raíz de Confianza
  Import-Certificate -FilePath "C:\ruta\descargada\lab-ca.crt" -CertStoreLocation Cert:\LocalMachine\Root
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
  ```
* **Prueba desde Laptop Daniela (PowerShell):**
  ```powershell
  curl.exe -i https://catalog.lab.test/
  ```
  Debe devolver `HTTP/2 200` y el HTML de la página demo sin advertencias de certificado.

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
* **Terminal:** Windows PowerShell
* **Comando:**
  ```powershell
  cd \ruta\hacia\checkout-k3s\scripts\windows
  .\Probar-Windows-Cliente.ps1 -Direccion "<IP_EDGAR>" -NombreTLS "catalog.lab.test" -TipoPrueba "todas" -Muestras 20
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
