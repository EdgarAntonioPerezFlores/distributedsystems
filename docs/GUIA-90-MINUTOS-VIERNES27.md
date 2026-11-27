# Guía Única Ejecutable de 90 Minutos — Viernes 27/11/2026 y Presentación Lunes 30/11/2026

> [!IMPORTANT]
> **Guía única y autocontenida:** contiene el orden exacto, en qué máquina ejecutar cada comando, criterios `PASS`/`FAIL`, alternativas de red universitaria, procedimientos de recuperación, reanudación tras reiniciar Ubuntu y cierre documental completo el mismo viernes.
> - **Red universitaria desconocida hoy:** prohibido asumir `192.168.1.x` o máscaras `/24`; medir siempre primero la IP y CIDR reales (`/16`–`/24`).
> - **Seguridad:** ninguna prueba destructiva (`drain` o eliminación de pods) se ejecuta sin respaldo lógico verificado y autorización explícita. Ninguna simulación sustituye pruebas presenciales (`PENDIENTE` hasta medir).

---

## SECCIÓN 0 · Cómo Encender y Reanudar Exactamente tras Reiniciar Windows / Ubuntu

Aplicar este orden cada vez que se encienda la laptop de Edgar (viernes 27/11 y lunes 30/11):

1. **[Windows Anfitrión — Edgar]** Cerrar aplicaciones pesadas y comprobar en PowerShell $\ge 7.0\text{ GiB}$ de RAM física libre antes de abrir VirtualBox (suelo absoluto $\ge 4.0\text{ GiB}$ libres con ambas VMs activas):
   ```powershell
   Get-CimInstance Win32_OperatingSystem | Select-Object @{N='LibreGiB';E={[math]::Round($_.FreePhysicalMemory/1MB,2)}}, @{N='TotalGiB';E={[math]::Round($_.TotalVisibleMemorySize/1MB,2)}}
   ```
   - **PASS:** `LibreGiB >= 7.0`.
2. **[VirtualBox — Edgar]** Iniciar **primero únicamente la VM `sistemas` (`catalog-server-1`, `15 GiB` RAM)** y esperar el arranque completo de Ubuntu.
3. **[Ubuntu `sistemas` — Edgar]** Ubicarse en la raíz del repositorio `checkout-k3s`, exportar entorno y verificar coexistencia con Docker Compose:
   ```bash
   REPO_ROOT="$(git rev-parse --show-toplevel)" && cd "$REPO_ROOT"
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   export PATH="$HOME/.local/bin:$PATH"
   docker ps --format '{{.Names}}' | wc -l
   docker ps -a --filter "name=galera" --format 'table {{.Names}}\t{{.Status}}'
   systemctl is-active k3s
   ```
   - **PASS:** `27` contenedores `Up`, los `3` contenedores originales `galera1..3` en `Exited` (jamás iniciarlos) y `k3s` en `active`.
4. **[Windows + VirtualBox — Edgar]** Confirmar $\ge 6.5\text{ GiB}$ libres en Windows y encender la segunda VM **`k3s-agent-edgar` (`2 GiB` RAM, `1 vCPU`)**. Verificar que Windows conserve $\ge 4.0\text{ GiB}$ libres.
5. **[Ubuntu `sistemas` — Edgar]** Detectar red activa y estado inicial:
   ```bash
   bash scripts/k3s-actualizar-ip-lan.sh detectar
   bash scripts/k3s-arranque-verificacion.sh
   ```
   - **Criterio:** al llegar a la universidad `IP servidor != IP registrada` dará `FAIL` esperado y se adapta en `00–10 min`; en la misma red ya adaptada debe devolver **`ARRANQUE: OK`**.

---

## MINUTOS 00–10 · Diagnóstico de Red Universitaria, Adaptación Segura y Apertura de Sesión

### Paso 1.1 · Medir IP, máscara CIDR y gateway en ambas computadoras
- **[Ubuntu `sistemas` — Edgar]:**
  ```bash
  bash scripts/k3s-actualizar-ip-lan.sh detectar
  ip -4 route show default
  ```
  *Registrar:* `<IFACE_SRV>` (ej. `enp0s9`), `<IP_SRV_UNI>` y `<CIDR_UNI>` (ej. `10.x.y.0/22` o `172.x.y.0/20`).
- **[VM `k3s-agent-edgar` — Edgar]:** `ip -4 -brief addr show up` (*registrar* `<IFACE_AGENTE_EDGAR>` e `<IP_AGENTE_EDGAR_UNI>`).
- **[Windows 11 PowerShell Admin — Daniela]** (copiar de la USB `paquete-daniela-usb` a `C:\LabK3s\paquete-daniela-usb`):
  ```powershell
  cd C:\LabK3s\paquete-daniela-usb
  .\windows\Diagnostico-Daniela.ps1
  ```
