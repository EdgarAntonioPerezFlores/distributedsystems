# Guía de evidencias

Desde el main de la migración y el contexto de laboratorio autorizado, crear una carpeta nueva por sesión. En Ubuntu:
```bash
umask 077
E=$(mktemp -d "evidencias-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
date -u -Is | tee "$E/hora.txt"
git rev-parse HEAD | tee "$E/revision.txt"
kubectl config current-context
```
Guardar cada salida con `| tee "$E/nombre.txt"`. Adjuntar una captura con el mismo nombre base. Conservar fallos con su hora. No publicar secretos ni tfstate.

| Evidencia | Comando o vista | Qué conservar |
|---|---|---|
| Topología | `kubectl get nodes -L lab-pc -o wide` y `kubectl get nodes -l node-role.kubernetes.io/etcd` | nodos Ready, miembros etcd y relación verificada con cada PC y VM |
| Terraform | en infra/terraform inicializado, `terraform fmt -check -recursive`, `terraform validate`, `terraform workspace show` | resultado y entorno. El plan y los recursos aprovisionados se documentan por separado |
| Traefik y TLS | `kubectl -n kube-system get deploy,svc traefik` y `kubectl -n catalog describe ingress catalog` | VIP, host, clase y prueba HTTPS confiable desde Windows |
| Flux y Actions | `flux get sources git -A`, `flux get kustomizations -A`, pestaña Actions del SHA | revisión aplicada, Ready y enlace al run con resultado |
| Datos | `kubectl get mariadbs,maxscales,mongodbcommunity,rabbitmqclusters -A`, `kubectl get sts,pvc -A` | miembros, condiciones y PVC Bound. Añadir wsrep Primary/Synced, rs.status(), SENTINEL CKQUORUM con nombre real y estado de colas quorum obtenido desde clientes internos autenticados |
| RabbitMQ y worker | en el pod del broker `rabbitmqctl list_queues name type durable messages_ready consumers` y `bash scripts/k3s-review-test.sh` con entorno documentado | colas durables, consumidor y una única reseña tras dos solicitudes con la misma clave |
| Observabilidad | `flux get helmreleases -A` y paneles Grafana para una solicitud identificada | métrica de Mimir, log de Loki y traza Tempo enlazada al worker, con intervalo y marca UTC |
| Seguridad | `kubectl get networkpolicy,rolebinding -A`, `kubectl get ds -A` y panel Wazuh interno | restricciones efectivas, agentes por nodo y evento benigno identificado; ocultar material sensible |
| Nagios externo | vista de servicios del monitor de Compose | fecha, resultado de comprobación del ingreso y expiración TLS desde fuera del clúster |
| Redes y rendimiento | ejecutar scripts/windows/Probar-Catalogo.ps1 según la guía | CSV, errores, p95, ruta, cliente, red y dos capturas por cambio de red |
| GitOps | seguir docs/DEMO-GITOPS.md y modo gitops de Windows | SHA y marca antes, después y tras revertir; CI, rollout y salud en los tres momentos |
| Recuperación | `systemctl is-enabled k3s`, `systemctl is-active k3s`, `cat /proc/sys/kernel/random/boot_id`, `kubectl get pvc -A -o wide`, `kubectl get pods -A -o wide` | repetir tras reinicio autorizado; comparar identificadores de PVC/PV, quórum, clave de un registro de prueba preexistente, contenido y tiempos del CSV externo |
| Errores al arrancar | `journalctl -b -u k3s --no-pager` y `kubectl get events -A --sort-by=.lastTimestamp` | extraer fallos relevantes, hora de primera respuesta sana y decisión final |

El inicio de systemd ocurre después de que Windows inicia la VM y Ubuntu arranca. El arranque desatendido de VirtualBox en Windows requiere una configuración y una prueba propia. Para la restauración use un destino nuevo y aislado, compare el contenido lógico y documente el tiempo empleado. Un PVC Bound o una suma SHA-256 por sí solos no prueban recuperación.
