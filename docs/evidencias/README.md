# Evidencias verificables

> Los antiguos registros de texto están disponibles en Markdown. Las IP privadas de la red utilizada durante las pruebas se muestran con rangos reservados para documentación (192.0.2.0/24 y 198.51.100.0/24), no son direcciones de conexión. Se conservaron las salidas, las fotografías y los resultados. Para ejecutar las pruebas, detecte la IP real de su entorno o configure `LAB_VIP` localmente.

[Galería de cierre](adjuntos-cierre/README.md) con las capturas de PowerShell y Nagios y el registro de la incidencia de pantalla.

## Capturas del cierre por fase

- **Variante HA de tres servidores** · [guia LAN y laboratorio de quorum separado](ha3-lan/README.md); falta validar tres VM locales.

- **Reconciliación y controles de entrega** · [Galera, promoción y preflight](reconciliacion-galera/README.md), [guarda Terraform](reconciliacion-galera/guard-actions.png), [CIS aislado](reconciliacion-galera/cis-actions.png) y [UI del OCI publicado](reconciliacion-galera/ui-oci-firefox.png).

- **Recuperación de Galera y observabilidad** · [Galera 3/3 en Grafana](recuperacion-galera/grafana-galera.png), [traza completa en Tempo](recuperacion-galera/tempo-nueva.png), [UI con IDs OpenTelemetry](recuperacion-galera/ui-trace-id.png) y [registros](recuperacion-galera/README.md).

