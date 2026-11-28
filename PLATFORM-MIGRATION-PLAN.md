# Platform Migration Plan: Kubernetes, Queues, IaC, CI/CD, Observability, Security

[Estado real de cumplimiento, evidencias y motivos de los pendientes](docs/CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md). Esta matriz distingue el alcance desplegado de los componentes solo preparados y de las fases todavía no verificadas.

El clúster operativo usa [despliegue directo con Helm y Kustomize](docs/DESPLIEGUE-DIRECTO.md). FluxCD se usa en una demostración aislada.


This plan complements [ToDo.md](./ToDo.md). It describes how to move the
Compose-based stack (see [README.md](./README.md)) to Kubernetes with the
technologies below. Docker Compose stays as the local development environment.

## Technology decisions

| Area | Choice | Rationale |
|------|--------|-----------|
| Cluster | **K3s** (3 nodes; Minikube only for single-developer smoke tests) | Multi-node, lightweight, real HA semantics (embedded etcd) |
| IaC | **Terraform** (with OpenTofu compatibility) | Mature providers for K3s hosts, Helm, Kubernetes, and cloud/VM resources |
| GitOps | **FluxCD** | Pull-based reconciliation of cluster state from Git |
| CI/CD | **GitHub Actions** | Repository is already on GitHub; no extra server to run |
| Queues | **RabbitMQ** (Cluster Operator) | Durable queues, retries, dead-lettering; NATS JetStream is the alternative |
| Observability | **OpenTelemetry + Grafana LGTM** (Loki, Grafana, Tempo, Mimir) | Unified logs, metrics, traces; Nagios kept for external black-box checks |
| Security | **Wazuh** (+ Kubernetes-native controls) | Host/container IDS, FIM, vulnerability detection, compliance |

## Target architecture

```mermaid
flowchart LR
    gh[GitHub repo] -->|push / PR| gha[GitHub Actions<br/>build, test, scan, push image]
    gha --> reg[(Container registry)]
    gha -->|updates image tag in Git| gitops[GitOps manifests]
    tf[Terraform] -->|provisions nodes, K3s, Flux bootstrap| k3s
    flux[FluxCD] -->|reconciles| k3s
    gitops --> flux

    subgraph k3s["K3s cluster (3+ nodes)"]
        ing[Ingress + TLS] --> web[Nginx Deployment]
        ing --> api[API Deployment]
        api --> redis[(Redis HA)]
        api --> galera[(MariaDB Galera + proxy)]
        api -->|publish| mq[[RabbitMQ]]
        mq --> worker[Worker Deployment]
        worker --> mongo[(MongoDB replica set)]
        worker --> redis
        web & api & worker -->|OTLP| otel[OTel Collector]
        otel --> lgtm[Loki / Tempo / Mimir / Grafana]
        wazuhagent[Wazuh agents DaemonSet] --> wazuh[Wazuh manager + indexer + dashboard]
    end
    nagios[Nagios external checks] --> ing
```

## Queue use cases

1. **Asynchronous review writes**: `POST` review → API validates and publishes to
   `reviews.created`; a worker persists to MongoDB. Add idempotency keys,
   retries with backoff, and a dead-letter queue (`reviews.dlq`).
2. **Cache invalidation**: catalog changes publish `catalog.changed`; workers
   (or API pods via fan-out exchange) delete scoped Redis keys.
3. **Cache warm-up / stampede protection**: a single worker consumes
   `catalog.refresh` and repopulates the cache, so cache misses do not all hit
   MariaDB (addresses ToDo item 4).

[Pruebas de Wazuh y laboratorio etcd](docs/evidencias/entrega-ha/README.md).

## Phases

**Cómo leer los avances:** ✅ **Realizado** = implementado y comprobado en el alcance del laboratorio; 🟡 **Parcial** = trabajo realizado, pero falta alguna parte o validación; ⛔ **Limitación técnica** = no se pudo completar de forma segura con la infraestructura actual; ⬜ **Pendiente** = no se implementó o no se comprobó; ➖ **Opcional** = no requerido para la entrega. Las notas que empiezan con `=` explican qué falta y por qué.

| Estado | Requisitos |
|---|---:|
| ✅ Realizados | 14 |
| 🟡 Con avances parciales | 26 |
| ⛔ Limitados por infraestructura o dependencias | 1 |
| ⬜ Pendientes | 6 |
| ➖ Opcionales | 2 |
| **Total** | **49** |

