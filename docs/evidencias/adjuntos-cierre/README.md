# Galería de cierre

## PowerShell en la LAN doméstica

Las pruebas se ejecutaron en casa, desde la laptop nueva de Edgar que sustituyó a la de Daniela. Los recortes del paquete omiten rutas personales. La primera medición de rendimiento fue **29/30**, con un **HTTP 503**. Las dos siguientes fueron **30/30**. [CSV y resultados](../../RESULTADOS.md#cierre-k3s).

![Frontend, API y la incidencia HTTP 503](k3s-windows/01-resultados-api-frontend-y-primer-intento.png)

![Dos corridas posteriores con 30 de 30 respuestas correctas](k3s-windows/02-rendimiento-final-30-de-30.png)

## Incidencia histórica de Nagios en Docker Compose

Las capturas registran tres hosts Galera en estado DOWN, servicios críticos y una vista de grupos sin grupos definidos en el entorno Compose. El ensayo de recuperación de web1 está documentado en la [galería histórica](../nagios-parcial2/README.md).

![Tres hosts Galera en estado DOWN](nagios-compose/01-nagios-hosts-fallas-historicas.png)

![Servicios críticos en Compose](nagios-compose/02-nagios-servicios-fallas-historicas.png)

![Vista de Nagios sin grupos definidos](nagios-compose/03-nagios-vista-grupos-sin-definir.png)

## Incidencia de pantalla en la laptop original

Durante la ejecución y las pruebas del proyecto, la pantalla de la laptop original presentó franjas y cambios de color que dificultaron su uso. Continuamos trabajando mediante conexiones remotas y adaptamos las pruebas a los equipos disponibles. No pudimos determinar la causa del fallo ni comprobar que el software lo hubiera provocado. La cuarta fotografía del paquete permanece privada porque contiene rutas personales legibles.

![Pantalla con franjas y cambios de color](incidencia-pantalla/01-pantalla-franjas-y-color.jpg)

![Detalle de las franjas en la parte superior](incidencia-pantalla/02-pantalla-franjas-parte-superior.jpg)

![Franjas con el entorno Ubuntu abierto](incidencia-pantalla/03-pantalla-franjas-con-entorno-ubuntu.jpg)

Los [SHA-256 de las copias publicadas](SHA256SUMS) coinciden con el manifiesto del paquete. Los originales se conservan.
