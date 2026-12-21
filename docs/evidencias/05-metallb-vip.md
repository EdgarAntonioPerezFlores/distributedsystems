> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 05: METALLB v0.14.9 (IPADDRESSPOOL Y L2ADVERTISEMENT) Y VIP 192.0.2.50 ===
Fecha UTC: 2026-11-26T02:42:30Z
NAME                                  READY   STATUS    RESTARTS        AGE   IP             NODE               NOMINATED NODE   READINESS GATES
metallb-controller-8474b54bc4-gqjsc   1/1     Running   1 (4h24m ago)   28h   10.42.0.29     catalog-server-1   <none>           <none>
metallb-speaker-r255h                 4/4     Running   5 (4h16m ago)   28h   192.0.2.91   k3s-agent-edgar    <none>           <none>
metallb-speaker-rch5p                 4/4     Running   4 (4h24m ago)   28h   192.0.2.88   catalog-server-1   <none>           <none>

apiVersion: v1
items:
- apiVersion: metallb.io/v1beta1
  kind: IPAddressPool
  metadata:
    annotations:
      kubectl.kubernetes.io/last-applied-configuration: |
        {"apiVersion":"metallb.io/v1beta1","kind":"IPAddressPool","metadata":{"annotations":{},"name":"lab","namespace":"metallb-system"},"spec":{"addresses":["192.0.2.50/32"]}}
    creationTimestamp: "2026-11-25T01:03:16Z"
    generation: 1
    name: lab
    namespace: metallb-system
    resourceVersion: "8460"
    uid: 570e7f3d-0c9a-4cac-9723-5e2ab40f7390
  spec:
    addresses:
    - 192.0.2.50/32
    autoAssign: true
    avoidBuggyIPs: false
- apiVersion: metallb.io/v1beta1
  kind: L2Advertisement
  metadata:
    annotations:
      kubectl.kubernetes.io/last-applied-configuration: |
        {"apiVersion":"metallb.io/v1beta1","kind":"L2Advertisement","metadata":{"annotations":{},"name":"lab","namespace":"metallb-system"},"spec":{"ipAddressPools":["lab"],"nodeSelectors":[{"matchLabels":{"catalog-lan-l2":"true"}}]}}
    creationTimestamp: "2026-11-25T01:03:16Z"
    generation: 1
    name: lab
    namespace: metallb-system
    resourceVersion: "8463"
    uid: 3f3067d5-400a-4d45-9497-1c5e156c7ce1
  spec:
    ipAddressPools:
    - lab
    nodeSelectors:
    - matchLabels:
        catalog-lan-l2: "true"
kind: List
metadata:
  resourceVersion: ""

NAME      TYPE           CLUSTER-IP     EXTERNAL-IP    PORT(S)                      AGE   SELECTOR
traefik   LoadBalancer   10.43.236.71   192.0.2.50   80:30367/TCP,443:32711/TCP   28h   app.kubernetes.io/instance=traefik-kube-system,app.kubernetes.io/name=traefik
```
