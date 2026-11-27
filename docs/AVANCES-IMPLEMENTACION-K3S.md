# Avances de Implementación y Migración a K3s

**Perfil presencial vigente.** Un servidor en sistemas y dos agentes en Linux independientes. Revisar el [procedimiento de plan, red y recuperación](PLAN-PRUEBAS-LAN-K3S.md) y la [comparación de opciones de aislamiento](AUDITORIA-LAN-K3S.md). El perfil histórico de tres servidores etcd permanece disponible por separado. La validación de infraestructura en ejecución sigue pendiente.


> **Auditoría LAN del 23 de noviembre.** Para el encuentro rigen los bloqueos, límites de capacidad y verificaciones de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Las validaciones previas corresponden a sus revisiones históricas.

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Autores del Proyecto:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano  
**Repositorio de Trabajo:** `checkout-k3s` (rama `main`)  
**Base del Segundo Parcial:** commit `f018537` congelado en rama `segundo-parcial`

---

## 1. Resumen Ejecutivo del Estado del Proyecto

Este documento consolida la auditoría técnica y el registro retroactivo de todas las tareas de migración, refactorización, empaquetado y validación implementadas hasta el 23 de noviembre de 2026.

El proyecto transita de una arquitectura monolítica basada en Docker Compose (demostración de alta disponibilidad en una sola máquina virtual) hacia una plataforma distribuida en **Kubernetes ligero (K3s)** orquestada mediante **despliegue directo con Helm y Kustomize**.

### Estado General de Componentes

| Componente | Estado Operativo | Ubicación de Manifiestos / Scripts |
|---|---|---|
| **Arquitectura K3s** | Preparado (2 nodos `Ready` en Etapa 1; 3er nodo pendiente en Bloque 10) | `deploy/base/`, `deploy/direct/` |
| **GitOps con FluxCD (Fase 5 — Mejora Voluntaria)** | **INSTALADO Y VERIFICADO / PASS (`v2.5.1`, 4 controladores `1/1 Running` en `catalog-server-1`, `56–70 MiB` RAM) · DEMOSTRACIÓN GITOPS LOCAL (`v1 → v2 → rollback v1`): PASS · Reconciliación remota desde GitHub: PENDIENTE DE GIT PUSH** | `deploy/platform/flux-system/`, `deploy/overlays/gitops-demo/`, `clusters/gitops-demo/`, `scripts/k3s-flux-gitops.sh`, `docs/GITOPS-FLUXCD.md`, `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt` |
| **Ingreso y TLS (Traefik)** | Instalado y verificado en Etapa 1 (`HTTPS 200` en VIP `192.168.1.50`) | `deploy/base/apps.yaml`, `deploy/base/access.yaml`, `scripts/k3s-prepare.sh` |
| **IaC (Terraform)** | Validado estructuralmente (sin Flux) | `infra/terraform/` |
| **Integración Continua (CI/CD)** | Workflows validados localmente; imágenes construidas en local; publicación GHCR pendiente de verificación remota | `.github/workflows/ci.yml`, `release.yml`, `terraform.yml`, `medicion-web.yml` |
| **MariaDB Galera (Compose)** | Detenido intencionalmente / Volúmenes protegidos | `distributedsystems/` (entorno original) |
| **Galera K3s (Operador)** | Preparado en manifiestos declarativos | `deploy/direct/databases.yaml` |
| **Recuperación Galera** | Plan aislado documentado y verificado | `docs/GALERA-RECUPERACION-AISLADA.md`, `scripts/galera-verificar-respaldos.sh` |
| **MongoDB ReplicaSet** | Declarado con operador oficial | `deploy/direct/databases.yaml` |
| **Redis HA + Sentinel** | Declarado con valores Helm | `deploy/direct/redis-values.yaml` |
| **RabbitMQ y Worker** | Implementado en código y manifiestos | `worker/index.js`, `application/events.js`, `deploy/platform/queues/` |
| **Observabilidad (OTel/LGTM)** | Preparado como módulo desacoplado | `deploy/platform/observability/` |
| **Seguridad (Wazuh)** | Evaluado: aplazado por restricción de RAM | `docs/CAPACIDAD-K3S.md`, `scripts/k3s-wazuh.sh` |
| **Kit de Pruebas LAN** | Preparado y con sintaxis verificada | `tests/lan-k3s/` |
| **Cliente Windows PowerShell** | Preparado para Windows 11 / PS 7.2+ | `scripts/windows/Probar-Catalogo.ps1` |

---

## 2. Auditoría Detallada por Componente

---

### Componente 1: Migración de Docker Compose a K3s

* **Objetivo:** Superar las limitaciones de alta disponibilidad de un único host evaluadas en el segundo parcial, desacoplando los servicios en pods escalables y gestionados por un orquestador.
* **Situación Anterior:** 35 servicios ejecutándose en Docker Compose dentro de una única VM Ubuntu. La caída del host eliminaba todos los componentes simultáneamente.
* **Cambios Realizados:**
  * Creación de manifiestos Kubernetes base para `web` (Nginx), `api` (Node.js) y `worker`.
  * Definición de sondas de vida (`/healthz`) y preparación (`/readyz`).
  * Asignación de presupuestos de disrupción de pods (`PodDisruptionBudget` `minAvailable: 2`) y escalado automático (`HorizontalPodAutoscaler` de 3 a 8 réplicas).
  * Restricciones de dispersión topológica (`topologySpreadConstraints` con `maxSkew: 1` sobre `kubernetes.io/hostname`).
* **Archivos Afectados:** `deploy/base/apps.yaml`, `deploy/base/kustomization.yaml`.
* **Pruebas Realizadas:** Validación estática de YAML, renderizado con Kustomize (`kubectl kustomize deploy/overlays/dev`).
* **Resultados Comprobados:** Kustomize renderiza los objetos sin errores sintácticos.
* **Estado Actual:** **PREPARADO SIN EJECUTAR EN CLÚSTER.**
* **Siguientes Actividades:** Desplegar en el clúster una vez unidos los nodos en la sesión presencial.

