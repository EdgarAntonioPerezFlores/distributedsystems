# Cumplimiento del plan de migración de plataforma

> **Registro histórico de la implementación.** Las tablas de este documento conservan resultados de etapas anteriores. Para la evaluación de la entrega, consultar el [estado final de los 49 requisitos](estado-plan/README.md) (39 realizados y 10 parciales). Las evidencias de esta página se mantienen como antecedentes; cuando un estado difiera, prevalece la matriz final.

Comparamos los requisitos del [plan de migración](../PLATFORM-MIGRATION-PLAN.md) con lo que implementamos y lo que conseguimos probar. En las tablas indicamos cuándo un componente quedó solo configurado y qué pruebas faltan.

Probamos K3s en la red de casa con **un servidor y dos agentes**. La laptop nueva de Edgar sustituyó a la de Daniela y alojó temporalmente `catalog-agent-daniela` en WSL2. Probamos FluxCD como fase opcional, según lo acordado con el profesor, usando un repositorio Git local.

## Resumen por fases

| Fase | Estado | Qué comprobamos y qué falta |
|---|---|---|
| 0. Prerrequisitos | **Parcial** | Probamos contenedores no-root, sondas y configuración externa. Falta revisar las etiquetas y el endurecimiento de todas las imágenes. |
| 1. Terraform y K3s HA | **Parcial** | Validamos la IaC. Probamos el quórum y la recuperación de tres miembros etcd en un laboratorio separado. Quedan pendientes el aprovisionamiento completo por Terraform y la distribución entre hosts. |
| 2. Workloads Kubernetes | **Operativa, con controles pendientes** | Probamos la aplicación, la VIP, TLS y los operadores de datos. Queda pendiente verificar las políticas de red y el comportamiento del HPA y los PDB bajo carga. |
| 3. Colas | **Operativa, con monitoreo parcial** | Probamos RabbitMQ y el worker. Quedan por comprobar las alertas de backlog y DLQ, y el escalado por cola si se incorpora. |
| 4. GitHub Actions | **Parcial** | CI y la publicación de imágenes funcionaron en ejecuciones anteriores. Falta comprobar la promoción automática, el estado remoto y el despliegue por GitOps. |
| 5. FluxCD | **Demostración local completada (fase no obligatoria)** | Probamos la reconciliación y el rollback locales y luego el ciclo GitHub → Flux → demo v1 → v2 → rollback. Quedan pendientes la promoción y la automatización de imágenes. |
| 6. Observabilidad LGTM | **Parcial** | Grafana, Loki, Tempo, Mimir y OTel se comprobaron en el laboratorio. Faltan alertas, SLO y trazas completas. |
| 7. Wazuh y seguridad | **Parcial / preparado** | Verificamos TLS y configuramos controles de pods. Probamos los cuatro componentes de Wazuh en Docker y una alerta sintética. Quedan pendientes el despliegue en K3s y la revisión de endurecimiento. |
| 8. Corte y validación | **Parcial** | Pasaron cinco pruebas de resiliencia y la comprobación de respaldos. Restauramos los respaldos en contenedores aislados. Faltan la caída de un nodo completo y el corte gradual de tráfico. |

## Verificación detallada por requisito

### Fase 0 — Prerrequisitos

| Requisito | Estado y comprobaciones |
|---|---|
| Imágenes mínimas, no-root y versionadas para web y API | **Comprobación parcial:** construcción e inspección no-root documentadas; [implementación](AVANCES-IMPLEMENTACION-K3S.md) y [CI](../.github/workflows/ci.yml). El laboratorio usa también etiquetas locales `local-verify`; no se verificó un ciclo íntegro de despliegue productivo con imágenes inmutables. |
| `/healthz` y `/readyz` | **Comprobado:** ambos endpoints respondieron HTTP 200 con validación estricta de TLS. [Evidencias de sesión](evidencias/README.md). |
| Configuración por variables (12-factor) | **Configurado:** la aplicación usa ConfigMap y Secret. La revisión completa de la gestión de secretos queda pendiente. [Manifiestos](../deploy/base/apps.yaml). |
| Registro GHCR y etiquetas por SHA/semver | **Configurado y publicación comprobada previamente:** [release workflow](../.github/workflows/release.yml); las etiquetas y su promoción automática a todos los entornos siguen requiriendo validación. |

