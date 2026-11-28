# Recuperación de Galera y comprobaciones

| Requisito | Ensayo y resultado | Estado | Evidencia |
|---|---|---|---|
| Salud del catálogo | Galera-2 completaba la transferencia IST al final del plazo de arranque y la sonda lo detenía. Se amplió el plazo, se fijó la estrategia `OnDelete` y se recreó solo la réplica que no estaba lista mediante la API Eviction. Conservamos los UID de las dos réplicas sanas y de los 20 PVC, los mismos PV y sus vínculos. Galera volvió a 3/3 Synced, con 12 productos en cada réplica. El verificador devolvió `ARRANQUE: OK`. | PASS | [Verificador](recovery.txt), [datos y disco](datos.txt), [captura Galera en Grafana](grafana-galera.png). |
| 6.2 | Dos GET con `traceparent` muestreado registraron Nginx y API por VIP y NodePort. Firefox reenvió la clave de una reseña de laboratorio existente, recibió 202 y comprobó una sola copia. Tempo registró navegador, Nginx, API, AMQP, worker y MongoDB en la misma traza. La UI compilada se probó por un proxy local con TLS validado hacia el catálogo. Dos IDs visibles en Firefox coincidieron con los encabezados W3C. Los pods web operativos conservaron su versión. | PASS operativo en transporte y PASS aislado en UI | [Rutas](trace-result.txt), [traza](browser-trace.txt), [captura Tempo](tempo-nueva.png), [UI](ui-trace-id.png) y [log UI](ui-test.txt). |
| 6.4 | El temporizador de usuario ejecutó el muestreo periódico. El dashboard de diez paneles quedó disponible en Grafana. El ConfigMap conserva la misma definición para el próximo arranque. | PASS | [Muestras y consultas](grafana-final.txt), [captura](grafana-galera.png). |
| 2.5 | El laboratorio ejecutó los 36 pares que faltaban. Junto con las sondas anteriores, quedan verificados los 56 pares dirigidos entre las ocho funciones en el entorno aislado. Se eliminó su namespace. Falta aplicar y verificar las políticas correspondientes con las réplicas y operadores reales. | PASS aislado; requisito PARCIAL | [Pares restantes](red-restantes.txt) y [sondas previas](../mision-final/politicas.txt). Sin sesión gráfica de terminal. |

La modificación del plazo usa el mismo endpoint de liveness. La estrategia `OnDelete` se conservó para mantener las réplicas sanas con su configuración en memoria durante esta entrega. Antes de actualizar el resto se necesita una ventana de mantenimiento y una verificación de cada réplica.

El volumen de Galera-2 tenía 2,3 GiB libres al verificarlo. La recuperación fue de una réplica, con la mayoría disponible durante el procedimiento. El arranque offline y la restauración completa de los PV siguen pendientes. La comparación Compose/K3s también queda pendiente porque el preflight documentado de Compose devolvió HTTP 503 y su Galera sigue fuera de servicio.

[Modos de actualización del operador MariaDB](https://github.com/mariadb-operator/mariadb-operator/blob/main/docs/updates.md)

El temporizador `catalog-telemetry.timer` se habilitó en la sesión del usuario del servidor. Se puede comprobar con `systemctl --user list-timers catalog-telemetry.timer`. No se ensayó su arranque desde una máquina apagada.