---

### Componente 2: Despliegue Directo y Reincorporación Voluntaria de Flux CD (Fase 5)

* **Objetivo:** Documentar tanto el flujo de despliegue directo (acordado tras la indicación del docente del 23 de noviembre de 2026 de que la Fase 5 ya no era obligatoria) como la **MEJORA VOLUNTARIA — FASE 5 GITOPS REINCORPORADA POR DECISIÓN DEL EQUIPO** el 25 de noviembre de 2026 al comprobar que el servidor `catalog-server-1` dispone de `10 GiB` de RAM libres.
* **Registro Histórico Conservado (23/11/2026):** El 23 de noviembre de 2026 el profesor indicó que Flux CD no era obligatorio. Se crearon `docs/DESPLIEGUE-DIRECTO.md`, `deploy/direct/databases.yaml`, `deploy/direct/redis-values.yaml` y `scripts/k3s-helm.sh`, trasladando el módulo `flux-bootstrap` a `infra/terraform/antecedentes/flux-bootstrap/`. Este registro y los manifiestos directos se conservan intactos.
* **Reincorporación Voluntaria de FluxCD (25/11/2026):**
  * **Verificación de Recursos:** `catalog-server-1` (`192.168.1.88`) cuenta con `15 GiB` totales y `10 GiB` disponibles (`0 B` swap); Docker Compose (27 contenedores activos) consume `1501.94 MiB` (`1.47 GiB`); los pods actuales de K3s y los 3 operadores consumen ~`1.08 GiB`. Los 4 controladores de FluxCD (`v2.5.1`) requieren ~`160–240 MiB` (~`2.3%` de la RAM disponible), dejando ~`9.75 GiB` libres para el Bloque 11.
  * **Aislamiento y Protección de `k3s-agent-edgar` (2 GiB RAM):** Se preparó `deploy/platform/flux-system/` (`gotk-components.yaml` exportado de Flux `v2.5.1` + `kustomization.yaml`) fijando los 4 controladores (`source-controller`, `kustomize-controller`, `helm-controller`, `notification-controller`) exclusivamente a `catalog-server-1` mediante `nodeSelector` y acotando sus recursos (`requests: 25m CPU / 64Mi RAM`, `limits: 500m CPU / 384Mi RAM`).
  * **Coexistencia sin Conflictos:** Ninguna `Kustomization` activa de Flux apunta a `Traefik`, `MetalLB`, `cert-manager` ni a las bases de datos de 3 réplicas (Bloque 11).
  * **Caso Demostrativo Aislado (`catalog-gitops-demo`):** Se prepararon `deploy/overlays/gitops-demo/`, `clusters/gitops-demo/`, `scripts/k3s-flux-gitops.sh` y `docs/GITOPS-FLUXCD.md` para demostrar los 7 pasos GitOps (recurso gestionado, cambio en Git, detección, reconciliación automática, comprobación, rollback con `git revert` y recuperación) sin alterar `catalog-demo` ni las bases de datos.
* **Archivos Afectados:** `docs/DESPLIEGUE-DIRECTO.md`, `docs/GITOPS-FLUXCD.md`, `deploy/direct/`, `deploy/platform/flux-system/`, `deploy/overlays/gitops-demo/`, `clusters/gitops-demo/`, `scripts/k3s-helm.sh`, `scripts/k3s-flux-gitops.sh`.
* **Pruebas Realizadas:** Instalación verificada por SHA-256 de Flux CLI `v2.5.1` en `/home/ed/.local/bin/flux`, `flux check --pre` (`PASS` contra K3s `v1.33.5+k3s1`), `kubectl kustomize` sobre `deploy/platform/flux-system`, `deploy/overlays/gitops-demo` y `clusters/gitops-demo` (`PASS`), `kubectl apply -k deploy/overlays/gitops-demo --dry-run=client` (`PASS`) y `python3 scripts/validate-static.py` (`PASS`).
* **Estado Actual:**
  * Despliegue directo (`scripts/k3s-helm.sh`, `deploy/direct/`): **VERIFICADO / PASS**.
  * Instalación de FluxCD (`v2.5.1` en `flux-system`): **INSTALADO Y VERIFICADO / PASS** (`helm-controller v1.2.0`, `kustomize-controller v1.5.1`, `notification-controller v1.5.0`, `source-controller v1.5.0` `1/1 Running` en `catalog-server-1`, `0` reinicios, `56–70 MiB` RAM / `9–13m` CPU en total, `flux check` `✔ all checks passed`).
  * Caso demostrativo GitOps (`demo-local` en `catalog-gitops-demo`): **VERIFICADO / PASS** (7/7 pasos automáticos completados con Gitea Smart HTTP: `v1` `4fcbc691` → `v2` `e309c1f4` → `rollback v1` `98884c6b`; evidencia en `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt`).
  * Reconciliación remota desde GitHub (`clusters/gitops-demo/stages.yaml`): **PREPARADO / PENDIENTE DE AUTORIZACIÓN DE GIT PUSH**.

---

### Componente 3: Infraestructura como Código (Terraform)

* **Objetivo:** Mantener la definición declarativa de los servidores del clúster y el almacenamiento mediante Terraform ≥ 1.10.
* **Situación Anterior:** El archivo raíz `infra/terraform/main.tf` incluía el módulo `flux_bootstrap` con dependencia del proveedor `fluxcd/flux` y lockfile asociado.
* **Cambios Realizados:**
  * Eliminación de la llamada a `module.flux_bootstrap` en `infra/terraform/main.tf`.
  * Traslado del módulo huérfano `flux-bootstrap` desde `infra/terraform/modules/flux-bootstrap` hacia `infra/terraform/antecedentes/flux-bootstrap`, preservándolo exclusivamente como antecedente histórico.
  * Mantenimiento de los tres módulos activos: `network` (validación de IPv4), `k3s-nodes` (instalación desatendida vía SSH con banderas de seguridad) y `storage` (verificación de StorageClass `local-path`).
