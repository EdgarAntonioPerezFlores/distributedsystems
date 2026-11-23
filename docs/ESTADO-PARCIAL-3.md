# Estado del tercer parcial · corte del 21 de noviembre de 2026

**Alcance vigente · Fase 5 — No requerida por indicación del profesor, 23/11/2026.** [Despliegue directo con Helm y Kustomize](DESPLIEGUE-DIRECTO.md). Las referencias a Flux documentan el plan anterior.

**Entrega prevista: 30 de noviembre.** [Implementación y despliegue](MIGRACION-K3S.md) · [criterios, caos y restauración](VALIDACION-K3S.md) · [PR de la migración](https://github.com/EdgarAntonioPerezFlores/distributedsystems/pull/2).

## Referencia Compose y pruebas pendientes

La recuperación dejó tres Galera Primary/Synced con 12 productos por nodo y tres reseñas MongoDB verificadas. La última muestra tenía 33 contenedores activos, 1.42 GiB Docker y una caché Redis vacía con quórum Sentinel. El segundo inventario del anfitrión de Edgar registró 6.18 GiB de RAM disponible y el de Daniela, 1.89 GiB. El reparto de dos servidores virtuales en el equipo de Edgar y uno en el de Daniela queda condicionado al margen de los dos anfitriones. [Capacidad](CAPACIDAD-K3S.md) · [Recuperación](RECUPERACION-COMPOSE-2026-11-21.md).

Edgar comprobó desde su Windows la entrada HTTP de Compose. [Respuestas JSON y captura del navegador](evidencias/2026-11-21/windows-compose/README.md). El despliegue universitario de K3s sigue sin verificarse. Para la entrega del 30/11 se requieren las evidencias de aceptación de la [guía de validación](VALIDACION-K3S.md).

En la revisión local se validaron 35 servicios Compose, la sintaxis de Bash y Node, la lectura de los YAML y las dependencias de Flux en dev y prod. GitHub Actions completó la validación nativa de Terraform y de los manifiestos demo, dev y prod en main. Queda pendiente la prueba de Daniela por HTTPS contra Traefik una vez desplegado K3s. [Platform CI #13](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/44985685601).

## Evidencia histórica de implementación y ensayos aislados

| Qué se comprobó | Evidencia y límites |
|---|---|
| Preservación del parcial 2 | La rama segundo-parcial se creó en f018537. El commit 4b07373 de proyecto-ha-virtualbox documenta web1; el informe de main ya conserva el dato de 144/145 sondas. Esta comparación sólo cubre lo publicado en Git. |
| IaC y código | [CI de la implementación](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/44681072806): instalación de dependencias, pruebas de confirmación AMQP, terraform fmt/validate, TFLint, Checkov, validación de Kubernetes, construcción y Trivy de las dos imágenes. El escaneo se aplica a API/worker y web, no a todas las imágenes de terceros del clúster. |
| Imágenes | [Publicación](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/44681065484): compilación de API y web, firma con cosign, SBOM y actualización del overlay dev. |
| Manifiestos de datos | Verificación de los cuatro recursos personalizados (MariaDB, MaxScale, MongoDBCommunity y RabbitmqCluster) con los esquemas de las versiones declaradas. Helm renderizó Redis con el Service cache-headless y StatefulSet cache-node usados por la aplicación. Esta validación de esquema no ejecuta los operadores. |
| Carga aislada K3s, GET / estático, 3 servidores en un runner | [Ejecución 1](evidencias/k3s/web-c20-20261120.txt): c20/30 s, 190065 completadas, 70930 fallidas por longitud, 6335.50 req/s, p95 5 ms. [Ejecución 2](evidencias/k3s/web-c20-keepalive-20261120.txt): c20/30 s, 663638 completadas, 0 fallidas, 22121.24 req/s, p95 2 ms, 100/100 sondas HTTP 200 con cuerpo de 1770 bytes. Cambiaron keep-alive y el acceso por NodePort; no se puede aislar la causa de la diferencia. |
| Carga de la revisión instrumentada, GET / | [Ejecución 3: imagen construida desde el commit ensayado](evidencias/k3s/web-instrumentada-20261120.txt). Nginx 1.30.7, c20/30 s, **709035 solicitudes, cero fallidas, 23634.44 req/s, p95 2 ms, p99 3 ms**, 100/100 sondas con HTTP 200 y 1810 bytes. No incluye API, BD, TLS ni red física. |
| Wazuh | El instalador generó certificados y credenciales de prueba y Kustomize renderizó 22 objetos sin publicar secretos. No constituye prueba de detección en los hosts. |
| Referencia de Compose, GET /api/products/cheapest | [Prueba del parcial 2](RESULTADOS.md): c20/600.002 s, 302663 solicitudes, 0 fallidas según AB, 504.44 req/s y p95 87 ms. Ruta, cliente y duración distintos a las pruebas web aisladas. |
| Pendiente antes de presentar como entrega final | Inventario de los hosts K3s adicionales; clúster físico desplegado; prueba sostenida **del catálogo** desde LAN, p95 y errores con recursos; prueba de escritura por cola e idempotencia; failover de nodo y restauración medidos; validar alertas y controles de seguridad; ensayo de corte. Anexar informes originales, fecha, SHA e incidencias. |

**Para cerrar el renglón pendiente:** después del despliegue, etiquetar cada nodo con el equipo físico real (ejemplo: kubectl label node catalog-0 lab-pc=pc-a). Desde un cliente de la LAN, con KUBECONFIG, BASE_URL, CURL_CA_BUNDLE y CATALOG_NETRC configurados según la guía, ejecutar `bash scripts/k3s-evidencia-equipo.sh`. El script registra los servidores etcd Ready y sus etiquetas, imágenes desplegadas, salud, ensayo de dos POST con la misma clave y carga de diez minutos. No sustituye el ensayo de pérdida física ni el de restauración.
