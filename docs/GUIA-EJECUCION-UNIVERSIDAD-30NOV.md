# Guía Operativa Completa para la Ejecución y Demostración en la Universidad del Caribe (Lunes 30 de Noviembre de 2026)

**Proyecto:** Plataforma Distribuida de Catálogo en K3s + GitOps con FluxCD
**Autores:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano
**Calendario Oficial de Cierre:**
- **Jueves 26 de noviembre de 2026:** Finalización y validación en Etapa 1 (2 nodos de Edgar: Bloques 1 al 9 + Fase 5 FluxCD v2.5.1 + 15 evidencias verificadas + preparación completa para Daniela).
- **Viernes 27 de noviembre de 2026:** Integración física de la computadora de Daniela (`catalog-agent-daniela`, Bloque 10), despliegue distribuido de 3 réplicas (Bloque 11) y obtención de las capturas presenciales pendientes.
- **Lunes 30 de noviembre de 2026:** Presentación presencial y demostración ante el profesor en la Universidad del Caribe.

---

## 1. Requisitos Previos Antes de Salir hacia la Universidad

1. **Imágenes Docker y Contenedores Pre-descargados en Caché Local (Funcionamiento con o sin Internet):**
   - En `catalog-server-1` (`sistemas`) ya están almacenadas en el containerd de K3s las imágenes de `K3s v1.33.5+k3s1`, `MetalLB v0.14.9`, `cert-manager v1.17.2`, `Traefik v3.3.4`, `MariaDB Operator v0.38.1`, `MongoDB Community Operator v0.13.0`, `RabbitMQ Cluster Operator v2.12.1`, `FluxCD v2.5.1` (`source-controller`, `kustomize-controller`, `helm-controller`, `notification-controller`), `gitea/gitea:1.22.6-rootless` y `busybox:1.37.0`.
   - En el daemon Docker de `sistemas` ya están construidas y verificadas `catalog-api:local-verify` (`12d5fa1e1f14`, `342MB`) y `catalog-web:local-verify` (`92228c107624`, `95MB`), además de los 27 contenedores activos de Docker Compose y los 3 contenedores detenidos de Galera.
   - **Contingencia ante falta de Internet en el aula:** Si la red del aula no tiene salida a Internet o tiene ancho de banda limitado, se pueden exportar las imágenes de `containerd` / `docker` a archivos `.tar` locales e importarlas en los nodos agentes con `sudo k3s ctr images import <archivo.tar>`.
2. **Certificado Público de la CA (`/tmp/lab-ca.crt`):**
   - SHA-256 oficial: `911f03a28b127a8a252bd05a0bed7bfb1923468639a22edd11b41fa22bd238e7`.
   - Llevar una copia de `lab-ca.crt` y de la carpeta `tests/lan-k3s/` + `scripts/windows/` en una memoria USB para la laptop de Daniela por si se requiere copiar antes de levantar la red.
3. **Router / Switch LAN de Respaldo:**
   - Si el Wi-Fi institucional de la Universidad del Caribe tiene **AP Isolation** (aislamiento de clientes inalámbricos que bloquea paquetes entre laptops), utilizar un router Wi-Fi propio de laboratorio o cable Ethernet / switch local.

---

## 2. Orden Exacto de Encendido y Verificación del Laboratorio

> [!CAUTION]
> Respetar siempre el suelo de $\ge 4\text{ GiB}$ de RAM física libre en el Windows anfitrión de Edgar al encender las dos máquinas virtuales.

### Paso 2.1: Encendido en la Laptop de Edgar
1. Encender Windows en la laptop de Edgar y cerrar aplicaciones pesadas innecesarias (navegadores con muchas pestañas, IDEs adicionales).
2. Abrir PowerShell en Windows y monitorear la memoria física libre:
   ```powershell
   .\scripts\windows\Vigilar-MemoriaVM.ps1 -Fase Antes
   ```
3. Iniciar **primero únicamente** la VM principal `sistemas` (`catalog-server-1`, 15 GiB RAM) en VirtualBox.
4. Una vez dentro de Ubuntu en `sistemas`, abrir terminal y verificar que los 3 contenedores originales de Galera sigan detenidos (`Exited`), que los 27 contenedores de Compose estén `Up` y que K3s Server haya arrancado:
   ```bash
   REPO_ROOT="${REPO_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
   cd "$REPO_ROOT"
   docker ps -a --filter "name=galera"
   docker ps --format '{{.Names}}' | wc -l
   sudo systemctl is-active k3s
   ```
