# Lista de Verificación y Control de Calidad — Migración K3s

**Perfil presencial vigente.** Un servidor en sistemas y dos agentes en Linux independientes. Revisar el [procedimiento de plan, red y recuperación](PLAN-PRUEBAS-LAN-K3S.md) y la [comparación de opciones de aislamiento](AUDITORIA-LAN-K3S.md). El perfil histórico de tres servidores etcd permanece disponible por separado. La validación de infraestructura en ejecución sigue pendiente.


> **Auditoría LAN del 23 de noviembre.** Para el encuentro rigen los bloqueos, límites de capacidad y verificaciones de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Las validaciones previas corresponden a sus revisiones históricas.

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Autores:** Edgar Antonio Pérez Flores y Ana Daniela Fernandes Altamirano  

Este documento clasifica el estado riguroso y verificado de cada elemento del proyecto antes de la sesión presencial de pruebas.

### Convención de Estados:
* **LISTO Y VALIDADO:** Elemento implementado, probado y comprobado con código de salida 0 o verificación estática/criptográfica exitosa.
* **PREPARADO SIN EJECUTAR:** Archivo, manifiesto o script redactado y validado sintácticamente, esperando la existencia del clúster físico para ser desplegado.
* **PENDIENTE:** Tarea conocida que requiere la sesión presencial con ambos equipos conectados en red.
* **BLOQUEADO / APLAZADO:** Tarea que no puede ejecutarse por restricciones físicas documentadas (hardware, RAM) o por indicación expresa del docente.

---

## 1. Código, Repositorio e Infraestructura como Código

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Congelación del segundo parcial | **LISTO Y VALIDADO** | Rama `segundo-parcial` fijada en commit `f018537`. |
| Separación de repositorios | **LISTO Y VALIDADO** | `distributedsystems/` (Compose original) y `checkout-k3s/` (K3s) aislados sin sincronización forzada. |
| Eliminación de dependencia de Flux CD | **LISTO Y VALIDADO** | Indicación del docente del 23/11/2026. Módulo `flux-bootstrap` trasladado a `antecedentes/`. |
| Terraform para servidores y almacenamiento | **LISTO Y VALIDADO** | Módulos `network`, `k3s-nodes` y `storage` en `infra/terraform/` sin dependencias externas. |
| Sintaxis de scripts Bash y Node.js | **LISTO Y VALIDADO** | `python3 scripts/validate-static.py` ejecutado con éxito (código de salida 0). |
| Flujo de GitHub Actions (Platform CI) | **LISTO Y VALIDADO** | Flujo `ci.yml` ejecutado y aprobado en el commit `1c78742`. |
| Publicación de imágenes en GHCR | **LISTO Y VALIDADO** | Flujo `release.yml` desacoplado de GitOps; firma con Cosign y SBOM activados. |

---

## 2. Componentes de Kubernetes y Enrutamiento (Traefik / Ingress)

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Manifiestos base (`apps.yaml`, `access.yaml`) | **LISTO Y VALIDADO** | Renderizado Kustomize sin errores; sintaxis validada. |
| Restricción a tráfico HTTPS (`websecure`) | **LISTO Y VALIDADO** | `deploy/base/apps.yaml` configurado estrictamente en puerto seguro 443. |
| Redirección nativa HTTP → HTTPS | **PREPARADO SIN EJECUTAR** | Recurso `HelmChartConfig` en `scripts/k3s-prepare.sh` listo para K3s. |
| Jerarquía de CA de laboratorio (Cert-Manager) | **PREPARADO SIN EJECUTAR** | `scripts/k3s-prepare.sh` actualizado con `lab-ca` y certificado `catalog-tls`. |
| Middleware de limitación de tasa y BasicAuth | **PREPARADO SIN EJECUTAR** | Middlewares `throttle` y `writer-auth` definidos en `deploy/base/access.yaml`. |
| Políticas de red de aislamiento (NetworkPolicies) | **PREPARADO SIN EJECUTAR** | Definidas para `web`, `api`, `worker` y `seed` en `deploy/base/access.yaml`. |
| Despliegue de demo estática (`catalog-demo`) | **PREPARADO SIN EJECUTAR** | Manifiestos en `deploy/overlays/demo/` listos para prueba inicial de ingreso. |

---

