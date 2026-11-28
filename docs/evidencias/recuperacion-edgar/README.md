# Recuperación tras ampliación de `k3s-agent-edgar`

## Diagnóstico inicial y causa raíz
- **Incidencia previa:** `k3s-agent-edgar` (`192.168.1.91`, antes con 1 vCPU y ~1.6 GiB RAM) dejó de reportar `kubelet` (`NodeStatusUnknown`) durante el SST de `galera-2` → `galera-1`, dejando `galera-1` en `CrashLoopBackOff` y `galera-2` en `Terminating`.
- **Cambio de hardware:** el usuario amplió la VM `k3s-agent-edgar` a **4096 MB RAM**, **2 vCPU** y **40 GiB** de disco con partición ext4 ampliada.
- **Incidencia secundaria detectada:** al reincorporarse el clúster, `broker-server-2` permanecía `0/1 Running` porque la aplicación `rabbit` se había detenido internamente dejando `mnesia` cargada (`exit code 69` en `rabbitmqctl start_app`).

## Acciones ejecutadas
1. Se detuvo el contenedor residual `k3d-catalog-etcd-agentless-server-0` para aliviar carga en `catalog-server-1`.
2. Se ejecutó `kubectl -n catalog delete pod broker-server-2` (borrado ordenado sin `--force`, conservando su PVC `persistence-broker-server-2` y el quórum 2/3 en `broker-server-0` y `broker-server-1`).

## Verificación posterior (`ARRANQUE: OK`)
- **Nodos:** 3/3 `Ready`; `k3s-agent-edgar` reporta `cpu: 2`, `memory: 3480308Ki`, sin presión de memoria/disco/PID (`CPU 20%`, `RAM 57%`).
- **Almacenamiento:** 20/20 PVC `Bound` distribuidos `7/7/6` (`catalog-agent-daniela`: 7, `catalog-server-1`: 7, `k3s-agent-edgar`: 6).
- **Datos y mensajería:** Galera `3/3 Ready` (`3 Primary Synced`), `sql-proxy` `2/2`, MongoDB `reviews` `3/3`, Redis `cache-node` `3/3`, RabbitMQ `broker-server` `3/3` (`check_running`).
- **Ingreso y aplicación:** `web` `3/3`, `api` `3/3`, `worker` `1/1`, FluxCD `4/4`, Traefik `1/1`, MetalLB `3/3`; HTTPS VIP (`192.168.1.50:443`) y NodePort (`192.168.1.88:32711`) devuelven `{"sql":true,"mongo":true,"cache":true}`.
- **Registros y captura:** [salud-recuperacion.txt](salud-recuperacion.txt) · [catalogo-recuperado-vip.png](catalogo-recuperado-vip.png).
