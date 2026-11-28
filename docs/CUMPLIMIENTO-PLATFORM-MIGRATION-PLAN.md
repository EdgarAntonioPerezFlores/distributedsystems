# Cumplimiento del plan de migración de plataforma

Esta matriz contrasta los requisitos de [PLATFORM-MIGRATION-PLAN.md](../PLATFORM-MIGRATION-PLAN.md) con el código, las configuraciones y las pruebas documentadas en el repositorio. Distingue **desplegado y comprobado**, **parcial**, **preparado pero no validado en ejecución** y **pendiente**. La existencia de un manifiesto o workflow no equivale por sí misma a una prueba de funcionamiento.

El alcance demostrado es un **laboratorio K3s de tres nodos (un servidor y dos agentes)** en red doméstica. El agente `catalog-agent-daniela` se ejecutó temporalmente en WSL2 de una laptop sustituta, **no en el equipo de Daniela ni en una sesión universitaria con ella**. La demostración GitOps de FluxCD se ejecutó contra un repositorio Git local; FluxCD quedó como **fase no obligatoria según la indicación docente registrada en el plan**, aunque se probó voluntariamente.

## Resumen por fases

| Fase | Estado | Conclusión |
|---|---|---|
| 0. Prerrequisitos | **Parcial / esencial comprobado** | Contenedores no-root, sondas y configuración externa; falta certificar integralmente la estrategia de etiquetas y endurecimiento de todas las imágenes. |
| 1. Terraform y K3s HA | **Parcial** | IaC validada; el laboratorio actual no usa tres servidores con etcd de alta disponibilidad ni se acreditó el aprovisionamiento íntegro por Terraform. |
| 2. Workloads Kubernetes | **Operativa, con controles pendientes** | Aplicación, VIP, TLS y operadores de datos probados; validar políticas de red y comportamiento real de autoscaling/PDB bajo carga. |
| 3. Colas | **Operativa, con monitoreo parcial** | RabbitMQ y worker probados; faltan evidencias de alertas de backlog/DLQ y eventual escalado por cola. |
| 4. GitHub Actions | **Parcial** | CI y publicación de imágenes tuvieron ejecuciones exitosas; falta comprobar automatización completa de promoción, estado remoto y despliegue por GitOps. |
| 5. FluxCD | **Demostración local completada (fase no obligatoria)** | Reconciliación y rollback locales probados; bootstrap/promoción/automatización de imágenes desde GitHub no comprobados. |
| 6. Observabilidad LGTM | **Preparada, no comprobada en clúster** | Hay manifiestos e instrumentación, pero no evidencia final de Grafana, Loki, Tempo, Mimir y canalización de telemetría funcionando conjuntamente. |
| 7. Wazuh y seguridad | **Parcial / preparado** | TLS y controles de pods presentes; no consta despliegue completo y funcional del stack Wazuh ni auditoría integral de endurecimiento. |
| 8. Corte y validación | **Parcial** | Se probaron cinco escenarios de resiliencia y respaldos; caída de nodo, restauración aislada y corte gradual de tráfico pendientes. |

## Verificación detallada por requisito

### Fase 0 — Prerrequisitos

| Requisito | Estado y evidencia / motivo |
|---|---|
| Imágenes mínimas, no-root y versionadas para web y API | **Comprobación parcial:** construcción e inspección no-root documentadas; [implementación](AVANCES-IMPLEMENTACION-K3S.md) y [CI](../.github/workflows/ci.yml). El laboratorio usa también etiquetas locales `local-verify`; no se verificó un ciclo íntegro de despliegue productivo con imágenes inmutables. |
| `/healthz` y `/readyz` | **Comprobado:** endpoints y comprobaciones HTTPS estrictas con resultado 200; [evidencias de sesión](evidencias/README.md). |
| Configuración por variables (12-factor) | **Implementado en lo esencial:** ConfigMap y Secret en [manifiestos](../deploy/base/apps.yaml); evitar interpretar esto como auditoría completa de secretos. |
| Registro GHCR y etiquetas por SHA/semver | **Configurado y publicación comprobada previamente:** [release workflow](../.github/workflows/release.yml); las etiquetas y su promoción automática a todos los entornos siguen requiriendo validación. |

### Fase 1 — Terraform / alta disponibilidad del plano de control

