# Variante HA de tres servidores K3s en la red local

## Estado y diferencia esencial

El catalogo de entrega funciona con **un servidor K3s y dos agentes**:
catalog-server-1, k3s-agent-edgar y catalog-agent-daniela. Los **20 PVC
local-path 7/7/6** estan ligados a sus nodos. NO reconvertir esos agentes,
desinstalar K3s ni mover sus volumenes para cumplir el requisito 1.2.

Esta variante requiere tres nodos **server**, cada uno ejecutando kubelet,
control plane y etcd embebido. Hay dos medios de validacion independientes:

- **CI:** el workflow [k3s-ha3-lab.yml](../.github/workflows/k3s-ha3-lab.yml)
  ejecuta **3 servidores reales K3s** dentro de contenedores k3d en un runner
  efimero. Comprueba escritura, perdida de un servidor, quorum de los otros
  dos y reincorporacion de 3/3. Subira logs originales como artefacto.
  **LIMITACION:** un solo host fisico. No demuestra HA entre tres equipos.
- **LAN local:** tres VM nuevas con Linux y discos/IP separados, distribuidas
  entre los equipos disponibles. Si dos VM residen en un mismo equipo, NO hay
  tolerancia a la perdida fisica de ese equipo. Para HA fisica completa se
  requieren tres anfitriones independientes y una entrada API redundante.

## Precondiciones para la prueba LAN

Tres VM limpias (no la instalacion que contiene PVC), cada una con 2 vCPU,
>=2 GiB de RAM y >=20 GiB de disco. Medir uso de CPU/RAM/disco en los dos
equipos antes de crearlas. No iniciar estas VM adicionales si los nodos del
catalogo muestran presion, si Galera no esta 3/3 o si ARRANQUE != OK.

Usar hostname e IP unicos detectados en la red domestica. Verificar
comunicacion entre todas las VM: TCP 6443 (API), TCP 2379-2380 (etcd),
UDP 8472 (Flannel VXLAN), TCP 10250 para diagnosticos de kubelet.
No abrir puertos etcd hacia Internet. Probar DHCP, aislamiento Wi-Fi,
sincronizacion de reloj y que cada VM pueda descargar K3s. Version de ejemplo:
v1.33.5+k3s1, la que consta en el repositorio. Ajustar solo si se verifica.

## Instalacion SOLO en las tres VM NUEVAS

En la primera VM crear token una unica vez en archivo privado:

~~~bash
sudo install -m 600 /dev/null /root/ha3-token
sudo sh -c 'umask 077; openssl rand -hex 32 > /root/ha3-token'
~~~

Copiar el MISMO archivo de token de forma segura a /root/ha3-token en
las otras dos VM, permisos 0600; nunca subirlo ni fotografiarlo.

En la primera VM sustituir IP1 por su IP REAL:

~~~bash
curl -sfL https://get.k3s.io | sudo env INSTALL_K3S_VERSION='v1.33.5+k3s1' \
  sh -s - server --cluster-init --token-file /root/ha3-token \
  --node-ip IP1 --tls-san IP1
~~~

Segunda VM (IP2 real), y tercera VM con IP3:

~~~bash
curl -sfL https://get.k3s.io | sudo env INSTALL_K3S_VERSION='v1.33.5+k3s1' \
  sh -s - server --server https://IP1:6443 --token-file /root/ha3-token \
  --node-ip IP2 --tls-san IP1
~~~

No usar estas ordenes en catalog-server-1 ni en los dos agentes actuales.
La IP1 es el endpoint de registro de la prueba: **NO ofrece por si sola
failover de acceso a la API** si la primera VM cae. Para eso hace falta un
balanceador de registro estable y SAN apropiados. etcd 2/3 puede seguir
saludable aunque los clientes deban usar otro apiserver accesible.

## Capturas y criterios de verificacion LAN

Desde la primera VM:

~~~bash
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl get nodes -o json | python3 verificar-servidores-ha.py
sudo k3s kubectl get pods -A
~~~

El script de validacion se encuentra en
tests/lan-k3s/verificar-servidores-ha.py. Copiarlo a la VM de laboratorio.
Debe aparecer **3/3 servidores Ready**, no tres agentes.

En las VM de laboratorio, y solo con respaldo recuperable y autorizacion,
comprobar quorum con un server detenido, lectura/escritura de recurso
de prueba, y recuperacion al volver a arrancarlo. Capturar imagenes PNG/JPG
autenticas del entorno, logs de los comandos, fecha, IP, inventario y
limitaciones. No usar capturas de CI para afirmar que la LAN ha sido probada.

El requisito 1.2 continua PARCIAL hasta haber probado el entorno requerido;
una prueba CI k3d no equivale a la perdida de host fisico.

## Universidad

No reconstruir el catalogo en clase: conservar las VM y el WSL con sus PVC
actuales. Detectar IP de LAN asignadas por la universidad, validar comunicacion,
SSH, VIP/NodePort, CA TLS y ejecutar
scripts/k3s-arranque-verificacion.sh. La red universitaria permanece pendiente
hasta una prueba real alli.

Fuentes: https://docs.k3s.io/installation/ha-embedded/ ;
https://docs.k3s.io/installation/requirements ;
https://k3d.io/stable/usage/multiserver/