## 3. Servicios de Datos y Persistencia

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Protección de datos originales de Galera | **LISTO Y VALIDADO** | Volúmenes originales de Compose intactos; lectura pasiva `seqno: 186`. |
| Verificación de respaldos físicos Galera | **LISTO Y VALIDADO** | script histórico ausente del checkout ejecutado con éxito; sumas SHA-256 coinciden. |
| Protocolo de recuperación aislada de Galera | **LISTO Y VALIDADO** | Documentado en `docs/GALERA-RECUPERACION-AISLADA.md` (5 fases con volúmenes efímeros). |
| Despliegue de MariaDB Galera Operator en K3s | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/databases.yaml` (3 réplicas, antiafinidad, 4Gi). |
| Despliegue de MongoDBCommunity ReplicaSet | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/databases.yaml` (3 réplicas, SCRAM, versión 7.0.18). |
| Despliegue de Redis HA con Sentinel | **PREPARADO SIN EJECUTAR** | Definido en `deploy/direct/redis-values.yaml` para chart oficial de Bitnami. |
| Siembra inicial de datos del catálogo | **PREPARADO SIN EJECUTAR** | Job `catalog-seed-v1` preparado en `deploy/base/apps.yaml`. |

---

## 4. Colas de Mensajería Asíncrona (RabbitMQ) y Worker

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Lógica de publicación y confirmación AMQP | **LISTO Y VALIDADO** | Implementada en `application/events.js` con confirmación transaccional. |
| Deduplicación e idempotencia en Mongo | **LISTO Y VALIDADO** | Implementada en `worker/index.js` mediante clave `_id = messageId`. |
| Manejo de reintentos y descarte a DLQ | **LISTO Y VALIDADO** | Reintentos con backoff (TTL 5s) y envío a DLQ tras 3 intentos en `worker/index.js`. |
| Invalidación y pre-carga de caché en Redis | **LISTO Y VALIDADO** | Tópicos `catalog.changed` y `catalog.refresh` gestionados por el worker. |
| Manifiesto RabbitmqCluster de 3 miembros | **PREPARADO SIN EJECUTAR** | Declarado en `deploy/platform/queues/broker.yaml`. |
| Instalación del RabbitMQ Cluster Operator | **PREPARADO SIN EJECUTAR** | Integrado en `scripts/k3s-helm.sh colas`. |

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

## 6. Pruebas Presenciales y Conectividad LAN con Daniela

| Elemento | Estado | Justificación / Evidencia |
|---|---|---|
| Kit de diagnóstico local (`diagnostico-edgar.sh`) | **LISTO Y VALIDADO** | Sintaxis verificada (`bash -n`); no destructivo. |
| Kit de diagnóstico WSL2 (`diagnostico-daniela.sh`) | **LISTO Y VALIDADO** | Sintaxis verificada (`bash -n`); comprueba cgroups v2 y systemd. |
| Kit diagnóstico Windows (`Diagnostico-Daniela.ps1`) | **LISTO Y VALIDADO** | Compatible con PS 7.2+; inspecciona `.wslconfig` y firewall. |
| Comprobador de conectividad LAN | **LISTO Y VALIDADO** | `tests/lan-k3s/probar-conectividad-lan.sh` listo para ping, 6443 y 8472. |
| Script cliente Windows (`Probar-Windows-Cliente.ps1`) | **LISTO Y VALIDADO** | Compatible con PowerShell nativo de Windows 11; mide latencia y p95. |
| Verificador integral post-unión | **LISTO Y VALIDADO** | `tests/lan-k3s/verificar-cluster.sh` listo con reporte de nodos Ready. |
| Recolector seguro de evidencias | **LISTO Y VALIDADO** | `tests/lan-k3s/recolectar-evidencias.sh` sin fugas de Secrets/env vars; ignorado en Git. |
| Conexión física a la misma LAN | **PENDIENTE** | Requiere la sesión presencial con ambas laptops. |
| Unir WSL2 de Daniela como Nodo 3 | **PENDIENTE** | Requiere ejecutar la unión con el token del servidor en la LAN. |
| Despliegue de los servicios en los 3 nodos | **PENDIENTE** | Se ejecutará en la sesión presencial siguiendo el orden por etapas. |
| Medición de carga y generación de evidencias | **PENDIENTE** | Se ejecutará desde el cliente Windows de Daniela tras completar el despliegue. |