### Fase 1 — Terraform / alta disponibilidad del plano de control

| Requisito | Estado y comprobaciones |
|---|---|
| Módulos network, k3s-nodes, flux-bootstrap, storage | **Parcial:** módulos activos network, k3s-nodes y storage en [Terraform](../infra/terraform/); flux-bootstrap se conserva como antecedente por cambio de alcance, no como bootstrap activo. |
| Tres servidores K3s con etcd embebido HA | **Parcial:** el laboratorio aislado de tres servidores toleró la caída de un miembro etcd. El catálogo tiene **un solo servidor K3s y dos agentes**. Si cae el servidor, se pierde el plano de control. Pasar a tres servidores requiere reorganizar el clúster, comprobar respaldos y reservar una ventana para probar la recuperación. |
| Estado remoto bloqueado y entornos dev/prod | **Preparado/parcial:** hay archivo de backend de ejemplo y [workflow Terraform](../.github/workflows/terraform.yml), pero no constan backend real, bloqueo y promoción aplicados y verificados para ambos entornos. |
| Bootstrap Flux por proveedor Terraform | **Demostrado en laboratorio:** [Terraform provider `fluxcd/flux` aplicó bootstrap real](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167985632) a un K3s temporal; los controladores y recursos GitRepository/Kustomization quedaron Ready. **No** se aplicó a producción. |
| `fmt`, `validate`, TFLint, Checkov en CI | **Comprobado en ejecución previa:** [CI](../.github/workflows/ci.yml) y [resultados](RESULTADOS.md). Una ejecución anterior no certifica automáticamente todos los commits posteriores. |

### Fase 2 — Cargas Kubernetes

| Requisito | Estado y comprobaciones |
|---|---|
| Kustomize/Helm: web, API, worker, ConfigMap, Service, Ingress | **Comprobado:** web y API 3/3, worker, rutas HTTPS; [base](../deploy/base/apps.yaml) y [cierre](evidencias/README.md). |
| Sustituir HAProxy/Keepalived de la ruta K3s por Traefik + MetalLB | **Comprobado en K3s:** VIP y HTTPS/TLS estricto; Compose histórico se conserva como laboratorio anterior, no es la entrada del catálogo K3s. |
| Requests/limits, probes, HPA, PDB, dispersión topológica | **Configurados:** visibles en [base](../deploy/base/apps.yaml). No hay evidencia suficiente de escalado HPA bajo carga ni de que un PDB garantice la supervivencia de todo el clúster. |
| MariaDB Galera/MaxScale, MongoDB, Redis Sentinel, RabbitMQ Operator | **Comprobado:** Galera 3 Primary/Synced, Mongo 1 Primary + 2 Secondary, Redis/Sentinel y RabbitMQ 3 nodos; [sesión](evidencias/README.md). |
| NetworkPolicies default-deny y permisos mínimos entre capas | **Configurado en parte:** los manifiestos incluyen políticas de red. Falta probar el aislamiento de todas las rutas y namespaces. |

### Fase 3 — Mensajería y workers

