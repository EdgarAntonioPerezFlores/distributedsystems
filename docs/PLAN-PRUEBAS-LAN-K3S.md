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
| **Laptop Edgar** | Windows 10/11 Host | VM VirtualBox `sistemas` (Ubuntu 24.04, 16 GiB RAM, 4 vCPU) | **Nodo 1 (Servidor / Control Plane)** | Determinada por DHCP del router |
| **Laptop Edgar** | Mismo Host / VM | Contenedor/Aislamiento ligero en Ubuntu `sistemas` | **Nodo 2 (Agente K3s Local)** | IP propia enrutable entre los tres nodos |
| **Laptop Daniela** | Windows 11 Host | Ubuntu 24.04.5 LTS en WSL2 (Kernel 6.6.87.2, 7.4 GiB RAM) | **Nodo 3 (Agente K3s Remoto)** | Determinada por WSL2 / Windows LAN |
| **Laptop Daniela** | Windows 11 Host | PowerShell 7.2+ (cliente HTTPS) | **Cliente de Pruebas HTTPS y Carga** | IP LAN de Windows de Daniela |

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
  bash tests/lan-k3s/probar-conectividad-lan.sh $IP_DANIELA_WSL agent
  ```
* **Resultado Esperado:** Ping exitoso con 0% de pérdida de paquetes.
* **Qué hacer si falla:** Si el ping falla, revisar rutas y reglas específicas de Windows, Hyper-V y Ubuntu. ICMP por sí solo no acredita VXLAN.

---

### Fases 1 y 2. Preparar e incorporar los tres nodos

Seguir los criterios y la secuencia de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Autorizar la instalación únicamente después de demostrar el aislamiento del segundo entorno y las rutas entre las tres IP de nodo. El Terraform existente instala tres servidores etcd. Su apply queda fuera de este perfil de un servidor y dos agentes.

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
  catalog-agent-edgar-2   Ready    <none>                 2m    v1.33.5+k3s1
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
  kubectl label node catalog-server-1 catalog-lan-l2=true --overwrite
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
  # Exportar únicamente el certificado público de la CA
  kubectl -n catalog get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > ./lab-ca.crt
  sha256sum ./lab-ca.crt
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