- **[Ubuntu 24.04 WSL2 — Daniela]:**
  ```bash
  cd /mnt/c/LabK3s/paquete-daniela-usb
  sha256sum -c SHA256SUMS
  bash ./wsl2/diagnostico-daniela.sh
  ```
  - **PASS (`P-13`):** `13/13 OK` en `SHA256SUMS`, Windows con $\ge 4\text{ GiB}$ libres, `systemd: running`, `cgroups v2` activo e `<IP_DANIELA_UNI>` dentro de `<CIDR_UNI>`.
  - **Recuperación si WSL2 está en modo NAT (`172.x` fuera de la LAN):** en PowerShell Admin de Daniela ejecutar `.\windows\Preparar-WSL-Daniela.ps1 -Aplicar`, luego `wsl --shutdown` y reabrir Ubuntu WSL2 (`networkingMode=mirrored`).

### Paso 1.2 · Probar conectividad entre computadoras y descartar *AP Isolation*
- **[Ubuntu 24.04 WSL2 — Daniela]:** `bash ./wsl2/probar-conectividad-lan.sh <IP_SRV_UNI> server`
- **[Ubuntu `sistemas` — Edgar]:** `bash tests/lan-k3s/probar-conectividad-lan.sh <IP_DANIELA_UNI> agent`
  - **PASS (`P-14`):** tráfico directo entre ambas IPs sin bloqueo entre clientes.
  - **ALTERNATIVA DE RED SI HAY *AP ISOLATION* EN WI-FI UNIVERSITARIO:** pasar ambas laptops a **(A)** router/hotspot Wi-Fi propio de laboratorio o **(B)** cable Ethernet / switch local, y volver a medir `<IP_SRV_UNI>` e `<IP_DANIELA_UNI>`.

### Paso 1.3 · Adaptar K3s y MetalLB a la red universitaria (conservando datos, secretos y PVCs)
1. **[Ubuntu `sistemas` — Edgar]** Actualizar servidor K3s y `KUBECONFIG` (primero simulación sin `--confirmar`, luego con `--confirmar`):
   ```bash
   sudo bash scripts/k3s-actualizar-ip-lan.sh server <IFACE_SRV> catalog-server-1
   sudo bash scripts/k3s-actualizar-ip-lan.sh server <IFACE_SRV> catalog-server-1 --confirmar
   sudo systemctl restart k3s
   bash scripts/k3s-actualizar-ip-lan.sh kubeconfig <IP_SRV_UNI> default --confirmar
   kubectl get nodes -o wide
   ```
2. **[VM `k3s-agent-edgar` — Edgar]** Actualizar `server: "https://<IP_SRV_UNI>:6443"` y `node-ip: "<IP_AGENTE_EDGAR_UNI>"` en `/etc/rancher/k3s/config.yaml` (o con `k3s-actualizar-ip-lan.sh agent <IFACE_AGENTE_EDGAR> <IP_SRV_UNI> k3s-agent-edgar --confirmar`) y ejecutar `sudo systemctl restart k3s-agent`.
3. **[Ubuntu `sistemas` — Edgar]** Elegir una `<VIP_UNI>` libre verificada con `ping` dentro de `<CIDR_UNI>` y aplicarla a MetalLB:
   ```bash
   ping -c 2 -W 1 <VIP_UNI> || echo "Candidata VIP libre"
   bash scripts/k3s-actualizar-ip-lan.sh vip <VIP_UNI> <CIDR_UNI> --confirmar
   bash scripts/k3s-arranque-verificacion.sh
   ```
   - **PASS:** `2/2 Ready` con IPs universitarias y `ARRANQUE: OK` (o `WARN` si la red bloquea ARP L2 de MetalLB pero `NodePort 32711` responde `HTTP 200` con TLS real).
   - **ALTERNATIVA `NodePort 32711`:** si `<VIP_UNI>:443` no responde en la red universitaria, usar `<IP_SRV_UNI>` con puerto `32711` (`https://catalog.lab.test:32711`, verificado con `lab-ca.crt`).
4. **[Ubuntu `sistemas` — Edgar]** Iniciar sesión única de evidencias:
   ```bash
   bash scripts/k3s-viernes-evidencias-git.sh iniciar
   ```

---

## MINUTOS 10–25 · Incorporar Laptop de Daniela y Comprobar `3/3 Ready` (Bloque 10)

