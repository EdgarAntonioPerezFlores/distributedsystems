# Laboratorios de entrega

| Requisito | Entorno y comprobación | Estado | Evidencia |
|---|---|---|---|
| 4.5 | Contenedor Jenkins local, con una copia del checkout y un ejecutor. `bash tests/jenkins-lab.sh` ejecutó el job y comprobó sintaxis y número de casillas. | PASS aislado | [Log Jenkins](jenkins.txt) y [captura de la consola](jenkins.png). |
| 3.5 | k3d desechable local agotó la espera del servidor. El laboratorio se revirtió. El workflow `keda-worker-lab.yml` aísla el ensayo con RabbitMQ en un runner efímero. | PARCIAL | [Primer run](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46177805141): KEDA se instaló y el ScaledObject no quedó Ready. El fixture ahora usa el FQDN de RabbitMQ, alcanzable desde el namespace del scaler. Falta confirmar el nuevo run. |
| 6.4 | Grafana Explore ejecutó las consultas de tasa y p95 corregidas contra Mimir. Se observaron series HTTP reales. El dashboard provisionado y las fuentes de caché, Galera y saturación quedan pendientes. | PARCIAL | [Captura Grafana](red-consultas.png) y [registro](grafana.txt). |

Jenkins usa la imagen registrada por digest en el log. Se publicó el puerto únicamente en loopback y se usó una cuenta y un workspace temporales. El job de validación local no publica imágenes ni despliega servicios.

[Referencia de Jenkins](https://www.jenkins.io/doc/book/installing/docker/) · [Referencia de KEDA QueueLength](https://keda.sh/docs/2.21/scalers/rabbitmq-queue/)
