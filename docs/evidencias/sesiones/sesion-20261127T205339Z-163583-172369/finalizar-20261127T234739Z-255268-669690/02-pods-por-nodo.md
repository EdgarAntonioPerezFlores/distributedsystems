> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Pods esperados y estado Ready de contenedores por nodo
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:47:40Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl get pods -A -o wide

NAMESPACE             NAME                                                READY   STATUS      RESTARTS         AGE     IP             NODE                    NOMINATED NODE   READINESS GATES
catalog-demo          demo-web-65bbd6bb69-2mslf                           1/1     Running     3 (4h22m ago)    2d19h   10.42.0.79     catalog-server-1        <none>           <none>
catalog-gitops-demo   gitops-demo-web-9d6b48f69-6zw4z                     1/1     Running     1 (4h22m ago)    26h     10.42.0.76     catalog-server-1        <none>           <none>
catalog-gitops-demo   gitops-http-server-58b6875dbf-ntjbd                 1/1     Running     2 (4h22m ago)    46h     10.42.0.92     catalog-server-1        <none>           <none>
catalog               api-684c4b5544-nxll5                                1/1     Running     0                131m    10.42.2.17     catalog-agent-daniela   <none>           <none>
catalog               api-684c4b5544-vwwjx                                1/1     Running     3 (17m ago)      105m    10.42.1.29     k3s-agent-edgar         <none>           <none>
catalog               api-684c4b5544-xvwkd                                1/1     Running     1 (64m ago)      106m    10.42.0.112    catalog-server-1        <none>           <none>
catalog               broker-server-0                                     1/1     Running     0                145m    10.42.2.16     catalog-agent-daniela   <none>           <none>
catalog               broker-server-1                                     1/1     Running     0                64m     10.42.1.30     k3s-agent-edgar         <none>           <none>
catalog               broker-server-2                                     1/1     Running     0                145m    10.42.0.109    catalog-server-1        <none>           <none>
catalog               cache-node-0                                        2/2     Running     0                148m    10.42.2.14     catalog-agent-daniela   <none>           <none>
catalog               cache-node-1                                        2/2     Running     0                148m    10.42.0.107    catalog-server-1        <none>           <none>
catalog               cache-node-2                                        2/2     Running     0                147m    10.42.1.24     k3s-agent-edgar         <none>           <none>
catalog               catalog-seed-v1-pk6z5                               0/1     Completed   0                131m    10.42.2.20     catalog-agent-daniela   <none>           <none>
catalog               galera-0                                            2/2     Running     0                14m     10.42.2.27     catalog-agent-daniela   <none>           <none>
catalog               galera-1                                            2/2     Running     0                13m     10.42.0.118    catalog-server-1        <none>           <none>
catalog               galera-2                                            2/2     Running     0                12m     10.42.1.36     k3s-agent-edgar         <none>           <none>
catalog               mongodb-kubernetes-operator-7898cfb5f8-bmjc5        1/1     Running     3 (4h22m ago)    2d22h   10.42.0.85     catalog-server-1        <none>           <none>
catalog               reviews-0                                           2/2     Running     0                90m     10.42.2.21     catalog-agent-daniela   <none>           <none>
catalog               reviews-1                                           2/2     Running     0                156m    10.42.0.105    catalog-server-1        <none>           <none>
catalog               reviews-2                                           2/2     Running     0                153m    10.42.1.22     k3s-agent-edgar         <none>           <none>
catalog               sql-proxy-0                                         1/1     Running     0                158m    10.42.2.12     catalog-agent-daniela   <none>           <none>
catalog               sql-proxy-1                                         1/1     Running     0                158m    10.42.0.102    catalog-server-1        <none>           <none>
catalog               web-64c5468bc6-9m7b9                                1/1     Running     2 (17m ago)      131m    10.42.1.28     k3s-agent-edgar         <none>           <none>
catalog               web-64c5468bc6-j5s7x                                1/1     Running     0                131m    10.42.0.111    catalog-server-1        <none>           <none>
catalog               web-64c5468bc6-kcqxw                                1/1     Running     0                131m    10.42.2.18     catalog-agent-daniela   <none>           <none>
catalog               worker-648bbd6876-9ghx7                             1/1     Running     0                131m    10.42.2.19     catalog-agent-daniela   <none>           <none>
cert-manager          cert-manager-7d67448f59-vjx2b                       1/1     Running     3 (4h22m ago)    3d1h    10.42.0.84     catalog-server-1        <none>           <none>
cert-manager          cert-manager-cainjector-666b8b6b66-8wgkq            1/1     Running     3 (4h22m ago)    3d1h    10.42.0.77     catalog-server-1        <none>           <none>
cert-manager          cert-manager-webhook-78cb4cf989-hptdb               1/1     Running     3 (4h22m ago)    3d1h    10.42.0.94     catalog-server-1        <none>           <none>
flux-system           helm-controller-7dbf5dbc45-s6xgl                    1/1     Running     2 (4h22m ago)    2d      10.42.0.88     catalog-server-1        <none>           <none>
flux-system           kustomize-controller-77b8c8f755-t9ts2               1/1     Running     2 (4h22m ago)    2d      10.42.0.89     catalog-server-1        <none>           <none>
flux-system           notification-controller-75f5bc6df6-56zvb            1/1     Running     2 (4h22m ago)    2d      10.42.0.90     catalog-server-1        <none>           <none>
flux-system           source-controller-59bb66688b-b8smf                  1/1     Running     2 (4h22m ago)    2d      10.42.0.81     catalog-server-1        <none>           <none>
kube-system           coredns-64fd4b4794-sm74d                            1/1     Running     3 (4h22m ago)    3d2h    10.42.0.82     catalog-server-1        <none>           <none>
kube-system           local-path-provisioner-774c6665dc-r6sfn             1/1     Running     3 (4h22m ago)    3d2h    10.42.0.86     catalog-server-1        <none>           <none>
kube-system           metrics-server-7bfffcd44-fvhd2                      1/1     Running     3 (4h22m ago)    3d2h    10.42.0.93     catalog-server-1        <none>           <none>
kube-system           traefik-5dc557cfcb-4t4ww                            1/1     Running     3 (4h22m ago)    3d1h    10.42.0.80     catalog-server-1        <none>           <none>
metallb-system        metallb-controller-8474b54bc4-gqjsc                 1/1     Running     3 (4h22m ago)    3d1h    10.42.0.95     catalog-server-1        <none>           <none>
metallb-system        metallb-speaker-pf57h                               4/4     Running     0                3h23m   192.0.2.90   catalog-agent-daniela   <none>           <none>
metallb-system        metallb-speaker-r255h                               4/4     Running     24 (17m ago)     3d1h    192.0.2.91   k3s-agent-edgar         <none>           <none>
metallb-system        metallb-speaker-rch5p                               4/4     Running     14 (4h22m ago)   3d1h    192.0.2.88   catalog-server-1        <none>           <none>
operators             mariadb-operator-5d4cb9794b-wmspp                   1/1     Running     3 (4h22m ago)    2d22h   10.42.0.83     catalog-server-1        <none>           <none>
operators             mariadb-operator-cert-controller-6cb88b6b88-lskjp   1/1     Running     3 (4h22m ago)    2d22h   10.42.0.87     catalog-server-1        <none>           <none>
operators             mariadb-operator-webhook-5ddd49c694-ttbkc           1/1     Running     3 (4h22m ago)    2d22h   10.42.0.91     catalog-server-1        <none>           <none>
rabbitmq-system       rabbitmq-cluster-operator-84ddb46464-7wzx2          1/1     Running     3 (4h22m ago)    2d22h   10.42.0.78     catalog-server-1        <none>           <none>
```
