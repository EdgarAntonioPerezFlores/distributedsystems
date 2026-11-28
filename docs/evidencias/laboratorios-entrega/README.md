# Laboratorios de entrega

| Requisito | Entorno y comprobación | Estado | Evidencia |
|---|---|---|---|
| 4.5 | Contenedor Jenkins local, con una copia del checkout y un ejecutor. `bash tests/jenkins-lab.sh` ejecutó el job y comprobó sintaxis y número de casillas. | PASS aislado | [Log Jenkins](jenkins.txt). Captura pendiente. |
| 3.5 | k3d desechable local agotó la espera del servidor. El laboratorio se revirtió. El workflow `keda-worker-lab.yml` aísla el ensayo con RabbitMQ en un runner efímero. | PARCIAL | Falta resultado remoto y captura. |

Jenkins usa la imagen registrada por digest en el log. Se publicó el puerto únicamente en loopback y se usó una cuenta y un workspace temporales. El job de validación local no publica imágenes ni despliega servicios.

[Referencia de Jenkins](https://www.jenkins.io/doc/book/installing/docker/) · [Referencia de KEDA QueueLength](https://keda.sh/docs/2.21/scalers/rabbitmq-queue/)
