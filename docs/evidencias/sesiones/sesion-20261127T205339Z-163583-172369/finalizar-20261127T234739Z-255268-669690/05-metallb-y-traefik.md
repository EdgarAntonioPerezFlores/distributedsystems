> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: MetalLB IPAddressPool, L2Advertisement y Servicio Traefik
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:47:41Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl -n metallb-system get pods,ipaddresspools,l2advertisements && svc/traefik

NAME                                  READY   STATUS    RESTARTS         AGE     IP             NODE                    NOMINATED NODE   READINESS GATES
metallb-controller-8474b54bc4-gqjsc   1/1     Running   3 (4h22m ago)    3d1h    10.42.0.95     catalog-server-1        <none>           <none>
metallb-speaker-pf57h                 4/4     Running   0                3h23m   192.0.2.90   catalog-agent-daniela   <none>           <none>
metallb-speaker-r255h                 4/4     Running   24 (17m ago)     3d1h    192.0.2.91   k3s-agent-edgar         <none>           <none>
metallb-speaker-rch5p                 4/4     Running   14 (4h22m ago)   3d1h    192.0.2.88   catalog-server-1        <none>           <none>

NAME                           AUTO ASSIGN   AVOID BUGGY IPS   ADDRESSES
ipaddresspool.metallb.io/lab   true          false             ["192.0.2.50/32"]

NAME                             IPADDRESSPOOLS   IPADDRESSPOOL SELECTORS   INTERFACES   NODE SELECTORS
l2advertisement.metallb.io/lab   ["lab"]                                                 [{"matchLabels":{"catalog-lan-l2":"true"}}]

NAME      TYPE           CLUSTER-IP     EXTERNAL-IP    PORT(S)                      AGE    SELECTOR
traefik   LoadBalancer   10.43.236.71   192.0.2.50   80:30367/TCP,443:32711/TCP   3d1h   app.kubernetes.io/instance=traefik-kube-system,app.kubernetes.io/name=traefik
```
