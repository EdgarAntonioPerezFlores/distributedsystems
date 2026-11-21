## Respaldo en frío del 21 de noviembre

La ejecución autorizada detuvo galera2 a las 16:39:41 y galera3 a las 16:40:31 (UTC−05:00). Se verificaron SHA-256, integridad gzip y lectura de grastate.dat dentro de los tres archivos. Comparten UUID ae06cb5a-d142-11f1-856b-9aa9bd0e24f4. Posiciones guardadas: 22, −1, −1; safe_to_bootstrap=0 en los tres. El respaldo está en el disco de Ubuntu. Posiciones recuperadas, restauración lógica y arranque del clúster pendientes.

## Posiciones recuperadas a las 16:48:41 (UTC−05:00)

Verificados el resumen y los tres registros de MariaDB 11.4.7 de posiciones-nCd29PRg. En galera1, galera2 y galera3 figura la misma posición WSREP recuperada: ae06cb5a-d142-11f1-856b-9aa9bd0e24f4:22. La comprobación se ejecutó sobre copias aisladas. La lectura del catálogo, la restauración lógica y el arranque del clúster siguen pendientes.

## Restauración lógica del catálogo, 16:50:23 (UTC−05:00)

En ensayo-catalogo-erJW1xtM se exportó store desde una copia fría de galera1 y se importó en ensayo_restauracion. Se verificó de nuevo el SHA-256 de store.sql y se compararon byte a byte las exportaciones ordenadas de products. Ambas contienen 12 filas y el contenido coincide. El inventario también contiene lab_consistency; el ensayo no comparó sus filas de forma independiente. MariaDB registró un cierre normal. El clúster original continúa pendiente de recuperación operativa.

## Ensayo del clúster sobre tres copias

21 de noviembre, 16:54:16–16:55:02 (UTC−05:00). Los tres nodos registraron Primary, Synced, tamaño 3, connected y ready ON, con el UUID original. Las tres exportaciones de products coinciden byte por byte con la referencia de 12 productos. La lectura de la escritura de prueba devolvió 22 en los tres nodos. El ensayo usó tres contenedores temporales en una sola VM. El arranque de los servicios Compose originales, la API y la recuperación después de reiniciar Ubuntu siguen pendientes.

## Recuperación de Compose original, 17:01:47 (UTC−05:00)

Los tres miembros originales registraron Primary, Synced, tamaño 3, connected y ready ON. Las tres exportaciones de products coinciden con la referencia de 12 productos. La semilla se retiró y galera1 se recreó en modo normal. El intento de iniciar galera-check1 falló al referenciar el identificador retirado de galera1. La ejecución terminó antes de consultar la API.

## Verificación tras recrear galera-check1

La sonda vuelve a informar ready, Primary, tamaño 3. Las tres API responden HTTP 200 con SQL, Mongo y caché disponibles por acceso directo. La ruta por el puerto 80 del invitado agotó el tiempo de espera. Los cuatro Keepalived siguen reiniciándose. Pendiente verificar las VIP, el frontend y el catálogo de extremo a extremo.

## Entrada HTTP de Compose recuperada

21 de noviembre a las 17:08:37 UTC−05:00. Tras recrear exclusivamente los cuatro Keepalived con /run temporal, 172.31.0.250 estaba asignada al master de aplicación y 172.30.0.250 al backup de presentación. Ambos pares tenían un único propietario en la muestra. El frontend devolvió HTML por el puerto 80 y /api/health/deep respondió con SQL, Mongo y caché disponibles. Quedan pendientes el ensayo de failover y la recuperación después de reiniciar Ubuntu.

## Comprobación de las 17:15:19 (UTC−05:00)

Web 1 sirvió HTML. La API profunda respondió con sql, mongo y cache en true por el ingreso. MongoDB registró mongo1 PRIMARY y dos SECONDARY, los tres con salud 1. El respaldo de Mongo pasó gzip y SHA-256 y registró tres documentos de store_reviews.product_reviews y una entrada de oplog. Pendiente el ensayo de restauración de esa colección. Los tres Sentinel confirmaron tres miembros usables y quórum para failover. Nagios quedó pendiente: la primera prueba buscaba nagios.lock en una ruta fija. Hay avisos de rsyslog y NSCA que requieren interpretación aparte.

## Ensayo del 21 de noviembre a las 17:19:34 (UTC−05:00)

En un MongoDB temporal sin red se restauraron los tres documentos de store_reviews.product_reviews, con cero fallos; se comparó su contenido ordenado con el primario. No se restauraron usuarios ni se probó la recuperación de todo el replica set. Nagios estaba activo, con status.dat actualizado hacía seis segundos, cero errores y 24 avisos de configuración. La interfaz respondió 401 sin credenciales. La muestra de alertas contiene rechazos HARD en galera2 y galera3 al puerto de sonda 9200; falta una prueba actual desde el monitor.

## Sondas SQL desde Nagios a las 17:21:50 (UTC−05:00)

El check HTTP de Nagios obtuvo 200 en los tres miembros por el puerto 9200. Galera1 respondió desde la primera llamada. Las sondas 2 y 3 requirieron recreación tras dos rechazos de conexión; ambos servidores SQL figuraban running healthy antes de la intervención. Tiempos de las respuestas verificadas: 4.374, 5.784 y 5.200 ms respectivamente. La operación sólo recreó los contenedores auxiliares galera-check2 y galera-check3.
