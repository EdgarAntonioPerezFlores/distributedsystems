> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== DIAGNOSTICO k3s-agent-edgar (192.0.2.91) ===
sáb 28 nov 2026 22:17:56 UTC
 17:17:56 up 1 day,  2:55,  4 users,  load average: 8,04, 14,28, 13,59
               total       usado       libre  compartido   búf/caché  disponible
Mem:            15Gi       5,6Gi       1,9Gi       125Mi       8,1Gi       9,5Gi
Inter:         4,0Gi       1,2Gi       2,8Gi
PING 192.0.2.91 (192.0.2.91) 56(84) bytes of data.
64 bytes from 192.0.2.91: icmp_seq=1 ttl=64 time=0.837 ms
64 bytes from 192.0.2.91: icmp_seq=2 ttl=64 time=1.39 ms

--- 192.0.2.91 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1002ms
rtt min/avg/max/mdev = 0.837/1.111/1.385/0.274 ms
Connection to 192.0.2.91 22 port [tcp/ssh] succeeded!
Connection to 192.0.2.91 10250 port [tcp/*] succeeded!
usuario-local@192.0.2.91: Permission denied (publickey,password).
NAME                    STATUS     ROLES                  AGE    VERSION        INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION                      CONTAINER-RUNTIME
catalog-agent-daniela   Ready      <none>                 25h    v1.33.5+k3s1   192.0.2.90   <none>        Ubuntu 24.04.5 LTS   6.18.58.1-microsoft-standard-WSL2   containerd://2.1.4-k3s1
catalog-server-1        Ready      control-plane,master   4d1h   v1.33.5+k3s1   192.0.2.88   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1
k3s-agent-edgar         NotReady   <none>                 4d     v1.33.5+k3s1   192.0.2.91   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic                    containerd://2.1.4-k3s1
NAME       READY   STATUS             RESTARTS       AGE    IP            NODE                    NOMINATED NODE   READINESS GATES
galera-0   2/2     Running            0              14h    10.42.2.36    catalog-agent-daniela   <none>           <none>
galera-1   1/2     CrashLoopBackOff   6 (64s ago)    22h    10.42.0.118   catalog-server-1        <none>           <none>
galera-2   2/2     Terminating        3 (128m ago)   140m   10.42.1.39    k3s-agent-edgar         <none>           <none>
{"sql":true,"mongo":true,"cache":true}
```
