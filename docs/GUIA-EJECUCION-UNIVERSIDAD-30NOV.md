# Lunes · encendido y comprobación

Usa los dos equipos y la instalación actual. Conéctalos a una red que permita comunicación entre ambos. Mantén el agente de la laptop sustituta, donde están siete volúmenes del catálogo.

Para este arranque, usa una conexión con acceso a `quay.io`. MongoDB puede necesitarla si sus contenedores se recrean. [Resultado de la auditoría](evidencias/cierre-prioridades/README.md#arranque-sin-internet).

1. Enciende la VM `sistemas` y luego la VM `k3s-agent-edgar`. Comprueba `systemctl is-active k3s` en la primera y `systemctl is-active k3s-agent` en la segunda. En PowerShell de la laptop sustituta ejecuta:

   ```powershell
   wsl.exe -d K3s-Daniela-Lab -- systemctl is-active k3s-agent
   ```

   Si una de las unidades existentes está inactiva, usa `sudo systemctl start k3s` en el servidor o `sudo systemctl start k3s-agent` en el agente correspondiente. En Windows, abre WSL con `wsl.exe -d K3s-Daniela-Lab` antes de iniciar el agente.

2. En `sistemas`, desde el repositorio:

   ```bash
   bash scripts/k3s-arranque-verificacion.sh
   ```

   Espera `ARRANQUE: OK`. El script comprueba los tres nodos, los 20 PVC, los servicios, la portada y la consulta de productos con TLS. Si un agente todavía está arrancando, espera a que esté activo y vuelve a ejecutar el script. La línea `Windows` muestra las direcciones detectadas.

3. Desde Windows, con la copia local de la CA pública `lab-ca.crt`, ejecuta:

   ```powershell
   $ip = Read-Host 'VIP indicada por el script'
   $puerto = 443
   curl.exe -fsS --noproxy '*' --connect-timeout 5 --max-time 10 --cacert .\lab-ca.crt --resolve "catalog.lab.test:${puerto}:${ip}" "https://catalog.lab.test:${puerto}/api/health/deep"
   curl.exe -fsS --noproxy '*' --connect-timeout 5 --max-time 10 --cacert .\lab-ca.crt --resolve "catalog.lab.test:${puerto}:${ip}" "https://catalog.lab.test:${puerto}/api/products/cheapest"
   ```

   Comprueba que los tres campos de salud sean `true` y que la consulta devuelva productos. Abre `https://catalog.lab.test` en el navegador si el nombre resuelve a la VIP y Windows confía en la CA. Para verificar desde Windows la resolución y el acceso por SSH al servidor, usa `Resolve-DnsName catalog.lab.test` y `Test-NetConnection <IP_SERVIDOR> -Port 22`.

   Si falla la VIP, repite ambas sondas con la **IP del servidor** y el **puerto NodePort** de la línea `Windows`. Se conserva el nombre TLS `catalog.lab.test`. Si fallan ambas rutas o cambió la IP registrada del servidor, usa el [diagnóstico de red](PLAN-RECUPERACION-PRESENTACION.md). NodePort requiere que Windows pueda alcanzar la IP del servidor, incluso si la VIP no está disponible.

Si el verificador muestra Galera con dos miembros y estado `Primary`, el catálogo puede responder con redundancia degradada. Conserva los equipos encendidos y comprueba HTTPS. Espera tres miembros antes de declarar el arranque completo. La recuperación de la réplica de Edgar requiere revisar su PVC y los logs desde una consola autorizada. [Comprobación y recuperación de Galera](evidencias/recuperacion-galera/README.md).

Si la red Wi-Fi universitaria aplica aislamiento entre clientes (bloqueando tráfico directo a la VIP o al NodePort entre portátiles), usa una subred sin aislamiento (switch Ethernet o hotspot dedicado) o un túnel SSH desde Windows hacia `sistemas` (`ssh -N -L 8443:192.168.1.50:443 <usuario>@<IP_SERVIDOR>`) consultando `https://catalog.lab.test:8443` con `--resolve "catalog.lab.test:8443:127.0.0.1"`. Ni la red universitaria ni el arranque offline están verificados previamente; comprueba ambos en sitio antes de la exposición.
