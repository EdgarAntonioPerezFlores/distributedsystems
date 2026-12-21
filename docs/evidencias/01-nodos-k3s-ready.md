> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 01: NODOS K3S EN ESTADO READY (ETAPA 1: 2 NODOS ACTIVOS; 3ER NODO DANIELA PENDIENTE VIERNES 27-NOV) ===
Fecha UTC: 2026-11-26T02:42:26Z
NAME               STATUS   ROLES                  AGE   VERSION        INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION     CONTAINER-RUNTIME
catalog-server-1   Ready    control-plane,master   29h   v1.33.5+k3s1   192.0.2.88   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic   containerd://2.1.4-k3s1
k3s-agent-edgar    Ready    <none>                 29h   v1.33.5+k3s1   192.0.2.91   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic   containerd://2.1.4-k3s1

NAME               CPU(cores)   CPU(%)   MEMORY(bytes)   MEMORY(%)
catalog-server-1   1031m        25%      8988Mi          58%
k3s-agent-edgar    88m          8%       828Mi           50%
```
