> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Redis HA + Sentinel (PING + INFO replication + sentinel master)
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:49:00Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: redis-cli ping, info replication y sentinel master

NAME           READY   STATUS    RESTARTS   AGE    IP            NODE                    NOMINATED NODE   READINESS GATES
cache-node-0   2/2     Running   0          150m   10.42.2.14    catalog-agent-daniela   <none>           <none>
cache-node-1   2/2     Running   0          149m   10.42.0.107   catalog-server-1        <none>           <none>
cache-node-2   2/2     Running   0          148m   10.42.1.24    k3s-agent-edgar         <none>           <none>
PING=PONG connected_slaves=2
name
cachemaster
ip
cache-node-1.cache-headless.catalog.svc.cluster.local
port
6379
runid
51903a95fc6c143d1960a15ad96c12dfb2a9bb74
flags
master
link-pending-commands
0
link-refcount
1
last-ping-sent
0
last-ok-ping-reply
226
last-ping-reply
226
down-after-milliseconds
60000
info-refresh
4435
role-reported
master
role-reported-time
4519409
config-epoch
1
num-slaves
2
num-other-sentinels
2
quorum
2
failover-timeout
180000
parallel-syncs
1
```