| Requisito | Estado y comprobaciones |
|---|---|
| RabbitMQ 3 réplicas, quorum queues y PV | **Comprobado:** operador `AllReplicasReady=True`, tres miembros, nueve colas durables/quorum en la sesión final; [manifiesto](../deploy/platform/queues/broker.yaml). |
| Publisher, worker, idempotencia, reintentos y DLQ | **Comprobado parcialmente:** worker e idempotencia de reseñas verificados; [matriz](MATRIZ-PRUEBAS-PRESENCIALES.md) y [esquema](../deploy/platform/queues/events.schema.json). Queda por probar cada ruta de reintento y DLQ con errores reales. |
| Invalidación y calentamiento de caché mediante eventos | **Implementado en el flujo del catálogo:** se probó la consulta y la recuperación de Redis; faltan métricas de comportamiento ante avalanchas de solicitudes y pruebas específicas para todas las rutas previstas en el plan. |
| Alertas de profundidad, consumidores y DLQ | **Preparadas:** hay configuración de observabilidad. Falta comprobar que las alertas se emitan y lleguen a su destino. |
| KEDA | **Opcional:** queda fuera de las pruebas del alcance mínimo. |

### Fase 4 — GitHub Actions

| Requisito | Estado y comprobaciones |
|---|---|
| CI: pruebas, Terraform, kubeconform, Trivy | **Implementado y ejecutado previamente:** [ci.yml](../.github/workflows/ci.yml); ver enlace a ejecución en [resultados](RESULTADOS.md). |
| Release: GHCR, cosign y SBOM | **Configurado con publicación exitosa previa:** [release.yml](../.github/workflows/release.yml). Se verificaron las firmas de API y web en GHCR con Cosign. Falta exigir firmas en la admisión del clúster. |
| Commit automático de nuevas etiquetas en ruta GitOps | **Pendiente:** publicar imágenes no equivale a actualizar y reconciliar automáticamente el catálogo desde GitHub. |
| OIDC, plan en PR, apply desde main protegido | **Parcial:** [la API autenticada confirmó main protegida y la revisión obligatoria de `catalog-apply`](evidencias/cierre-final/terraform-gate-autenticada-4.4.txt). La guarda reforzada rechaza la omisión administrativa. Faltan el plan real comentado en un PR, una prueba inocua de bloqueo en GitHub Actions y la federación OIDC cloud. |

### Fase 5 — FluxCD (mejora voluntaria)

| Requisito | Estado y comprobaciones |
|---|---|
| Cuatro controladores FluxCD operativos | **Comprobado:** cuatro controladores Ready en la sesión. |
| Reconciliación Git v1→v2→rollback | **Comprobado localmente:** Gitea Smart HTTP, `GitRepository` y `Kustomization` Ready; [demostración](GITOPS-FLUXCD.md). |
| Bootstrap completo GitHub/Terraform, promoción dev→prod | **Bootstrap comprobado en aislamiento:** Terraform realizó el bootstrap y reconcilió los objetos [en un K3s temporal](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167985632). Sigue **sin comprobarse** la promoción dev→prod y la aplicación del catálogo principal mediante Flux. |
| ImageRepository/ImagePolicy/ImageUpdateAutomation, SOPS, notificaciones | **Parcial:** la [prueba aislada SOPS/age con Flux](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167099177) terminó en PASS y eliminó su rama temporal. La [notificación GitHub status](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167285386) también terminó PASS en K3s aislado. La [automatización de imagen de Flux](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167556233) también registró PASS con commit Git real en rama temporal. Los tres ensayos son aislados; no acreditan integración productiva ni migración de secretos reales. |

### Fase 6 — OpenTelemetry y LGTM

| Requisito | Estado y comprobaciones |
|---|---|
| Instrumentación Node.js, navegador y Nginx | **Parcial:** hay instrumentación en código/manifiestos; faltan trazas end-to-end verificadas entre navegador, API, colas y bases de datos. |
| Collector agent + gateway, k8sattributes y exportación | **Parcial:** agente y gateway Ready en el servidor de laboratorio. Se observaron métricas, trazas y logs. Falta probar la cobertura completa. [Manifiesto](../deploy/platform/observability/stack.yaml). |
| Loki, Tempo, Mimir, Grafana, dashboards, alertas y SLO | **Pendiente:** falta comprobar pods Ready, consultas, dashboards y alertas, y medir los SLO y la tasa de consumo del presupuesto de error (burn rate). |
| Nagios externo a K3s | **Parcial:** se conserva Nagios histórico de Compose; no consta sonda externa K3s continua con TLS/API y eventos correlacionados. |

