# Lista de Verificación y Control de Calidad — Migración K3s

**Perfil presencial vigente.** Un servidor en sistemas y dos agentes en Linux independientes. Revisar el [procedimiento de plan, red y recuperación](PLAN-PRUEBAS-LAN-K3S.md) y la [comparación de opciones de aislamiento](AUDITORIA-LAN-K3S.md). El perfil histórico de tres servidores etcd permanece disponible por separado. La validación de infraestructura en ejecución sigue pendiente.


> **Auditoría LAN del 23 de noviembre.** Para el encuentro rigen los bloqueos, límites de capacidad y verificaciones de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Las validaciones previas corresponden a sus revisiones históricas.

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Autores:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano  

Este documento clasifica el estado riguroso y verificado de cada elemento del proyecto antes de la sesión presencial de pruebas.

### Convención de Estados:
* **PROBADO (PASS):** Funcionamiento real ejecutado y verificado en el entorno actual con código de salida 0 y evidencia comprobable.
* **VALIDADO:** Comprobaciones estáticas (`bash -n`, `validate-static.py`, `kubectl kustomize`, `--dry-run=server`, `terraform validate/plan`) o simulaciones no destructivas superadas, sin haberse ejecutado aún la operación real en el entorno final.
* **IMPLEMENTADO:** Código, manifiesto o script preparado (por ejemplo, scripts PowerShell `.ps1` para Windows 11 aún no ejecutados en la laptop de Daniela, o procedimientos de recuperación de 3 nodos).
* **PENDIENTE:** Requiere pruebas reales adicionales (incorporación física del 3er nodo el viernes 27, despliegue de 3 réplicas, pruebas reales de resiliencia/persistencia/reinicio en 3 nodos, pruebas en Windows 11 o `git push` para GitHub Actions/GHCR).
* **BLOQUEADO / APLAZADO:** Tarea aplazada por restricciones físicas documentadas (por ejemplo, Wazuh central por RAM).

---