5. Comprobar en Windows que sigan libres $\ge 6.5\text{ GiB}$ de RAM física y encender la **segunda VM** `k3s-agent-edgar` (2 GiB RAM, 1 vCPU).

### Paso 2.2: Encendido en la Laptop de Daniela
1. Encender Windows 11 en la laptop de Daniela y conectarla a la **misma red LAN** que la laptop de Edgar.
2. Abrir PowerShell como Administrador y ejecutar el diagnóstico de Windows:
   ```powershell
   cd \ruta\hacia\checkout-k3s\tests\lan-k3s
   .\Diagnostico-Daniela.ps1
   ```
   *(Verificar que Windows 11 tenga $\ge 4\text{ GiB}$ de RAM libre y anotar la IPv4 LAN de Windows).*
3. Abrir la terminal de **Ubuntu 24.04.5 LTS en WSL2** y ejecutar:
   ```bash
   bash tests/lan-k3s/diagnostico-daniela.sh
   ```
   *(Confirmar `systemd estado: running`, `cgroups v2 activo` y anotar la IP de `eth0`).*

---

## 3. Adaptación Segura a la Red de la Universidad (Cambio de Direcciones IP sin Reinstalar K3s)

Cuando las máquinas se conecten a la red de la Universidad del Caribe y reciban nuevas direcciones IPv4 por DHCP, **NO se reinstala K3s ni FluxCD**. Seguir exactamente estos 6 subpasos con `scripts/k3s-actualizar-ip-lan.sh`:

1. **Identificar las nuevas direcciones IPv4 LAN:**
   - En `catalog-server-1` (`sistemas`):
     ```bash
     ip -4 -brief addr show dev enp0s9
     ```
   - En `k3s-agent-edgar`:
     ```bash
     ip -4 -brief addr show dev enp0s8
     ```
2. **Actualizar la IP del servidor K3s (`catalog-server-1`):**
   ```bash
   # Simulación primero (sin --confirmar):
   sudo bash scripts/k3s-actualizar-ip-lan.sh server enp0s9 catalog-server-1
   # Aplicación real con respaldo 0600 de /etc/rancher/k3s/config.yaml:
   sudo bash scripts/k3s-actualizar-ip-lan.sh server enp0s9 catalog-server-1 --confirmar
   sudo systemctl restart k3s
   ```
   *(Al reiniciar `k3s`, el servidor regenera automáticamente el certificado dinámico `serving-kube-apiserver.crt` incluyendo la nueva IP en `tls-san`).*
3. **Actualizar el archivo `kubeconfig` privado (`~/.kube/catalog-dev`):**
   ```bash
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   bash scripts/k3s-actualizar-ip-lan.sh kubeconfig <NUEVA_IP_SERVIDOR> default --confirmar
   kubectl get nodes -o wide
   ```
4. **Actualizar la IP en `k3s-agent-edgar`:**
   ```bash
   # Ejecutar dentro de k3s-agent-edgar:
   sudo bash scripts/k3s-actualizar-ip-lan.sh agent enp0s8 <NUEVA_IP_SERVIDOR> k3s-agent-edgar --confirmar
   sudo systemctl restart k3s-agent
   ```
5. **Actualizar la VIP de MetalLB (`IPAddressPool/lab`) para Traefik:**
   - Elegir una dirección `<NUEVA_LAB_VIP>` libre en la misma subred `/24` universitaria fuera del rango activo de DHCP:
   ```bash
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   # Simular primero:
   bash scripts/k3s-actualizar-ip-lan.sh vip <NUEVA_LAB_VIP> <SUBRED_CIDR_LAN>
   # Aplicar con respaldo 0600:
   bash scripts/k3s-actualizar-ip-lan.sh vip <NUEVA_LAB_VIP> <SUBRED_CIDR_LAN> --confirmar
   kubectl -n kube-system get svc traefik
   ```
   > [!TIP]
   > **Contingencia si la red universitaria bloquea ARP/L2 de MetalLB:**
   > `svc/traefik` expone NodePorts directos en `catalog-server-1` (`80:30367/TCP` y `443:32711/TCP`), por lo que siempre se puede acceder por `https://catalog.lab.test:32711/` apuntando `catalog.lab.test` a `<NUEVA_IP_SERVIDOR>`.
