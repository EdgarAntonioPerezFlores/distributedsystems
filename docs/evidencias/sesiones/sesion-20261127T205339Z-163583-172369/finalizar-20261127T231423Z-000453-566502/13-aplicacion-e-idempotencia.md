> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Aplicación Catálogo en 3 nodos e Idempotencia AMQP
# Etapa ID: 20261127T231423Z-000453-566502 | Fecha UTC: 2026-11-27T23:16:48Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: kubectl get deploy,job,pods + scripts/k3s-review-test.sh

NAME                                          READY   UP-TO-DATE   AVAILABLE   AGE     CONTAINERS                    IMAGES                                               SELECTOR
deployment.apps/api                           2/3     3            2           100m    api                           catalog-api:local-verify                             app=api
deployment.apps/mongodb-kubernetes-operator   1/1     1            1           2d22h   mongodb-kubernetes-operator   quay.io/mongodb/mongodb-kubernetes-operator:0.13.0   name=mongodb-kubernetes-operator
deployment.apps/web                           2/3     3            2           100m    web                           catalog-web:local-verify                             app=web
deployment.apps/worker                        1/1     1            1           100m    worker                        catalog-api:local-verify                             app=worker

NAME                        STATUS     COMPLETIONS   DURATION   AGE    CONTAINERS   IMAGES                     SELECTOR
job.batch/catalog-seed-v1   Complete   1/1           9s         100m   seed         catalog-api:local-verify   batch.kubernetes.io/controller-uid=17f4f335-9e4a-4e0c-8060-cf5a6d9efba6

NAME                                               READY   STATUS      RESTARTS        AGE     IP            NODE                    NOMINATED NODE   READINESS GATES
pod/api-684c4b5544-nxll5                           1/1     Running     0               100m    10.42.2.17    catalog-agent-daniela   <none>           <none>
pod/api-684c4b5544-vwwjx                           1/1     Running     0               74m     10.42.1.29    k3s-agent-edgar         <none>           <none>
pod/api-684c4b5544-xvwkd                           1/1     Running     1 (33m ago)     75m     10.42.0.112   catalog-server-1        <none>           <none>
pod/broker-server-0                                1/1     Running     0               115m    10.42.2.16    catalog-agent-daniela   <none>           <none>
pod/broker-server-1                                1/1     Running     0               33m     10.42.1.30    k3s-agent-edgar         <none>           <none>
pod/broker-server-2                                1/1     Running     0               115m    10.42.0.109   catalog-server-1        <none>           <none>
pod/cache-node-0                                   2/2     Running     0               118m    10.42.2.14    catalog-agent-daniela   <none>           <none>
pod/cache-node-1                                   2/2     Running     0               117m    10.42.0.107   catalog-server-1        <none>           <none>
pod/cache-node-2                                   2/2     Running     0               116m    10.42.1.24    k3s-agent-edgar         <none>           <none>
pod/catalog-seed-v1-pk6z5                          0/1     Completed   0               100m    10.42.2.20    catalog-agent-daniela   <none>           <none>
pod/galera-0                                       2/2     Running     0               138m    10.42.2.7     catalog-agent-daniela   <none>           <none>
pod/galera-1                                       2/2     Running     0               66m     10.42.0.113   catalog-server-1        <none>           <none>
pod/galera-2                                       2/2     Running     12 (44m ago)    138m    10.42.1.19    k3s-agent-edgar         <none>           <none>
pod/mongodb-kubernetes-operator-7898cfb5f8-bmjc5   1/1     Running     3 (3h51m ago)   2d22h   10.42.0.85    catalog-server-1        <none>           <none>
pod/reviews-0                                      2/2     Running     0               59m     10.42.2.21    catalog-agent-daniela   <none>           <none>
pod/reviews-1                                      2/2     Running     0               125m    10.42.0.105   catalog-server-1        <none>           <none>
pod/reviews-2                                      2/2     Running     0               123m    10.42.1.22    k3s-agent-edgar         <none>           <none>
pod/sql-proxy-0                                    1/1     Running     0               127m    10.42.2.12    catalog-agent-daniela   <none>           <none>
pod/sql-proxy-1                                    1/1     Running     0               127m    10.42.0.102   catalog-server-1        <none>           <none>
pod/web-64c5468bc6-9m7b9                           1/1     Running     0               100m    10.42.1.28    k3s-agent-edgar         <none>           <none>
pod/web-64c5468bc6-j5s7x                           1/1     Running     0               100m    10.42.0.111   catalog-server-1        <none>           <none>
pod/web-64c5468bc6-kcqxw                           1/1     Running     0               100m    10.42.2.18    catalog-agent-daniela   <none>           <none>
pod/worker-648bbd6876-9ghx7                        1/1     Running     0               100m    10.42.2.19    catalog-agent-daniela   <none>           <none>