| Requisito | Estado y evidencia / motivo |
|---|---|
| Módulos network, k3s-nodes, flux-bootstrap, storage | **Parcial:** módulos activos network, k3s-nodes y storage en [Terraform](../infra/terraform/); flux-bootstrap se conserva como antecedente por cambio de alcance, no como bootstrap activo. |
| Tres servidores K3s con etcd embebido HA | **NO cumplido:** hay tres nodos `Ready`, pero **un solo servidor K3s y dos agentes**. Caída del único servidor implica pérdida del plano de control. Requiere reorganización y ensayos de recuperación; no hacerlo antes de la entrega sin ventana y respaldos. |
| Estado remoto bloqueado y entornos dev/prod | **Preparado/parcial:** hay archivo de backend de ejemplo y [workflow Terraform](../.github/workflows/terraform.yml), pero no constan backend real, bloqueo y promoción aplicados y verificados para ambos entornos. |
| Bootstrap Flux por proveedor Terraform | **No se usa en el despliegue operativo:** Flux se instaló para demostración local y por ruta separada. |
| `fmt`, `validate`, TFLint, Checkov en CI | **Comprobado en ejecución previa:** [CI](../.github/workflows/ci.yml) y [resultados](RESULTADOS.md). Una ejecución anterior no certifica automáticamente todos los commits posteriores. |

### Fase 2 — Cargas Kubernetes

| Requisito | Estado y evidencia / motivo |
|---|---|
| Kustomize/Helm: web, API, worker, ConfigMap, Service, Ingress | **Comprobado:** web y API 3/3, worker, rutas HTTPS; [base](../deploy/base/apps.yaml) y [cierre](evidencias/README.md). |
| Sustituir HAProxy/Keepalived de la ruta K3s por Traefik + MetalLB | **Comprobado en K3s:** VIP y HTTPS/TLS estricto; Compose histórico se conserva como laboratorio anterior, no es la entrada del catálogo K3s. |
| Requests/limits, probes, HPA, PDB, dispersión topológica | **Configurados:** visibles en [base](../deploy/base/apps.yaml). No hay evidencia suficiente de escalado HPA bajo carga ni de que un PDB garantice la supervivencia de todo el clúster. |
| MariaDB Galera/MaxScale, MongoDB, Redis Sentinel, RabbitMQ Operator | **Comprobado:** Galera 3 Primary/Synced, Mongo 1 Primary + 2 Secondary, Redis/Sentinel y RabbitMQ 3 nodos; [sesión](evidencias/README.md). |
| NetworkPolicies default-deny y permisos mínimos entre capas | **Parcial/configurado:** existen políticas en los manifiestos; no se documentó una prueba exhaustiva de aislamiento efectivo de todas las rutas y namespaces. |

### Fase 3 — Mensajería y workers

| Requisito | Estado y evidencia / motivo |
|---|---|
| RabbitMQ 3 réplicas, quorum queues y PV | **Comprobado:** operador `AllReplicasReady=True`, tres miembros, nueve colas durables/quorum en la sesión final; [manifiesto](../deploy/platform/queues/broker.yaml). |
| Publisher, worker, idempotencia, reintentos y DLQ | **Comprobado parcialmente:** worker e idempotencia de reseñas verificados; [matriz](MATRIZ-PRUEBAS-PRESENCIALES.md) y [esquema](../deploy/platform/queues/events.schema.json). No se acreditó una prueba de todas las rutas de reintento y DLQ bajo error real. |
| Invalidación y calentamiento de caché mediante eventos | **Implementado en el flujo del catálogo:** se probó la consulta y la recuperación de Redis; faltan métricas de comportamiento ante avalanchas de solicitudes y pruebas específicas para todas las rutas previstas en el plan. |
| Alertas de profundidad, consumidores y DLQ | **Preparadas/no comprobadas operativamente:** hay configuración de observabilidad; no consta alerta emitida y recibida de extremo a extremo. |
| KEDA | **Opcional, no acreditado**; no se exige como condición del alcance mínimo. |

### Fase 4 — GitHub Actions