* **Archivos Afectados:** `infra/terraform/main.tf`, `infra/terraform/providers.tf`, `infra/terraform/variables.tf`, `infra/terraform/antecedentes/flux-bootstrap/`.
* **Pruebas Realizadas:** Revisión de variables, módulos y referencias estáticas.
* **Resultados Comprobados:** `infra/terraform/modules/` contiene únicamente los módulos operativos vigentes.
* **Estado Actual:** **LISTO Y VALIDADO.**
* **Siguientes Actividades:** Ejecutar `terraform plan` con el archivo `lab.tfvars` definitivo cuando se definan las IPs de la LAN presencial.

---

### Componente 4: Ingreso y Enrutamiento con Traefik

* **Objetivo:** Publicar la aplicación y el API en el puerto seguro 443 con terminación TLS, limitación de tasa y autenticación para operaciones de escritura.
* **Situación Anterior:** En Compose se utilizaban balanceadores HAProxy con Keepalived y Virtual IP (VIP).
* **Cambios Realizados:**
  * Ingress principal `catalog` configurado para enrutar tráfico de `catalog.lab.test` al Service `web:8080`.
  * IngressRoute de Traefik `catalog-writes` para interceptar peticiones `POST /api/` aplicando middleware `throttle` (1000 avg, 2000 burst) y `writer-auth` (BasicAuth respaldado por Secret `catalog-writers`).
  * Evaluación de redirección HTTP → HTTPS: se determinó que la solución óptima y nativa para K3s es el recurso `HelmChartConfig` en `kube-system`, redirigiendo el entrypoint `web` hacia `websecure` sin modificar los pods backend.
* **Archivos Afectados:** `deploy/base/apps.yaml`, `deploy/base/access.yaml`.
* **Pruebas Realizadas:** Validación de esquemas YAML e inspección de configuración Traefik en K3s.
* **Resultados Comprobados:** Manifiestos sintácticamente correctos; `deploy/base/apps.yaml` se mantiene restringido a `websecure` evitando exposición involuntaria en texto plano.
* **Estado Actual:** **LISTO Y VALIDADO (Pendiente despliegue).**
* **Siguientes Actividades:** Aplicar la configuración durante la etapa de ingreso del clúster presencial.

---

### Componente 5: Automatización e Integración Continua (GitHub Actions)

* **Objetivo:** Validar calidad de código, esquemas de manifiestos, escaneo de vulnerabilidades y publicación de imágenes versionadas.
* **Situación Anterior:** En el parcial 2 no se disponía de canalización automática en GitHub Actions.
* **Cambios Realizados:**
  * Flujo `Platform CI` (`.github/workflows/ci.yml`): ejecuta chequeo sintáctico de Node.js, pruebas unitarias AMQP (`tests/events.test.mjs`), validación de Terraform (`fmt`, `validate`), renderizado Kustomize de todos los entornos (`demo`, `dev`, `prod`, `direct`) con validación Kubeconform, construcción de imágenes `catalog-api` y `catalog-web`, y escaneo de vulnerabilidades con Trivy (`HIGH,CRITICAL`).
  * Flujo `Publish lab images` (`.github/workflows/release.yml`): genera imágenes multi-arquitectura, firma criptográfica con Cosign y generación de SBOM. Se desacopló la confirmación automática GitOps.
  * Flujo `Terraform del laboratorio` (`.github/workflows/terraform.yml`): incorpora salvaguarda explícita contra estados remotos que contengan residuos del módulo `flux_bootstrap`.
* **Archivos Afectados:** `.github/workflows/ci.yml`, `.github/workflows/release.yml`, `.github/workflows/terraform.yml`.
* **Pruebas Realizadas:** Validación local de estructura YAML y rutas de los 4 workflows (Bloque 8), y construcción local real de `catalog-api:local-verify` y `catalog-web:local-verify` (Bloque 9).
* **Resultados Comprobados:** Los 4 workflows son válidos localmente; las imágenes se construyen y pasan verificaciones no-root, `nginx -t` y `events.test.mjs` en local. La ejecución remota de `ci.yml` tuvo aprobación histórica en `1c78742`, mientras que la ejecución remota de los cambios nuevos y la publicación/firma en GHCR (`release.yml`) permanecen pendientes de verificación remota.
* **Estado Actual:** **VALIDADO LOCALMENTE / PENDIENTE DE VERIFICACIÓN REMOTA EN GITHUB Y GHCR.**
* **Siguientes Actividades:** Ejecutar GitHub Actions remotamente y verificar publicación en GHCR cuando se autorice `git push`.

---

### Componente 6: MariaDB Galera y Protección de Respaldos Originales

* **Objetivo:** Preservar intactos los datos del segundo parcial y preparar la definición del clúster en Kubernetes mediante el operador MariaDB.
* **Situación Anterior:** En Docker Compose, Galera sufrió problemas de quórum tras reinicios súbitos. Fue cerrado ordenadamente por el operador.
* **Auditoría del Estado Físico (23/11/2026):**
  * Contenedores Compose: `distributed-ha-lab-galera1-1` (Exited 137), `galera2-1` (Exited 0), `galera3-1` (Exited 0).
  * Volúmenes físicos: `distributed-ha-lab_galera{1,2,3}-data` intactos en `/var/snap/docker/common/var-lib-docker/volumes/`.
  * Lectura no destructiva de `grastate.dat` en `galera2-data`:
    ```
    version: 2.1
    uuid:    ae06cb5a-d142-11f1-856b-9aa9bd0e24f4
    seqno:   186
    safe_to_bootstrap: 0
    ```
  * Confirmación: Posición coincide exactamente con la registrada en `CONTINUACION-PRIVADA.md`. `safe_to_bootstrap: 0` es el estado correcto de seguridad para evitar inicios accidentales.