NAME                         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)                                                 AGE    SELECTOR
service/api                  ClusterIP   10.43.6.212     <none>        8080/TCP                                                100m   app=api
service/broker               ClusterIP   10.43.6.138     <none>        5672/TCP,15672/TCP,15692/TCP                            115m   app.kubernetes.io/name=broker
service/broker-nodes         ClusterIP   None            <none>        4369/TCP,25672/TCP                                      115m   app.kubernetes.io/name=broker
service/cache                ClusterIP   10.43.154.107   <none>        6379/TCP,26379/TCP                                      118m   app.kubernetes.io/component=node,app.kubernetes.io/instance=cache,app.kubernetes.io/name=redis
service/cache-headless       ClusterIP   None            <none>        6379/TCP,26379/TCP                                      118m   app.kubernetes.io/instance=cache,app.kubernetes.io/name=redis
service/galera               ClusterIP   10.43.58.211    <none>        3306/TCP                                                138m   app.kubernetes.io/instance=galera,app.kubernetes.io/name=mariadb
service/galera-internal      ClusterIP   None            <none>        3306/TCP,4567/TCP,4568/TCP,4444/TCP,5555/TCP,5566/TCP   138m   app.kubernetes.io/instance=galera,app.kubernetes.io/name=mariadb
service/galera-primary       ClusterIP   10.43.72.188    <none>        3306/TCP                                                138m   app.kubernetes.io/instance=galera,app.kubernetes.io/name=mariadb,statefulset.kubernetes.io/pod-name=galera-0
service/galera-secondary     ClusterIP   10.43.182.26    <none>        3306/TCP                                                138m   <none>
service/reviews-svc          ClusterIP   None            <none>        27017/TCP                                               127m   app=reviews-svc
service/sql-proxy            ClusterIP   10.43.121.209   <none>        8989/TCP,3306/TCP                                       127m   app.kubernetes.io/instance=sql-proxy,app.kubernetes.io/name=maxscale
service/sql-proxy-gui        ClusterIP   10.43.126.196   <none>        8989/TCP                                                126m   app.kubernetes.io/instance=sql-proxy,app.kubernetes.io/name=maxscale,statefulset.kubernetes.io/pod-name=sql-proxy-0
service/sql-proxy-internal   ClusterIP   None            <none>        <none>                                                  127m   app.kubernetes.io/instance=sql-proxy,app.kubernetes.io/name=maxscale
service/web                  ClusterIP   10.43.31.227    <none>        8080/TCP                                                100m   app=web

NAME                                CLASS     HOSTS              ADDRESS        PORTS     AGE
ingress.networking.k8s.io/catalog   traefik   catalog.lab.test   192.0.2.50   80, 443   100m

NAME                                                STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE    VOLUMEMODE
persistentvolumeclaim/data-volume-reviews-0         Bound    pvc-0f7a6728-6833-4ec3-90ed-b540d6472607   10G        RWO            local-path     <unset>                 127m   Filesystem
persistentvolumeclaim/data-volume-reviews-1         Bound    pvc-e099cf06-1a9a-42a3-8161-8c9c0154b136   10G        RWO            local-path     <unset>                 125m   Filesystem
persistentvolumeclaim/data-volume-reviews-2         Bound    pvc-f0f1a097-accd-41ae-bb56-cef72eb635e9   10G        RWO            local-path     <unset>                 123m   Filesystem
persistentvolumeclaim/galera-galera-0               Bound    pvc-11f06771-6eb5-4f7b-b063-2d8d2e0b9f49   100Mi      RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/galera-galera-1               Bound    pvc-37ca3b2c-1838-4897-8514-3ba54eaa22c6   100Mi      RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/galera-galera-2               Bound    pvc-ca9c0626-01c4-4bd4-a3d3-5f2e32126358   100Mi      RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/logs-volume-reviews-0         Bound    pvc-a54a4b22-cfdb-4fa5-b2a4-9dda02c859a8   2G         RWO            local-path     <unset>                 127m   Filesystem
persistentvolumeclaim/logs-volume-reviews-1         Bound    pvc-bd67c502-f2a8-478a-8f6d-1b0851219331   2G         RWO            local-path     <unset>                 125m   Filesystem
persistentvolumeclaim/logs-volume-reviews-2         Bound    pvc-1218cac3-1ebf-4568-9e9f-c107755fe8da   2G         RWO            local-path     <unset>                 123m   Filesystem
persistentvolumeclaim/persistence-broker-server-0   Bound    pvc-561d1a5f-a626-43be-af0e-3b734a38f9f4   2Gi        RWO            local-path     <unset>                 115m   Filesystem
persistentvolumeclaim/persistence-broker-server-1   Bound    pvc-2c97e83a-d749-4d44-9892-0ceac784c178   2Gi        RWO            local-path     <unset>                 115m   Filesystem
persistentvolumeclaim/persistence-broker-server-2   Bound    pvc-15b074c8-9e21-4766-a7d9-5b06a2bf7438   2Gi        RWO            local-path     <unset>                 115m   Filesystem
persistentvolumeclaim/redis-data-cache-node-0       Bound    pvc-bcc27fd0-1ead-4371-a787-a8d14ac257ee   2Gi        RWO            local-path     <unset>                 118m   Filesystem
persistentvolumeclaim/redis-data-cache-node-1       Bound    pvc-02153362-0ca7-402a-9463-e99bf457b230   2Gi        RWO            local-path     <unset>                 117m   Filesystem
persistentvolumeclaim/redis-data-cache-node-2       Bound    pvc-15cfa77e-2584-49e0-a3b9-8b6b29a42d2e   2Gi        RWO            local-path     <unset>                 116m   Filesystem
persistentvolumeclaim/storage-galera-0              Bound    pvc-920124ad-ea87-408a-a84e-b52bc4dc270b   4Gi        RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/storage-galera-1              Bound    pvc-42454da8-6ac8-4560-80ef-92d5d706e236   4Gi        RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/storage-galera-2              Bound    pvc-32e192be-a0cb-48bc-afba-c78fc8d8b6b6   4Gi        RWO            local-path     <unset>                 138m   Filesystem
persistentvolumeclaim/storage-sql-proxy-0           Bound    pvc-35756d4d-5cc4-4262-8a19-8d5decc7e038   100Mi      RWO            local-path     <unset>                 127m   Filesystem
persistentvolumeclaim/storage-sql-proxy-1           Bound    pvc-8176390b-3399-48f6-8ff6-bd654681bcf6   100Mi      RWO            local-path     <unset>                 127m   Filesystem
k3s-review-test.sh (rc=0): 202 dos veces; una reseña visible (f03dfa2f-bc7c-4ee4-971e-5e7fc603e019)
```
