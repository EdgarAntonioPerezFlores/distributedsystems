> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Métricas finales de nodos/pods y eventos Warning
# Etapa ID: 20261127T231423Z-000453-566502 | Fecha UTC: 2026-11-27T23:17:10Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl top nodes/pods + events Warning

NAME                    CPU(cores)   CPU(%)      MEMORY(bytes)   MEMORY(%)   
catalog-agent-daniela   439m         2%          2021Mi          26%         
catalog-server-1        1541m        38%         5796Mi          37%         
k3s-agent-edgar         <unknown>    <unknown>   <unknown>       <unknown>   

NAMESPACE             NAME                                                CPU(cores)   MEMORY(bytes)   
catalog               galera-0                                            5m           251Mi           
catalog               reviews-0                                           28m          224Mi           
catalog               galera-1                                            13m          201Mi           
catalog               reviews-1                                           71m          129Mi           
flux-system           source-controller-59bb66688b-b8smf                  4m           122Mi           
catalog               api-684c4b5544-nxll5                                8m           118Mi           
kube-system           traefik-5dc557cfcb-4t4ww                            14m          113Mi           
catalog               broker-server-0                                     226m         111Mi           
catalog               broker-server-2                                     19m          101Mi           
kube-system           metrics-server-7bfffcd44-fvhd2                      13m          93Mi            
catalog-gitops-demo   gitops-http-server-58b6875dbf-ntjbd                 4m           88Mi            
operators             mariadb-operator-5d4cb9794b-wmspp                   47m          80Mi            
catalog               api-684c4b5544-xvwkd                                14m          69Mi            
metallb-system        metallb-speaker-rch5p                               21m          61Mi            
catalog               worker-648bbd6876-9ghx7                             6m           60Mi            
kube-system           local-path-provisioner-774c6665dc-r6sfn             1m           56Mi            
metallb-system        metallb-speaker-pf57h                               9m           50Mi            
catalog               web-64c5468bc6-kcqxw                                17m          40Mi            
metallb-system        metallb-controller-8474b54bc4-gqjsc                 3m           24Mi            
flux-system           kustomize-controller-77b8c8f755-t9ts2               7m           23Mi            
operators             mariadb-operator-webhook-5ddd49c694-ttbkc           7m           23Mi            
cert-manager          cert-manager-cainjector-666b8b6b66-8wgkq            3m           21Mi            
cert-manager          cert-manager-7d67448f59-vjx2b                       3m           20Mi            
flux-system           notification-controller-75f5bc6df6-56zvb            2m           18Mi            
catalog               mongodb-kubernetes-operator-7898cfb5f8-bmjc5        6m           18Mi            
kube-system           coredns-64fd4b4794-sm74d                            37m          15Mi            
rabbitmq-system       rabbitmq-cluster-operator-84ddb46464-7wzx2          6m           15Mi            
operators             mariadb-operator-cert-controller-6cb88b6b88-lskjp   3m           13Mi            
catalog               cache-node-0                                        31m          12Mi            
flux-system           helm-controller-7dbf5dbc45-s6xgl                    2m           12Mi            
catalog               web-64c5468bc6-j5s7x                                5m           11Mi            
cert-manager          cert-manager-webhook-78cb4cf989-hptdb               1m           10Mi            
catalog               cache-node-1                                        73m          9Mi             
catalog               sql-proxy-0                                         3m           5Mi             
catalog               sql-proxy-1                                         7m           4Mi             
catalog-gitops-demo   gitops-demo-web-9d6b48f69-6zw4z                     1m           2Mi             
catalog-demo          demo-web-65bbd6bb69-2mslf                           1m           0Mi             

catalog          49m         Warning   Unhealthy          pod/web-64c5468bc6-9m7b9       Readiness probe failed: Get "http://10.42.1.28:8080/": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          49m         Warning   Unhealthy          pod/galera-2                   Readiness probe failed: Get "http://10.42.1.19:5566/health": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          48m         Warning   Unhealthy          pod/api-684c4b5544-vwwjx       Liveness probe failed: Get "http://10.42.1.29:8080/healthz": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          48m         Warning   Unhealthy          pod/api-684c4b5544-vwwjx       Readiness probe failed: Get "http://10.42.1.29:8080/readyz": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          47m         Warning   Unhealthy          pod/reviews-2                  Readiness probe failed: command timed out: "/opt/scripts/readinessprobe" timed out after 1s
metallb-system   45m         Warning   Unhealthy          pod/metallb-speaker-r255h      Liveness probe failed: Get "http://192.0.2.91:7473/livez": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          33m         Warning   NodeDown           rabbitmq/pod/broker-server-2   Node rabbit@broker-server-1.broker-nodes.catalog is down or disconnected
catalog          33m         Warning   NodeDown           rabbitmq/pod/broker-server-0   Node rabbit@broker-server-1.broker-nodes.catalog is down or disconnected
catalog          33m         Warning   Unhealthy          pod/api-684c4b5544-xvwkd       Readiness probe failed: Get "http://10.42.0.112:8080/readyz": dial tcp 10.42.0.112:8080: connect: connection refused
catalog          33m         Warning   Unhealthy          pod/broker-server-1            Readiness probe failed: dial tcp 10.42.1.26:5672: connect: connection refused
catalog          33m         Warning   Unhealthy          pod/api-684c4b5544-5r7lp       Readiness probe failed: Get "http://10.42.2.22:8080/readyz": dial tcp 10.42.2.22:8080: connect: connection refused
catalog          32m         Warning   Unhealthy          pod/broker-server-1            Readiness probe failed: dial tcp 10.42.1.30:5672: connect: connection refused
metallb-system   4m50s       Warning   DNSConfigForming   pod/metallb-speaker-r255h      Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 fd17:625c:f037:2::3 2806:10b0:ffff:2::e
catalog          105s        Warning   Unhealthy          pod/galera-2                   Readiness probe failed: Get "http://10.42.1.19:5566/readiness": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          103s        Warning   Unhealthy          pod/api-684c4b5544-nxll5       Readiness probe failed: HTTP probe failed with statuscode: 503
catalog          98s         Warning   Unhealthy          pod/galera-2                   Liveness probe failed: Get "http://10.42.1.19:5566/liveness": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
catalog          38s         Warning   NodeNotReady       pod/broker-server-1            Node is not ready
catalog          38s         Warning   NodeNotReady       pod/galera-2                   Node is not ready
catalog          38s         Warning   NodeNotReady       pod/web-64c5468bc6-9m7b9       Node is not ready
catalog          38s         Warning   NodeNotReady       pod/api-684c4b5544-vwwjx       Node is not ready
metallb-system   38s         Warning   NodeNotReady       pod/metallb-speaker-r255h      Node is not ready
catalog          37s         Warning   NodeNotReady       pod/reviews-2                  Node is not ready
catalog          37s         Warning   NodeNotReady       pod/cache-node-2               Node is not ready
kube-system      29s         Warning   DNSConfigForming   pod/coredns-64fd4b4794-sm74d   Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 2806:10b0:ffff:2::e 2806:10b8:ffff:2::e
metallb-system   20s         Warning   DNSConfigForming   pod/metallb-speaker-rch5p      Nameserver limits were exceeded, some nameservers have been omitted, the applied nameserver line is: 192.0.2.254 2806:10b0:ffff:2::e 2806:10b8:ffff:2::e
```