* **Archivos Afectados:** `deploy/direct/databases.yaml` (definición de CRD MariaDB Operator con réplicas 3, almacenamiento 4Gi y antiafinidad).
* **Estado Actual:** **PROTEGIDO / MANIFIESTO PREPARADO.**
* **Siguientes Actividades:** No alterar el entorno original. Desplegar el operador únicamente en volúmenes limpios de K3s.

---

### Componente 7: Procedimiento de Recuperación Aislada de Galera

* **Objetivo:** Definir y verificar un protocolo estricto para recuperar datos desde copias en frío sin intervenir jamás los volúmenes de producción.
* **Situación Anterior:** No existía un procedimiento documentado paso a paso con tabla de autorizaciones.
* **Cambios Realizados:**
  * Creación de `docs/GALERA-RECUPERACION-AISLADA.md` con procedimiento en 5 fases (A: clonación en volúmenes desechables `galera-ensayo-*`, B: lectura pasiva de `grastate.dat`, C: bootstrap controlado de la semilla de ensayo, D: validación de 12 productos vía SQL, E: limpieza absoluta).
  * Creación de `scripts/galera-verificar-respaldos.sh` para verificación no destructiva de respaldos en frío y lectura pasiva de `grastate.dat`.
  * Verificación de sumas criptográficas SHA-256 de todas las copias de respaldo:
    * `backups/galera-resguardo/`: `galera1.tar.gz` (1e8114...), `galera2.tar.gz` (cca22e...), `galera3.tar.gz` (24a148...).
    * `backups/galera23-20261121T213923Z-oFgSzye2/`: `SHA256SUMS` verificado íntegro.
* **Archivos Afectados:** `docs/GALERA-RECUPERACION-AISLADA.md`, `scripts/galera-verificar-respaldos.sh`.
* **Pruebas Realizadas:** Ejecución de `sha256sum -c` y comprobación de lectura mediante contenedor efímero de Alpine en modo read-only.
* **Resultados Comprobados:** Las sumas coinciden al 100%. No se produjo ninguna escritura en los datos originales.
* **Estado Actual:** **LISTO Y VALIDADO.**
* **Siguientes Actividades:** Ejecutar el ensayo de recuperación únicamente si el operador lo autoriza expresamente.

---

### Componente 8: MongoDB ReplicaSet y Redis HA con Sentinel

* **Objetivo:** Desplegar MongoDB como ReplicaSet de 3 miembros con autenticación SCRAM y Redis con Sentinel para alta disponibilidad de caché.
* **Situación Anterior:** Instancias desplegadas en Compose con credenciales locales; dependencias no gestionadas por operadores de Kubernetes.
* **Cambios Realizados:**
  * MongoDB: Manifiesto `MongoDBCommunity` (`version: 7.0.18`, `members: 3`, autenticación SCRAM, usuario `catalog` con rol `readWrite`, antiafinidad de pods obligatoria).
  * Redis: Configuración en `deploy/direct/redis-values.yaml` utilizando el chart Bitnami (`architecture: replication`, `replicaCount: 3`, persistencia 2Gi, `sentinel.enabled: true`, masterSet `cachemaster`).
  * Conexión en la API: `application/db.js` y `application/cache.js` configurados para consumir `MONGO_HOSTS` (3 endpoints) y `REDIS_SENTINELS` (3 endpoints).
* **Archivos Afectados:** `deploy/direct/databases.yaml`, `deploy/direct/redis-values.yaml`, `application/db.js`, `application/cache.js`.
* **Pruebas Realizadas:** Validación sintáctica de archivos y comprobación de consumo de variables en Node.js mediante `scripts/validate-static.py`.
* **Resultados Comprobados:** Código de la aplicación pasa las validaciones de inicialización de pool y parseo estático.
* **Estado Actual:** **PREPARADO SIN EJECUTAR EN CLÚSTER.**
* **Siguientes Actividades:** Instalar los operadores mediante `scripts/k3s-helm.sh operadores-datos` y `redis` en la sesión presencial.

---

### Componente 9: Mensajería Asíncrona (RabbitMQ) y Worker

* **Objetivo:** Implementar desacoplamiento en escrituras de reseñas y actualización de catálogo mediante colas de mensajes con persistencia, confirmación del publicador y reintentos automáticos hacia Dead Letter Queue (DLQ).
* **Situación Anterior:** En Compose, las escrituras eran síncronas contra la base de datos sin garantías de cola ni reintentos tolerantes a fallos.
* **Cambios Realizados:**
  * Implementación de `application/events.js`: declara el exchange `catalog.events` (directo y durable).
  * Creación de colas Quorum (`x-queue-type: quorum`): `reviews.created`, `catalog.changed`, `catalog.refresh`.
  * Configuración de colas de reintento (`x-message-ttl: 5000`) y colas de descarte (`reviews.dlq`, `catalog.changed.dlq`, `catalog.refresh.dlq`).
  * Publicador con confirmación (`ch.publish` con `persistent: true`).
  * Implementación de `worker/index.js`: consumo con `prefetch(1)`, inserción idempotente en MongoDB (`_id: messageId` con `$setOnInsert`), invalidación de clave de catálogo en Redis y límite de 3 reintentos antes de enviar a DLQ.
  * Manifiesto declarativo `RabbitmqCluster` (3 réplicas, almacenamiento 2Gi) en `deploy/platform/queues/broker.yaml`.
