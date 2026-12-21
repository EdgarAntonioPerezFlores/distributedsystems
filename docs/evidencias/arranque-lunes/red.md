> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
  Nodo K3s: catalog-agent-daniela    InternalIP=192.0.2.90    Ready=True
  Nodo K3s: catalog-server-1         InternalIP=192.0.2.88    Ready=True
  Nodo K3s: k3s-agent-edgar          InternalIP=192.0.2.91    Ready=True
  Traefik:  LAB_VIP=192.0.2.50    NodePort_HTTPS=32711
PASS IPv4 del servidor en enp0s9: 192.0.2.88 (192.0.2.0/24)
Simulación server: nodo=catalog-server-1 interfaz=enp0s9 nueva_ip=198.51.100.10
Modo simulación (sin cambios en /etc/rancher/k3s/config.yaml). Agregue --confirmar para escribir.
Simulación agent: nodo=k3s-agent-edgar interfaz=enp0s8 nueva_ip=198.51.100.11 -> server=https://198.51.100.10:6443
Modo simulación (sin cambios en /etc/rancher/k3s/config.yaml). Agregue --confirmar para escribir.
```
