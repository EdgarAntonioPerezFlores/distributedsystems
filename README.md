# Parcial 3: migración a K3s

**Alcance vigente · Entrega: 30 de noviembre de 2026.** Despliegue declarativo con Terraform, Helm y Kustomize ([`docs/DESPLIEGUE-DIRECTO.md`](docs/DESPLIEGUE-DIRECTO.md)), más **reincorporación voluntaria de GitOps con FluxCD `v2.5.1`** ([`docs/GITOPS-FLUXCD.md`](docs/GITOPS-FLUXCD.md); el profesor indicó el 23/11/2026 que la Fase 5 no era obligatoria). Guía presencial: [`docs/GUIA-EJECUCION-UNIVERSIDAD-30NOV.md`](docs/GUIA-EJECUCION-UNIVERSIDAD-30NOV.md) · Recuperación y cambio de red: [`docs/PLAN-RECUPERACION-PRESENTACION.md`](docs/PLAN-RECUPERACION-PRESENTACION.md) · Matriz de pruebas: [`docs/MATRIZ-PRUEBAS-PRESENCIALES.md`](docs/MATRIZ-PRUEBAS-PRESENCIALES.md).

[Avances de implementación y auditoría de componentes](docs/AVANCES-IMPLEMENTACION-K3S.md) · [Plan operativo de pruebas LAN presenciales](docs/PLAN-PRUEBAS-LAN-K3S.md) · [Lista de verificación y control de calidad](docs/CHECKLIST-PREPARACION-K3S.md) · [Auditoría LAN y presupuesto de memoria](docs/AUDITORIA-LAN-K3S.md).

