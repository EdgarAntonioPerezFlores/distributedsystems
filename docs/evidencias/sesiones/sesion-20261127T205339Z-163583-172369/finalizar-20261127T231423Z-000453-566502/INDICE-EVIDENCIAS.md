# Registro Verificado de Evidencias — Sesión Presencial

- **Sesión:** `sesion-20261127T205339Z-163583-172369` (inicio UTC: `20261127T205339Z`)
- **Etapa única:** `finalizar-20261127T231423Z-000453-566502` · **Equipo:** `ed-VirtualBox`
- **Nodos operativos:** `3/3` · **Ingreso HTTPS:** `VIP MetalLB (192.0.2.50:443)`

| Código | Archivo | Estado Verificado | Comprobación Semántica |
|---|---|---|---|
| E-01 | `finalizar-20261127T231423Z-000453-566502/01-nodos-k3s-ready.md` | **PASS** | 3 nodos operativos, programables, con IP y machineID distintos (catalog-agent-daniela,catalog-server-1,k3s-agent-edgar) |
| E-02 | `finalizar-20261127T231423Z-000453-566502/02-pods-por-nodo.md` | **PASS** | Infraestructura, operadores y los 8 servicios de catalog Running/Ready distribuidos en los 3 nodos operativos |
| E-05 | `finalizar-20261127T231423Z-000453-566502/05-metallb-y-traefik.md` | **PASS** | VIP 192.0.2.50, L2Advertisement=lab y speakers Ready en 3/3 nodos (VIP MetalLB (192.0.2.50:443)) |
| PNG-finalizar | `finalizar-20261127T231423Z-000453-566502/../capturas/` | **PENDIENTE_PNG** | PENDIENTE_PNG (finalizar-20261127T231423Z-000453-566502-3de3): sin sesión gráfica activa en ed-VirtualBox (DISPLAY/WAYLAND_DISPLAY vacíos). Conservar log textual real y capturar PNG desde el anfitrión con interfaz gráfica. |
| E-03 | `finalizar-20261127T231423Z-000453-566502/03-malla-internodo.md` | **PASS** | Malla completa en los 3 nodos operativos: 6/6 pares DNS=OK TCP=OK HTTP=OK |
| E-04 | `finalizar-20261127T231423Z-000453-566502/04-https-tls-estricto.md` | **ERROR** | API desplegada con fallo funcional (alive=1, ready=1, deep=1, cheapest_sql=0) |
| E-06 | `finalizar-20261127T231423Z-000453-566502/06-fluxcd-gitops.md` | **PASS** | 4/4 controladores Ready y 1 GitRepository + 1 Kustomization reconciliados con revision activa |
| E-09 | `finalizar-20261127T231423Z-000453-566502/09-mariadb-galera.md` | **PASS** | Galera 3/3 nodos operativos (wsrep=3/Primary/Synced/ON), MaxScale Ready y 12 productos replicados |
| E-10 | `finalizar-20261127T231423Z-000453-566502/10-mongodb-replicaset.md` | **ERROR** | phase=Running, pods_2de2=3/3, nodos_op=3/3, primary=1, secondary=1 |
| E-11 | `finalizar-20261127T231423Z-000453-566502/11-redis-sentinel.md` | **PASS** | 3 pods (2/2 Ready) en los 3 nodos operativos, PING=PONG, connected_slaves=2 y 3 sentinels activos |
| E-12 | `finalizar-20261127T231423Z-000453-566502/12-rabbitmq-cluster.md` | **ERROR** | AllReplicasReady=False, pods=3/3, nodos_op=3/3, running=3, alarms=0, parts=0, colas_durables=9 |
| E-13 | `finalizar-20261127T231423Z-000453-566502/13-aplicacion-e-idempotencia.md` | **ERROR** | web_nodos=3/3, api_nodos=3/3, worker_pods=1, seed=1, review_rc=0 |
| E-14 | `finalizar-20261127T231423Z-000453-566502/14-failover-sesion-actual.md` | **ERROR** | Fallos en escenarios de failover: HTTPS_final_readyz_o_deep_no_200 |
| E-15 | `finalizar-20261127T231423Z-000453-566502/15-persistencia-y-respaldos.md` | **PASS** | 20 PVCs Bound en los 3 nodos operativos + respaldos Galera OK + respaldo lógico íntegro |
| E-16 | `finalizar-20261127T231423Z-000453-566502/16-cliente-windows-daniela.md` | **ERROR** | Corridas Windows invalidas o con fallos (ok=0, error=6) |
| E-17 | `finalizar-20261127T231423Z-000453-566502/17-recursos-y-eventos.md` | **INFO** | Métricas y eventos finales registrados |
| PNG-Sesion | `finalizar-20261127T231423Z-000453-566502/../capturas/*.png` | **PASS** | 2 captura(s) PNG reales no vacías en la sesión |