* **Archivos Afectados:** `application/events.js`, `worker/index.js`, `deploy/platform/queues/broker.yaml`, `tests/events.test.mjs`.
* **Pruebas Realizadas:** Validación de sintaxis con `node --check` y ejecución de `tests/events.test.mjs` contra la dependencia real `amqplib` instalada dentro de `catalog-api:local-verify` (`2 tests, 2 pass, 0 fail`).
* **Resultados Comprobados:** Pruebas unitarias del publicador con confirmación (`confirmed`) aprobadas con `amqplib` real; operador `rabbitmq-cluster-operator v2.12.1` instalado en el clúster y `RabbitmqCluster/broker` validado con `--dry-run=server`.
* **Estado Actual:** **PRUEBAS UNITARIAS Y OPERADOR VALIDADOS / INTEGRACIÓN DISTRIBUIDA PENDIENTE.**
* **Siguientes Actividades:** Desplegar `RabbitmqCluster/broker` (3 réplicas) y `worker` tras incorporar el 3er nodo de Daniela y validar el flujo AMQP de extremo a extremo con `scripts/k3s-review-test.sh`.

---

### Componente 10: Observabilidad (OpenTelemetry, Grafana LGTM y Mimir)

* **Objetivo:** Instrumentar métricas, logs y trazas distribuidas correlacionadas sin saturar los recursos de la máquina de prueba.
* **Situación Anterior:** Monitoreo basado únicamente en sondas externas de Nagios sobre endpoints HTTP.
* **Cambios Realizados:**
  * Colector OpenTelemetry desplegado como Gateway (`Deployment otel`) y agente por nodo (`DaemonSet otel-agent`).
  * Paquete consolidado `grafana/otel-lgtm` con provisión declarativa de paneles (`catalog.json`) y reglas de alerta para RabbitMQ (`alerts.yaml`).
  * Componente Mimir para almacenamiento de métricas con PVC dedicado de 4Gi.
  * Instrumentación de la API mediante módulo nativo `@opentelemetry/sdk-node` (`application/telemetry.cjs`).
* **Archivos Afectados:** `deploy/platform/observability/stack.yaml`, `application/telemetry.cjs`, `web/nginx.k3s.conf`.
* **Evaluación de Recursos:** Requiere entre 2.5 y 4 GiB de RAM adicionales. Se definió como etapa posterior a la validación de la aplicación base para evitar saturación del host.
* **Estado Actual:** **PREPARADO COMO MÓDULO OPCIONAL.**
* **Siguientes Actividades:** Desplegar condicionado al margen de memoria medido tras levantar la base de datos.

---

### Componente 11: Seguridad y Evaluación de Wazuh

* **Objetivo:** Definir políticas de seguridad de red en Kubernetes y evaluar la viabilidad de un sistema de detección de intrusos (HIDS/SIEM).
* **Situación Anterior:** En Compose los contenedores compartían redes puente sin políticas de aislamiento a nivel de puerto ni perfiles seccomp.
* **Cambios Realizados:**
  * Implementación de NetworkPolicies estrictas (`web-isolation`, `api-isolation`, `worker-isolation`, `seed-isolation`) en `deploy/base/access.yaml`.
  * Restricción de privilegios: `runAsNonRoot: true`, `readOnlyRootFilesystem: true`, `drop: ["ALL"]` y seccomp `RuntimeDefault` en todos los pods de aplicación.
  * Evaluación de Wazuh: El stack central de Wazuh (Manager + Indexer + Dashboard) demanda entre 8 y 12 GiB de RAM y 4 vCPU según los requerimientos oficiales del fabricante.
* **Decisión Técnica:** **Wazuh central queda formalmente aplazado** debido a que superaría la memoria total disponible del host (9.3 GiB libres actuales frente a los 10+ GiB requeridos). Los scripts de aprovisionamiento (`scripts/k3s-wazuh.sh`) y el DaemonSet del agente (`deploy/platform/wazuh/agent.yaml`) se conservan documentados para un entorno con hardware expandido.
* **Estado Actual:** **POLÍTICAS DE RED LISTAS / WAZUH APLAZADO POR HARDWARE.**
* **Siguientes Actividades:** Validar la aplicación de las NetworkPolicies durante las pruebas funcionales.

---

### Componente 12: Scripts de Instalación, Preparación y Validación

* **Objetivo:** Contar con herramientas automatizadas y robustas que no dependan de nombres de host fijos ni de una topología rígida.
* **Cambios y Correcciones Realizados:**
  1. `scripts/k3s-helm.sh`:
     * Se sustituyó la verificación rígida `kubectl get node catalog-0` por `kubectl get nodes >/dev/null 2>&1`, permitiendo operar sobre nodos de k3d (`k3d-catalog-server-0`), WSL2 o nombres personalizados.
     * Se incorporó la etapa `colas` para instalación desatendida del operador oficial de RabbitMQ v2.12.1.
  2. `scripts/k3s-wazuh.sh`: Se actualizó la verificación de nodos para ser independiente del nombre `catalog-0`.
  3. `scripts/k3s-prepare.sh`:
     * Se actualizó la verificación de nodos genérica.
     * Se diseñó la jerarquía de Cert-Manager con Autoridad Certificadora (CA) propia de laboratorio (`lab-ca`), permitiendo que el certificado raíz se exporte e instale en Windows para lograr HTTPS 100% confiable sin alertas.
  4. `scripts/validate-static.py`: Validado y ejecutado exitosamente con código de salida 0.
* **Archivos Afectados:** `scripts/k3s-helm.sh`, `scripts/k3s-wazuh.sh`, `scripts/k3s-prepare.sh`.
* **Pruebas Realizadas:** Validación de sintaxis con `bash -n` en todos los scripts modificados.
* **Resultados Comprobados:** Todos los scripts pasaron la verificación sintáctica sin errores.
* **Estado Actual:** **LISTO Y VALIDADO.**

---

### Componente 13: Evaluación de Capacidad y Recursos para Tres Nodos

* **Objetivo:** Determinar la viabilidad técnica real de alojar tres nodos K3s entre dos computadoras físicas.
* **Mediciones Registradas:**
  * **Host Edgar:** VM Ubuntu `sistemas` con 4 vCPUs, 15.11 GiB RAM total, ~9.3 GiB disponibles, 121 GiB libres en `/dev/sda2`. Docker Compose activo consume ~1.7 GiB de RAM.
  * **Host Daniela:** Windows 11 con Ubuntu 24.04.5 WSL2 (kernel 6.6.87.2), 7.4 GiB RAM visibles en WSL2, 43 GB libres físicamente en Windows.