### Phase 0 – Prerequisites
- 🟡 **PARCIAL** — Containerize with versioned, non-root, minimal images for `web` and
  `application`; add `/healthz` and `/readyz` endpoints to the API.
  **= Parcial: imágenes no-root y sondas probadas; falta confirmar imágenes mínimas e inmutables en todos los despliegues.**
- ✅ **REALIZADO** — Make the API configuration 12-factor (env vars only, no hardcoded hosts).
- ✅ **REALIZADO** — Decide registry (GHCR) and image tagging (`sha-<commit>` + semver).

### Phase 1 – IaC with Terraform
- 🟡 **PARCIAL** — Create `infra/terraform/` with modules: `network`, `k3s-nodes`,
  `flux-bootstrap`, `storage`.
  **= Parcial: módulos network, k3s-nodes y storage activos; flux-bootstrap quedó como antecedente por cambio de alcance.**
- 🟡 **PARCIAL** — Provision 3 server nodes (VMs or local multipass/libvirt) and install K3s
  with embedded etcd HA.
  **= Laboratorio aislado con tres miembros etcd, escritura con uno detenido y recuperación verificada. Los tres servidores comparten host y funcionan sin kubelet. El catálogo conserva su topología.**
- 🟡 **PARCIAL** — Remote state with locking; separate workspaces/tfvars for `dev` and
  `prod`.
  **= Parcial: backend y entornos preparados, sin prueba de estado remoto bloqueado real en dev/prod.**
- 🟡 **PARCIAL** — Bootstrap FluxCD via the Terraform `flux` provider.
  **= Cambio de alcance: FluxCD se instaló para una demo local, no mediante Terraform.**
- ✅ **REALIZADO** — Run `terraform fmt`, `validate`, `tflint`, and `checkov` in CI.
- Local alternative: `minikube start --nodes 3` for developer testing.

### Phase 2 – Kubernetes workloads
- ✅ **REALIZADO** — Add `deploy/` (Kustomize base + `dev`/`prod` overlays) or Helm charts for:
  web, API, worker, ConfigMaps, Services, Ingress.
- ✅ **REALIZADO** — Replace HAProxy + Keepalived with Service/Ingress (Traefik ships with K3s)
  and MetalLB for a VIP on bare metal.
- ✅ **REALIZADO** — Set resource requests/limits, liveness/readiness probes, HPAs,
  PodDisruptionBudgets, and topology spread constraints.
- ✅ **REALIZADO** — Deploy data tier via operators: MariaDB Operator (Galera) with
  MaxScale/ProxySQL, MongoDB Community Operator (replica set), Redis
  Sentinel/operator, RabbitMQ Cluster Operator.
- 🟡 **PARCIAL** — Add NetworkPolicies (default-deny, explicit allows per tier).
  **= Parcial: políticas definidas, pero no se probó default-deny con todos los permisos entre capas.**

### Phase 3 – Queues
- ✅ **REALIZADO** — Deploy RabbitMQ (3 replicas, quorum queues, persistent volumes).
- ✅ **REALIZADO** — Add a `worker/` service; add publisher code to
  [index.js](./application/index.js).
- ✅ **REALIZADO** — Define exchanges, queues, DLQs, and message schemas in version control.
- 🟡 **PARCIAL** — Add queue depth, consumer lag, and DLQ alerts.
  **= Limitación de observabilidad: no se probó emisión y recepción de alertas de cola, consumidores y DLQ.**
- ➖ **OPCIONAL** — Autoscale workers on queue depth (KEDA, optional).
  **= Opcional no implementado: KEDA queda fuera del alcance ensayado.**

### Phase 4 – CI/CD with GitHub Actions
- ✅ **REALIZADO** — `ci.yml` on PRs: lint, unit tests, build images, Trivy image scan,
  `terraform validate`, `kubeconform` on manifests.
- 🟡 **PARCIAL** — `release.yml` on `main`: build and push images to GHCR, sign with cosign,
  generate SBOM, then commit the new image tag to the GitOps path (or let Flux
  image automation do it).
  **= Parcial: GHCR, cosign y SBOM configurados y publicación exitosa; no se probó el commit automático de etiqueta GitOps.**
- 🟡 **PARCIAL** — Use OIDC to cloud/registry; no long-lived credentials in repo secrets
  where avoidable.
  **= Parcial: OIDC previsto en Terraform, sin autenticación real hacia proveedor verificada.**
- 🟡 **PARCIAL** — `terraform plan` comment on PRs; `apply` only from protected `main` with
  manual approval.
  **= Parcial: workflow plan/apply preparado; faltan ejecución real en PR y comprobación de controles de protección.**
