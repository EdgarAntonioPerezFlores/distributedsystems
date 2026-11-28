# Estado de la implementación del plan de migración

En este archivo anotamos los avances de cada fase del [plan de migración](../../PLATFORM-MIGRATION-PLAN.md): qué implementamos, qué pruebas funcionaron y qué quedó pendiente. El plan conserva las casillas originales y aquí explicamos los resultados.

El catálogo se probó en K3s con un servidor y dos agentes. Además, hicimos pruebas de Wazuh y de tres miembros etcd en laboratorios separados. Esas pruebas no forman parte del clúster principal. La caída completa de un agente del catálogo tampoco se llegó a ejecutar.

Las salidas y registros se pueden consultar en la [matriz de cumplimiento](../CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md), las [pruebas de K3s](../evidencias/ampliacion-k3s/README.md) y las [pruebas de Wazuh y etcd](../evidencias/entrega-ha/README.md).

## Fase 0 — Prerrequisitos

Evidencia principal: [consultar registros](../evidencias/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 0.1 Imágenes web/API y endpoints de salud | Parcial | imágenes no-root y sondas probadas; falta confirmar imágenes mínimas e inmutables en todos los despliegues. |
| 0.2 Configuración API por variables de entorno | Realizado | La API usa configuración externa en ConfigMap/Secret. |
| 0.3 Registro GHCR y política de etiquetas | Realizado | GHCR y el esquema de etiquetas quedaron elegidos; la publicación de imágenes está probada. |

## Fase 1 — Terraform y plano de control

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 1.1 Módulos Terraform | Parcial | módulos network, k3s-nodes y storage activos; flux-bootstrap quedó como antecedente por cambio de alcance. |
| 1.2 Tres servidores K3s con etcd HA | Parcial | Tres miembros de etcd completaron escritura, pérdida de un miembro y recuperación en un laboratorio aislado de un solo host y sin kubelet. El catálogo principal mantiene un servidor y dos agentes; falta montar tres servidores K3s reales con tolerancia a caída de host. |
| 1.3 Estado remoto y entornos dev/prod | Parcial | backend y entornos preparados, sin prueba de estado remoto bloqueado real en dev/prod. |
| 1.4 Bootstrap FluxCD mediante Terraform | Parcial | FluxCD se instaló para una demo local, no mediante Terraform. |
| 1.5 Validaciones Terraform y seguridad en CI | Realizado | El workflow de CI tuvo ejecuciones exitosas para las validaciones; esto no certifica cada commit posterior. |

## Fase 2 — Cargas de Kubernetes

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/seguridad-y-salud.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 2.1 Web/API/worker y objetos K8s con Helm/Kustomize | Realizado | La aplicación web/API, worker, servicios e ingreso funcionan en el clúster con manifiestos de despliegue. |
| 2.2 Traefik y MetalLB en lugar de HAProxy | Realizado | El tráfico del catálogo K3s entra por Traefik y VIP MetalLB, con HTTPS validado. |
| 2.3 Requests, límites, sondas, HPA y PDB | Realizado | Los recursos, sondas, HPA y PDB están definidos en manifiestos; falta validar su comportamiento bajo carga. |
| 2.4 Operadores de Galera, MongoDB, Redis y RabbitMQ | Realizado | Galera, MongoDB, Redis Sentinel y RabbitMQ funcionan con sus operadores y réplicas verificadas. |
| 2.5 NetworkPolicies por capa | Parcial | La prueba aislada y las sondas sobre el catálogo comprobaron las rutas seleccionadas. Web llegó a la API. API y worker llegaron a SQL, MongoDB, Redis y RabbitMQ, y se rechazó su conexión a web. Falta la matriz completa de permisos. |

## Fase 3 — Colas y workers

Evidencia principal: [consultar registros](../MATRIZ-PRUEBAS-PRESENCIALES.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 3.1 RabbitMQ de tres réplicas con colas quorum | Realizado | RabbitMQ operó con tres miembros, volúmenes y colas quorum. |
| 3.2 Worker y código publicador | Realizado | La API publica eventos y un worker procesa mensajes en el laboratorio. |
| 3.3 Esquemas, exchanges, colas y DLQ en Git | Realizado | Los esquemas y recursos de mensajería están versionados. |
| 3.4 Alertas de cola, consumo y DLQ | Parcial | Se recibió una alerta con datos reales de DLQ y otras tres con casos sintéticos de acumulación, ACK retenido y ausencia de consumidor. Promtool comprobó las expresiones originales. Falta provocar los tres casos con un broker aislado conectado al recolector. |
| 3.5 Escalado por cola con KEDA | Opcional | KEDA queda fuera del alcance ensayado. |

## Fase 4 — GitHub Actions

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/ci-registro.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 4.1 Workflow CI para PR | Realizado | El workflow CI y escaneo Trivy tuvieron una ejecución exitosa documentada. |
| 4.2 Workflow release, GHCR, firma, SBOM y GitOps | Parcial | GHCR, cosign y SBOM configurados y publicación exitosa; no se probó el commit automático de etiqueta GitOps. |
| 4.3 Autenticación OIDC | Parcial | OIDC previsto en Terraform, sin autenticación real hacia proveedor verificada. |
| 4.4 Terraform plan/aplicación controlada | Parcial | workflow plan/apply preparado; faltan ejecución real en PR y comprobación de controles de protección. |
| 4.5 Alternativa Jenkins | Opcional | el proyecto usa GitHub Actions y no requiere Jenkins. |

## Fase 5 — FluxCD / GitOps

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 5.1 Bootstrap GitRepository y Kustomization | Parcial | GitRepository y Kustomization verificados con Git local y GitHub. Falta bootstrap de Flux mediante Terraform. |
| 5.2 Promoción dev a prod | Pendiente | promoción dev→prod y aprobación PR no comprobadas. |
| 5.3 Automatización de imágenes Flux | Parcial | El overlay de producción ya tiene marcadores vinculados a sus ImagePolicy. Kustomize produjo la misma salida con y sin ellos. La prueba de lectura de GHCR encontró cero etiquetas estables compatibles con la política en ambas imágenes. Siguen pendientes el ensayo con etiquetas compatibles, los controladores aislados y una fuente Git con escritura limitada. |
| 5.4 Orden dependsOn entre componentes | Pendiente | orden completo dependsOn para todas las capas no verificado. |
| 5.5 Detección de drift y rollback | Parcial | rollback Git v2→v1 comprobado; no se probó por separado la corrección automática de drift manual. |
| 5.6 Gestión de secretos SOPS/External Secrets | Pendiente | SOPS o External Secrets no se verificaron como gestión de secretos para Flux. |
| 5.7 Notificaciones Flux | Pendiente | avisos automáticos Flux a Slack o GitHub no comprobados. |

## Fase 6 — Observabilidad

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/observabilidad.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 6.1 LGTM con Helm/Flux | Parcial | Grafana, Loki, Tempo, Mimir y OTel quedaron Ready en el overlay del laboratorio y respondieron consultas. No se probó su gestión por Helm/Flux ni su persistencia completa entre recreaciones. |
| 6.2 Instrumentación completa OpenTelemetry | Parcial | Tempo correlacionó Nginx con la API y consultas SQL/MongoDB en una petición HTTP 200. Una traza separada de un HTTP 503 incluyó un span de publicación AMQP y spans del worker. El SDK servido por el catálogo propagó y exportó una traza desde un entorno de navegador simulado. Falta comprobarlo en un navegador real y seguir una escritura completa de reseña. |
| 6.3 Agente y gateway OTel y exportación | Parcial | Agente y gateway Ready. Tempo y Loki devolvieron datos y Mimir devolvió métricas RabbitMQ. Falta verificar la cobertura completa y la continuidad de la ingesta. |
| 6.4 Dashboards y alertas operativas | Parcial | Dashboard de seis paneles disponible, reglas evaluadas y alerta DLQ recibida. Quedan pendientes paneles de caché, Galera y saturación, y la entrega de las demás alertas. |
| 6.5 SLO y alertas burn-rate | Realizado | Grafana evalúa disponibilidad de 99,9 % y un objetivo de 99 % de peticiones de API dentro de 250 ms. Las reglas alertan a 14,4 veces el presupuesto en ventanas de 5 min y 1 h. Promtool verificó tráfico sano, un incidente sostenido y ausencia de tráfico. |
| 6.6 Nagios externo como monitor K3s | Parcial | Nagios anterior monitoriza Compose; no se probó monitoreo externo continuo de K3s. |

## Fase 7 — Seguridad

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 7.1 Wazuh manager, indexer, dashboard y agentes en K3s | Parcial | Wazuh manager, indexer, dashboard y un agente detectaron una alerta sintética en Docker aislado. Falta desplegarlo en Kubernetes y probar DaemonSet en todos los nodos; el catálogo ya consume recursos considerables. |
| 7.2 FIM, rootcheck, vulnerabilidades y auditoría | Parcial | Wazuh indexó una alerta sintética enviada por el agente. Quedan pendientes FIM, rootcheck, vulnerabilidades y auditoría de K3s. |
| 7.3 Alertas Wazuh en Grafana/Slack | Pendiente / limitación | El Wazuh de Docker aislado no se enlazó con Grafana/Slack, no se probaron reglas personalizadas ni respuesta activa. Falta integración con la plataforma y validación de alertas. |
| 7.4 Hardening PSA, FS, RBAC y CIS | Parcial | contenedores no-root, FS de solo lectura y RBAC configurados; faltan PSA restricted y CIS/kube-bench completos. |
| 7.5 TLS en ingress mediante cert-manager | Realizado | La entrada HTTPS usa cert-manager; mTLS entre servicios sigue siendo opcional. |
| 7.6 Privilegios mínimos y gestión de secretos | Parcial | usuarios y Secrets disponibles, sin gestión integral SOPS/External Secrets probada. |
| 7.7 Autenticación y rate limiting de API | Parcial | hay autenticación y límites de ingreso configurados, pero no hay matriz completa de pruebas de políticas. |
| 7.8 Seguridad de cadena de suministro | Parcial | Trivy ejecutado y firmas API/web de GHCR verificadas con Cosign. Quedan pendientes la admisión por firma en el clúster y Dependabot. |

## Fase 8 — Corte y validación

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 8.1 Corte gradual Compose a K3s por DNS | Parcial | Compose y K3s coexistieron, pero no hubo corte gradual por DNS ponderado. |
| 8.2 Resiliencia de pods y pérdida de nodo | Parcial | Cinco pruebas de fallo de servicios aprobaron. El quórum etcd se probó en laboratorio separado, no en el catálogo. La caída completa de `k3s-agent-edgar` requiere copia recuperable de seis PV locales y acceso probado a VirtualBox para encender la VM. |
| 8.3 Pruebas de restauración de backups | Realizado | Restauración aislada: 12 productos SQL, 5 reseñas Mongo y definiciones de 9 colas RabbitMQ. No se respaldaron mensajes. |
| 8.4 Runbooks de incidentes y recuperación | Parcial | hay guías, pero faltan ensayos de pérdida total de nodo, backlog e incidente de seguridad. |
| 8.5 Retirar HAProxy/Keepalived de la ruta K3s | Realizado | La entrada del catálogo K3s ya no usa HAProxy/Keepalived; Compose se conserva como histórico. |

## Límites y forma de continuar

- **Volúmenes:** seis PV locales dependen de `k3s-agent-edgar` y otros siete del agente WSL2. GitHub no contiene el contenido de esos volúmenes.
- **Restauraciones:** se verificaron SQL, MongoDB y definiciones de colas, no todos los mensajes ni todos los PV.
- **Demostraciones aisladas:** el funcionamiento de Wazuh y etcd en Docker no acredita su alta disponibilidad dentro del clúster principal.
- **Alcance FluxCD:** se probó GitHub → FluxCD → v1 → v2 → rollback en una aplicación aislada, no la promoción completa del catálogo dev/prod.

Estos puntos explican las casillas vacías del plan y mantienen separados los resultados medidos de las funciones todavía no comprobadas.


## Verificación de alertas, telemetría y políticas

Los SLO usan las métricas instrumentadas con `job="api"`. Disponibilidad cuenta como error una respuesta HTTP 5xx. Latencia cuenta las peticiones por encima de 250 ms. Las dos ventanas deben superar el umbral. Si falta tráfico, la consulta devuelve ausencia de datos. Las tres reglas nuevas se instalaron por API y quedaron en el ConfigMap de aprovisionamiento. Grafana registró ambas alertas SLO sanas e inactivas durante la lectura. Los casos de incidente y ausencia de tráfico se probaron con series sintéticas en promtool, fuera de Mimir. [Grafana](../evidencias/alertas-slo/grafana.txt) y [Promtool](../evidencias/alertas-slo/promtool.txt).

La regla de DLQ produjo una alerta `firing` en el webhook de prueba con los datos observados y sin publicar mensajes. Se retiraron el receptor, el punto de contacto y la regla temporal al terminar. La prueba de red aislada comprobó acceso antes y después de aplicar la política. [DLQ](../evidencias/alertas-slo/dlq.txt) y [política de red](../evidencias/alertas-slo/politica-red.txt).

El HTTP 503 en la consulta de productos quedó registrado con su traza. La sonda posterior de salud respondió HTTP 200 y la comprobación final encontró tres nodos Ready, 20 PVC Bound y réplicas disponibles de RabbitMQ y las bases. La ejecución de CI validó los workflows con actionlint y comprobó que el guard de ApacheBench falle ante respuestas no 2xx. La ejecución remota posterior del workflow en un runner aislado concluyó con éxito. [OTel](../evidencias/alertas-slo/otel.txt), [salud del catálogo](../evidencias/alertas-slo/catalogo-final.txt) y [CI](../evidencias/alertas-slo/ci.txt).


## Comprobaciones posteriores

- **RabbitMQ.** Promtool probó las tres expresiones publicadas con series sintéticas. En una segunda prueba, las reglas temporales de Grafana conservaron los umbrales originales y recibieron valores controlados mediante `vector()`. El webhook aislado recibió las tres notificaciones `firing`. El ensayo no generó mensajes AMQP. [PromQL](../evidencias/continuacion-rabbit/promtool.txt) · [Notificaciones](../evidencias/continuacion-rabbit/notificaciones.txt).
- **OpenTelemetry.** Ejecutamos el `telemetry.js` entregado por el catálogo con interfaces de navegador simuladas en Node. El SDK añadió `traceparent` a la sonda HTTPS, exportó por OTLP con HTTP 200 y Tempo devolvió spans de `catalog-browser` y `api` con el mismo ID. [SDK y traza](../evidencias/continuacion-rabbit/browser-sdk.txt).
- **HTTP 503.** Tempo registró HTTP 503 tanto en Nginx como en la API y solo indicó `error.type=503`. Los spans de publicación y del worker no muestran una causa para ese fallo. La sonda final devolvió SQL, MongoDB y Redis sanos. RabbitMQ confirmó que el nodo consultado estaba en ejecución. [Traza original](../evidencias/continuacion-rabbit/http-503.txt) · [Salud final](../evidencias/continuacion-rabbit/catalogo-final.txt).
- **Red y Flux.** Las sondas TCP validaron las rutas observadas sin autenticarse ni escribir en los servicios. La consulta de GHCR se hizo fuera del clúster. [Matriz de conexiones](../evidencias/continuacion-rabbit/red.txt) · [Etiquetas elegibles](../evidencias/continuacion-rabbit/flux.txt).
- **CI/CD.** GitHub Actions ejecutó `medicion-web.yml` en un runner alojado con su propio clúster k3d y concluyó con éxito en el commit `90da59e`. [Ejecución remota](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46125807459) · [Registro](../evidencias/continuacion-rabbit/workflow.txt).