- **Funcionamiento y almacenamiento** · [Catálogo en Firefox](mision-final/catalogo.png) y [salud de nodos, PVC, HTTPS y bases](mision-final/salud.md).
- **Red y seguridad (2.5, 7.4)** · [Matriz aislada de DNS, permisos y bloqueos](mision-final/politicas.md), sin captura de terminal.
- **Observabilidad (6.2, 6.4)** · [Traza de reseña en Tempo](mision-final/tempo.png), [Nginx directo en Tempo](mision-final/tempo-nginx-directo.png), [dashboard RabbitMQ y RED](mision-final/grafana.png) y [consultas Mimir](mision-final/mimir.md).
- **Helm/Flux y observabilidad en tres nodos** · [HelmRelease persistente](continuacion-otel/helm-actions.png), [métricas Mimir](continuacion-otel/mimir-muestra.png), [Loki en Edgar](continuacion-otel/loki-edgar.png) y [registros](continuacion-otel/README.md).
- **Rendimiento y Nagios** · [Capturas históricas y logs](adjuntos-cierre/README.md).
- **CI/CD y escalado** · [Jenkins](laboratorios-entrega/jenkins.png), [KEDA](laboratorios-entrega/keda-actions.png) y [registros](laboratorios-entrega/README.md).
- **Recuperación** · [Auditoría offline](mision-final/offline.md) y [comparación de cobertura y capturas pendientes](mision-final/README.md).
- **Comprobación previa al lunes** · [Salud, red, respaldos, caché y captura NodePort](preflight-lunes/README.md).
- **Promoción Flux (5.2)** · [Reconciliación de main/release y git revert en ConfigMaps aislados](cierre-final/flux-promocion-5.2.md).
- **CIS 1.12 y PSA Restricted** · [Agentes, tokens, operadores y sonda protegida](cierre-final/cis-1.12-psa-operadores.md).
- **CIS 1.11 en K3s v1.33** · [Auditoría diferencial, evidencia efectiva y WARN](cierre-final/cis-k3s-1.11.md).
- **Rollback de imágenes** · [GHCR, firmas, render y ensayo web](cierre-final/rollback-imagenes-1.0.11.md).
- **Cierre por prioridades** · [Sondas HTTPS, diagnóstico de Galera y validación diferencial Mimir](cierre-final/cierre-prioridades-29nov.md).
- **Ventana de respaldos** · [Bloques Mimir, bases RDB y diagnóstico del flujo Galera](cierre-final/ventana-respaldo-29nov.md).
- **Auditoría final de PV** · [Medición de 21 PV, elegibilidad y estado K3s](cierre-final/auditoria-pv-21.md).
- **Respaldo y recuperación aislada** · [Copias cifradas, SHA-256, cobertura PV y salud de entrega](cierre-final/respaldo-cifrado-restaurado.md).
- **Verificación de entrega del 29/11** · [Plan aislado, GHCR, Wazuh, ACL, cobertura PV y salud](cierre-final/verificacion-entrega-29nov.md).
- **Sonda Terraform 4.4 en main** · [Plan y aprobación real de catalog-apply](cierre-final/terraform-sonda-aprobada-4.4.md).
- **Reevaluación de entrega** · [Evidencia y condiciones de cierre de siete requisitos](cierre-final/reevaluacion-entrega.md).
- **Protección Terraform (4.4)** · [API autenticada, guarda y comprobación del workflow](cierre-final/terraform-gate-autenticada-4.4.md).
- **Entrega y controles** · [Arranque, HTTPS VIP/NodePort e inventario PV](cierre-final/salud-entrega.md) · [Preflight Compose histórico (8.1)](cierre-final/compose-preflight-8.1.md) · [GitHub, aprobación y HA](cierre-final/github-gates.md).
- **K3s y seguridad** · [Wazuh → webhook → Loki → Grafana (7.3)](cierre-final/wazuh-grafana-7.3.md) · [OIDC y RBAC del API server (4.3)](cierre-final/k3s-oidc-rbac-4.3.md) · [Auditoría K3s en Wazuh (7.2)](cierre-final/wazuh-auditoria-k3s-7.2.md) · [Ensayo del feed Wazuh (7.2)](cierre-final/wazuh-feed-7.2.md) · [Red Docker con Terraform (1.1)](cierre-final/terraform-bridge-1.1.md).
- **Cierre final (2.5)** · [NetworkPolicies por capa en producción](cierre-final/netpol-2.5.md).
- **Cierre final (7.4)** · [Hardening PSA, RBAC y postura K3s](cierre-final/hardening-7.4.md).
- **Cierre final (7.6)** · [Auditoría de privilegios y dry-run Grant mínimo](cierre-final/privilegios-7.6.md).
- **Cierre final (4.4, 5.2)** · [Guarda Terraform, estado de PR #3 y render rollback prod](cierre-final/cicd-4.4-5.2.md).
- **Cierre final (1.1, 1.2, 4.3)** · [Validación local de módulos Terraform y OIDC](cierre-final/infra-1.1-1.2-4.3.md).
- **Cierre final (7.1–7.3)** · [Wazuh aislado: FIM real, SCA y logtest](cierre-final/wazuh-7.1-7.3.md).
- **Cierre final (8.1, 8.2)** · [Estado de Compose, comparativa y límites de resiliencia](cierre-final/corte-8.1-8.2.md).
- **Cierre final (Lote 1 · 7.4, 7.6)** · [Namespace PSA, manifiestos y pruebas Redis/MariaDB mínimo privilegio](cierre-final/lote1-seguridad-lab.md).
- **Cierre final (Lote 3 · 7.3)** · [Validación YAML Wazuh y regla personalizada 100101](cierre-final/lote3-wazuh-7.3.md).
- **Capturas de cierre final (Firefox 161.0)** · [Catálogo por VIP HTTPS](cierre-final/catalogo-vip-https.png), [PR #3 en borrador](cierre-final/github-pr3-borrador.png) y [GitHub Actions](cierre-final/github-actions-main.png).
- **Cierre final (Lote 3/4 · 7.2, 8.1)** · [Inventario syscollector Wazuh](cierre-final/wazuh-integracion-7.2-7.3.md) y [corte gradual 90/10 → 50/50 → 100% en laboratorio](cierre-final/lote4-cutover-8.1.md).
- **Recuperación tras ampliación de Edgar** · [Diagnóstico, recuperación de broker-server-2 y ARRANQUE: OK](recuperacion-edgar/README.md) · [Catálogo por VIP HTTPS](recuperacion-edgar/catalogo-recuperado-vip.png).
- **Variante HA 3 servidores y red LAN** · [Script y bloqueo inotify (1.2)](cierre-final/ha-3-servidores-1.2.md) · [Detección automática LAN/VIP/NodePort](cierre-final/universidad-red-detectar.md) · [OIDC RS256/JWKS en laboratorio (4.3)](cierre-final/oidc-4.3.md) · [Terraform plan aislado (1.1)](cierre-final/terraform-plan-1.1.md).

## Sesión K3s

Las marcas UTC y los nombres de archivo identifican cada ejecución. El nombre histórico `windows-daniela` identifica la función del recolector. El equipo real fue la laptop sustituta, en una prueba local.

| Comprobación | Registro |
|---|---|
| Nodos y distribución | [3 Ready](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/01-nodos-k3s-ready.md), [pods](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/02-pods-por-nodo.md) |
| Red e ingreso | [malla 6/6](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/03-malla-internodo.md), [TLS estricto](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/04-https-tls-estricto.md), [MetalLB y Traefik](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/05-metallb-y-traefik.md) |
| GitOps | [FluxCD local](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/06-fluxcd-gitops.md) |
| Datos y cola | [Galera](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/09-mariadb-galera.md), [MongoDB](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/10-mongodb-replicaset.md), [Redis](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/11-redis-sentinel.md), [RabbitMQ](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/12-rabbitmq-cluster.md) |
| Aplicación | [Web, API, worker e idempotencia](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/13-aplicacion-e-idempotencia.md) |
| Resiliencia | [Registro de los cinco escenarios aprobados](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/14-failover-sesion-actual.md) |
| Almacenamiento | [20 PVC Bound y verificación de respaldos](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/15-persistencia-y-respaldos.md) |
| Windows local | [Resumen](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/16-cliente-windows-daniela.md), [seis corridas y CSV](sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/) |
| Cronología | [Historial de etapas](sesiones/sesion-20261127T205339Z-163583-172369/HISTORIAL-ETAPAS.log), [recursos y eventos](sesiones/sesion-20261127T205339Z-163583-172369/finalizar-20261127T234739Z-255268-669690/17-recursos-y-eventos.md) |

Se conserva una copia de cada medición Windows. Los textos publicados ocultan rutas personales y convierten los registros UTF-16 a UTF-8. Los originales de las capturas Windows, que contienen rutas visibles, y los archivos auxiliares se guardan localmente fuera de Git con un inventario SHA-256. Las entradas PNG de los índices generados describen la captura original.

## Docker Compose

- [Capturas de Nagios](nagios-parcial2/README.md)
- [Registro y captura del catálogo desde Windows](2026-11-21/windows-compose/README.md)