6. **Verificar el certificado público CA y HTTPS:**
   - Los certificados `lab-ca`, `catalog-tls` y `catalog-demo-tls` están emitidos para el nombre DNS `catalog.lab.test` (no dependen de la IP), por lo que **siguen siendo 100% válidos sin reemitirlos**:
   ```bash
   kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' | base64 -d > /tmp/lab-ca.crt
   chmod 0644 /tmp/lab-ca.crt
   curl -sS -D - --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:443:<NUEVA_LAB_VIP>" https://catalog.lab.test/
   ```

---

## 4. Incorporación Automatizada del Tercer Nodo de Daniela (`Bloque 10` — Viernes 27 de Noviembre)

> [!NOTE]
> **Estado real de las herramientas antes del viernes 27:** El paquete `results/paquete-daniela-usb/` (`164M`, `12/12` archivos verificados con `sha256sum -c`) ya está generado en disco y sus scripts Linux están validados (`bash -n`), mientras que los scripts PowerShell (`.ps1`) y `k3s-unir-agente-daniela.sh` están **implementados pero pendientes de probar en la laptop Windows 11 / WSL2 de Daniela**. La auditoría estructural comprobó ausencia de claves privadas en `lab-ca.crt` y de archivos `.env`/`.netrc`/`.key` en las capas Docker, sin sustituir análisis binario profundo.

1. **En `catalog-server-1` (Edgar), copiar `results/paquete-daniela-usb/` a la memoria USB y exportar aparte el token de agente (0600, sin imprimirlo en pantalla):**
   ```bash
   sudo bash scripts/k3s-bloque10.sh token-servidor /media/$USER/<USB>/agent-token
   ```
2. **En Windows 11 de Daniela (PowerShell como Administrador):**
   ```powershell
   # 1. Diagnóstico en solo lectura
   .\windows\Preparar-WSL-Daniela.ps1 -IpServidor "<IP_SERVIDOR_EDGAR>"
   # 2. Configurar networkingMode=mirrored y reglas de firewall K3s (10250/TCP, 8472/UDP, ICMPv4)
   .\windows\Preparar-WSL-Daniela.ps1 -Aplicar -MemoriaGB 4 -IpServidor "<IP_SERVIDOR_EDGAR>"
   wsl --shutdown
   ```
3. **En Ubuntu 24.04.5 LTS WSL2 de Daniela:**
   ```bash
   # Instalar token con modo 0600 y borrar inmediatamente la copia del USB
   sudo install -d -m 0700 /etc/rancher/k3s
   sudo install -m 0600 /mnt/<letra_usb>/agent-token /etc/rancher/k3s/agent-token
   rm -f /mnt/<letra_usb>/agent-token

   # Opcional si no hay Internet: instalar binario K3s pre-descargado del paquete USB
   # sudo install -m 0755 ./wsl2/k3s-v1.33.5+k3s1-amd64 /usr/local/bin/k3s

   # 1. Simulación preflight primero (no modifica nada):
   sudo bash ./wsl2/k3s-unir-agente-daniela.sh <IP_SERVIDOR_EDGAR> <IP_LAN_DANIELA>
   # 2. Instalación confirmada del agente:
   sudo bash ./wsl2/k3s-unir-agente-daniela.sh <IP_SERVIDOR_EDGAR> <IP_LAN_DANIELA> --confirmar

   # 3. Importar las imágenes locales verificadas de la aplicación (sin depender de Internet):
   sudo k3s ctr -n k8s.io images import ./wsl2/catalog-local-images.tar
   ```
4. **En `catalog-server-1` (Edgar), importar imágenes locales en servidor y agente local, y verificar los 3 nodos y la malla sin privilegios (`DNS` + `TCP` + `HTTP`):**
   ```bash
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   bash scripts/k3s-importar-imagenes-locales.sh servidor
   bash scripts/k3s-importar-imagenes-locales.sh agente edgar@<IP_K3S_AGENT_EDGAR>
   bash scripts/k3s-importar-imagenes-locales.sh estado
   bash scripts/k3s-bloque10.sh verificar
   ```

---

