# Evidencias del cierre

Capturas reales de Firefox 161 en la LAN de casa, tomadas el 28 de noviembre de 2026. Las vistas de Grafana y Tempo se abrieron por un túnel local de Kubernetes. La portada se abrió mediante un proxy de loopback que verificó el TLS del ingreso con la CA del laboratorio.

| Fase / ID | Ejecución, resultado esperado y observado | Estado | Registro y captura |
|---|---|---|---|
| Funcionamiento | Firefox abrió la portada y solicitó los productos. Esperábamos HTTP 200 y la lista. Ambas rutas devolvieron 200 y la portada mostró diez productos. | PASS | [Registro](navegador.txt), [portada](catalogo.png), [salud](salud.txt) |
| 2.5 / 7.4 | `python3 tests/lan-k3s/probar-politicas-aisladas.py`: ocho pods sin privilegios bajo PSA restricted. Esperábamos ocho resoluciones DNS, once rutas permitidas y nueve rechazadas. Coincidieron las 28 sondas. El namespace se eliminó después del límite de espera original. | PASS aislado, requisitos PARCIALES | [Registro](politicas.txt). Falta captura de terminal. |
| 6.2 | Tempo devolvió seis spans de la reseña existente. Se correlacionaron navegador, API, AMQP, worker y MongoDB. Faltó Nginx también en un GET con `traceparent` muestreado por la VIP. El GET directo al pod sí registró Nginx como padre del span de API. No se repitió el POST. | PARCIAL | [Captura Tempo](tempo.png), [traza de reseña](../cierre-prioridades/traza-resena.txt), [sonda Nginx](nginx.txt), [Tempo directo](tempo-nginx-directo.png) |
| 6.4 | El dashboard de seis paneles mostró RabbitMQ, con los paneles RED vacíos. Las consultas RED corregidas devolvieron tres series de tasa y una de latencia en Mimir. Se corrigió la definición en Git. El dashboard instalado conserva las consultas anteriores hasta que se pueda reprovisionar sin perder la evidencia de Tempo. | PARCIAL | [Captura Grafana](grafana.png), [consultas](mimir.txt) |
| Arranque offline | Auditoría de imágenes en tres nodos. Las diez referencias `Always` de MongoDB conservan la dependencia potencial de Quay. | BLOQUEADO para arranque offline | [Auditoría](offline.txt). No hubo arranque sin red ni captura. |

## Comparación de cobertura

El repositorio de referencia separa unidad/lint, Compose, K3s local, clúster de equipo, desempeño y resiliencia. Su índice visual corresponde a Compose y k3d. Aquí se conservan esas categorías y se distinguen el catálogo de tres nodos, las pruebas aisladas y las que requieren acceso físico. Las mediciones K3s de Windows conservan 29/30 con HTTP 503 y las dos repeticiones 30/30. La comprobación previa en Compose devolvió HTTP 503 tanto en salud como en productos. No se inició carga comparativa. [Preflight](compose.txt). Las muestras históricas no forman un benchmark pareado.

[Inventario de pruebas de referencia](https://github.com/CarlosDanielQuePerez/Distributed-three-tier-store-demo/blob/7aa436efe18bafa571e452e3e5ca76193a00ffee/docs/PRUEBAS.md) · [Índice visual de referencia](https://github.com/CarlosDanielQuePerez/Distributed-three-tier-store-demo/blob/7aa436efe18bafa571e452e3e5ca76193a00ffee/docs/evidencias/README.md)

## Capturas pendientes

La terminal de esta sesión no tenía entorno gráfico. Las comprobaciones de nodos, PVC, Flux, seguridad, quórum, respaldos y laboratorio de red quedan en logs. Se conservan las capturas históricas de Windows, rendimiento y Nagios. El encendido físico, la red universitaria, las fallas completas de nodo y el arranque offline no se ejecutaron.