### Fase 7 — Seguridad

| Requisito | Estado y comprobaciones |
|---|---|
| Wazuh manager, indexer, dashboard y agentes en cada nodo | **Parcial:** hay un manifiesto del [agente](../deploy/platform/wazuh/agent.yaml). Manager, indexer, dashboard y un agente probados en Docker aislado. Falta el DaemonSet en K3s. |
| FIM, vulnerabilidades, rootcheck, auditoría | **Parcial:** el laboratorio Wazuh registró FIM, SCA e inventario. Wazuh registró un evento real de auditoría del API server K3s aislado. Quedan pendientes el feed de vulnerabilidades y el envío automático de auditoría desde los nodos. [Evidencias](estado-plan/README.md). |
| Envío de alertas Wazuh a Grafana | **Verificado:** la regla personalizada 100101 generó una alerta que llegó al webhook y Grafana recuperó exactamente el mismo ID de Loki. La respuesta activa quedó deshabilitada en la prueba. [Registro](evidencias/cierre-final/wazuh-grafana-7.3.txt). |
| Pod Security, no-root, FS read-only, RBAC, CIS | **Parcial:** configuramos controles de pods. Falta completar la evaluación CIS con kube-bench y comprobar que las políticas se apliquen en todos los namespaces. [Manifiestos](../deploy/base/apps.yaml). |
| TLS cert-manager, usuarios mínimos, gestión de secretos | **Parcial:** TLS del ingreso verificado y Secrets de Kubernetes presentes. SOPS/age fue demostrado solo en laboratorio aislado; los secretos reales requieren integración y revisión de privilegios (mTLS es opcional). |
| Autenticación y rate limiting de API, Trivy, cosign/Kyverno, Dependabot | **Verificado con límites:** 401/200/429 en laboratorio aislado; Trivy y firma Cosign previos. La [admisión Kyverno con política real](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167828446) validó una imagen GHCR firmada y rechazó otra referencia no verificable. Dependabot tiene configuración para cinco ecosistemas/directorios; no se demostró aún un PR de actualización ni la admisión Kyverno en el clúster principal. |

### Fase 8 — Corte y aceptación

| Requisito | Estado y comprobaciones |
|---|---|
| Compose + K3s en paralelo y corte gradual DNS | **Parcial:** se conservaron ambos laboratorios; no hay evidencia de corte ponderado por DNS o desmantelamiento de Compose en la ruta histórica. |
| Resiliencia de pods/servicios y mediciones | **5/6 pruebas aprobadas:** API, Galera, MongoDB, Redis, RabbitMQ. **Caída completa de nodo pendiente** por riesgo de perder el quórum, antiafinidad estricta y siete PVC locales del agente WSL; [matriz](MATRIZ-PRUEBAS-PRESENCIALES.md). |
| Backups y restauración | **Respaldos comprobados:** los SHA-256 de SQL, del archivo MongoDB y de las definiciones RabbitMQ coincidieron. La restauración aislada recuperó 12 productos, 5 reseñas y las definiciones de 9 colas. Quedaron fuera de las copias los mensajes de RabbitMQ y parte del estado de los PVC. |
| Runbooks de despliegue, rollback, nodo, backlog e incidente | **Parcial:** existen guías de ejecución y recuperación; no se ha ensayado cada procedimiento final en el entorno completo. |
| Dejar de usar HAProxy/Keepalived en ruta productiva K3s | **Comprobado para la entrada K3s:** Traefik y MetalLB gestionan el tráfico; los servicios heredados de Compose no equivalen a la ruta de producción K3s. |
| Reinicio integral y continuidad sin laptop sustituta | **Pendiente:** siete PVC `local-path` dependen del tercer agente. Antes de retirar WSL, hay que migrar los datos y verificar que se puedan recuperar. |