## 1. Código, Repositorio, GitOps (FluxCD) e Infraestructura como Código

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Congelación del segundo parcial | **VERIFICADO / PASS** | Rama `segundo-parcial` fijada en commit `f018537`. |
| Separación de repositorios | **VERIFICADO / PASS** | `distributedsystems/` (Compose original, 27 contenedores `Up` y 3 Galera `Exited`) y `checkout-k3s/` (K3s) aislados. |
| Registro histórico del 23/11/2026 (despliegue directo sin obligatoriedad de Flux CD) | **VERIFICADO / PASS** | Conservado en `docs/DESPLIEGUE-DIRECTO.md` e `infra/terraform/antecedentes/flux-bootstrap/`. |
| **MEJORA VOLUNTARIA — FASE 5 GITOPS REINCORPORADA POR DECISIÓN DEL EQUIPO (FluxCD `v2.5.1` — Controladores en Clúster)** | **INSTALADO Y VERIFICADO / PASS** | El profesor indicó el 23/11/2026 que no era obligatorio; el equipo lo reincorporó voluntariamente. Los 4 controladores (`source-controller v1.5.0`, `kustomize-controller v1.5.1`, `helm-controller v1.2.0`, `notification-controller v1.5.0`) están `1/1 Running` (`0` reinicios) en `catalog-server-1` (`nodeSelector`), consumiendo `56 MiB` RAM y `9m` CPU en total (`0 MiB` en `k3s-agent-edgar`). `flux check` pasó todas las verificaciones (`✔ all checks passed`). Traefik (`192.168.1.50`), `catalog-demo` (`HTTPS 200`), operadores y Docker Compose (27 `Up`, 3 Galera `Exited`) intactos. |
| **Caso demostrativo GitOps aislado (`catalog-gitops-demo`: `v1 → v2 → v1`)** | **VERIFICADO / PASS (LOCAL)** | Los 7 pasos se ejecutaron con reconciliación 100% automática (`interval: 15s`) contra Gitea `1.22.6-rootless` Smart HTTP en `catalog-gitops-demo`: commit `v1` (`4fcbc691065cfd84c0faaf483df8faa599345edc`) → commit `v2` (`e309c1f4756a307d0d8715b608ccf25760a8694d`) → commit `revert v1` (`98884c6b7fb87c3fffe8b550b302f2ce915216b4`), verificando `GitRepository`, `Kustomization` y `/www/index.html` (`Versión gitops-demo-v1`). Evidencia en `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt`. Reconciliación remota desde GitHub (`clusters/gitops-demo/`): **PENDIENTE DE GIT PUSH AUTORIZADO**. |
| Terraform para servidores y almacenamiento | **LISTO Y VALIDADO** | Módulos `network`, `k3s-nodes` y `storage` en `infra/terraform/` sin dependencias externas. |
| Sintaxis de scripts Bash y Node.js | **LISTO Y VALIDADO** | `python3 scripts/validate-static.py` ejecutado con éxito (código de salida 0, 35 servicios). |
| Perfiles Terraform (2 y 3 nodos) | **LISTO Y VALIDADO** | `terraform validate` y `terraform plan` local aislados: 3 recursos (2 nodos) y 4 recursos (3 nodos). `terraform apply` pendiente. |
| Construcción local de imágenes K3s (`catalog-api`, `catalog-web`) | **LISTO Y VALIDADO (LOCAL)** | Construidas y verificadas localmente como `catalog-api:local-verify` (`12d5fa1e1f14`, `342MB`, `1000:1000`) y `catalog-web:local-verify` (`92228c107624`, `95MB`, `101:101`, `nginx -t` OK) tras corregir `COPY --chown/--chmod` para `umask 077` (Bloque 9 PASS). |
| Workflows de GitHub Actions (`ci.yml`, `release.yml`, `terraform.yml`, `medicion-web.yml`) | **VALIDADO LOCALMENTE / PENDIENTE EJECUCIÓN REMOTA** | Estructura YAML y referencias verificadas localmente en Bloque 8 (`ci.yml` tuvo aprobación histórica en `1c78742`); la ejecución remota en GitHub para los commits actuales sigue pendiente de autorización de `git push`. |
| Publicación y firma de imágenes en GHCR (`release.yml`) | **PENDIENTE DE VERIFICACIÓN REMOTA** | Workflow `release.yml` (Cosign + SBOM, desacoplado de Flux) validado estáticamente en local; aún no existe evidencia verificada de publicación/firma remota en GHCR para la revisión actual. |

---

## 2. Componentes de Kubernetes y Enrutamiento (Traefik / Ingress)

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Clúster K3s base (Etapa 1: 2 nodos de Edgar) | **LISTO Y VALIDADO** | `catalog-server-1` (`192.168.1.88`) y `k3s-agent-edgar` (`192.168.1.91`) `Ready` (`v1.33.5+k3s1`); CoreDNS y Flannel VXLAN verificados (Bloque 1 PASS). |
| MetalLB v0.14.9, cert-manager v1.17.2 y Traefik 34.4.1 | **LISTO Y VALIDADO** | Instalados y `Running` en el clúster; VIP `192.168.1.50` asignada a `svc/traefik` (Bloques 2 y 3 PASS). |
| Manifiestos base (`apps.yaml`, `access.yaml`) | **LISTO Y VALIDADO** | Renderizado Kustomize y `--dry-run=server` (6/6) sin errores (Bloque 5 PASS). |
| Restricción a tráfico HTTPS (`websecure`) | **LISTO Y VALIDADO** | `deploy/base/apps.yaml` configurado estrictamente en puerto seguro 443. |
| Redirección nativa HTTP → HTTPS | **LISTO Y VALIDADO** | Configurada en Traefik Helm (`308 Permanent Redirect` verificado en Bloque 3 PASS). |
| Jerarquía de CA de laboratorio (Cert-Manager) | **LISTO Y VALIDADO** | `ClusterIssuer/lab-ca-issuer` activo; certificados `lab-ca`, `catalog-tls` y `catalog-demo-tls` en `Ready: True` (Bloque 3 PASS). |
| Middleware de limitación de tasa y BasicAuth | **PREPARADO SIN EJECUTAR** | Middlewares `throttle` y `writer-auth` validados con `--dry-run=server`; Secret `catalog-writers` verificado con `htpasswd -vi`. |
| Políticas de red de aislamiento (NetworkPolicies) | **PREPARADO SIN EJECUTAR** | Definidas para `web`, `api`, `worker` y `seed` en `deploy/base/access.yaml` (validadas con `--dry-run=server`). |
| Despliegue de demo estática (`catalog-demo`) | **LISTO Y VALIDADO** | Desplegada y respondiendo `HTTP 200` por HTTPS con `--cacert /tmp/lab-ca.crt` (Bloque 3 PASS). |
| Prueba real de failover multi-nodo de pod (`catalog-demo`) | **LISTO Y VALIDADO** | Eliminación controlada de pod con balanceo VXLAN: `15/15` respuestas `HTTP 200`, `0` fallos, `100%` disponibilidad observada (Bloque 7 PASS). |