## 5. Despliegue Distribuido de 3 Réplicas y Evidencias (`Bloques 11 a 14` — Viernes 27 de Noviembre)

Con los 3 nodos (`catalog-server-1`, `k3s-agent-edgar` y `catalog-agent-daniela`) en estado `Ready` y previa autorización:

```bash
export KUBECONFIG="$HOME/.kube/catalog-dev"

# 1. Precomprobación de 3 nodos, secretos, CRDs, aislamiento Flux y capacidad por nodo
bash scripts/k3s-bloque11.sh precheck

# 2. Desplegar capa de datos de 3 réplicas (Galera + MaxScale, MongoDB RS, Redis HA + Sentinel, RabbitMQ)
bash scripts/k3s-bloque11.sh datos --confirmar

# 3. Retirar únicamente el Ingress de catalog-demo (con respaldo automático) y desplegar aplicación (overlay lab-local)
bash scripts/k3s-bloque11.sh app --confirmar --retirar-demo

# 4. Precargar en los 3 nodos las imágenes de datos/operadores para garantizar arranque sin Internet el lunes 30
bash scripts/k3s-precargar-imagenes.sh estado
bash scripts/k3s-precargar-imagenes.sh ejecutar

# 5. Crear respaldo lógico verificado antes de ejecutar cualquier prueba de resiliencia (Bloque 13)
bash scripts/k3s-logical-backup.sh
bash scripts/k3s-resiliencia-bloque13.sh pod-api --respaldo-verificado --confirmar
bash scripts/k3s-resiliencia-bloque13.sh redis-failover --respaldo-verificado --confirmar

# 6. Recolectar automáticamente las evidencias textuales reales de 3 nodos (sin secretos)
bash tests/lan-k3s/capturar-evidencias-viernes.sh
```

### Lista de Capturas Reales Pendientes de Obtener el Viernes 27 (Ubuntu y Windows 11)

- **Desde Ubuntu (`sistemas` de Edgar) con `bash scripts/capturar-pantalla.sh <etiqueta> 5`:**
  1. `01-tres-nodos-ready`: salida de `kubectl get nodes -o wide` y `kubectl top nodes` con los 3 nodos `Ready`.
  2. `02-pods-3nodos`: salida de `kubectl -n catalog get pods -o wide` con Galera, MongoDB, Redis, RabbitMQ, `web` y `api` distribuidos en las 3 máquinas.
  3. `03-flux-gitops`: salida de `flux get sources git -A` y `flux get kustomizations -A`.
  4. `04-failover-bloque13`: resultado real de `scripts/k3s-resiliencia-bloque13.sh`.
- **Desde Windows 11 de Daniela con `.\windows\Capturar-Pantalla.ps1 -Etiqueta "<etiqueta>" -RetardoSegundos 5`:**
  1. `05-navegador-https-daniela`: navegador en Windows 11 abriendo `https://catalog.lab.test/` con certificado TLS válido (`lab-ca.crt` importado en `Cert:\CurrentUser\Root`).
  2. `06-powershell-probar-catalogo`: salida en PowerShell de:
     ```powershell
     .\windows\Probar-Catalogo.ps1 -Prueba api -Direccion "<LAB_VIP>" -Certificado .\windows\lab-ca.crt
     .\windows\Probar-Catalogo.ps1 -Prueba rendimiento -Direccion "<LAB_VIP>" -Certificado .\windows\lab-ca.crt -Muestras 20
     ```
     *(Si en la universidad se bloquea ARP/L2 de MetalLB, añadir `-Direccion "<IP_SERVIDOR_EDGAR>" -Puerto 32711`).*

---

## 6. Verificación de Arranque el Lunes 30 y Orden Recomendado para la Presentación

Al encender los equipos el lunes 30 (y tras adaptar las IPs con la Sección 3 o [PLAN-RECUPERACION-PRESENTACION.md](PLAN-RECUPERACION-PRESENTACION.md) si cambió la subred DHCP), ejecutar:

```bash
export KUBECONFIG="$HOME/.kube/catalog-dev"
bash scripts/k3s-arranque-verificacion.sh
```

Cuando la tabla indique **`ARRANQUE: OK`**, seguir este orden de presentación:

