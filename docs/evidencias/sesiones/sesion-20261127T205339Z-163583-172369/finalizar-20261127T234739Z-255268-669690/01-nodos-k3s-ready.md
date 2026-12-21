> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Estado operativo e identidad de nodos K3s
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:47:39Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl get nodes -o wide && k3s-actualizar-ip-lan.sh detectar

NAME                    STATUS   ROLES                  AGE     VERSION        INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION                      CONTAINER-RUNTIME
catalog-agent-daniela   Ready    <none>                 3h23m   v1.33.5+k3s1   192.0.2.90   <none>        Ubuntu 24.04.5 LTS   6.18.58.1-microsoft-standard-WSL2   containerd://2.1.4-k3s1
catalog-server-1        Ready    control-plane,master   3d2h    v1.33.5+k3s1   192.0.2.88   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1
k3s-agent-edgar         Ready    <none>                 3d2h    v1.33.5+k3s1   192.0.2.91   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1

NAME                    CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)   
catalog-agent-daniela   165m         1%       2058Mi          27%         
catalog-server-1        1122m        28%      5855Mi          37%         
k3s-agent-edgar         254m         25%      904Mi           55%         

=== Detección de Red LAN e Integridad K3s (Solo Lectura) ===
  Interfaz activa: enp0s3       CIDR=10.0.2.15/24       (VirtualBox NAT (no enrutable en LAN))
  Interfaz activa: enp0s9       CIDR=192.0.2.88/24    (Candidata LAN)
  Ruta por defecto: default via 10.0.2.2 dev enp0s3 proto dhcp src 10.0.2.15 metric 100 
default via 192.0.2.254 dev enp0s9 proto dhcp src 192.0.2.88 metric 101
  KUBECONFIG ([kubeconfig local]): server=https://127.0.0.1:6443
  Nodo K3s: catalog-agent-daniela    InternalIP=192.0.2.90    Ready=True
  Nodo K3s: catalog-server-1         InternalIP=192.0.2.88    Ready=True
  Nodo K3s: k3s-agent-edgar          InternalIP=192.0.2.91    Ready=True
  Traefik:  LAB_VIP=192.0.2.50    NodePort_HTTPS=32711

--- Comandos sugeridos si cambió la red LAN ---
  1) Servidor:   sudo bash scripts/k3s-actualizar-ip-lan.sh server enp0s9 catalog-server-1 --confirmar && sudo systemctl restart k3s
  2) Kubeconfig: KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh kubeconfig 192.0.2.88 default --confirmar
  3) Agente VM:  sudo bash scripts/k3s-actualizar-ip-lan.sh agent enp0s8 192.0.2.88 k3s-agent-edgar --confirmar && sudo systemctl restart k3s-agent
  4) MetalLB:    KUBECONFIG=~/.kube/catalog-dev bash scripts/k3s-actualizar-ip-lan.sh vip <VIP_LIBRE_EN_192.168.1.0/24> 192.0.2.0/24 --confirmar
  5) Alternativa sin MetalLB L2 (NodePort): https://catalog.lab.test:32711 (apuntando a 192.0.2.88)
```
