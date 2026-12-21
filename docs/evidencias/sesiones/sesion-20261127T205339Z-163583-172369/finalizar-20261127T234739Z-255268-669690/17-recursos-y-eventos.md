> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Métricas finales de nodos/pods y eventos Warning
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:49:12Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl top nodes/pods + events Warning

NAME                    CPU(cores)   CPU(%)      MEMORY(bytes)   MEMORY(%)   
catalog-agent-daniela   152m         0%          2053Mi          27%         
catalog-server-1        1144m        28%         6040Mi          39%         
k3s-agent-edgar         <unknown>    <unknown>   <unknown>       <unknown>   

NAMESPACE             NAME                                                CPU(cores)   MEMORY(bytes)   
catalog               galera-1                                            18m          257Mi           
catalog               reviews-0                                           25m          226Mi           
catalog               galera-0                                            5m           207Mi           
catalog               reviews-1                                           68m          130Mi           
flux-system           source-controller-59bb66688b-b8smf                  4m           122Mi           
catalog               api-684c4b5544-nxll5                                6m           122Mi           
catalog               broker-server-0                                     8m           112Mi           
kube-system           traefik-5dc557cfcb-4t4ww                            1m           112Mi           
catalog               broker-server-2                                     14m          101Mi           
kube-system           metrics-server-7bfffcd44-fvhd2                      11m          93Mi            
operators             mariadb-operator-5d4cb9794b-wmspp                   12m          91Mi            
catalog-gitops-demo   gitops-http-server-58b6875dbf-ntjbd                 3m           88Mi            
catalog               api-684c4b5544-xvwkd                                12m          76Mi            
catalog               worker-648bbd6876-9ghx7                             5m           62Mi            
metallb-system        metallb-speaker-rch5p                               19m          61Mi            
kube-system           local-path-provisioner-774c6665dc-r6sfn             1m           56Mi            
metallb-system        metallb-speaker-pf57h                               8m           52Mi            
catalog               web-64c5468bc6-kcqxw                                15m          40Mi            
metallb-system        metallb-controller-8474b54bc4-gqjsc                 3m           24Mi            
flux-system           kustomize-controller-77b8c8f755-t9ts2               5m           23Mi            
operators             mariadb-operator-webhook-5ddd49c694-ttbkc           1m           22Mi            
cert-manager          cert-manager-cainjector-666b8b6b66-8wgkq            2m           21Mi            
cert-manager          cert-manager-7d67448f59-vjx2b                       4m           20Mi            
flux-system           notification-controller-75f5bc6df6-56zvb            2m           18Mi            
catalog               mongodb-kubernetes-operator-7898cfb5f8-bmjc5        2m           17Mi            
kube-system           coredns-64fd4b4794-sm74d                            41m          15Mi            
rabbitmq-system       rabbitmq-cluster-operator-84ddb46464-7wzx2          3m           14Mi            
operators             mariadb-operator-cert-controller-6cb88b6b88-lskjp   2m           13Mi            
catalog               cache-node-0                                        28m          12Mi            
flux-system           helm-controller-7dbf5dbc45-s6xgl                    2m           12Mi            
catalog               web-64c5468bc6-j5s7x                                4m           11Mi            
cert-manager          cert-manager-webhook-78cb4cf989-hptdb               1m           10Mi            
catalog               cache-node-1                                        61m          9Mi             
catalog               sql-proxy-0                                         3m           6Mi             
catalog               sql-proxy-1                                         6m           4Mi             
catalog-gitops-demo   gitops-demo-web-9d6b48f69-6zw4z                     1m           2Mi             
catalog-demo          demo-web-65bbd6bb69-2mslf                           1m           0Mi             

catalog          20m         Warning   NodeNotReady                    pod/broker-server-1            Node is not ready
catalog          20m         Warning   Unhealthy                       pod/galera-2                   Readiness probe failed: Get "http://10.42.1.35:5566/readiness": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          20m         Warning   Unhealthy                       pod/galera-2                   Readiness probe failed: Get "http://10.42.1.35:5566/health": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          20m         Warning   Unhealthy                       pod/galera-0                   Readiness probe failed: HTTP probe failed with statuscode: 500
catalog          19m         Warning   Unhealthy                       pod/broker-server-1            Readiness probe failed: dial tcp 10.42.1.30:5672: i/o timeout
catalog          17m         Warning   BackOff                         pod/galera-2                   Back-off restarting failed container mariadb in pod galera-2_catalog(ab73e404-40aa-44cc-acf2-57cf580cb03b)
catalog          16m         Warning   Unhealthy                       pod/galera-1                   Readiness probe failed: HTTP probe failed with statuscode: 500
catalog          15m         Warning   GaleraClusterBootstrapTimeout   mariadb/galera                 Galera cluster bootstrap timed out
catalog          15m         Warning   Unhealthy                       pod/api-684c4b5544-nxll5       Readiness probe failed: HTTP probe failed with statuscode: 503
catalog          14m         Warning   Unhealthy                       pod/api-684c4b5544-vwwjx       Readiness probe failed: HTTP probe failed with statuscode: 503
catalog          14m         Warning   Unhealthy                       pod/galera-0                   Readiness probe failed: HTTP probe failed with statuscode: 500
catalog          14m         Warning   Unhealthy                       pod/api-684c4b5544-xvwkd       Readiness probe failed: HTTP probe failed with statuscode: 503
catalog          12m         Warning   Unhealthy                       pod/galera-1                   Readiness probe failed: HTTP probe failed with statuscode: 500
catalog          11m         Warning   Unhealthy                       pod/galera-2                   Liveness probe failed: Get "http://10.42.1.36:5566/health": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          10m         Warning   Unhealthy                       pod/galera-2                   Readiness probe failed: HTTP probe failed with statuscode: 500
metallb-system   2m57s       Warning   DNSConfigForming                pod/metallb-speaker-r255h      Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 fd17:625c:f037:2::3 2806:10b0:ffff:2::e
kube-system      2m33s       Warning   DNSConfigForming                pod/coredns-64fd4b4794-sm74d   Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 2806:10b0:ffff:2::e 2806:10b8:ffff:2::e
metallb-system   2m19s       Warning   DNSConfigForming                pod/metallb-speaker-rch5p      Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 2806:10b0:ffff:2::e 2806:10b8:ffff:2::e
catalog          24s         Warning   Unhealthy                       pod/galera-2                   Liveness probe failed: Get "http://10.42.1.36:5566/liveness": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          24s         Warning   Unhealthy                       pod/galera-2                   Readiness probe failed: Get "http://10.42.1.36:5566/readiness": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          23s         Warning   Unhealthy                       pod/cache-node-2               Readiness probe failed: command timed out: "/bin/bash -ec /health/ping_readiness_local.sh 1" timed out after 1s
catalog          22s         Warning   Unhealthy                       pod/cache-node-2               Readiness probe failed: command timed out: "/bin/bash -ec /health/ping_sentinel.sh 1" timed out after 1s
catalog          18s         Warning   Unhealthy                       pod/galera-2                   Liveness probe failed: HTTP probe failed with statuscode: 500
catalog          16s         Warning   Unhealthy                       pod/api-684c4b5544-vwwjx       Readiness probe failed: Get "http://10.42.1.29:8080/readyz": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          12s         Warning   Unhealthy                       pod/reviews-2                  Readiness probe failed: command timed out: "/opt/scripts/readinessprobe" timed out after 1s
```