| Requisito | Estado y evidencia / motivo |
|---|---|
| CI: pruebas, Terraform, kubeconform, Trivy | **Implementado y ejecutado previamente:** [ci.yml](../.github/workflows/ci.yml); ver enlace a ejecución en [resultados](RESULTADOS.md). |
| Release: GHCR, cosign y SBOM | **Configurado con publicación exitosa previa:** [release.yml](../.github/workflows/release.yml). Verificación integral de firmas y consumo firmado en el clúster pendiente. |
| Commit automático de nuevas etiquetas en ruta GitOps | **Pendiente:** publicar imágenes no equivale a actualizar y reconciliar automáticamente el catálogo desde GitHub. |
| OIDC, plan en PR, apply desde main protegido | **Parcial/preparado:** [terraform.yml](../.github/workflows/terraform.yml) contempla OIDC, runner y entorno de aprobación; faltan evidencias de ejecución y controles reales del entorno protegido. |

### Fase 5 — FluxCD (mejora voluntaria)

| Requisito | Estado y evidencia / motivo |
|---|---|
| Cuatro controladores FluxCD operativos | **Comprobado:** cuatro controladores Ready en la sesión. |
| Reconcilación Git v1→v2→rollback | **Comprobado localmente:** Gitea Smart HTTP, `GitRepository` y `Kustomization` Ready; [demostración](GITOPS-FLUXCD.md). |
| Bootstrap completo GitHub/Terraform, promoción dev→prod | **No comprobado:** el catálogo principal se despliega directamente; la demo Flux está aislada y no representa promoción real entre entornos. |
| ImageRepository/ImagePolicy/ImageUpdateAutomation, SOPS, notificaciones | **No acreditado de extremo a extremo**. No marcar estas opciones como completadas por la mera presencia de manifiestos. |

### Fase 6 — OpenTelemetry y LGTM

| Requisito | Estado y evidencia / motivo |
|---|---|
| Instrumentación Node.js, navegador y Nginx | **Parcial:** hay instrumentación en código/manifiestos; faltan trazas end-to-end verificadas entre navegador, API, colas y bases de datos. |
| Collector agent + gateway, k8sattributes y exportación | **Preparado:** [stack.yaml](../deploy/platform/observability/stack.yaml); no se documentó el funcionamiento completo en el clúster final. |
| Loki, Tempo, Mimir, Grafana, dashboards, alertas y SLO | **No comprobado operativamente:** faltan evidencia de pods Ready, consultas funcionales, dashboard y alertas disparadas/verificadas, así como SLO y burn-rate medidos. |
| Nagios externo a K3s | **Parcial:** se conserva Nagios histórico de Compose; no consta sonda externa K3s continua con TLS/API y eventos correlacionados. |

### Fase 7 — Seguridad

| Requisito | Estado y evidencia / motivo |
|---|---|
| Wazuh manager, indexer, dashboard y agentes en cada nodo | **No comprobado / stack incompleto:** hay manifiesto de [agente](../deploy/platform/wazuh/agent.yaml), no evidencia de despliegue funcional completo de manager, indexer y dashboard. |
| FIM, vulnerabilidades, rootcheck, auditoría, alertas | **Pendiente de validación:** no hay demostración de evento de seguridad detectado y correlacionado. |
| Pod Security, no-root, FS read-only, RBAC, CIS | **Parcial:** controles en [manifiestos](../deploy/base/apps.yaml); no consta una evaluación CIS/kube-bench completa ni enforcement de todos los namespaces. |
| TLS cert-manager, usuarios mínimos, gestión de secretos | **Parcial:** TLS del ingreso verificado y Secrets de Kubernetes presentes; SOPS/External Secrets y mTLS no verificados (mTLS es opcional). |
| Autenticación y rate limiting de API, Trivy, cosign/Kyverno, Dependabot | **Parcial:** existen componentes y workflows, pero no está probada toda la cadena de controles y políticas activas en el clúster. |

### Fase 8 — Corte y aceptación

