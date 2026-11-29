# Estado de la implementación del plan de migración

En este archivo anotamos los avances de cada fase del [plan de migración](../../PLATFORM-MIGRATION-PLAN.md): qué implementamos, qué pruebas funcionaron y qué quedó pendiente. El plan conserva las casillas originales y aquí explicamos los resultados.

El catálogo se probó en K3s con un servidor y dos agentes. Además, hicimos pruebas de Wazuh y de tres miembros etcd en laboratorios separados. Esas pruebas no forman parte del clúster principal. La caída completa de un agente del catálogo tampoco se llegó a ejecutar.

Las salidas y registros se pueden consultar en el [registro histórico de cumplimiento](../CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md), las [pruebas de K3s](../evidencias/ampliacion-k3s/README.md) y las [pruebas de Wazuh y etcd](../evidencias/entrega-ha/README.md).

Al cierre quedaron **39 de 49 requisitos realizados y 10 parciales (79.59 % de cumplimiento estricto)**. Esta matriz es la referencia final; los documentos históricos conservan las pruebas de etapas anteriores. La [reevaluación](../evidencias/cierre-final/reevaluacion-entrega.md) recoge las condiciones que impiden cerrar siete de los diez parciales.

## Fase 0 — Prerrequisitos

Evidencia principal: [consultar registros](../evidencias/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 0.1 Imágenes web/API y endpoints de salud | Realizado | Las imágenes versionadas en GHCR tienen bases Alpine y compilación por etapas. Verificamos los UID no-root en OCI y los endpoints de salud ya probados. El perfil local conserva sus etiquetas de laboratorio. |
| 0.2 Configuración API por variables de entorno | Realizado | La API usa configuración externa en ConfigMap/Secret. |
| 0.3 Registro GHCR y política de etiquetas | Realizado | GHCR y el esquema de etiquetas quedaron elegidos; la publicación de imágenes está probada. |

## Fase 1 — Terraform y plano de control

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 1.1 Módulos Terraform | Parcial | Ya existen los cuatro módulos `network`, `k3s-nodes`, `storage` y `flux-bootstrap`. Localmente se validaron `fmt`, `init` y `validate` en los cuatro módulos y en `infra/terraform-lan` se ejecutó `terraform plan` reproducible (`Plan: 4 to add, 0 to change, 0 to destroy`). El módulo `network` aprovisionó una red Docker interna por Terraform, sin cambios en el segundo plan y con retirada verificada. Falta aprovisionar los nodos LAN y aplicar los cuatro módulos juntos sobre infraestructura independiente. [Plan LAN](../evidencias/cierre-final/terraform-plan-1.1.txt) · [Red real aislada](../evidencias/cierre-final/terraform-bridge-1.1.txt). Revisión del módulo real: el instalador exige tres hosts SSH desechables y sudo no interactivo; la raíz enlaza network, nodes y storage. Falta integrar Flux sobre ese mismo laboratorio con un destino GitOps aislado. [Cierre por prioridades](../evidencias/cierre-final/cierre-prioridades-29nov.txt). |
| 1.2 Tres servidores K3s con etcd HA | Parcial | El workflow aislado [k3s-ha3-lab.yml](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46201670927) ejecutó con éxito 3 servidores K3s reales en k3d (kubelet, etcd embebido, quórum 2/3 ante caída de un servidor y reincorporación 3/3). En el laboratorio local ([k3s-ha-3servers-lab.sh](../../scripts/k3s-ha-3servers-lab.sh)), el host `catalog-server-1` bloqueó 3 servidores anidados por `fs.inotify.max_user_instances=128` sin `sudo`. El catálogo operativo conserva 1 servidor + 2 agentes para proteger sus 20 PVC. [Registro](../evidencias/cierre-final/ha-3-servidores-1.2.txt). |
| 1.3 Estado remoto y entornos dev/prod | Realizado | Dos clientes Terraform probaron el bloqueo S3 con un endpoint emulado remoto en el laboratorio. El segundo recibió un rechazo de bloqueo y pudo planificar al terminar el apply. Los workspaces y tfvars dev/prod produjeron objetos de estado y valores distintos. [Registro](../evidencias/laboratorios-entrega/terraform-s3.txt). |
| 1.4 Bootstrap FluxCD mediante Terraform | Realizado | [GitHub Actions PASS](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167985632): el proveedor `fluxcd/flux` ejecutó un `terraform apply` real sobre K3s efímero, publicó manifiestos en una rama Git temporal y desplegó Flux. Los archivos de estado y la rama se eliminaron. **No se aplicó Terraform al catálogo operativo**. |
| 1.5 Validaciones Terraform y seguridad en CI | Realizado | El workflow de CI tuvo ejecuciones exitosas para las validaciones; esto no certifica cada commit posterior. |

## Fase 2 — Cargas de Kubernetes

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/seguridad-y-salud.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 2.1 Web/API/worker y objetos K8s con Helm/Kustomize | Realizado | La aplicación web/API, worker, servicios e ingreso funcionan en el clúster con manifiestos de despliegue. |
| 2.2 Traefik y MetalLB en lugar de HAProxy | Realizado | El tráfico del catálogo K3s entra por Traefik y VIP MetalLB, con HTTPS validado. |
| 2.3 Requests, límites, sondas, HPA y PDB | Realizado | Los recursos, sondas, HPA y PDB están definidos en manifiestos; falta validar su comportamiento bajo carga. |
| 2.4 Operadores de Galera, MongoDB, Redis y RabbitMQ | Realizado | Galera, MongoDB, Redis Sentinel y RabbitMQ funcionan con sus operadores y réplicas verificadas. |
| 2.5 NetworkPolicies por capa | Realizado | El catálogo aplica políticas por capa en `deploy/base/access.yaml` (`web-isolation`, `api-isolation`, `worker-isolation`, `seed-isolation`, `galera-isolation`, `sql-proxy-isolation`, `reviews-isolation`, `broker-isolation` y `cache`). Se verificó en vivo: `web` alcanza `api:8080` y `otel:4317`, y queda bloqueado hacia `sql-proxy:3306`, `galera:3306`, `reviews-svc:27017`, `broker:5672`, `cache:6379` y `mimir:9009`; `api` y `worker` alcanzan los datos, los operadores (`operators`, `rabbitmq-system`) y réplicas siguen sanos y `/api/health/deep` responde OK. [Registro real](../evidencias/cierre-final/netpol-2.5.txt) · [Sonda](../evidencias/reconciliacion-galera/red-real.txt). |

## Fase 3 — Colas y workers

Evidencia principal: [consultar registros](../MATRIZ-PRUEBAS-PRESENCIALES.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 3.1 RabbitMQ de tres réplicas con colas quorum | Realizado | RabbitMQ operó con tres miembros, volúmenes y colas quorum. |
| 3.2 Worker y código publicador | Realizado | La API publica eventos y un worker procesa mensajes en el laboratorio. |
| 3.3 Esquemas, exchanges, colas y DLQ en Git | Realizado | Los esquemas y recursos de mensajería están versionados. |
| 3.4 Alertas de cola, consumo y DLQ | Realizado | El broker aislado produjo acumulación, ausencia de consumidor y ACK retenido. Promtool evaluó las expresiones publicadas con los conteos observados. Las notificaciones se verificaron antes con el receptor aislado y la DLQ real. |
| 3.5 Escalado por cola con KEDA | Realizado | El manifiesto optativo observa las tres colas del worker. En k3d aislado, el ScaledObject usó RabbitMQ real y escaló el worker de prueba 1 → 3 → 1 al publicar y drenar 12 mensajes. El catálogo conserva sus réplicas originales. [Registro](../evidencias/laboratorios-entrega/keda.txt). |

## Fase 4 — GitHub Actions

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/ci-registro.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 4.1 Workflow CI para PR | Realizado | El workflow CI y escaneo Trivy tuvieron una ejecución exitosa documentada. |
| 4.2 Workflow release, GHCR, firma, SBOM y GitOps | Realizado | `release.yml` construyó y publicó API/web en GHCR con firma Cosign, SBOM y etiquetas SHA y semver. La [ejecución aprobada](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46165306426) también generó un commit automático que actualiza ambas etiquetas en `deploy/overlays/prod/kustomization.yaml` de la rama `catalog-promotion-12`. El [PR #3](https://github.com/EdgarAntonioPerezFlores/distributedsystems/pull/3) está en borrador y NO se aplicó a producción; GitHub Actions carece de permisos para abrir PR automáticamente. |
| 4.3 Autenticación OIDC | Parcial | En laboratorio aislado se verificó un proveedor OIDC (`/.well-known/openid-configuration`, `/jwks.json`, firma RSA `RS256`) y una API protegida: sin token o token expirado/alterado devuelve HTTP 401, rol lector devuelve HTTP 403 y rol escritor válido devuelve HTTP 200. Un API server K3s efímero validó el mismo flujo RS256/JWKS con RBAC: el lector consultó, recibió 403 al editar y el escritor editó. El API server rechazó firma alterada, token expirado y audiencia incorrecta con 401. Falta federar GitHub Actions con un proveedor cloud o un registro que acepte OIDC. [Registro de API](../evidencias/cierre-final/oidc-4.3.txt) · [K3s y RBAC](../evidencias/cierre-final/k3s-oidc-rbac-4.3.txt). La consulta autenticada de variables no encontró `STATE_ROLE_ARN`, `STATE_BUCKET` ni `AWS_REGION` en el repositorio o en `catalog-apply`. La consulta a `catalog-plan` devolvió HTTP 404. Falta un rol AWS federado y un backend aislado autorizado. [Verificación de entrega](../evidencias/cierre-final/verificacion-entrega-29nov.txt). |
| 4.4 Terraform plan/aplicación controlada | Realizado | El plan aislado del PR #5 produjo 1/0/0 y se publicó en su conversación después de la fusión. El workflow de apply limita la ejecución a main protegida y exige revisión manual en catalog-apply. La sonda #2 verificó la aprobación real de DanielaFernandez21 con un job inocuo. [Plan, comentario y aprobación](../evidencias/cierre-final/terraform-sonda-aprobada-4.4.md). |
| 4.5 Alternativa Jenkins | Realizado | Jenkins ejecutó en un nodo local aislado un job sobre el checkout, con tres validaciones de sintaxis y la comprobación de las 49 casillas. GitHub Actions conserva sus flujos. [Registro](../evidencias/laboratorios-entrega/jenkins.txt). |

## Fase 5 — FluxCD / GitOps

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 5.1 Bootstrap GitRepository y Kustomization | Realizado | [Prueba aislada PASS](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167985632): Terraform generó `gotk-sync.yaml` en Git y se verificaron `GitRepository/flux-system` y `Kustomization/flux-system` en `Ready=True` tras instalar los controladores. No representa promoción ni reconciliación del catálogo dev/prod. |
| 5.2 Promoción dev a prod | Parcial | El release generó `catalog-promotion-12` con imágenes `1.0.12` y se abrió [PR #3](https://github.com/EdgarAntonioPerezFlores/distributedsystems/pull/3) en borrador para la revisión humana. El render del PR confirmó las tres imágenes 1.0.12. En un namespace aislado, Flux reconcilió ConfigMaps que representan la versión de cada entorno: dev siguió `main` (1.0.12) y prod siguió `release` (`candidate` → `1.0.12` → `candidate` por `git revert`). La aprobación y fusión humanas del PR y la reconciliación de los Deployments de producción siguen pendientes. [Ensayo Flux](../evidencias/cierre-final/flux-promocion-5.2.txt). [Render](../evidencias/reconciliacion-galera/promocion.txt). La creación de PR desde Actions está restringida por permisos del repositorio. GHCR respondió HTTP 200 con manifiesto linux/amd64 de API y web para `1.0.12`. Ambos tags `candidate` devolvieron HTTP 404. Las cargas vigentes usan imágenes `local-verify`. El rollback por imagen requiere identificar una referencia recuperable antes de promover. [Verificación de entrega](../evidencias/cierre-final/verificacion-entrega-29nov.txt). Cosign verificó los dos digests de `1.0.12`. El release publica tags sha, semver y versión de ejecución, sin emitir `candidate`. El rollback en producción requiere una referencia recuperable y revisión humana del PR #3. [Registro de respaldo y entrega](../evidencias/cierre-final/respaldo-cifrado-restaurado.txt). El overlay local sustituyó el tag inexistente por 1.0.11, con Cosign verificado en API y web. Web respondió HTTP 200 en un ensayo por digest 1.0.11 → 1.0.12 → 1.0.11 sin red. API y worker renderizaron la referencia firmada. La API confirmó que el PR sigue abierto, en borrador y sin fusión, con los tags 1.0.12. Quedan autorización, referencia de recuperación de las cargas vigentes y reconciliación productiva. [Rollback de imágenes](../evidencias/cierre-final/rollback-imagenes-1.0.11.txt). |
| 5.3 Automatización de imágenes Flux | Realizado | [Ensayo en K3s efímero, PASS](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167556233): ImageRepository e ImagePolicy seleccionaron `1.0.12` desde GHCR y ImageUpdateAutomation escribió realmente `newTag: 1.0.12` mediante commit en una rama Git temporal; el workflow verificó el archivo y borró las ramas de prueba. No se promovió imagen a producción ni se reconcilió el catálogo operativo. |
| 5.4 Orden dependsOn entre componentes | Realizado | Los manifiestos `clusters/dev/stages.yaml` y `clusters/prod/stages.yaml` establecen operators → data → queues → apps → observability. Un [K3s temporal con Flux real](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46165700631) aplicó el mismo grafo sobre cinco cargas mínimas; las cinco Kustomizations terminaron `Ready=True`, con sus ConfigMaps presentes. Esta prueba acredita `dependsOn`, no la instalación completa del stack real mediante Flux. |
| 5.5 Detección de drift y rollback | Realizado | El demo aislado tiene rollback Git v2→v1 comprobado. Tras cambiar manualmente las réplicas de 1 a 2, Flux volvió a 1 sin reconciliación manual. |
| 5.6 Gestión de secretos SOPS/External Secrets | Realizado | [Prueba real en K3s efímero](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167099177): Flux leyó de Git un Secret ficticio cifrado SOPS/age, lo descifró y aplicó; el valor final fue validado y se eliminó la rama temporal. **Alcance:** laboratorio aislado; los secretos del catálogo operativo no se han migrado. |
| 5.7 Notificaciones Flux | Realizado | [GitHub Actions PASS](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167285386): Flux Provider/Alert envió un GitHub commit status `success` durante una reconciliación real en K3s efímero, y se eliminó la rama temporal. No acredita notificaciones del catálogo principal. |

## Fase 6 — Observabilidad

Evidencia principal: [consultar registros](../evidencias/ampliacion-k3s/observabilidad.txt).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 6.1 LGTM con Helm/Flux | Realizado | Flux reconcilió el HelmRelease de laboratorio. Grafana, Tempo, Loki y Mimir respondieron y las muestras OTLP persistieron al recrear pods con los mismos PVC. El catálogo conserva su instalación. [Prueba](../evidencias/continuacion-otel/helm-flux.txt). |
| 6.2 Instrumentación completa OpenTelemetry | Realizado | Los GET por VIP y NodePort registraron Nginx y API. Firefox reusó una reseña y Tempo correlacionó navegador, Nginx, API, AMQP, worker y MongoDB. La UI nueva se compiló y se probó en Firefox aislado con HTTPS real. Su incorporación al perfil operativo queda para un despliegue posterior. [Pruebas](../evidencias/recuperacion-galera/README.md). |
| 6.3 Agente y gateway OTel y exportación | Realizado | Agentes Ready en los tres nodos. El colector de Edgar usa un tope de 40m y Loki recibió registros suyos en dos ventanas. Ya se había verificado la ingesta en servidor y Daniela, los tres destinos y k8sattributes en el gateway. [Prueba](../evidencias/continuacion-otel/edgar-loki.txt). |
| 6.4 Dashboards y alertas operativas | Realizado | Grafana muestra RED, caché, Galera, RabbitMQ y saturación en diez paneles. Un temporizador del usuario toma muestras cada dos minutos y se verificaron series en Mimir. Se conservan las alertas probadas. [Dashboard y datos](../evidencias/recuperacion-galera/README.md). |
| 6.5 SLO y alertas burn-rate | Realizado | Grafana evalúa disponibilidad de 99,9 % y un objetivo de 99 % de peticiones de API dentro de 250 ms. Las reglas alertan a 14,4 veces el presupuesto en ventanas de 5 min y 1 h. Promtool verificó tráfico sano, un incidente sostenido y ausencia de tráfico. |
| 6.6 Nagios externo como monitor K3s | Realizado | Nagios ejecuta fuera de Kubernetes tres sondas periódicas, con HTTP 200 del ingreso, vigencia de TLS y conectividad TCP a la API. El monitor está en Docker en la misma VM y usa las direcciones de la LAN probada. [Registro](../evidencias/arranque-lunes/nagios.txt). |

## Fase 7 — Seguridad

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 7.1 Wazuh manager, indexer, dashboard y agentes en K3s | Parcial | Wazuh manager, indexer, dashboard y un agente (4.14.11) se probaron en Docker aislado sin desplegar DaemonSet sobre el clúster K3s operativo para preservar recursos del catálogo. [Registro](../evidencias/cierre-final/wazuh-7.1-7.3.txt). Se midió memoria usada de 44 % en el servidor, 36 % en Daniela y 59 % en Edgar. El laboratorio K3s requiere capacidad independiente y evitar el límite de inotify observado antes de montar la pila completa. [Verificación de entrega](../evidencias/cierre-final/verificacion-entrega-29nov.txt). |
| 7.2 FIM, rootcheck, vulnerabilidades y auditoría | Parcial | En el laboratorio Wazuh aislado se activaron `syscheck`, `rootcheck` y `syscollector` sobre el agente `001`: se registró una alerta real FIM (`rule 554`), comprobaciones SCA CIS (`rule 19008`) e inventario real (`Amazon Linux 2023 x86_64`, `116` paquetes en `001.db`). El API server aislado generó un evento real de auditoría y la regla Wazuh 100102 registró el mismo `auditID` al ingerir el evento. El indexer aislado respondió por HTTPS con la detección de vulnerabilidades habilitada en la configuración Wazuh. Quedan pendientes confirmar la actualización del feed y resultados CVE, así como el DaemonSet y el envío automático desde los nodos. [Registro](../evidencias/cierre-final/wazuh-7.1-7.3.txt) · [Syscollector](../evidencias/cierre-final/wazuh-integracion-7.2-7.3.txt) · [Ingesta de auditoría K3s](../evidencias/cierre-final/wazuh-auditoria-k3s-7.2.txt) · [Ensayo del feed](../evidencias/cierre-final/wazuh-feed-7.2.txt). El registro del laboratorio muestra que el escáner inició y la base de Wazuh falló al inicializar inotify (`Too many open files`). La consulta de metadatos CTI desde Ubuntu devolvió HTTP 403. La carga del feed y la detección de CVE siguen sin verificarse. [Verificación de entrega](../evidencias/cierre-final/verificacion-entrega-29nov.txt). La preparación de la ingesta separa servidores y agentes K3s para evitar montajes de auditoría inexistentes. El render, las afinidades y la configuración se verificaron en local. Falta la prueba automática con agentes en K3s aislado. Se confirmó que Docker tiene Wazuh 4.14.11 en caché, pero sigue el límite inotify del fallo previo. Se conservó el registro del bloqueo CTI sin repetirlo. |
| 7.3 Alertas Wazuh en Grafana/Slack | Realizado | Wazuh 4.14.11 emitió una alerta de la regla personalizada `100101` (nivel 8). El receptor webhook y Loki devolvieron HTTP 204 y Grafana devolvió HTTP 200 con exactamente una alerta del mismo ID. La regla exige coincidencia exacta y la respuesta activa quedó deshabilitada en el laboratorio. [Registro](../evidencias/cierre-final/wazuh-grafana-7.3.txt). |
| 7.4 Hardening PSA, FS, RBAC y CIS | Parcial | Se aplicó en `catalog` `pod-security.kubernetes.io/enforce=baseline`, `audit=restricted` y `warn=restricted`; las cargas propias (`web`, `api`, `worker`, `seed`) pasaron `enforce=restricted` en namespace aislado sin avisos. La cuenta `default` en `catalog` no puede leer Secrets ni crear pods/`exec`/borrar PVC. En `catalog-server-1`, el kubeconfig administrativo tiene permisos `0600` y `/etc/rancher/k3s` está restringido a root. Quedan pendientes adaptar los pods de operadores de datos a `restricted` y ejecutar `kube-bench` con privilegios root sobre los tres hosts reales (en K3s efímero dio 34 PASS, 22 FAIL y 18 WARN). [Registro](../evidencias/cierre-final/hardening-7.4.txt) · [CIS efímero](../evidencias/reconciliacion-galera/cis.txt). En pods activos, las cargas propias declararon non-root y raíz de solo lectura en 7/7 contenedores. En las cargas de datos, 20/23 declararon non-root y 12/23 raíz de solo lectura. Sigue pendiente CIS con acceso root y el ajuste seguro de operadores. [Registro de respaldo y entrega](../evidencias/cierre-final/respaldo-cifrado-restaurado.txt). Auditoría diferencial CIS 1.11 en el servidor: 4 PASS, 3 FAIL y 11 WARN brutos. Certificados 644 conformes, etcd-cafile no aplica a Kine/SQLite por Unix y el puerto de solo lectura estaba a 0. Se confirmó la desviación de extensión de tokens, sin límites PID y sin seccomp por defecto. Faltan agentes, controles manuales y PSA restricted compatible con operadores. [Auditoría CIS](../evidencias/cierre-final/cis-k3s-1.11.md). Se aplicó la referencia K3s CIS 1.12 y se reutilizó el estado efectivo de CIS 1.11. PSA restricted admitió 3/19 formas originales y 19/19 muestras corregidas en dry-run del K3s efímero. Se prepararon seccomp, non-root, bloqueo de escalada y descarte de capacidades. Falta validar el runtime aislado con filesystem de solo lectura y permisos mínimos, y cerrar tokens, PID y seccomp efectivos. [CIS 1.12 y PSA](../evidencias/cierre-final/cis-1.12-psa-operadores.md). |
| 7.5 TLS en ingress mediante cert-manager | Realizado | La entrada HTTPS usa cert-manager; mTLS entre servicios sigue siendo opcional. |
| 7.6 Privilegios mínimos y gestión de secretos | Parcial | Auditoría en vivo de `catalog`: `galera-user-all` usa `ALL PRIVILEGES` en `catalog.*`, MongoDB usa `readWrite` en `catalog` y Redis usa `default`. Se validó `--dry-run=server` del CRD `Grant` mínimo (`SELECT, INSERT, UPDATE`) sin rotar credenciales operativas antes de la entrega del lunes. SOPS/age pasó en K3s efímero (5.6) y en contenedores sin red se probaron permisos granulares MariaDB, ACL Redis y roles separados MongoDB. Queda pendiente la ventana controlada de rotación para `seed`, Sentinel y clientes. [Auditoría y dry-run](../evidencias/cierre-final/privilegios-7.6.txt) · [MongoDB](../evidencias/reconciliacion-galera/mongo-priv.txt) · [Prueba](../evidencias/continuacion-otel/privilegios.txt). Un ensayo Redis aislado verificó coexistencia de las cuentas, revocación de la cuenta nueva y continuidad de escritura y lectura con la anterior. [Verificación de entrega](../evidencias/cierre-final/verificacion-entrega-29nov.txt). Auditoría de metadatos: 10/22 pods del catálogo montan tokens proyectados; web, API y worker 0/7. Quedan pendientes los permisos de las cuentas de operadores y la transición controlada de cuentas de datos. [Auditoría CIS](../evidencias/cierre-final/cis-k3s-1.11.md). Los pods Running declaran 3 solicitudes de token de 3600 s y 7 de 3607 s. Se leyó la especificación, no los JWT. [Auditoría CIS 1.12](../evidencias/cierre-final/cis-1.12-psa-operadores.md). |
| 7.7 Autenticación y rate limiting de API | Realizado | La ruta de escritura del catálogo devolvió HTTP 401 sin credenciales y permitió la reseña autorizada probada. El middleware activo tiene throttle y writer-auth. En un K3s desechable de GitHub Actions se aplicaron los mismos recursos con un umbral de prueba reducido y se verificaron HTTP 401, 200 y 429, sin cargar el catálogo principal. [Ensayo aislado](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46165214077). |
| 7.8 Seguridad de cadena de suministro | Realizado | Trivy y Cosign verificados en CI/publicación; Dependabot configurado para npm, GitHub Actions y Terraform. En [K3s efímero con Kyverno real](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46167828446) la política versionada `catalog-signed-images` quedó Ready, admitió la imagen firmada `catalog-api:1.0.12` y rechazó por webhook Kyverno una etiqueta inexistente/no verificable. **Alcance:** admisión comprobada solo en K3s aislado, no instalada en el clúster operativo; PR reales de Dependabot aún no confirmados. |

## Fase 8 — Corte y validación

Evidencia principal: [consultar registros](../evidencias/entrega-ha/README.md).

| Requisito | Estado | Qué se realizó y por qué queda pendiente |
|---|---|---|
| 8.1 Corte gradual Compose a K3s por DNS | Parcial | El `.env` legítimo del checkout histórico pasó `docker compose config --quiet`. Los tres volúmenes Galera históricos reportan `safe_to_bootstrap=0` y uno tiene secuencia desconocida (`-1`). La recuperación requiere determinar la réplica más avanzada antes de arrancar Compose. Falta el DNS ponderado con ambos entornos operativos. Se validó en laboratorio aislado un corte gradual ponderado `90/10 → 50/50 → 0/100` (`18/2 → 12/8 → 0/20` respuestas HTTP 200). [Corte aislado](../evidencias/cierre-final/lote4-cutover-8.1.txt) · [Preflight Compose](../evidencias/cierre-final/compose-preflight-8.1.txt). |
| 8.2 Resiliencia de pods y pérdida de nodo | Parcial | Se respaldaron en D: y se restauraron en contenedores aislados 12 productos de Galera y 7 documentos MongoDB con contenido coincidente. Redis cargó un RDB íntegro con 0 claves vigentes y RabbitMQ recuperó 9 definiciones de colas. Se validaron siete archivos cifrados y su manifiesto SHA-256. Hay 21/21 PV Bound y medidos (2 098 576 KiB, incluido Mimir) y 0 copias físicas. La auditoría cifrada se guardó en D: y se verificó por SHA-256. En la ventana no disruptiva se copiaron dos bloques Mimir y las bases RDB cerradas de los tres PV Redis. La restauración aislada leyó 169 muestras Mimir y cargó una base Redis representativa. Son cuatro PV con artefactos físicos parciales nuevos. El único intento autorizado de Galera quedó incompleto y no se contabiliza. [Ventana de respaldos](../evidencias/cierre-final/ventana-respaldo-29nov.txt). Los PV revisados no ofrecieron una fuente para copia íntegra en caliente sin riesgos de inconsistencia o exposición de credenciales. [Auditoría](../evidencias/cierre-final/auditoria-pv-21.txt). Faltan imágenes consistentes por volumen, mensajes RabbitMQ, estado de Mimir y ensayo seguro de pérdida de nodo. La resiliencia aislada de servicios y el laboratorio de quórum anteriores siguen documentados. [Ensayos anteriores](../CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md#fase-8--corte-y-aceptación). [Registro de respaldo y entrega](../evidencias/cierre-final/respaldo-cifrado-restaurado.txt). En la nueva captura Mimir, los SHA-256 cubrieron tres bloques. Solo se ensayó el bloque añadido o modificado y se leyeron 10 707 muestras. El diagnóstico del XBStream apunta al canal de transferencia interrumpido, sin salida nativa verificable; no se repitió Galera. [Cierre por prioridades](../evidencias/cierre-final/cierre-prioridades-29nov.txt). |
| 8.3 Pruebas de restauración de backups | Realizado | Restauración aislada: 12 productos SQL, 5 reseñas Mongo y definiciones de 9 colas RabbitMQ. No se respaldaron mensajes. |
| 8.4 Runbooks de incidentes y recuperación | Realizado | El índice de operación cubre despliegue, rollback, pérdida de nodo, backlog e incidentes de seguridad. Se verificaron las consultas de diagnóstico. Los ensayos de intervención siguen separados. |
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


## Verificaciones de cierre

- **Imágenes y SBOM.** API y web se publicaron con etiqueta por SHA, usuarios 1000 y 101 y bases Alpine. Las capas comprimidas suman 70,5 MiB para API y 25,3 MiB para web. Los SBOM SPDX-2.3 enumeran 242 y 109 paquetes. Se verificaron contra los digests y sujetos declarados en GHCR. [Configuración OCI](../evidencias/cierre-49/imagenes-runtime.txt) · [SBOM](../evidencias/cierre-49/sbom.txt).
- **RabbitMQ.** Un broker Docker desechable en loopback recibió 120 mensajes confirmados en una cola quorum, primero sin consumidor y luego con uno que retuvo un ACK. Las expresiones de alerta se ejecutaron fuera del clúster con esos valores observados. La entrega de notificaciones está registrada por separado. [Broker y reglas](../evidencias/cierre-49/rabbitmq-controlado.txt) · [Webhook](../evidencias/continuacion-rabbit/notificaciones.txt) · [DLQ](../evidencias/alertas-slo/dlq.txt).
- **Catálogo y seguridad.** El POST de prueba sin credenciales recibió 401. La sonda HTTPS de salud y las consultas de solo lectura de Kubernetes y RabbitMQ confirmaron tres nodos Ready y 20 PVC Bound. [Autenticación](../evidencias/cierre-49/seguridad.txt) · [Salud final](../evidencias/cierre-49/catalogo-final.txt).
- **OpenTelemetry en navegador.** Firefox 161 ejecutó los archivos del catálogo mediante un proxy temporal de loopback que validaba el TLS del ingreso. La primera consulta de productos devolvió 503. El reintento devolvió 200, exportó OTLP con HTTP 200 y produjo una traza que abarca navegador, Nginx y API. El primer 503 no tiene causa confirmada. [Sesión Firefox](../evidencias/cierre-49/firefox-otel.txt).
- **Deriva de Flux.** Cambiamos únicamente el Deployment de demostración `catalog-gitops-github`. En 22 segundos, Flux repuso la réplica declarada en Git. [Registro](../evidencias/cierre-49/flux-deriva.txt) · [Rollback Git](../evidencias/ampliacion-k3s/gitops-rollback.txt).

## Guías de operación

| Escenario | Procedimiento |
|---|---|
| Despliegue | Revisar el contexto y renderizar los manifiestos antes de cualquier cambio; las guías operativas detalladas se mantienen en privado. |
| Rollback | Identificar la revisión anterior y registrar la revisión actual. En el demo GitOps usar `git revert`, comprobar el SHA aplicado y la versión servida. [GitOps](../GITOPS-FLUXCD.md). |
| Pérdida de nodo | Consultar nodos Ready, distribución de réplicas y asignación de los PV; recuperar el mismo nodo y disco manteniendo los procedimientos internos en privado. |
| Backlog | Ejecutar `kubectl -n catalog exec broker-server-0 -c rabbitmq -- rabbitmqctl -q list_queues name messages_ready messages_unacknowledged consumers`. Si crecen los pendientes con consumidores en cero, comprobar `kubectl -n catalog get deploy worker` y revisar sus logs localmente. Si crecen los ACK pendientes o la DLQ, registrar el inicio y comparar el estado del worker y de la base antes de autorizar reintentos. Mantener las colas como evidencia y verificar que la acumulación baje junto con una sonda sana. [Lectura de colas](../evidencias/cierre-49/rabbitmq-lectura.txt). |
| Incidente de seguridad | Registrar UTC, síntomas, revisión desplegada y alcance. Consultar `kubectl -n catalog get events --field-selector type=Warning -o name` y conservar logs de ingreso y alertas en privado. Si se confirma exposición de credenciales, acordar su rotación y la contención con el operador, comprobar TLS, permisos y salud, y publicar únicamente evidencia revisada. |

## Punto de continuación

La última comprobación de cierre del catálogo está en los registros de esta sección. Los ensayos que afectan al entorno principal quedan sujetos a un procedimiento de recuperación comprobado. La promoción automática requiere etiquetas elegibles, controladores Flux de imágenes y un destino Git de escritura aislado. El backend de Terraform requiere cuenta, rol OIDC y un destino de estado con bloqueo. Para completar OpenTelemetry falta una traza de escritura de reseña que enlace navegador, ingreso, API, cola, worker y MongoDB. Wazuh permanente y etcd distribuido requieren recursos y hosts independientes de los ya ocupados.

## Continuación sin permisos de nube

Se prepararon dos comprobaciones que no modifican el clúster:

- `python3 scripts/check-plan-integrity.py`: verifica las 49 casillas y sus explicaciones, la portada del segundo parcial, el diagrama original y las dependencias Flux declaradas en `dev` y `prod`. El workflow `integridad-documental.yml` las ejecuta con permisos de lectura y sin conexión a las VM.
- `kubectl get pv -o json | python3 scripts/k3s-pv-inventory.py`: inventaría, desde el equipo que ya tenga acceso a Kubernetes, los PV de `catalog` por nodo. **No crea respaldos ni verifica su recuperación**. La salida debe guardarse localmente y revisarse antes de apagar agentes o retirar WSL2.

Las funciones que necesitan credenciales o recursos externos no se declaran terminadas: backend remoto de Terraform con bloqueo, autenticación OIDC, promoción GitOps con permisos de escritura, Wazuh completo en K3s y tres servidores distribuidos. Tampoco se ejecutó la prueba de caída completa del agente porque siguen sin comprobarse las copias de sus volúmenes y el acceso al hipervisor.

Estos cambios son de código, configuración declarativa y documentación; no equivalen a pruebas de salud posteriores sobre el clúster principal.

## Ensayo de entrega

Comprobamos las dos rutas HTTPS en la red de casa. El script detectó la IP LAN y la VIP, consultó SQL, MongoDB y Redis, comprobó RabbitMQ y leyó productos. Una reseña de prueba quedó visible una sola vez tras dos envíos con la misma clave. El inventario mantuvo los 20 volúmenes distribuidos 7/7/6. [Comandos y resultados](../evidencias/arranque-lunes/README.md).

La simulación de direcciones se hizo sin escribir configuración. Falta el ensayo con la red universitaria y los dos equipos. El arranque completo queda pendiente hasta disponer de copias recuperables de los PV y de acceso al hipervisor. MongoDB usa imágenes que pueden requerir el registro externo si se recrean sus contenedores.

## Avances de código verificados en GitHub Actions, sin alterar K3s

- **Fallback de caché:** un camino del código anterior respondía HTTP 503 si el worker no calentaba Redis tras ocho esperas de 50 ms. El cambio permite continuar con lectura SQL tras agotar esa espera o fallar el refresco. Cuatro pruebas unitarias y comprobaciones de sintaxis aprobaron en [GitHub Actions](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46164697396). La imagen nueva se publicó pero no se desplegó ni probó en el catálogo principal. Esto explica un posible 503, no demuestra la causa de las trazas anteriores.
- **Etiquetas de imagen:** el [release de GitHub Actions](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46164738561) aprobó para API y web con `1.0.10` y `sha-b3fe9d3a5467030ab339655ea74f186288d0db4b`, y firmó los artefactos. No se aplicó ninguna promoción ni cambio de imagen en producción.
- **Terraform:** el módulo `infra/terraform/modules/flux-bootstrap` ahora existe como módulo independiente sin permisos externos; el [workflow](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46164830219) validó los cuatro módulos. Esto no equivale a aprovisionamiento real de red, servidores o Flux.
- **Seguridad de la entrega:** no se reiniciaron nodos ni se alteraron PV. Desplegar esta nueva versión requiere validación controlada en Ubuntu y comprobación de salud antes del lunes.

## Comprobaciones de entrega

La auditoría de imágenes reconoce los alias de Docker Hub. El inventario actual reportó todas las referencias de los pods asignados. MongoDB requiere resolver diez imágenes con `Always` si esos contenedores se recrean. La entrega requiere acceso a Quay o una prueba aislada de arranque sin registro. [Resultados y límites](../evidencias/cierre-prioridades/README.md).

Las [evidencias del cierre](../evidencias/mision-final/README.md) incluyen cuatro capturas reales, la matriz aislada y las consultas de Mimir.
