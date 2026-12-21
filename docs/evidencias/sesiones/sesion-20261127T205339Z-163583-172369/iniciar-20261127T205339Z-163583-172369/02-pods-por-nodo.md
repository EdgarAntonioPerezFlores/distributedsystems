> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Pods esperados y estado Ready de contenedores por nodo
# Etapa ID: 20261127T205339Z-163583-172369 | Fecha UTC: 2026-11-27T20:53:40Z | Inicio sesion: 20261127T205339Z | Modo: iniciar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl get pods -A -o wide

NAMESPACE             NAME                                                READY   STATUS    RESTARTS       AGE     IP             NODE                    NOMINATED NODE   READINESS GATES
catalog-demo          demo-web-65bbd6bb69-2mslf                           1/1     Running   3 (88m ago)    2d16h   10.42.0.79     catalog-server-1        <none>           <none>
catalog-gitops-demo   gitops-demo-web-9d6b48f69-6zw4z                     1/1     Running   1 (88m ago)    23h     10.42.0.76     catalog-server-1        <none>           <none>
catalog-gitops-demo   gitops-http-server-58b6875dbf-ntjbd                 1/1     Running   2 (88m ago)    43h     10.42.0.92     catalog-server-1        <none>           <none>
catalog               mongodb-kubernetes-operator-7898cfb5f8-bmjc5        1/1     Running   3 (88m ago)    2d19h   10.42.0.85     catalog-server-1        <none>           <none>
cert-manager          cert-manager-7d67448f59-vjx2b                       1/1     Running   3 (88m ago)    2d22h   10.42.0.84     catalog-server-1        <none>           <none>
cert-manager          cert-manager-cainjector-666b8b6b66-8wgkq            1/1     Running   3 (88m ago)    2d22h   10.42.0.77     catalog-server-1        <none>           <none>
cert-manager          cert-manager-webhook-78cb4cf989-hptdb               1/1     Running   3 (88m ago)    2d22h   10.42.0.94     catalog-server-1        <none>           <none>
flux-system           helm-controller-7dbf5dbc45-s6xgl                    1/1     Running   2 (88m ago)    45h     10.42.0.88     catalog-server-1        <none>           <none>
flux-system           kustomize-controller-77b8c8f755-t9ts2               1/1     Running   2 (88m ago)    45h     10.42.0.89     catalog-server-1        <none>           <none>
flux-system           notification-controller-75f5bc6df6-56zvb            1/1     Running   2 (88m ago)    45h     10.42.0.90     catalog-server-1        <none>           <none>
flux-system           source-controller-59bb66688b-b8smf                  1/1     Running   2 (88m ago)    45h     10.42.0.81     catalog-server-1        <none>           <none>
kube-system           coredns-64fd4b4794-sm74d                            1/1     Running   3 (88m ago)    3d      10.42.0.82     catalog-server-1        <none>           <none>
kube-system           local-path-provisioner-774c6665dc-r6sfn             1/1     Running   3 (88m ago)    3d      10.42.0.86     catalog-server-1        <none>           <none>
kube-system           metrics-server-7bfffcd44-fvhd2                      1/1     Running   3 (88m ago)    3d      10.42.0.93     catalog-server-1        <none>           <none>
kube-system           traefik-5dc557cfcb-4t4ww                            1/1     Running   3 (88m ago)    2d22h   10.42.0.80     catalog-server-1        <none>           <none>
metallb-system        metallb-controller-8474b54bc4-gqjsc                 1/1     Running   3 (88m ago)    2d22h   10.42.0.95     catalog-server-1        <none>           <none>
metallb-system        metallb-speaker-pf57h                               4/4     Running   0              29m     192.0.2.90   catalog-agent-daniela   <none>           <none>
metallb-system        metallb-speaker-r255h                               4/4     Running   16 (79m ago)   2d22h   192.0.2.91   k3s-agent-edgar         <none>           <none>
metallb-system        metallb-speaker-rch5p                               4/4     Running   14 (88m ago)   2d22h   192.0.2.88   catalog-server-1        <none>           <none>
operators             mariadb-operator-5d4cb9794b-wmspp                   1/1     Running   3 (88m ago)    2d19h   10.42.0.83     catalog-server-1        <none>           <none>
operators             mariadb-operator-cert-controller-6cb88b6b88-lskjp   1/1     Running   3 (88m ago)    2d19h   10.42.0.87     catalog-server-1        <none>           <none>
operators             mariadb-operator-webhook-5ddd49c694-ttbkc           1/1     Running   3 (88m ago)    2d19h   10.42.0.91     catalog-server-1        <none>           <none>
rabbitmq-system       rabbitmq-cluster-operator-84ddb46464-7wzx2          1/1     Running   3 (88m ago)    2d19h   10.42.0.78     catalog-server-1        <none>           <none>
```