---

## 3. Servicios de Datos y Persistencia

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Protección de datos originales de Galera | **LISTO Y VALIDADO** | Volúmenes originales de Compose intactos; lectura pasiva `seqno: 186`, `safe_to_bootstrap: 0`. |
| Verificación de respaldos físicos Galera | **LISTO Y VALIDADO** | `scripts/galera-verificar-respaldos.sh` ejecutado con éxito; 8 sumas SHA-256 coinciden. |
| Protocolo de recuperación aislada de Galera | **LISTO Y VALIDADO** | Documentado en `docs/GALERA-RECUPERACION-AISLADA.md` (5 fases con volúmenes efímeros). |
| Persistencia de PVC `local-path` en K3s | **LISTO Y VALIDADO** | `scripts/k3s-pvc-persistence-test.sh` ejecutado: PVC `64Mi` `Bound`, escritura/lectura tras recrear pod con SHA-256 idéntico (Bloque 8 PASS). |
| Operadores MariaDB v0.38.1, MongoDB v0.13.0 y RabbitMQ v2.12.1 | **LISTO Y VALIDADO** | Operadores instalados (1 réplica cada uno, `Running`) y CRDs registrados en el clúster (Bloque 4 PASS). |
| Despliegue de MariaDB Galera (3 réplicas en K3s) | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/databases.yaml` y validado con `--dry-run=server`; pendiente del 3er nodo de Daniela. |
| Despliegue de MongoDBCommunity ReplicaSet (3 réplicas) | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/databases.yaml` (`cacheSizeGB: 0.25`) y validado con `--dry-run=server`; pendiente del 3er nodo. |
| Despliegue de Redis HA con Sentinel (3 réplicas) | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/redis-values.yaml` y validado con `--dry-run=server`; pendiente del 3er nodo. |
| Siembra inicial de datos del catálogo | **PREPARADO SIN EJECUTAR** | Job `catalog-seed-v1` preparado en `deploy/base/apps.yaml` y validado con `--dry-run=server`. |

---

## 4. Colas de Mensajería Asíncrona (RabbitMQ) y Worker

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Lógica de publicación y confirmación AMQP (pruebas unitarias) | **LISTO Y VALIDADO (UNITARIO)** | Implementada en `application/events.js`; `tests/events.test.mjs` pasó (`2/2 pass, 0 fail`) con `amqplib` real dentro de `catalog-api:local-verify` (Bloque 9 PASS). |
| Integración completa con RabbitMQ distribuido (3 nodos) | **PENDIENTE** | Requiere desplegar `RabbitmqCluster/broker` (3 réplicas) y `worker` tras incorporar el 3er nodo de Daniela y ejecutar `scripts/k3s-review-test.sh`. |
| Deduplicación e idempotencia en Mongo (código worker) | **PREPARADO SIN EJECUTAR EN CLÚSTER** | Implementada en `worker/index.js` (`_id = messageId`) y validada con `node --check` en `catalog-api:local-verify`; prueba funcional contra Mongo + RabbitMQ pendiente. |
| Manejo de reintentos y descarte a DLQ (código worker) | **PREPARADO SIN EJECUTAR EN CLÚSTER** | Reintentos con backoff (TTL 5s) y envío a DLQ tras 3 intentos en `worker/index.js`; validación en vivo pendiente del clúster RabbitMQ. |
| Invalidación y pre-carga de caché en Redis (código worker) | **PREPARADO SIN EJECUTAR EN CLÚSTER** | Tópicos `catalog.changed` y `catalog.refresh` en `worker/index.js`; validación en vivo pendiente de Redis HA + RabbitMQ. |
| Manifiesto RabbitmqCluster de 3 miembros | **PREPARADO SIN EJECUTAR** | Declarado en `deploy/platform/queues/broker.yaml` (con `spec.resources` acotados) y validado con `--dry-run=server`; pendiente del 3er nodo. |
| Instalación del RabbitMQ Cluster Operator | **LISTO Y VALIDADO** | Operador v2.12.1 instalado y `Running` en `rabbitmq-system` mediante `scripts/k3s-helm.sh colas` (Bloque 4 PASS). |

---

## 5. Observabilidad, Monitoreo y Seguridad Avanzada

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Instrumentación OTel en Node.js | **LISTO Y VALIDADO** | Módulo `application/telemetry.cjs` integrado en `Dockerfile.k3s`. |
| Stack OTel Gateway + DaemonSet + LGTM | **PREPARADO SIN EJECUTAR** | Manifiesto `deploy/platform/observability/stack.yaml` completo. |
| Paneles de Grafana y Reglas de Alerta | **PREPARADO SIN EJECUTAR** | Dashboard `catalog.json` y alertas de colas `alerts.yaml` aprovisionados. |
| Instalación central de Wazuh (Manager/Indexer) | **BLOQUEADO / APLAZADO** | Demanda entre 8 y 12 GiB de RAM adicionales; excede la capacidad del host. |
| Agente Wazuh por nodo | **PREPARADO SIN EJECUTAR** | Manifiesto `deploy/platform/wazuh/agent.yaml` conservado para hardware superior. |

---

## 6. Preparación de Bloques 10 a 14, Conectividad LAN y Sesión con Daniela

| Elemento | Estado | Justificación / Evidencia y Alcance Real |
|---|---|---|
| Verificador de arranque en 2 nodos (`k3s-arranque-verificacion.sh`) | **PROBADO (PASS en 2 nodos)** | Ejecutado en el clúster real (`ARRANQUE: OK`) tras corregir `reg()`; comprueba IPs, nodos `2/2`, pods críticos, VIP, HTTPS TLS, Flux `4/4` y Compose (`27 Up`, `0` Galera activos). La comprobación de `wsrep_cluster_size=3` queda **PENDIENTE** hasta desplegar el Bloque 11. |
| Malla entre pods sin privilegios (`probar-pods-entre-nodos.sh`) | **PROBADO (PASS en 2 nodos)** | Ejecutado entre `catalog-server-1` y `k3s-agent-edgar` (`DNS=OK, TCP=OK, HTTP=OK` en ambos sentidos, `UID 65532`, `readOnlyRootFilesystem=true`, `drop=[ALL]`, namespace temporal eliminado). *Limitación documentada:* `ping` en `busybox:1.37.0` usa `SOCK_RAW` y falla sin `CAP_NET_RAW`; se usa `nc -z` TCP sobre Flannel VXLAN sin reducir la seguridad. Malla de 3 nodos: **PENDIENTE**. |
| Contingencia HTTPS por `NodePort 32711` | **PROBADO (PASS en red local)** | `curl --cacert /tmp/lab-ca.crt --resolve catalog.lab.test:32711:192.168.1.88` devolvió `HTTP 200`. Prueba desde otra red física universitaria: **PENDIENTE**. |
| Paquete USB offline (`results/paquete-daniela-usb/`) | **PROBADO (SHA-256) Y VALIDADO** | Actualizado con `get-k3s-install.sh`, `k3s-unir-agente-daniela.sh` (offline), `Capturar-Pantalla.ps1` (DPI Win11), `catalog-local-images.tar`, `redis-20.13.4.tgz`, binario `k3s` y `lab-ca.crt`; `13/13` archivos verificados con `sha256sum -c` y sin credenciales. El `agent-token` real se copiará y borrará aparte el viernes 27. |
| Adaptación de cambio de IP (`k3s-actualizar-ip-lan.sh`) | **VALIDADO (SIMULACIÓN)** | Incluye `detectar` (solo lectura) y simulaciones de `server`, `agent`, `kubeconfig` y `vip` preservando `token-file`; sin IPs universitarias fijas. Cambio real de IP en red universitaria: **PENDIENTE**. |
| Overlay local y despliegue Bloque 11 (`deploy/overlays/lab-local`, `k3s-bloque11.sh`, `k3s-precargar-imagenes.sh`) | **VALIDADO** | `kubectl kustomize`, `--dry-run=server`, autodetección de VIP desde Traefik sin fallback fijo (reporta `PENDIENTE` si no hay VIP y verifica `NodePort` TLS real antes de usarlo) y sintaxis/AST de `k3s-precargar-imagenes.sh` verificados. Despliegue real: **PENDIENTE** de 3 nodos `Ready`. |
| Diagnósticos y recolectores Linux (`diagnostico-edgar.sh`, `diagnostico-daniela.sh`, `probar-conectividad-lan.sh`, `verificar-cluster.sh`, `recolectar-evidencias.sh`) | **VALIDADO** | Sintaxis `bash -n` verificada en `validate-static.py`; `diagnostico-daniela.sh` aún **PENDIENTE** de ejecutarse dentro del WSL2 de Daniela. |
| Scripts de unión del Nodo 3 (`k3s-unir-agente-daniela.sh`, `k3s-bloque10.sh`) | **IMPLEMENTADO Y VALIDADO (`bash -n`)** | Preflight con modo simulación por defecto y soporte 100% offline; ejecución real en Ubuntu WSL2 de Daniela: **PENDIENTE (VIERNES 27-NOV)**. |
| Scripts de respaldo, resiliencia y evidencias de 3 nodos (`k3s-logical-backup.sh`, `k3s-resiliencia-bloque13.sh`, `capturar-evidencias-viernes.sh`, `capturar-pantalla.sh`) | **VALIDADO (SIMULACIÓN AISLADA PASS) / PENDIENTE REAL** | Integrados en modo `0700` tras superar las 4 suites aisladas (`rc=0`: auditoría pre-`drain`/`emptyDir`, `--autorizar-drain`, `uncordon` verificado por `kubectl`, señales `130`/`143` y sesiones únicas sin sobrescritura). **Ejecución real en 3 nodos: PENDIENTE (VIERNES 27-NOV)**. |
| Plan de recuperación ante reinicios y cambio de red (`PLAN-RECUPERACION-PRESENTACION.md`) | **IMPLEMENTADO / PENDIENTE EN 3 NODOS** | Reinicio de las 2 VMs de Edgar en Etapa 1 ya probado; el reinicio y recuperación de quórum/persistencia con las bases de datos de 3 réplicas desplegadas sigue **PENDIENTE**. |
| Scripts PowerShell para Windows 11 (`Preparar-WSL-Daniela.ps1`, `Diagnostico-Daniela.ps1`, `Probar-Catalogo.ps1`, `Capturar-Pantalla.ps1`) | **IMPLEMENTADO (SIN PROBAR EN WINDOWS)** | Redactados para Windows PowerShell 5.1+ y PS 7+ (incluyendo `-Puerto 32711` en `Probar-Catalogo.ps1`), pero **no ejecutados todavía** en la laptop Windows 11 de Daniela (**PENDIENTE VIERNES 27-NOV**). |
| Integración física de `catalog-agent-daniela` (Bloque 10), despliegue de 3 réplicas (Bloques 11–12), pruebas de resiliencia (Bloque 13) y capturas finales (Bloque 14) | **PENDIENTE** | Programado para el viernes 27 de noviembre (con la laptop de Daniela) y demostración presencial el lunes 30 de noviembre de 2026. |
