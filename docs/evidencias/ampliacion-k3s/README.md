# Ampliación de requisitos

## Preparación y Terraform

Lectura del clúster realizada el 28 de noviembre de 2026 a las 02:24 UTC. Tres nodos Ready y 20 PVC Bound en catalog. Los dos juegos de respaldos locales pasaron SHA-256 y las copias SQL y MongoDB pasaron gzip.

| Nodo | CPU usada | RAM usada | RAM disponible observada |
|---|---:|---:|---:|
| catalog-server-1 | 1310m | 6129Mi | 10 GiB según free |
| k3s-agent-edgar | 263m | 1036Mi | 649007104 bytes según kubelet |
| catalog-agent-daniela | 196m | 2081Mi | 5753106432 bytes según kubelet |

El agente Edgar tiene 3081048064 bytes disponibles en su sistema de archivos. WSL informa capacidad virtual del VHDX, que requiere cotejo con el disco físico de Windows antes de asignar nuevos volúmenes.

Ambas configuraciones pasaron terraform validate, con salida Success! The configuration is valid.

- terraform -chdir=infra/terraform-lan validate
- terraform -chdir=infra/terraform validate

**Fase A — PARCIAL.** Los perfiles se validan con el hardware actual. El perfil LAN instala un servidor y dos agentes. El perfil de tres servidores exige tres destinos Linux con recursos suficientes y una migración del plano de control autorizada. El backend S3 y su bloqueo necesitan un destino y credenciales operativas. Los recursos y el estado actuales se preservaron.

## GitHub y FluxCD

La fuente GitRepository/catalog-github-repo usa origin/main. Su Kustomization despliega una web aislada en catalog-gitops-github. La primera descarga tuvo un error DNS transitorio; Flux reintentó y descargó el commit 17d1c5f. La web respondió github-v1. El commit d94c6bf cambió la página a github-v2 y Flux la desplegó automáticamente. El rollback se publicó con git revert en 76eb4ee. La fuente Git local original conserva sus recursos y namespace.

[Respuesta v1](gitops-v1.txt) y [respuesta v2](gitops-v2.txt). El [rollback](gitops-rollback.txt) volvió a servir github-v1. **REALIZADO** para la actualización y reversión del demo desde GitHub. La promoción del catálogo y la automatización de imágenes siguen pendientes.


## Observabilidad

**PARCIAL.** Aplicamos el overlay observability-lab en catalog-server-1. Mimir entró en CrashLoopBackOff porque la configuración usaba el mismo directorio para bloques y reglas. Separamos las rutas, añadimos una sonda HTTP de disponibilidad y conservamos el PVC. El dashboard catalog-queues cargó seis paneles. Mimir devolvió tres destinos RabbitMQ sanos y nueve series de colas. Tempo devolvió cinco trazas y Loki cuatro claves de etiquetas. Tras corregir Mimir hubo rechazos HTTP 400 y 429 de muestras. Las consultas funcionaron después, pero falta medir la continuidad de la ingesta.

El agente OTel está limitado al servidor. Mimir escribe en un PVC local. LGTM conserva los datos de su contenedor mientras este exista y puede perderlos si se recrea. Quedan pendientes la instalación por Helm/Flux, las trazas completas entre navegador, API y datos, las alertas y los SLO.

- Aplicación: `kubectl apply -k deploy/overlays/observability-lab`.
- Consultas: `kubectl -n observability port-forward`, API de Grafana, `/prometheus/api/v1/query` de Mimir, `/api/search` de Tempo y `/loki/api/v1/labels` de Loki.
- [Error inicial de Mimir](mimir-error.txt) y [resultados de consultas](observabilidad.txt).

## Seguridad y registro

**PARCIAL.** La cuenta de OTel puede leer pods de catalog. Las comprobaciones RBAC denegaron lectura de Secrets y creación de Deployments. Grafana respondió por port-forward y la conexión directa desde el namespace del demo GitOps fue rechazada tras aplicar la política lgtm-ingest-only. La sonda HTTPS del catálogo validó el certificado y devolvió SQL, MongoDB y Redis sanos.

GitHub Actions registró Trivy y la publicación desde release.yml. Confirmamos ambos digests en GHCR y verificamos ambas firmas Cosign por digest, identidad del workflow y emisor OIDC de GitHub. Queda por probar la exigencia de firmas antes de admitir imágenes en el clúster. [Salida de CI, GHCR y Cosign](ci-registro.txt).

**LIMITACIÓN.** Wazuh completo quedó pendiente. Su guía recomienda 4 vCPU, 8 GiB y 50 GB para los tres componentes centrales. El servidor tiene cuatro vCPU en total y comparte CPU y memoria con el catálogo y la telemetría. Los agentes tienen menos de 8 GiB de RAM disponible. Quedan pendientes el despliegue de Wazuh, la recepción de eventos y las comprobaciones FIM, rootcheck y CIS. [Requisitos de Wazuh](https://documentation.wazuh.com/current/quickstart.html).

## Restauración y validación final

**REALIZADO en destinos desechables.** Se verificaron los SHA-256 y se restauró un motor a la vez en Docker con `--network none`, sin publicar puertos ni montar volúmenes del catálogo. MariaDB 11.4.5 recibió el SQL mediante `gzip -dc` y `mariadb`. MongoDB 7.0.45 recibió el archivo mediante `mongorestore --archive --gzip --nsInclude=catalog.* --stopOnError`. RabbitMQ 4.0.5 no arrancó en el primer intento aislado. Con hostname localhost y dos schedulers de Erlang, `rabbitmqctl import_definitions` y `list_queues name type messages` confirmaron las nueve colas de quórum. Se recuperaron 12 productos y 5 reseñas. El respaldo de definiciones no incluye los mensajes. [Resultados de restauración](restauracion.txt).

**PARCIAL.** La validación de lectura mostró tres nodos Ready, web y API 3/3, worker Ready, Galera, MongoDB, Redis y RabbitMQ 3/3, MaxScale 2/2, Traefik con VIP MetalLB y 20 PVC del catálogo Bound. La prueba de pérdida completa de un agente sigue pendiente. Seis PV locales dependen de k3s-agent-edgar y la pérdida de un miembro reduce los grupos de tres a dos. La restauración lógica comprueba los datos incluidos en las copias, no la recuperación de todos los PV ni de mensajes AMQP. No se ha medido un reinicio integral. [Salida de salud, PVC y RBAC](seguridad-y-salud.txt).