[Estado y resultados del parcial 3](docs/ESTADO-PARCIAL-3.md) · [Implementación e instalación](docs/MIGRACION-K3S.md) · [Plan del profesor](PLATFORM-MIGRATION-PLAN.md) · [Versión del segundo parcial](https://github.com/EdgarAntonioPerezFlores/distributedsystems/tree/segundo-parcial).

[Guía del cliente Windows de Daniela](docs/WINDOWS-CLIENTE-DANIELA.md) · [Creación supervisada del agente de Edgar](docs/SEGUNDA-VM-EDGAR.md) · [Ensayo aislado de recuperación de Galera](docs/GALERA-RECUPERACION-AISLADA.md).

[Diagnóstico de Ubuntu](docs/DIAGNOSTICO-2026-11-21.md) · [Pruebas desde Windows](docs/PRUEBAS-WINDOWS-POWERSHELL.md) · [Guía de evidencias](docs/GUIA-EVIDENCIAS.md) · [Recuperación real de Compose](docs/RECUPERACION-COMPOSE-2026-11-21.md) · [Presupuesto de capacidad K3s](docs/CAPACIDAD-K3S.md).

## Arquitectura K3s y Estado Real de los Nodos (Entrega: 30 de noviembre de 2026)

La arquitectura de migración emplea **un servidor K3s y dos agentes K3s** distribuidos entre dos computadoras físicas, con despliegue directo mediante **Terraform, Helm y Kustomize** (sin Flux CD):

| Nodo K3s | Equipo Físico / Entorno | Recursos Asignados | Rol K3s | Estado Actual Verificado |
|---|---|---|---|---|
| **`catalog-server-1`** | Laptop Edgar · VM VirtualBox `sistemas` (Ubuntu 26.04.1 LTS) | 4 vCPU, 16 GiB RAM, 121 GiB libres | **K3s Server (Plano de Control)** | VM activa y estable; K3s `v1.33.5+k3s1` `Ready` |
| **`k3s-agent-edgar`** | Laptop Edgar · VM VirtualBox `k3s-agent-edgar` (Ubuntu Server 26.04.1 LTS en `D:`) | 1 vCPU, 2 GiB RAM, 16 GB VDI (~8.4 GiB libres) | **K3s Agent 1 (Worker local)** | VM activa; K3s Agent `v1.33.5+k3s1` `Ready` |
| **`catalog-agent-daniela`** | Laptop Daniela · Windows 11 con Ubuntu 24.04.5 LTS en WSL2 | 7.4 GiB visibles en WSL2, ~43 GB libres | **K3s Agent 2 (Worker remoto)** | Entorno WSL2 diagnosticado; **pendiente de integración en sesión presencial** |

> **Limitación arquitectónica documentada:** Esta topología (1 K3s Server + 2 K3s Agents) permite ejecutar nodos con `machine-id`, red y kubelets independientes respetando el suelo de seguridad de $\ge 4\text{ GiB}$ de RAM física disponible en Windows. Al existir un único servidor de plano de control, **no hay alta disponibilidad del plano de control (quórum etcd de 3 servidores)**. El perfil original de tres servidores con etcd embebido se conserva por separado en `infra/terraform/` como referencia académica.

### Clasificación del Estado del Proyecto

| Categoría | Componentes y Alcance | Estado |
|---|---|---|
| **Entorno Original Protegido** | Docker Compose en `/home/ed/distributedsystems` (`27` contenedores activos `Up`; `3` nodos Galera detenidos intencionalmente `Exited` con `seqno: 186` y 8 respaldos SHA-256 verificados con `scripts/galera-verificar-respaldos.sh`). | **PROBADO (PASS — Intacto)** |
| **Código, Imágenes, Manifiestos e IaC** | Imágenes no-root construidas localmente (`catalog-api:local-verify` `1000:1000` y `catalog-web:local-verify` `101:101`), pruebas unitarias `events.test.mjs` con `amqplib` real (`2/2 pass`), `nginx -t` OK, Terraform (`infra/terraform-lan/` e `infra/terraform/`), 9 objetivos Kustomize (incluido `deploy/overlays/lab-local` sin Internet) y workflows `.github/workflows/` validados localmente (ejecución remota en GitHub/GHCR **pendiente**). | **PROBADO LOCALMENTE / VALIDADO** |
| **Etapa 1: Clúster Local (2 VMs de Edgar)** | `catalog-server-1` (`192.168.1.88`) y `k3s-agent-edgar` (`192.168.1.91`) en `Ready` (`v1.33.5+k3s1`); `MetalLB v0.14.9` (VIP `192.168.1.50`), `cert-manager v1.17.2` (`lab-ca-issuer`), `Traefik 34.4.1` (`HTTPS 200` por VIP y por `NodePort 32711`), malla sin privilegios `DNS+TCP+HTTP` (`PASS`), operadores (`MariaDB v0.38.1`, `MongoDB v0.13.0`, `RabbitMQ v2.12.1`), `FluxCD v2.5.1` (`4/4` controladores + ciclo GitOps local `v1→v2→v1` `PASS`), failover de pod (`15/15 HTTP 200`) y persistencia PVC `local-path` (`PASS`). | **PROBADO (PASS — Bloques 1 a 9 + FluxCD Local)** |
| **Etapa 2: Integración Presencial (Viernes 27 y Lunes 30-Nov)** | Scripts e insumos implementados (`k3s-unir-agente-daniela.sh`, `k3s-bloque10.sh`, `k3s-bloque11.sh`, `k3s-resiliencia-bloque13.sh`, `capturar-evidencias-viernes.sh`, paquete USB offline `results/paquete-daniela-usb/` y scripts PowerShell `Preparar-WSL-Daniela.ps1`, `Probar-Catalogo.ps1`, `Capturar-Pantalla.ps1`). Unión física de `catalog-agent-daniela`, despliegue real de las 3 réplicas de datos/aplicación, pruebas en Windows 11 y resiliencia en 3 nodos pendientes de la laptop de Daniela. | **IMPLEMENTADO Y VALIDADO / PRUEBA REAL PENDIENTE** |
| **Wazuh Central (Fase 7)** | Script `scripts/k3s-wazuh.sh` y `deploy/platform/wazuh/agent.yaml` preparados; despliegue central aplazado por requerir 8–12 GiB de RAM adicionales. | **Documentado / Aplazado por RAM** |

### Procedimiento de Ejecución por Etapas

#### Etapa 1: Despliegue en las Dos VMs de Edgar (`sistemas` + `k3s-agent-edgar` — Servicios compatibles con 2 nodos)

> **Importante:** En esta etapa **no se despliegan** los clústeres de datos ni las aplicaciones que declaran 3 réplicas con antiafinidad obligatoria (`deploy/direct`, `redis`, `deploy/platform/queues`, `deploy/overlays/dev`), ya que requieren 3 nodos `Ready`.

1. **Verificar respaldos de Galera y diagnosticar el servidor `sistemas` (desde la raíz del repositorio):**
   ```bash
   REPO_ROOT="$(pwd)"
   bash "$REPO_ROOT/scripts/galera-verificar-respaldos.sh"
   bash "$REPO_ROOT/tests/lan-k3s/diagnostico-edgar.sh"
   ```
2. **Con `k3s-agent-edgar` encendida bajo vigilancia de memoria en Windows (`Vigilar-MemoriaVM.ps1`), comprobar conectividad entre ambas VMs:**
   ```bash
   bash "$REPO_ROOT/tests/lan-k3s/probar-conectividad-lan.sh" <IP_AGENTE_EDGAR> agent
   ```
3. **Aprovisionar K3s en las 2 VMs con Terraform LAN en un directorio de estado privado y regresar al repositorio:**
   ```bash
   umask 077
   lab="$HOME/.local/state/catalog-lan-1s2a"
   mkdir -p -m 700 "$lab"
   cp "$REPO_ROOT"/infra/terraform-lan/{main.tf,install.sh,lab.tfvars.example} "$lab/"
   cd "$lab"
   cp -n lab.tfvars.example lab.tfvars
   # Editar lab.tfvars definiendo únicamente los 2 nodos disponibles de Edgar
   terraform init -input=false
   terraform validate
   terraform plan -input=false -var-file=lab.tfvars -out=etapa1-2nodos.tfplan
   terraform apply -input=false etapa1-2nodos.tfplan
   cd "$REPO_ROOT"
   ```
4. **Copiar el `kubeconfig` privado y verificar los 2 nodos activos desde `$REPO_ROOT`:**
   ```bash
   mkdir -p -m 700 "$HOME/.kube"
   (umask 077; sudo cat /etc/rancher/k3s/k3s.yaml > "$HOME/.kube/catalog-dev")
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   EXPECTED_NODES=2 bash "$REPO_ROOT/tests/lan-k3s/verificar-cluster.sh"
   ```
5. **Desplegar únicamente los componentes compatibles con 2 nodos (Ingreso, CA TLS, Operadores y Demo de 1 réplica):**
   ```bash
   cd "$REPO_ROOT"
   bash scripts/k3s-helm.sh ingreso
   # Exportar LAB_VIP, etiquetar el nodo L2 (kubectl label node catalog-server-1 catalog-lan-l2=true)
   # y exportar CATALOG_WRITER_PASSWORD antes de ejecutar k3s-prepare.sh:
   bash scripts/k3s-prepare.sh
   bash scripts/k3s-helm.sh operadores-datos
   bash scripts/k3s-helm.sh colas
   kubectl apply -k deploy/overlays/demo
   kubectl -n catalog-demo rollout status deployment/demo-web --timeout=120s
   ```

#### Etapa 2: Integración Presencial del Tercer Nodo (`catalog-agent-daniela`) y Despliegue de Servicios de 3 Réplicas

Durante la sesión presencial con ambas laptops en la misma LAN ([protocolo detallado en `docs/PLAN-PRUEBAS-LAN-K3S.md`](docs/PLAN-PRUEBAS-LAN-K3S.md)):
1. Ejecutar `tests/lan-k3s/Diagnostico-Daniela.ps1` en Windows 11 y `bash tests/lan-k3s/diagnostico-daniela.sh` en Ubuntu WSL2, y comprobar conectividad con `tests/lan-k3s/probar-conectividad-lan.sh`.
2. Añadir el tercer nodo (`catalog-agent-daniela`) en `$HOME/.local/state/catalog-lan-1s2a/lab.tfvars`, ejecutar `terraform plan` y `terraform apply`, y regresar a `$REPO_ROOT`:
   ```bash
   cd "$HOME/.local/state/catalog-lan-1s2a"
   terraform plan -input=false -var-file=lab.tfvars -out=etapa2-3nodos.tfplan
   terraform apply -input=false etapa2-3nodos.tfplan
   cd "$REPO_ROOT"
   bash "$REPO_ROOT/tests/lan-k3s/verificar-cluster.sh"
   ```
3. **Con los 3 nodos `Ready`, desplegar los clústeres de datos de 3 réplicas (Galera, MongoDB, Redis, RabbitMQ) y la aplicación completa (`dev`):**
   ```bash
   cd "$REPO_ROOT"
   kubectl -n catalog-demo delete ingress demo-web --ignore-not-found
   kubectl apply -k deploy/direct
   bash scripts/k3s-helm.sh redis
   kubectl apply -k deploy/platform/queues
   kubectl -n catalog wait --for=condition=AllReplicasReady rabbitmqcluster/broker --timeout=300s
   kubectl apply -k deploy/overlays/dev
   kubectl -n catalog rollout status deployment/web --timeout=180s
   kubectl -n catalog rollout status deployment/api --timeout=180s
   kubectl -n catalog rollout status deployment/worker --timeout=180s
   ```
4. **Ejecutar pruebas funcionales, idempotencia AMQP, failover de pods, cliente Windows 11 y recolección de evidencias:**
   ```bash
   cd "$REPO_ROOT"
   export BASE_URL="https://catalog.lab.test"
   bash scripts/k3s-review-test.sh
   bash scripts/k3s-pod-failover-test.sh web
   bash tests/lan-k3s/recolectar-evidencias.sh
   ```
   Y en Windows 11 de Daniela importar `lab-ca.crt` según [`docs/WINDOWS-CLIENTE-DANIELA.md`](docs/WINDOWS-CLIENTE-DANIELA.md) y ejecutar `scripts/windows/Probar-Catalogo.ps1` (`frontend`, `api`, `rendimiento`, `recuperacion`).

La siguiente documentación corresponde al sistema Compose que sirve de referencia.

# Sistema distribuido de tres capas — laboratorio VirtualBox

**Universidad:** Universidad del Caribe  
**Licenciatura:** Ingeniería en Datos e Inteligencia Organizacional  
**Asignatura:** Sistemas distribuidos

**Integrantes:**

- Edgar Antonio Perez Flores
- Ana Daniela Fernandes Altamirano

Proyecto académico basado en [tuxtter/distributedsystems](https://github.com/tuxtter/distributedsystems), con mejoras de MongoDB, Redis y acceso a Galera. El servidor corre en Ubuntu dentro de VirtualBox; el compañero genera tráfico desde otra computadora.

**Estado de entrega (24 de octubre de 2026):** los tres entregables base (**diagrama JPG, documentación Markdown y configuraciones/IaC**) están incorporados en `main`. Se verificaron 3 Galera, 3 MongoDB, quórum Redis Sentinel, balanceo web/API, replicación SQL, pruebas funcionales, carga local y recuperación de `web1`. **Nagios ya tiene tres capturas reales** (24 hosts UP → 23 UP/1 DOWN → 24 UP, 30 servicios OK). Quedan pendientes las pruebas de carga externa, failover completo y Chaos Engineering del plan ampliado; no son resultados que deban darse por hechos. Todo corre en una VM, no en producción. **[Consulta primero el resumen de entrega](docs/ENTREGA.md).**

## Empieza aquí

1. [Guía Ubuntu/VirtualBox y conexión del compañero](docs/GUIA-UBUNTU.md).
2. [Arquitectura y decisiones, con trazabilidad ToDo 2.1–2.3 y todo el punto 3](docs/ARQUITECTURA.md).
3. [Pruebas paso a paso: TEST-PLAN puntos 1–5](docs/PRUEBAS.md).
4. [Operación, backup y recuperación](docs/OPERACION.md).
5. [Resultados observados, con evidencias y pendientes](docs/RESULTADOS.md).
6. **[Resumen listo para la entrega y lo que falta](docs/ENTREGA.md).**

## Diagrama

![Diagrama de arquitectura del sistema distribuido](docs/arquitectura.jpg)

[Ver el JPG directamente](docs/arquitectura.jpg) · [Capturas reales de Nagios](docs/evidencias/README.md)


## Componentes

| Capa | Servicios |
|---|---|
| Entrada y presentación | Entry HTTP; HAProxy master/backup + Keepalived; 3 Nginx |
| Aplicación | HAProxy master/backup + Keepalived; 3 API Node.js |
| SQL | 2 HAProxy de base de datos; 3 Galera; checks HTTP de estado wsrep |
| Documentos | MongoDB replica set de 3 miembros; usuario de aplicación |
| Caché | Redis master + 2 réplicas; 3 Sentinel; caché desechable |
| Operación | Nagios; scripts de arranque, salud, backup y fallos |
| Pruebas | ab/Siege/JMeter desde cliente; Chaos Monkey local del repo |

## Arranque resumido

Solo con Docker Compose instalado y volúmenes nuevos; la guía explica instalación y red:

```bash
git clone https://github.com/EdgarAntonioPerezFlores/distributedsystems.git
cd distributedsystems
bash scripts/setup.sh
bash scripts/first-start.sh
bash scripts/runtime-validate.sh
```

Abrir `http://localhost` en Ubuntu o `http://IP_UBUNTU` desde el compañero. No compartir VIPs Docker como dirección remota.

**No usar `docker compose down -v` para reiniciar.** Para datos existentes y apagado completo seguir [el runbook](docs/OPERACION.md). No subir `.env`, claves o backups. Las credenciales se generan localmente.

## Prueba externa mínima

```bash
export BASE=http://IP_UBUNTU
python3 tests/functional.py "$BASE"
bash tests/load.sh "$BASE" 5 30
```

En pruebas de Galera usa `/api/products/cheapest?nocache=1` para no ocultar el fallo con caché. Para MongoDB prueba reseñas. Documentar tanto fallos como éxitos.

## Entregables

- Diagrama JPG y generador.
- Markdown de arquitectura, guía de red, operación y pruebas.
- `docker-compose.yml`, Dockerfiles, configuraciones HAProxy/Keepalived/MongoDB/Redis y cambios de API.
- Scripts de pruebas remotas, JMeter `.jmx`, fallos y evidencias.
- [Resumen de entrega](docs/ENTREGA.md) con referencias a las pruebas realizadas y pendientes.
- [Galería de Nagios](docs/evidencias/README.md): tres PNG publicados y documentados.
- `docs/RESULTADOS.md`: confirmar nombres/recursos/mediciones de la VM antes de presentar la entrega.

## Limitación fundamental

Los contenedores permiten demostrar resiliencia frente a fallos individuales. Una VM y un entry proxy siguen siendo puntos únicos de fallo. Una caída del host interrumpe todo el servicio. Para HA de infraestructura se requieren hosts independientes; eso queda fuera de esta práctica local.

El README original se conserva en [README-UPSTREAM.md](README-UPSTREAM.md); algunos comandos/nombres de ese documento y del TEST-PLAN original corresponden a la arquitectura anterior. Para ejecutar y validar la rama `main`, seguir los documentos en `docs/`.