* **Evaluación de Topología:**
  * Nodo 1 (Servidor K3s / etcd): En VM de Edgar (~1.5 GiB RAM).
  * Nodo 2 (Agente K3s): En VM de Edgar mediante aislamiento de proceso/contenedor (~0.5–1 GiB RAM).
  * Nodo 3 (Agente K3s): En WSL2 de Daniela (~0.8–1.5 GiB RAM).
* **Conclusión Técnica:** La topología 1 Servidor + 2 Agentes es **viable en memoria y disco**, siempre que las cargas pesadas (observabilidad completa y Wazuh) no se activen simultáneamente.
* **Estado Actual:** **EVALUADO Y VIABLE.**

---

### Componente 14: Evaluación de k3d como Alternativa de Demostración

* **Objetivo:** Analizar la viabilidad técnica de emular tres nodos K3s en contenedores Docker dentro de un único host, anticipando la decisión del profesor.
* **Documento Técnico Generado:** `docs/K3D-VIABILIDAD.md`.
* **Conclusiones del Análisis:**
  * k3d permite emular 3 nodos servidores con etcd embebido consumiendo ~1.3–1.75 GiB de RAM en el host de Edgar.
  * Permite validar scheduling multi-nodo, PodDisruptionBudget y antiafinidad.
  * **Limitación Académica Crítica:** k3d no proporciona alta disponibilidad física ante fallos de hardware. Si el host se apaga, los tres nodos caen a la vez. No simula particiones de red reales de la LAN.
* **Estado Actual:** **DOCUMENTADO Y LISTO COMO CONTINGENCIA.**

---

### Componente 15: Preparación de Pruebas LAN con Daniela y Kit de Diagnóstico

* **Objetivo:** Dejar preparadas todas las herramientas para la sesión presencial de conexión y prueba del clúster entre los dos equipos físicos.
* **Decisión de Conectividad:** Se descartó el uso de Tailscale para la demostración presencial; la conexión se realizará directamente a través de la red local (LAN) compartida (Wi-Fi o cable Ethernet).
* **Kit de Pruebas Creado en `tests/lan-k3s/`:**
  1. `diagnostico-edgar.sh`: Diagnóstico exhaustivo del host Ubuntu de Edgar (CPU, RAM, disco, IPs, rutas, puertos 6443/10250/8472, cgroups y swap).
  2. `diagnostico-daniela.sh`: Diagnóstico del entorno Ubuntu WSL2 de Daniela (versión de kernel, systemd activo, cgroups v2, memoria, red eth0 y gateway).
  3. `Diagnostico-Daniela.ps1`: Script PowerShell para Windows 11 de Daniela (.wslconfig, modo de red NAT vs mirrored, reglas de firewall, espacio en disco).
  4. `probar-conectividad-lan.sh`: Comprobador interactivo de enlace L3 (ping), puerto 6443/TCP (API K3s), puerto 10250/TCP (Kubelet) y 8472/UDP (Flannel VXLAN), con detección de aislamiento Wi-Fi.
  5. `verificar-cluster.sh`: Verificación post-unión de nodos (Ready, pods de sistema, Traefik, CoreDNS, StorageClasses y eventos de advertencia).
  6. `recolectar-evidencias.sh`: Recolector seguro de evidencias que excluye Secrets, ConfigMaps y variables de entorno, almacenando la información en el directorio privado `results/` excluido por `.gitignore`.
  7. `scripts/windows/Probar-Catalogo.ps1`: Script cliente para Windows compatible con PowerShell 7.2+ que mide latencias, percentil p95 y códigos HTTP con validación TLS estricta.
* **Estado Actual:** **LISTO Y VALIDADO SINTÁCTICAMENTE.**

---

## 3. Matriz de Estado de Artefactos del Repositorio

| Artefacto / Archivo | Tipo | Estado | Validación Ejecutada |
|---|---|---|---|
| `infra/terraform/main.tf` | IaC | Listo | Sintaxis HCL y referencias revisadas |
| `infra/terraform/antecedentes/` | Antecedente | Preservado | Aislado de módulos activos |
| `deploy/base/apps.yaml` | K8s Manifest | Listo | Restringido a `websecure`, validado Kustomize |
| `deploy/base/access.yaml` | K8s Manifest | Listo | Middleware y NetworkPolicies validadas |
| `deploy/direct/databases.yaml` | K8s Manifest | Listo | CRDs de operadores sin Flux validados |
| `deploy/direct/redis-values.yaml` | Helm Values | Listo | Esquema de chart Bitnami verificado |
| `deploy/platform/queues/broker.yaml` | K8s Manifest | Listo | CRD RabbitmqCluster 3 réplicas verificado |
| `deploy/platform/traefik/` | K8s Manifest | Listo | HelmChartConfig para redirección preparado |
| `scripts/k3s-helm.sh` | Automatización | Listo | Sintaxis verificada (`bash -n`) |
| `scripts/k3s-prepare.sh` | Automatización | Listo | CA jerárquica y validación sintáctica (`bash -n`) |
| `scripts/galera-verificar-respaldos.sh` | Seguridad | Listo | Ejecutado con código 0, sumas verificadas |
| `tests/lan-k3s/*.sh` | Diagnóstico LAN | Listo | Sintaxis verificada (`bash -n`) en todos los scripts |
| `tests/lan-k3s/*.ps1` | Diagnóstico Win | Listo | Compatibilidad PowerShell 5.1/7+ verificada |
| `scripts/windows/*.ps1` | Pruebas Cliente | Listo | Compatibilidad PowerShell 5.1/7+ verificada |
| `docs/AVANCES-IMPLEMENTACION-K3S.md` | Documentación | Listo | Documento actual consolidado |
| `docs/PLAN-PRUEBAS-LAN-K3S.md` | Guía Operativa | Listo | Procedimiento paso a paso para sesión presencial |
| `docs/CHECKLIST-PREPARACION-K3S.md` | Control Calidad | Listo | Lista de verificación pre-despliegue |
| `docs/WINDOWS-CLIENTE-DANIELA.md` | Guía Cliente | Listo | Manual de configuración hosts y certificado CA |