1. **[Ubuntu `sistemas` — Edgar]:** `sudo bash scripts/k3s-bloque10.sh token-servidor /ruta/usb/agent-token.txt`
2. **[Ubuntu 24.04 WSL2 — Daniela]** Instalar token en `/etc/rancher/k3s/agent-token` (`0600`), **borrarlo de la USB** y unir `catalog-agent-daniela` (offline desde `wsl2/`):
   ```bash
   cd /mnt/c/LabK3s/paquete-daniela-usb
   sudo install -D -m 0600 /mnt/d/agent-token.txt /etc/rancher/k3s/agent-token
   rm -f /mnt/d/agent-token.txt
   sudo bash ./wsl2/k3s-unir-agente-daniela.sh <IP_SRV_UNI> <IP_DANIELA_UNI>
   sudo bash ./wsl2/k3s-unir-agente-daniela.sh <IP_SRV_UNI> <IP_DANIELA_UNI> --confirmar
   ```
3. **[Ubuntu `sistemas` — Edgar]:**
   ```bash
   bash scripts/k3s-bloque10.sh verificar
   bash scripts/capturar-pantalla.sh 01-tres-nodos-ready 2 --opcional
   ```
4. **[Windows 11 PowerShell — Daniela]:** `.\windows\Capturar-Pantalla.ps1 -Etiqueta "01-nodo-daniela-ready" -RetardoSegundos 3`
   - **PASS (`P-15`):** `3/3 Ready` (`catalog-server-1`, `k3s-agent-edgar`, `catalog-agent-daniela`) y `RESULTADO: PASS` en los 6 pares.
   - **Recuperación firewall Daniela:** en PowerShell Admin `New-NetFirewallRule -DisplayName "K3s-LAN-UDP8472" -Direction Inbound -Protocol UDP -LocalPort 8472 -Action Allow` y TCP `10250`.

---

## MINUTOS 25–45 · Imágenes Offline y Despliegue Distribuido de 3 Réplicas (Bloques 11 y 12)

1. **Importar `catalog-local-images.tar` en `containerd` (`k8s.io`) de los 3 nodos:**
   - **[Ubuntu `sistemas` — Edgar]:**
     ```bash
     sudo bash scripts/k3s-importar-imagenes-locales.sh servidor
     scp results/paquete-daniela-usb/wsl2/catalog-local-images.tar edgar@<IP_AGENTE_EDGAR_UNI>:/tmp/
     ssh edgar@<IP_AGENTE_EDGAR_UNI> 'sudo k3s ctr -n k8s.io images import /tmp/catalog-local-images.tar && rm -f /tmp/catalog-local-images.tar'
     ```
   - **[Ubuntu 24.04 WSL2 — Daniela]:** `sudo k3s ctr -n k8s.io images import /mnt/c/LabK3s/paquete-daniela-usb/wsl2/catalog-local-images.tar`
2. **[Ubuntu `sistemas` — Edgar]** Ejecutar `precheck` y desplegar vigilando memoria:
   ```bash
   bash scripts/k3s-bloque11.sh precheck
   bash scripts/k3s-bloque11.sh datos --confirmar
   kubectl top nodes
   bash scripts/k3s-bloque11.sh app --confirmar --retirar-demo
   ```
   - **PASS (`P-16..P-20`):** Galera `3/3` (`wsrep_cluster_size=3`) + MaxScale `2/2`, MongoDB `reviews-0..2` (`Running`), Redis+Sentinel `cache-node-0..2` (`2/2`), RabbitMQ `broker-server-0..2` (`AllReplicasReady=True`), `web/api` `3/3`, `worker` `2/2`, `catalog-seed-v1` `Complete`, y `/`, `/api/healthz`, `/api/readyz`, `/api/health/deep` en `HTTP 200` con TLS real.
   - **Protección de RAM:** si `k3s-agent-edgar` (`2 GiB`) rebasa `85%` de RAM o entra en `MemoryPressure`, pausar cargas adicionales y revisar `kubectl top pods -A --sort-by=memory`.

---

## MINUTOS 45–60 · Validación Funcional HTTPS, FluxCD y Pruebas desde Windows de Daniela

1. **[Ubuntu `sistemas` — Edgar]:**
   ```bash
   bash scripts/k3s-bloque11.sh estado
   bash scripts/k3s-review-test.sh
   flux check && flux get all -A
   bash scripts/capturar-pantalla.sh 02-catalogo-y-bases-3nodos 2 --opcional
   ```
   - **PASS (`P-20`):** `202 dos veces; una reseña visible (...)` y `✔ all checks passed` en FluxCD.
