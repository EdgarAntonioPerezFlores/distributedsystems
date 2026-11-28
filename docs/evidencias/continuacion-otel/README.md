# Continuación de observabilidad

| Requisito | Comprobación y alcance | Estado | Evidencia |
|---|---|---|---|
| 6.1 | Flux instaló el chart desde Git. El gateway recibió OTLP. Grafana, Tempo, Loki y Mimir respondieron. Las mismas muestras reaparecieron tras recrear los pods de laboratorio con los mismos PVC. No se sustituyó la instalación operativa. | PASS aislado | [Run](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46180272979), [captura](helm-actions.png) y [log](helm-flux.txt). |
| 6.2 | Consultamos en Tempo tres IDs registrados previamente para VIP y NodePort. Los tres devolvieron 404. El tramo directo ya tenía una captura válida. | PARCIAL | [Consulta](tempo-rutas.txt) y [traza directa previa](../mision-final/tempo-nginx-directo.png). |
| 6.3 | El tercer colector quedó Ready en Edgar con un tope de 40 millicores, sin reducir reservas de otros pods. Loki devolvió registros de la API y Galera de ese nodo en dos ventanas. El ensayo de GET directo no llegó a abrir el túnel. Los otros dos nodos ya tenían pruebas de ingesta. | PASS en ventanas observadas | [Conteos](edgar-loki.txt) y [captura Loki](loki-edgar.png). |
| 6.4 | `scripts/k3s-muestra-observabilidad.py` leyó Redis, wsrep y métricas de uso y envió dos muestras al gateway. Mimir devolvió 18,56 % de aciertos acumulados, Galera Primary con dos miembros y réplica consultada Synced y series de dos nodos y ocho cargas. Se añadieron las consultas al dashboard declarativo. Falta un muestreo periódico y reprovisionar Grafana. | PARCIAL | [Log y valores](mimir.txt), [captura Grafana](mimir-muestra.png). |

| 7.6 | `bash tests/privilegios-datos-lab.sh` probó cuentas ficticias. MariaDB permitió leer productos y estados y rechazó DDL y acceso a otro esquema. Redis permitió la caché y sus métricas y rechazó claves fuera del prefijo y CONFIG. | PARCIAL | [Log](privilegios.txt). Sin sesión gráfica de terminal. |

Los paneles muestran las series que realmente llegaron. El tercer nodo no devolvió métricas de uso en esa muestra, y se observó la pérdida de una réplica Galera durante la sesión. [Estado de entrega](salud.txt).

[Volumen de datos de LGTM](https://grafana.com/docs/opentelemetry/docker-lgtm/) · [Reservas y límites de CPU](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