- ➖ **OPCIONAL** — Optional Jenkins alternative is out of scope unless a self-hosted
  requirement appears.
  **= Opcional, no aplica: el proyecto usa GitHub Actions y no requiere Jenkins.**

### Phase 5 – GitOps with FluxCD

**Fase opcional.**
Use cases to implement:
- 🟡 **PARCIAL** — **Cluster bootstrap**: `clusters/<env>/` holds Flux `GitRepository` and
  `Kustomization` objects; Terraform only bootstraps Flux itself.
  **= Parcial: GitRepository y Kustomization verificados con Git local y GitHub. Falta bootstrap de Flux mediante Terraform.**
- ⬜ **PENDIENTE** — **Environment promotion**: `dev` tracks `main`; `prod` tracks tags or a
  `release` branch, with PR approval as the promotion gate.
  **= Pendiente: promoción dev→prod y aprobación PR no comprobadas.**
- ⬜ **PENDIENTE** — **Image automation**: `ImageRepository`, `ImagePolicy`,
  `ImageUpdateAutomation` to update tags in Git.
  **= Pendiente: automatización ImageRepository/ImagePolicy/ImageUpdateAutomation no probada.**
- ⬜ **PENDIENTE** — **Dependency ordering**: `dependsOn` chain — operators → data tier →
  queues → apps → observability configs.
  **= Pendiente: orden completo dependsOn para todas las capas no verificado.**
- 🟡 **PARCIAL** — **Drift correction & rollback**: manual `kubectl` changes are reverted;
  rollback is `git revert`.
  **= Parcial: rollback Git v2→v1 comprobado; no se probó por separado la corrección automática de drift manual.**
- ⬜ **PENDIENTE** — **Secrets**: SOPS (age) or External Secrets with Flux decryption.
  **= Pendiente: SOPS o External Secrets no se verificaron como gestión de secretos para Flux.**
- ⬜ **PENDIENTE** — **Notifications**: Flux `Provider`/`Alert` to Slack/GitHub commit status.
  **= Pendiente: avisos automáticos Flux a Slack o GitHub no comprobados.**

### Phase 6 – Observability (OpenTelemetry + LGTM)
- 🟡 **PARCIAL** — Deploy `grafana/lgtm`-style stack via Helm (Loki, Tempo, Mimir, Grafana)
  managed by Flux; Alloy or the OTel Collector as the gateway.
  **= Parcial: LGTM, Mimir y OTel funcionan en el overlay de laboratorio. Falta gestionarlos con Helm y Flux.**
- 🟡 **PARCIAL** — Instrument with OpenTelemetry:
  - Node.js API: `@opentelemetry/sdk-node` auto-instrumentation (HTTP, Redis,
    MySQL, MongoDB, AMQP) with context propagation through RabbitMQ message
    headers.
  - Nginx: `ngx_otel_module` to start/continue `traceparent`.
  - Browser: `@opentelemetry/sdk-trace-web`, replacing the custom trace headers
    and UI in [catalog.js](./web/catalog.js).
  **= Parcial: instrumentación preparada sin traza end-to-end de navegador, Nginx, Node.js, RabbitMQ y datos.**
- 🟡 **PARCIAL** — OTel Collector as DaemonSet (agent) + Deployment (gateway): OTLP in;
  traces → Tempo, metrics → Mimir, logs → Loki. Add `k8sattributes` processor.
  **= Parcial: Agente y gateway Ready. Tempo y Loki devolvieron datos y Mimir devolvió métricas RabbitMQ. Falta verificar la cobertura completa y la continuidad de la ingesta.**
- 🟡 **PARCIAL** — Dashboards: RED metrics per service, cache hit rate, Galera cluster
  health, RabbitMQ depth, node/pod saturation. Alerts via Grafana/Alertmanager.
  **= Parcial: dashboard de seis paneles disponible y métricas RabbitMQ verificadas. Faltan alertas, caché, Galera y saturación.**
- ⬜ **PENDIENTE** — Define SLOs (e.g. p95 latency, availability) and burn-rate alerts.
  **= Pendiente: falta medir SLO y alertas de burn-rate.**
- 🟡 **PARCIAL** — Nagios: keep as an **external** black-box monitor (HTTP, TLS expiry,
  Kubernetes API reachability) outside the cluster, porting checks from
  [architecture.cfg](./nagios/architecture.cfg). Avoid duplicating in-cluster
  metrics alerting.
  **= Parcial: Nagios anterior monitoriza Compose; no se probó monitoreo externo continuo de K3s.**