| Requisito | Estado y evidencia / motivo |
|---|---|
| Compose + K3s en paralelo y corte gradual DNS | **Parcial:** se conservaron ambos laboratorios; no hay evidencia de corte ponderado por DNS o desmantelamiento de Compose en la ruta histórica. |
| Resiliencia de pods/servicios y mediciones | **5/6 pruebas aprobadas:** API, Galera, MongoDB, Redis, RabbitMQ. **Caída completa de nodo pendiente** por riesgo de quorum, antiafinidad estricta y siete PVC locales del agente WSL; [matriz](MATRIZ-PRUEBAS-PRESENCIALES.md). |
| Backups y restauración | **Backups comprobados:** SQL, archivo Mongo y definiciones RabbitMQ con SHA-256 OK. **Restauración en destino aislado no comprobada**. Las definiciones RabbitMQ no contienen mensajes y no se respaldó todo el estado de los PVC. |
| Runbooks de despliegue, rollback, nodo, backlog e incidente | **Parcial:** existen guías de ejecución y recuperación; no se ha ensayado cada procedimiento final en el entorno completo. |
| Dejar de usar HAProxy/Keepalived en ruta productiva K3s | **Comprobado para la entrada K3s:** Traefik y MetalLB gestionan el tráfico; los servicios heredados de Compose no equivalen a la ruta de producción K3s. |
| Reinicio integral y continuidad sin laptop sustituta | **No comprobado:** el tercer agente temporal tiene siete PVC `local-path`; no se debe borrar WSL ni afirmar independencia del clúster antes de migrarlos y verificar su recuperación. |

## Resultados comprobados y límites de interpretación

- **Nodos:** `catalog-server-1`, `k3s-agent-edgar` y `catalog-agent-daniela`, tres Ready y malla 6/6. **Un servidor + dos agentes no es HA de etcd.**
- **Aplicación:** web 3/3, API 3/3, un worker Ready y 20 PVC `Bound` distribuidos en los tres nodos al cierre.
- **HTTPS:** VIP MetalLB, Traefik y TLS estricto; salud profunda SQL/Mongo/Redis en verdadero.
- **Datos:** Galera Primary/Synced 3/3, Mongo 1+2, Sentinel y RabbitMQ 3 miembros; comprobaciones de idempotencia AMQP.
- **Rendimiento desde Windows:** seis corridas; primer intento de 30 solicitudes con **29 correctas y un HTTP 503**, seguido de dos corridas de 30/30. Se conservó la incidencia.
- **Resiliencia:** cinco escenarios de pods/servicios aprobados; **la pérdida completa de un nodo no se simuló**.
- **Backups privados:** SQL, Mongo y definiciones RabbitMQ verificados. Los backups no se suben a GitHub y no sustituyen una restauración de prueba.

## Por qué no se completó todo el plan

1. **Topología y recursos:** el entorno real tiene un único control-plane y un tercer agente WSL temporal; convertirlo en tres servidores etcd HA requiere reprovisionamiento coordinado y pruebas de recuperación. No es una corrección documental.
2. **Riesgo para datos:** volúmenes `local-path`, antiafinidad estricta y quórum de los servicios limitan las pruebas de caída total y la retirada del agente temporal.
3. **Servicios pesados adicionales:** LGTM y Wazuh necesitan recursos, almacenamiento y configuración/operación propios; sus manifiestos no demuestran un despliegue aceptado y operativo.
4. **Integración end-to-end pendiente:** CI y GHCR funcionan, y Flux local funciona, pero la cadena automatizada de imagen → cambios Git → promoción → reconciliación del catálogo principal no se acreditó.
5. **Pruebas de aceptación no realizadas:** restauración aislada, pruebas de alertas y auditoría Wazuh, reinicio integral con conservación de datos y cutover gradual requieren ventanas y entornos de prueba autorizados.

## Recomendación de cierre

**Entrega demostrable:** migración funcional Compose→K3s (cargas, ingreso TLS, datos, colas, worker, validación de clientes, documentación y GitHub), con los límites anteriores explícitos. **No declarar cumplimiento total de las fases 1, 4, 6, 7 u 8.**

Para una siguiente iteración, priorizar: (1) preservar/migrar el tercer nodo antes de limpiar la laptop; (2) mantener y probar respaldos con restauración aislada; (3) evaluar tres servidores etcd HA con recursos suficientes; (4) activar observabilidad y seguridad con pruebas de funcionamiento; (5) cerrar el circuito CI/CD/GitOps y ensayar recuperación de nodo sin comprometer quorum.

Referencias centrales: [plan](../PLATFORM-MIGRATION-PLAN.md), [arquitectura](ARQUITECTURA.md), [implementación](AVANCES-IMPLEMENTACION-K3S.md), [matriz de pruebas](MATRIZ-PRUEBAS-PRESENCIALES.md), [evidencias](evidencias/README.md), [guía de arranque](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md).