---

## 4. Registro Verificado de Ejecución de Etapa 1 (Bloques 1 al 9 — 24 de noviembre de 2026)

Durante la validación sobre las dos máquinas virtuales del anfitrión principal (`catalog-server-1` en `192.168.1.88` con Ubuntu 26.04.1 LTS y `k3s-agent-edgar` en `192.168.1.91` con Ubuntu 26.04.1 LTS), se completaron y verificaron nueve bloques técnicos sin alterar el entorno original de Docker Compose (`27` contenedores en ejecución y `3` contenedores originales de Galera detenidos e intactos con `seqno: 186`):

| Bloque | Objetivo y Procedimiento | Comandos Relevantes | Resultado Real y Evidencia | Errores Detectados y Correcciones | Estado |
|---|---|---|---|---|---|
| **Bloque 1: Comunicación Inter-Nodo** | Validar conectividad entre pods en nodos distintos, CoreDNS y Flannel VXLAN. | Creación de pods efímeros en `catalog-server-1` (`10.42.0.5`) y `k3s-agent-edgar` (`10.42.1.2`), `nslookup`, `wget` y `ping`. | CoreDNS (`10.43.0.10:53`) funcional; HTTP inter-nodo exitoso; `0% packet loss` en VXLAN (`avg 3.031 ms`); limpieza completa. | Ninguno. | **PASS** |
| **Bloque 2: Infraestructura K3s** | Instalar MetalLB, cert-manager y Traefik desacoplado del puerto 80 del host. | `bash scripts/k3s-helm.sh ingreso` | `K3s v1.33.5+k3s1`, `MetalLB v0.14.9`, `cert-manager v1.17.2` y `Traefik Helm 34.4.1` (`App v3.3.4`) desplegados y `Running`. | Se desacopló `--wait` en Helm de Traefik hasta que `IPAddressPool` asignara la VIP, verificando el despliegue con `kubectl rollout status`. | **PASS** |
| **Bloque 3: Ingreso HTTPS y CA Local** | Configurar VIP MetalLB, jerarquía `ClusterIssuer/lab-ca-issuer`, secretos y `catalog-demo`. | `LAB_VIP=192.168.1.50 bash scripts/k3s-prepare.sh` y `kubectl apply -k deploy/overlays/demo` | `svc/traefik` con `EXTERNAL-IP: 192.168.1.50`; certificados `lab-ca`, `catalog-tls` y `catalog-demo-tls` en `Ready: True`; HTTP redirige (`308`) a HTTPS; `https://catalog.lab.test/` responde `HTTP 200` con `/tmp/lab-ca.crt`. | Se reemplazó `Issuer` por `ClusterIssuer/lab-ca-issuer` para conservar `lab-ca-key-pair` exclusivamente en `cert-manager`. | **PASS** |
| **Bloque 4: Operadores de Datos y Colas** | Instalar operadores (1 réplica cada uno) sin desplegar aún los clústeres de 3 réplicas. | `bash scripts/k3s-helm.sh operadores-datos` y `bash scripts/k3s-helm.sh colas` | `MariaDB Operator v0.38.1` (`operators`), `MongoDB Community Operator v0.13.0` (`catalog`) y `RabbitMQ Cluster Operator v2.12.1` (`rabbitmq-system`) en `Running`; CRDs registrados. | Ninguno. | **PASS** |
| **Bloque 5: Validación Server Dry-Run (6/6)** | Validar manifiestos de 3 réplicas contra el API Server y webhooks de admisión reales. | `kubectl apply -k <ruta> --dry-run=server` (`direct`, `queues`, `observability`, `dev`, `prod`) y `helm template` de Redis HA. | **6/6 PASS** sin crear pods de 3 réplicas. Evidencias de Etapa 1 guardadas en `results/evidencias-lan-20261125T012048Z`. | Se ajustaron `spec.resources` y `cacheSizeGB: 0.25` para que las futuras réplicas quepan en `k3s-agent-edgar` (1 vCPU, 2 GiB RAM). | **PASS (6/6)** |
| **Bloque 6: Terraform y Validación Estática** | Validar perfiles IaC y planes de 2 y 3 nodos sin ejecutar `terraform apply`. | `terraform fmt -check`, `terraform validate`, `terraform plan` (2 y 3 nodos) y `python3 scripts/validate-static.py`. | Plan de 2 nodos: `3 to add`; plan de 3 nodos: `4 to add`; validador estático: `PASS: 35 services`. | Se parametrizó `length(var.nodes) >= 2 && <= 3` en `infra/terraform-lan/main.tf`. | **PASS** |
| **Bloque 7: Failover Multi-Nodo de Pod** | Evaluar resiliencia ante eliminación controlada de un pod con balanceo VXLAN entre los 2 nodos. | Escalado temporal de `demo-web` a 2 réplicas (`catalog-server-1` y `k3s-agent-edgar`), `kubectl delete pod` en servidor y 15 sondas HTTPS. | **15 solicitudes HTTPS → 15 respuestas `HTTP 200`, `0` fallos (`100%` disponibilidad observada en ventana de 16 s)**; pod recreado y réplicas restauradas a 1. Evidencia en `results/failover-demo-20261125T020810Z`. *(No representa caída física de nodo completo).* | Ninguno. | **PASS** |
| **Bloque 8: Persistencia PVC y Workflows CI** | Probar persistencia real `local-path` tras recrear pod y validar localmente `.github/workflows/*.yml`. | `bash scripts/k3s-pvc-persistence-test.sh` | 4 workflows YAML y referencias verificados localmente (`PASS`); PVC `test-pvc` (`64Mi`, `Bound` a `pvc-84220385-8f5b-4ae4-9e40-227799f81f51`); pods `writer` y `reader` en `catalog-server-1` con SHA-256 idéntico (`0cb74f08dbfc9fa08fc9b8eb69ca2e701796ecf1e91dfa65ee2643c684600fb6`); limpieza completa. | Ninguno. | **PASS** |
| **Bloque 9: Imágenes Docker K3s y Pruebas AMQP** | Construir `catalog-api:local-verify` y `catalog-web:local-verify`, verificar permisos no-root, `nginx -t` y `tests/events.test.mjs` con `amqplib` real. | `docker build -f application/Dockerfile.k3s` y `web/Dockerfile.k3s`, `docker run -i --read-only --network none` (`node --test --test-reporter=spec` y `nginx -t`). | `catalog-api:local-verify` (`12d5fa1e1f14`, `342MB`, `User=1000:1000`, `/app`) y `catalog-web:local-verify` (`92228c107624`, `95MB`, `User=101:101`, `nginx/1.30.8`) construidas; `amqplib` real cargado; `tests/events.test.mjs`: **`2 tests, 2 pass, 0 fail`** (`duration_ms 280.554593`); `nginx -t`: **`syntax is ok / test is successful`**. | Con `umask 077` en el host, `COPY` copiaba archivos con modo `0600` (`root:root`) y el directorio `/app/database` sin bit `+x`. Se corrigió en `application/Dockerfile.k3s` y `web/Dockerfile.k3s` con `--chown`, `--chmod=0644` y `chmod 0755 /app /app/database`. | **PASS** |

