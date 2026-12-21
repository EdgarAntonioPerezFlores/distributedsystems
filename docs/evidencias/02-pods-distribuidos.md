> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 02: DISTRIBUCION DE PODS EN EL CLUSTER K3S (ETAPA 1: 2 NODOS) ===
Fecha UTC: 2026-11-26T02:42:27Z
NAMESPACE             NAME                                                READY   STATUS    RESTARTS        AGE    IP             NODE               NOMINATED NODE   READINESS GATES
catalog-demo          demo-web-65bbd6bb69-2mslf                           1/1     Running   1 (4h24m ago)   21h    10.42.0.25     catalog-server-1   <none>           <none>
catalog-gitops-demo   gitops-demo-web-9d6b48f69-c4ktj                     1/1     Running   0               27m    10.42.1.7      k3s-agent-edgar    <none>           <none>
catalog-gitops-demo   gitops-http-server-58b6875dbf-ntjbd                 1/1     Running   0               61m    10.42.0.44     catalog-server-1   <none>           <none>
catalog               mongodb-kubernetes-operator-7898cfb5f8-bmjc5        1/1     Running   1 (4h24m ago)   25h    10.42.0.33     catalog-server-1   <none>           <none>
cert-manager          cert-manager-7d67448f59-vjx2b                       1/1     Running   1 (4h24m ago)   28h    10.42.0.30     catalog-server-1   <none>           <none>
cert-manager          cert-manager-cainjector-666b8b6b66-8wgkq            1/1     Running   1 (4h24m ago)   28h    10.42.0.28     catalog-server-1   <none>           <none>
cert-manager          cert-manager-webhook-78cb4cf989-hptdb               1/1     Running   1 (4h24m ago)   28h    10.42.0.24     catalog-server-1   <none>           <none>
flux-system           helm-controller-7dbf5dbc45-s6xgl                    1/1     Running   0               175m   10.42.0.40     catalog-server-1   <none>           <none>
flux-system           kustomize-controller-77b8c8f755-t9ts2               1/1     Running   0               175m   10.42.0.38     catalog-server-1   <none>           <none>
flux-system           notification-controller-75f5bc6df6-56zvb            1/1     Running   0               175m   10.42.0.41     catalog-server-1   <none>           <none>
flux-system           source-controller-59bb66688b-b8smf                  1/1     Running   0               175m   10.42.0.39     catalog-server-1   <none>           <none>
kube-system           coredns-64fd4b4794-sm74d                            1/1     Running   1 (4h24m ago)   29h    10.42.0.37     catalog-server-1   <none>           <none>
kube-system           local-path-provisioner-774c6665dc-r6sfn             1/1     Running   1 (4h24m ago)   29h    10.42.0.26     catalog-server-1   <none>           <none>
kube-system           metrics-server-7bfffcd44-fvhd2                      1/1     Running   1 (4h24m ago)   29h    10.42.0.31     catalog-server-1   <none>           <none>
kube-system           traefik-5dc557cfcb-4t4ww                            1/1     Running   1 (4h24m ago)   28h    10.42.0.27     catalog-server-1   <none>           <none>
metallb-system        metallb-controller-8474b54bc4-gqjsc                 1/1     Running   1 (4h24m ago)   28h    10.42.0.29     catalog-server-1   <none>           <none>
metallb-system        metallb-speaker-r255h                               4/4     Running   5 (4h16m ago)   28h    192.0.2.91   k3s-agent-edgar    <none>           <none>
metallb-system        metallb-speaker-rch5p                               4/4     Running   4 (4h24m ago)   28h    192.0.2.88   catalog-server-1   <none>           <none>
operators             mariadb-operator-5d4cb9794b-wmspp                   1/1     Running   1 (4h24m ago)   25h    10.42.0.32     catalog-server-1   <none>           <none>
operators             mariadb-operator-cert-controller-6cb88b6b88-lskjp   1/1     Running   1 (4h24m ago)   25h    10.42.0.34     catalog-server-1   <none>           <none>
operators             mariadb-operator-webhook-5ddd49c694-ttbkc           1/1     Running   1 (4h24m ago)   25h    10.42.0.36     catalog-server-1   <none>           <none>
rabbitmq-system       rabbitmq-cluster-operator-84ddb46464-7wzx2          1/1     Running   1 (4h24m ago)   25h    10.42.0.35     catalog-server-1   <none>           <none>
```
