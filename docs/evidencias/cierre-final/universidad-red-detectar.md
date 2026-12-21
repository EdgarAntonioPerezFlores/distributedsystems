> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== Detección de Red LAN e Integridad K3s (Solo Lectura) ===
  Interfaz activa: enp0s3       CIDR=10.0.2.15/24       (VirtualBox NAT (no enrutable en LAN))
  Interfaz activa: enp0s9       CIDR=192.0.2.88/24    (Candidata LAN)
  Ruta por defecto: default via 10.0.2.2 dev enp0s3 proto dhcp src 10.0.2.15 metric 100 
default via 192.0.2.254 dev enp0s9 proto dhcp src 192.0.2.88 metric 101
  KUBECONFIG (/home/usuario-local/.kube/catalog-dev): server=https://127.0.0.1:6443
  Nodo K3s: catalog-agent-daniela    InternalIP=192.0.2.90    Ready=True
  Nodo K3s: catalog-server-1         InternalIP=192.0.2.88    Ready=True
  Nodo K3s: k3s-agent-edgar          InternalIP=192.0.2.91    Ready=True
  Traefik:  LAB_VIP=192.0.2.50    NodePort_HTTPS=32711
PASS IPv4 del servidor en enp0s9: 192.0.2.88 (192.0.2.0/24)
  NodePort HTTPS: catalog.lab.test:32711 en 192.0.2.88
```