1. **Topología del Clúster K3s (3 Nodos en 2 Laptops):** Mostrar `kubectl get nodes -o wide` con `catalog-server-1`, `k3s-agent-edgar` y `catalog-agent-daniela` en estado `Ready`.
2. **Infraestructura de Red y Seguridad TLS:** Mostrar `MetalLB` (`IPAddressPool/lab`), `Traefik` (`EXTERNAL-IP`) y la jerarquía `ClusterIssuer/lab-ca-issuer` de `cert-manager`.
3. **Mejora Voluntaria — Fase 5 GitOps con FluxCD (`v2.5.1`):**
   - Mostrar `flux check` y los 4 controladores en `flux-system` consumiendo solo `~56 MiB` de RAM en `catalog-server-1`.
   - Mostrar la demostración en vivo `v1 → v2 → rollback v1` en `catalog-gitops-demo` con `flux get sources git`, `flux get kustomizations` y el historial de commits en Gitea.
4. **Capa de Datos Distribuida y Colas Asíncronas:**
   - Mostrar MariaDB Galera (3 pods + MaxScale), MongoDB ReplicaSet (3 pods), Redis HA + Sentinel (3 pods) y RabbitMQ Cluster (3 pods) distribuidos entre las máquinas.
   - Ejecutar `bash scripts/k3s-review-test.sh` demostrando publicación asíncrona AMQP (`HTTP 202 Accepted`) e idempotencia en MongoDB.
5. **Acceso Cliente HTTPS desde Windows 11 de Daniela:**
   - En la laptop de Daniela, ejecutar `.\scripts\windows\Probar-Catalogo.ps1 -Prueba api -Direccion "<LAB_VIP>" -Certificado .\lab-ca.crt` con validación TLS real (sin `-SkipCertificateCheck`).
6. **Alta Disponibilidad y Recuperación ante Fallos (Failover):**
   - Ejecutar `bash scripts/k3s-pod-failover-test.sh` eliminando un pod mientras se envían sondas HTTPS continuas, demostrando `0` caídas de servicio gracias al balanceo inter-nodo por Flannel VXLAN.

---

## 7. Errores Frecuentes en Red Universitaria y Soluciones Inmediatas

| Síntoma | Causa Probable | Solución Inmediata |
|---|---|---|
| `ping` falla entre laptop de Edgar y laptop de Daniela | Wi-Fi universitario con **AP Isolation** o Firewall de Windows en perfil `Public` | Conectar ambas laptops a un router/hotspot local sin aislamiento o permitir ICMP/puertos `6443/TCP`, `10250/TCP`, `8472/UDP` en Windows Firewall. |
| `catalog-agent-daniela` se une como `Ready`, pero pods en Daniela no alcanzan pods en Edgar | Puerto `8472/UDP` (Flannel VXLAN) bloqueado por Windows Firewall o NAT de WSL2 | Verificar `.wslconfig` (`networkingMode=mirrored` en Windows 11 23H2+) y abrir `8472/UDP` entrante/saliente en Windows Firewall. |
| La `LAB_VIP` de MetalLB no responde desde Windows de Daniela | El switch/router universitario filtra anuncios ARP L2 gratuitos | Usar el NodePort HTTPS de Traefik en la IP de `catalog-server-1` (`https://catalog.lab.test:32711/`) o acceder desde dentro de la subred del puente. |
| Tras reiniciar `/tmp/lab-ca.crt` no existe | `/tmp` se limpia en cada arranque de Ubuntu | Regenerar en 1 segundo: `kubectl -n cert-manager get secret lab-ca-key-pair -o jsonpath='{.data.tls\.crt}' \| base64 -d > /tmp/lab-ca.crt`. |

---

## 8. Procedimiento de Apagado Seguro al Terminar la Demostración

1. Recolectar primero todas las evidencias finales:
   ```bash
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   bash tests/lan-k3s/recolectar-evidencias.sh
   ```
2. En WSL2 de Daniela (`catalog-agent-daniela`):
   ```bash
   sudo systemctl stop k3s-agent
   ```
3. En la segunda VM de Edgar (`k3s-agent-edgar`):
   ```bash
   sudo systemctl stop k3s-agent
   sudo poweroff
   ```
4. En la VM principal de Edgar (`catalog-server-1` / `sistemas`):
   - Verificar que `git status` esté resguardado y que las bitácoras privadas estén actualizadas, y apagar ordenadamente:
   ```bash
   sudo systemctl stop k3s
   sudo poweroff
   ```
