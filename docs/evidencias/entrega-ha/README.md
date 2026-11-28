# Entrega de Wazuh y laboratorio de alta disponibilidad

## Wazuh 4.14.11

**PASS en demostración temporal.** Ejecutamos manager, indexer, dashboard y un agente de Wazuh en cuatro contenedores Docker. El proyecto aislado usó la configuración oficial single-node del tag v4.14.11, certificados generados para el ensayo, una red interna, puertos sin publicar y límites de memoria que sumaban menos de 5 GiB. Las credenciales y certificados quedaron fuera de Git.

El indexer y el dashboard respondieron por TLS. El manager mostró el agente activo. Escribimos líneas sintéticas de syslog en un archivo del agente para comprobar el recorrido hasta el índice de alertas. La consulta devolvió la regla 5710, nivel 5, para ese agente. El primer arranque tuvo un error de montaje del generador de certificados y el primer registro esperó más que el plazo de descarga de la imagen. Al terminar detuvimos la demostración y conservamos sus volúmenes. La integración de los agentes como DaemonSet del clúster principal sigue pendiente. [Registro de Wazuh](wazuh.txt) · [Configuración oficial](https://github.com/wazuh/wazuh-docker/tree/v4.14.11).

## Tres servidores K3s y etcd

**PASS de quórum y recuperación en laboratorio.** K3s v1.33.5+k3s1 registró tres miembros etcd en el mismo clúster. Cada API respondió a `/readyz?verbose`. Guardamos una instantánea con `k3s etcd-snapshot save`, la copiamos fuera del contenedor y comprobamos SHA-256. La copia queda en `backups/` fuera de Git.

Detuvimos el servidor inicial mediante `docker stop`. Una petición tardó más de tres segundos. El reintento creó un ConfigMap a través de un servidor superviviente. Encendimos de nuevo el servidor inicial, comprobamos su API directamente y leímos los ConfigMaps escritos antes, durante y después de la caída.

Los tres servidores compartían un solo host y usaron el modo experimental `--disable-agent`. El primer intento con kubelet tropezó con el límite de inotify. El laboratorio final comprueba el quórum de etcd y el acceso directo a las API supervivientes. Quedan por probar los kubelets, el balanceador de API y la caída de un host físico. [Registro de etcd](etcd.txt) · [Errores y límites](limites.txt) · [Modo sin agente de K3s](https://docs.k3s.io/advanced#running-agentless-servers-experimental).

## Caída completa de un agente del catálogo

**Pendiente en el clúster principal.** El agente `k3s-agent-edgar` aloja seis PV locales. Las restauraciones verificadas cubren el catálogo SQL, las reseñas MongoDB y las definiciones RabbitMQ. Los respaldos lógicos excluyen los mensajes RabbitMQ y el estado íntegro de los discos del agente. La máquina desde la que se ejecutó la prueba carece de acceso comprobado al hipervisor para encender esa VM después de apagarla.

Para aprobar la prueba en el catálogo se necesita una copia recuperable del disco o de los seis volúmenes, acceso comprobado a la consola de VirtualBox y una ventana para observar HTTPS y el quórum de cada servicio. Después del encendido deben volver los miembros de datos, montarse los mismos PV y verificarse la información recuperada. El laboratorio aislado verificó la caída de un servidor de etcd. El intento de iniciar nodos con kubelet quedó limitado por inotify.

La [comprobación final](catalogo-final.txt) mostró tres nodos Ready, 20 PVC Bound, réplicas disponibles de las bases y HTTPS con SQL, MongoDB y Redis sanos.
