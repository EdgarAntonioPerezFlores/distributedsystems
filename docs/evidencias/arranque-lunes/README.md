# Ensayo de entrega

Comprobaciones realizadas el 28 de noviembre de 2026 desde el servidor Ubuntu, en la LAN de casa.

- [Ruta principal](vip.txt) y [NodePort](nodeport.txt). Ejecutamos `bash scripts/k3s-arranque-verificacion.sh` en ambos modos. Las dos rutas devolvieron la portada, salud de SQL, MongoDB y Redis y 10 productos con TLS validado. El servidor tenía `k3s` habilitado y activo. Los tres nodos estaban Ready y RabbitMQ pasó `rabbitmq-diagnostics -q check_running`.
- [Detección y simulación de red](red.txt). El detector identificó la interfaz que coincide con la IP registrada de K3s e informó la VIP y el NodePort desde Traefik. Probamos los comandos `server` y `agent` con direcciones de documentación y sin `--confirmar`. La red activa siguió en uso.
- [Reseña de prueba](resena.txt). `bash scripts/k3s-review-test.sh` envió el mismo identificador de prueba dos veces con autenticación. Ambos POST devolvieron 202. La consulta del catálogo encontró una sola reseña persistida. No se reiniciaron procesos para esta prueba.
- `kubectl get pv -o json | python3 scripts/k3s-pv-inventory.py` mostró 20 volúmenes vinculados. Siete están en el servidor, seis en el agente Edgar y siete en WSL. Hay dos copias lógicas verificadas previamente. Sigue faltando probar la recuperación de copias completas de los PV.
- La API de Kubernetes informó la imagen de los 31 contenedores en ejecución del catálogo en sus nodos de origen. Cuatro usan `imagePullPolicy: Always` (el operador y los tres agentes de MongoDB). Si esos contenedores se recrean, podrían necesitar acceso a Quay. No se cortó Internet ni se alteró esa política.
- SSH está activo en el servidor. Desde Ubuntu, el agente Edgar rechazó la autenticación no interactiva y el puerto 22 en la dirección de WSL agotó el tiempo de conexión. El arranque de las VM, WSL desde PowerShell, la confianza de la CA en Windows y el acceso desde la red universitaria deben comprobarse con los dos equipos. La [guía del lunes](../../GUIA-EJECUCION-UNIVERSIDAD-30NOV.md) reúne esas comprobaciones.

## Nagios externo

El contenedor `catalog-k3s-nagios` corre fuera de Kubernetes, en Docker en la VM del servidor. Usa la imagen local de Nagios, un límite de 128 MiB, la política `unless-stopped` y ningún puerto publicado. Conserva el Nagios de Compose y ejecuta por separado HTTP, vigencia del certificado y acceso TCP a la API. Los tres servicios programados quedaron en OK. [Configuración](../../../nagios/k3s-external.cfg.example) y [resultados](nagios.txt).

Los alias `catalog.lab.test` y `k3s-api.lab.test` se resolvieron dentro del contenedor con `--add-host` a la VIP y a la IP del servidor de la LAN probada. En otra red deben corresponder a las direcciones nuevas para que el monitor siga siendo representativo. Las notificaciones están deshabilitadas en estas sondas para mantener separadas las alertas de Grafana. La comprobación de confianza TLS desde un cliente usa la CA pública mediante el script de arranque.