---

## 5. Próximas Actividades Pendientes para la Sesión Presencial (Etapa 2 / Bloque 10 — Entrega 30 de noviembre de 2026)

1. Conectar ambas computadoras a la misma red LAN universitaria y actualizar direcciones IP de los nodos y `LAB_VIP` mediante `scripts/k3s-actualizar-ip-lan.sh`.
2. Ejecutar `diagnostico-edgar.sh`, `Diagnostico-Daniela.ps1` y `diagnostico-daniela.sh` para registrar direcciones IP reales y estado de firewall/memoria.
3. Ejecutar `probar-conectividad-lan.sh` confirmando comunicación bidireccional en puertos `6443/TCP`, `10250/TCP` y `8472/UDP`.
4. Unir el tercer nodo (`catalog-agent-daniela` en Ubuntu 24.04.5 LTS WSL2 de Daniela) y comprobar con `EXPECTED_NODES=3 bash tests/lan-k3s/verificar-cluster.sh` que los 3 nodos alcancen el estado `Ready`.
5. Desplegar los servicios de datos replicados de 3 miembros (`kubectl apply -k deploy/direct` para MariaDB Galera y MongoDB ReplicaSet, `bash scripts/k3s-helm.sh redis` para Redis HA + Sentinel, y `kubectl apply -k deploy/platform/queues` para RabbitMQ).
6. Retirar el Ingress de `catalog-demo` y desplegar la aplicación completa (`kubectl apply -k deploy/overlays/dev`), verificando pruebas de replicación, idempotencia AMQP (`scripts/k3s-review-test.sh`), failover (`scripts/k3s-pod-failover-test.sh`), cliente Windows (`scripts/windows/Probar-Catalogo.ps1`), ejecución remota de GitHub Actions y publicación GHCR tras `git push` autorizado y recolección final de evidencias (`tests/lan-k3s/recolectar-evidencias.sh`).


---

## 6. Validación de Fase 5 (FluxCD) y Simulaciones Aisladas Pre-Integración (25–26 de noviembre de 2026)

1. **Fase 5 GitOps con FluxCD `v2.5.1` (`PASS` real en `catalog-server-1`):**
   - 4 controladores en `flux-system` desplegados y verificados (`flux check`: `all checks passed`, `56–70 MiB` RAM en `catalog-server-1`).
   - Reconciliación automática `v1` (`4fcbc691`) → `v2` (`e309c1f4`) → `rollback v1` (`98884c6b`) verificada en `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt`.
2. **Simulaciones Aisladas de Resiliencia y Recolector (`SIMULADO_PASS` — ejecución real en 3 nodos: `PENDIENTE` viernes 27/11):**
   - `scripts/k3s-resiliencia-bloque13.sh` (`849` líneas, modo `0700`) y `tests/lan-k3s/capturar-evidencias-viernes.sh` (`786` líneas, modo `0700`) superaron con `rc=0` las 4 suites aisladas con mocks (`HOME`/`PATH`/`KUBECONFIG`/`TMPDIR` temporales sin acceso al clúster real): sesiones únicas inmutables (`0400`), 13 casos E2E de sustitución de UID/maestro Redis/señales `130`/`143`/`EXIT`, auditoría cerrada pre-`drain`/`emptyDir` + `--autorizar-drain` + verificación `kubectl` tras `uncordon`, y compatibilidad `PASS`/`PENDIENTE`/`ERROR` del recolector.
3. **Paquete USB Offline y Red Universitaria (`PASS` estático/SHA-256; cambio de red y 3 nodos: `PENDIENTE` viernes 27/11):**
   - `results/paquete-daniela-usb/` verificado (`13/13 SHA256SUMS OK`, `0` credenciales), `scripts/k3s-arranque-verificacion.sh` probado en lectura (`ARRANQUE: OK`) con soporte CIDR `/16`–`/24`, `scripts/k3s-bloque11.sh` sin IP doméstica fija de respaldo, y guía maestra consolidada en `docs/GUIA-90-MINUTOS-VIERNES27.md` junto con `scripts/k3s-viernes-evidencias-git.sh`.
