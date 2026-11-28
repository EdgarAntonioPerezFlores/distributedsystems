# Comprobaciones de entrega

Pruebas del 28 de noviembre de 2026 en el catálogo existente. Las consultas no cambiaron configuración, credenciales ni volúmenes.

| Área | Prueba y resultado |
|---|---|
| 2.5 | Desde web, `nslookup api.catalog.svc.cluster.local` y `nc -z -w 2 api 8080` respondieron. La misma sonda no pudo conectar a MaxScale 3306, MongoDB 27017, Redis/Sentinel 6379/26379 ni RabbitMQ 5672. Las siete NetworkPolicies de `catalog` tienen selectores por etiqueta. Falta default-deny y verificar el resto de las capas. |
| 6.1 | `kubectl -n observability get helmreleases,pvc` mostró un PVC de Mimir vinculado y ningún HelmRelease. El Deployment de LGTM solo monta la configuración de provisionado. |
| 6.2 | Firefox 161 usó el SDK servido por el catálogo. Un proxy de loopback validó TLS de extremo a servidor y agregó la autenticación de la sonda. Hubo un solo POST HTTP 202, una reseña persistida y exportación OTLP HTTP 200. Tempo correlacionó cinco tramos desde navegador hasta MongoDB. El span de Nginx no apareció en la traza de escritura. [Traza](traza-resena.txt). |
| 6.3 | El ConfigMap `otel-config` activo incorpora `k8sattributes` en los pipelines de logs, métricas y trazas del gateway. El DaemonSet de logs indicó 1/1 Ready y su selector está fijado al servidor. Falta la cobertura de los dos agentes. |
| 6.4 | `GET /prometheus/api/v1/label/__name__/values` de Mimir devolvió 251 nombres. No aparecieron series de hit rate de caché, wsrep o saturación CPU/memoria de nodos y pods. `kubectl top node` respondió para los tres nodos. |
| 7.4 | `kubectl label ns catalog pod-security.kubernetes.io/enforce=restricted --dry-run=server` avisó de capacidades, seccomp o elevación de privilegios en RabbitMQ, Galera/MaxScale y MongoDB. `kubectl auth can-i` negó lectura de Secrets y creación de pods/exec a las cuentas comprobadas (`catalog:default`, `observability:otel`) en el namespace de catálogo. |
| 7.6 | Con las identidades que usa la API, `SHOW GRANTS FOR CURRENT_USER()` confirmó `ALL PRIVILEGES` en `catalog.*`. MongoDB `connectionStatus` confirmó `readWrite` en `catalog`. Redis `ACL WHOAMI` devolvió `default`. |

## Arranque sin Internet

`python3 scripts/k3s-offline-audit.py` contrastó 60 referencias imagen/nodo en tres nodos. Tras normalizar las variantes de Docker Hub, incluida `docker.io/traefik`, quedaron cero referencias sin reportar. Siete pruebas unitarias pasaron.

Diez referencias siguen con `imagePullPolicy: Always`: el operador MongoDB y tres contenedores por réplica. Pueden requerir acceso a Quay si se recrean. La consulta directa de la caché CRI no pudo ejecutarse con los permisos locales. El inventario de Kubernetes y la salud en línea no demuestran el arranque sin Internet.