### Phase 7 – Security
- 🟡 **PARCIAL** — Deploy Wazuh (manager, indexer, dashboard) via Helm/manifests in a
  dedicated namespace; Wazuh agents as a DaemonSet on every node.
  **= Demostración Docker aislada con manager, indexer, dashboard y un agente. Queda pendiente instalarlos en K3s y cubrir todos sus nodos.**
- 🟡 **PARCIAL** — Enable FIM, vulnerability detection, rootcheck, Kubernetes/container and
  audit-log ingestion; forward K3s audit logs to Wazuh.
  **= Wazuh indexó una alerta sintética enviada por el agente. Quedan pendientes FIM, rootcheck, vulnerabilidades y auditoría de K3s.**
- ⛔ **LIMITACIÓN TÉCNICA** — Integrate Wazuh alerts with Grafana/Slack; tune rules and active
  response conservatively.
  **= Integración de alertas con Grafana/Slack, ajuste de reglas y respuesta activa pendientes.**
- 🟡 **PARCIAL** — Cluster hardening: Pod Security Admission `restricted`, non-root
  containers, read-only root FS, RBAC least privilege, CIS benchmark via
  kube-bench.
  **= Parcial: contenedores no-root, FS de solo lectura y RBAC configurados; faltan PSA restricted y CIS/kube-bench completos.**
- ✅ **REALIZADO** — TLS via cert-manager at ingress; mTLS between services (optional mesh).
- 🟡 **PARCIAL** — Least-privilege MongoDB/Redis/MariaDB users; secrets in SOPS/External
  Secrets (resolves ToDo item 6).
  **= Parcial: usuarios y Secrets disponibles, sin gestión integral SOPS/External Secrets probada.**
- 🟡 **PARCIAL** — API authentication and rate limiting at the ingress.
  **= Parcial: hay autenticación y límites de ingreso configurados, pero no hay matriz completa de pruebas de políticas.**
- 🟡 **PARCIAL** — Supply chain: Trivy in CI, cosign signature verification (Kyverno
  policy), Dependabot.
  **= Parcial: Trivy ejecutado y firmas API/web de GHCR verificadas con Cosign. Quedan pendientes la admisión por firma en el clúster y Dependabot.**

### Phase 8 – Cutover and validation
- 🟡 **PARCIAL** — Run Compose and K3s in parallel; shift traffic gradually via DNS weights.
  **= Parcial: Compose y K3s coexistieron, pero no hubo corte gradual por DNS ponderado.**
- 🟡 **PARCIAL** — Port the [resilience-lab](./resilience-lab/README.md) scenarios to
  Kubernetes (pod/node kill via Chaos Mesh or Litmus) and verify SLOs.
  **= El catálogo sigue con 5/6 escenarios aprobados. La pérdida de un servidor etcd se probó en el laboratorio separado. La caída de un agente del catálogo sigue pendiente por sus PV locales y la falta de una ruta de encendido comprobada.**
- ✅ **REALIZADO** — Test backup/restore for MariaDB, MongoDB, and RabbitMQ definitions.
  **= Realizado en contenedores aislados: 12 productos, 5 reseñas y definiciones de 9 colas quorum. Las definiciones excluyen mensajes.**
- 🟡 **PARCIAL** — Write runbooks: deploy, rollback, node loss, queue backlog, security
  incident.
  **= Parcial: hay guías, pero faltan ensayos de pérdida total de nodo, backlog e incidente de seguridad.**
- ✅ **REALIZADO** — Decommission HAProxy/Keepalived containers from the production path.

## Proposed repository layout

```text
infra/terraform/{modules,envs/dev,envs/prod}
clusters/{dev,prod}/            # Flux entrypoints
deploy/{base,overlays/dev,overlays/prod}
deploy/platform/{operators,rabbitmq,observability,wazuh,cert-manager}
worker/                          # queue consumer
.github/workflows/{ci.yml,release.yml,terraform.yml}
```

## Suggested order

1. Phase 0 and 1 (images, Terraform, K3s).
2. Direct staged deployment with Helm and Kustomize.
3. Phase 2 (stateless apps, then data operators).
4. Phase 4 (CI/CD) alongside Phase 2.
5. Phase 6 (OTel + LGTM) before introducing queues, so queue work is traceable.
6. Phase 3 (RabbitMQ + worker).
7. Phase 7 (Wazuh and hardening), then Phase 8 cutover.