## Resultados comprobados y límites de interpretación

- **Nodos:** `catalog-server-1`, `k3s-agent-edgar` y `catalog-agent-daniela`, tres Ready y malla 6/6. **El plano de control depende de un único servidor.**
- **Aplicación:** web 3/3, API 3/3, un worker Ready y 20 PVC `Bound` distribuidos en los tres nodos al cierre.
- **HTTPS:** VIP MetalLB, Traefik y TLS estricto; salud profunda SQL/Mongo/Redis en verdadero.
- **Datos:** Galera Primary/Synced 3/3, Mongo 1+2, Sentinel y RabbitMQ 3 miembros; comprobaciones de idempotencia AMQP.
- **Rendimiento desde Windows:** seis corridas en total. La primera prueba de rendimiento devolvió **29 respuestas correctas de 30 y un HTTP 503**. Las dos repeticiones dieron 30/30. El registro conserva el fallo.
- **Resiliencia:** cinco escenarios de pods/servicios aprobados; **la pérdida completa de un nodo no se simuló**.
- **Backups privados:** SQL, Mongo y definiciones RabbitMQ verificados. Los backups no se suben a GitHub y no sustituyen una restauración de prueba.

## Por qué no se completó todo el plan

1. **Plano de control.** El clúster tiene un solo servidor y el tercer nodo es un agente temporal en WSL2. Probar etcd en alta disponibilidad requiere aprovisionar tres servidores y ensayar la recuperación.
2. **Persistencia y quórum.** Los PVC `local-path` dependen del disco de cada nodo. La antiafinidad estricta y el quórum de los servicios condicionan tanto la prueba de caída completa como la retirada del agente.
3. **Recursos.** Comprobamos LGTM en el servidor del laboratorio y Wazuh en una demostración Docker temporal. El Wazuh permanente en K3s requiere dimensionar el consumo junto al catálogo y LGTM.
4. **Automatización.** CI y la publicación en GHCR funcionaron. También probamos FluxCD con Git local. Falta comprobar el flujo completo desde la imagen publicada hasta la promoción y la reconciliación del catálogo principal.
5. **Pruebas de aceptación.** Las alertas y la auditoría con Wazuh, el reinicio integral con comprobación de datos y el cambio gradual de tráfico requieren entornos y ventanas de prueba autorizados.

## Recomendación de cierre

La migración de Compose a K3s dejó un catálogo funcional. Probamos el acceso HTTPS, las cargas de aplicación, las bases de datos, las colas y el worker. El repositorio en GitHub reúne la documentación y los resultados de los clientes. Las fases 1, 4, 6, 7 y 8 siguen incompletas por las razones descritas arriba.

Antes de limpiar la laptop, hay que preservar el tercer nodo o migrar sus datos. La restauración aislada ya comprobó los datos incluidos en los respaldos lógicos. Con recursos suficientes, el siguiente paso sería evaluar tres servidores con etcd en alta disponibilidad y ensayar la recuperación de un nodo sin perder el quórum. También quedan por probar la observabilidad y los controles de seguridad en funcionamiento, y por cerrar el flujo de CI/CD y GitOps.

Referencias centrales: [plan](../PLATFORM-MIGRATION-PLAN.md), [arquitectura](ARQUITECTURA.md), [implementación](AVANCES-IMPLEMENTACION-K3S.md), [matriz de pruebas](MATRIZ-PRUEBAS-PRESENCIALES.md), [evidencias](evidencias/README.md), [guía de arranque](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md).

La [ampliación de pruebas](evidencias/ampliacion-k3s/README.md) recoge la demostración posterior desde GitHub y los resultados de observabilidad, seguridad y recuperación.

[Resultados de Wazuh y laboratorio etcd](evidencias/entrega-ha/README.md).
