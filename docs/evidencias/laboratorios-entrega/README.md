# Laboratorios de entrega

| Requisito | Entorno y comprobación | Estado | Evidencia |
|---|---|---|---|
| 1.3 | `bash tests/terraform-s3-lock-lab.sh`: dos clientes compitieron por el estado remoto del laboratorio. S3 rechazó el segundo plan mientras el primero mantenía el lock. Al liberarlo, el plan pasó. Dev/prod usaron variables y objetos distintos. | PASS aislado | [Registro](terraform-s3.txt). Sin captura de terminal. |
| 4.5 | Contenedor Jenkins local, con una copia del checkout y un ejecutor. `bash tests/jenkins-lab.sh` ejecutó el job y comprobó sintaxis y número de casillas. | PASS aislado | [Log Jenkins](jenkins.txt) y [captura de la consola](jenkins.png). |
| 3.5 | El primer run instaló KEDA y el ScaledObject no quedó Ready. Con el hostname FQDN, RabbitMQ enrutó 12 mensajes y KEDA llevó el worker de sonda de 1 a 3 réplicas. Volvió a 1 tras drenar la cola. | PASS aislado | [Log](keda.txt), [captura](keda-actions.png), [GitHub Actions](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46178310191). |
| 6.3 | OTel reenvió al gateway un GET de salud del pod API de Daniela y Loki devolvió un registro con el marcador. El scheduler rechazó Edgar por CPU insuficiente (1 CPU reservada de 1). El manifiesto final solo selecciona Daniela. | PARCIAL | [Log Loki](loki.txt) y [captura filtrada](loki-daniela.png). |
| 6.4 | Grafana Explore ejecutó las consultas de tasa y p95 corregidas contra Mimir. Se observaron series HTTP reales. El dashboard provisionado y las fuentes de caché, Galera y saturación quedan pendientes. | PARCIAL | [Captura Grafana](red-consultas.png) y [registro](grafana.txt). |

Jenkins usa la imagen registrada por digest en el log. Se publicó el puerto únicamente en loopback y se usó una cuenta y un workspace temporales. El job de validación local no publica imágenes ni despliega servicios.

[Backend S3 y locking](https://developer.hashicorp.com/terraform/language/backend/s3) · [Referencia de Jenkins](https://www.jenkins.io/doc/book/installing/docker/) · [Referencia de KEDA QueueLength](https://keda.sh/docs/2.21/scalers/rabbitmq-queue/)

[Salud posterior y NodePort](salud.txt). La comprobación de promoción confirmó que el PR #3 permanece en borrador.