2. **[Windows 11 PowerShell — Daniela]** (`<ENDPOINT>` = `<VIP_UNI>`, o `<IP_SRV_UNI>` con `-Puerto 32711` si aplica contingencia NodePort verificada):
   ```powershell
   cd C:\LabK3s\paquete-daniela-usb
   .\windows\Probar-Catalogo.ps1 -Prueba frontend -Direccion <ENDPOINT> -Certificado .\windows\lab-ca.crt -Salida .\evidencias-daniela\resultados
   .\windows\Probar-Catalogo.ps1 -Prueba api -Direccion <ENDPOINT> -Certificado .\windows\lab-ca.crt -Salida .\evidencias-daniela\resultados
   .\windows\Probar-Catalogo.ps1 -Prueba rendimiento -Direccion <ENDPOINT> -Certificado .\windows\lab-ca.crt -Muestras 30 -Intervalo 1 -Salida .\evidencias-daniela\resultados
   .\windows\Capturar-Pantalla.ps1 -Etiqueta "16-catalogo-windows-daniela" -RetardoSegundos 3
   ```
   - **PASS (`P-21`):** `0` fallos en `mediciones.csv`, respuestas `HTTP 200` con TLS verificado y PNG en `.\evidencias-daniela\capturas\`.

---

## MINUTOS 60–75 · Respaldo Lógico y Resiliencia / Failover Real (Bloque 13)

1. **[Ubuntu `sistemas` — Edgar]** Respaldo lógico obligatorio y `precheck`:
   ```bash
   bash scripts/k3s-logical-backup.sh
   bash scripts/k3s-resiliencia-bloque13.sh precheck
   ```
2. **[Ubuntu `sistemas` — Edgar]** Con autorización explícita, ejecutar los 6 escenarios (`--autorizar-drain` audita `emptyDir` y controladores antes de `drain`):
   ```bash
   bash scripts/k3s-resiliencia-bloque13.sh todos --respaldo-verificado --confirmar --autorizar-drain
   bash scripts/capturar-pantalla.sh 14-failover-6-escenarios 2 --opcional
   ```
   - **PASS (`P-22`):** `RESULTADO <esc>: PASS` en los 6 escenarios (`rc=0`) y los 3 nodos `Ready` + `schedulable`.
   - **Recuperación manual si algún nodo queda en `SchedulingDisabled`:** `kubectl uncordon k3s-agent-edgar && kubectl get nodes -o wide`.

---

## MINUTOS 75–90 · Importar Evidencias de Daniela, Revisar PNG, Actualizar Matriz y Publicar en `origin/main`

1. **Copiar `C:\LabK3s\paquete-daniela-usb\evidencias-daniela` a la USB** y montarla en `sistemas` (Edgar).
2. **[Ubuntu `sistemas` — Edgar]** Importar capturas y CSV de Windows y cerrar sesión (`finalizar`):
   ```bash
   bash scripts/k3s-viernes-evidencias-git.sh importar-windows /ruta/usb/evidencias-daniela
   bash scripts/k3s-viernes-evidencias-git.sh finalizar
   ```
   - **Revisión manual obligatoria de PNG:** inspeccionar visualmente cada PNG listado y verificar ausencia de secretos/chats privados.
3. **[Ubuntu `sistemas` — Edgar]** Actualizar `P-13..P-23` en `docs/MATRIZ-PRUEBAS-PRESENCIALES.md` y conclusiones en `docs/AVANCES-IMPLEMENTACION-K3S.md` y `docs/CHECKLIST-PREPARACION-K3S.md` (`0` redacción pendiente para el lunes).
4. **[Ubuntu `sistemas` — Edgar]** Preparar rutas explícitas, revisar la lista staged, crear commit y publicar con confirmación explícita en `origin/main`:
   ```bash
   bash scripts/k3s-viernes-evidencias-git.sh preparar docs/evidencias docs/MATRIZ-PRUEBAS-PRESENCIALES.md docs/AVANCES-IMPLEMENTACION-K3S.md docs/CHECKLIST-PREPARACION-K3S.md README.md
   bash scripts/k3s-viernes-evidencias-git.sh commit -m "docs(evidencias): registrar pruebas reales de 3 nodos y cierre presencial" --png-revisados --aprobar-ejemplos
   bash scripts/k3s-viernes-evidencias-git.sh push --aprobar-ejemplos --confirmar
   ```

---

## LUNES 30/11/2026 · Solo Verificación de Arranque y Presentación Presencial

1. Encender siguiendo la **Sección 0** (y aplicar **Paso 1.3** solo si cambió la IP por DHCP en el aula).
2. Verificar antes de presentar:
   ```bash
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   bash scripts/k3s-arranque-verificacion.sh
   kubectl get nodes -o wide && kubectl -n catalog get pods -o wide && flux get all -A
   ```

---

## APAGADO SEGURO DE LAS MÁQUINAS (Agentes Primero, Servidor al Final)

1. **(Si la laptop de Daniela está unida):** en WSL2 de Daniela ejecutar `sudo systemctl stop k3s-agent`.
2. **[VM `k3s-agent-edgar` — Edgar]:** `sudo systemctl stop k3s-agent && sudo poweroff`
3. **[Ubuntu `sistemas` (`catalog-server-1`) — Edgar]:** `sync && sudo systemctl stop k3s && sudo poweroff`
4. Esperar a que VirtualBox muestre ambas VMs en **Apagada (`Powered Off`)** antes de apagar Windows.
