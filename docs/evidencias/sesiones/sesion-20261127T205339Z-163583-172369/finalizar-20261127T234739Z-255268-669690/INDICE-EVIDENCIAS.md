# Registro Verificado de Evidencias — Sesión Presencial

- **Sesión:** `sesion-20261127T205339Z-163583-172369` (inicio UTC: `20261127T205339Z`)
- **Etapa única:** `finalizar-20261127T234739Z-255268-669690` · **Equipo:** `ed-VirtualBox`
- **Nodos operativos:** `3/3` · **Ingreso HTTPS:** `VIP MetalLB (192.168.1.50:443)`

| Código | Archivo | Estado Verificado | Comprobación Semántica |
|---|---|---|---|
| E-01 | `finalizar-20261127T234739Z-255268-669690/01-nodos-k3s-ready.txt` | **PASS** | 3 nodos operativos, programables, con IP y machineID distintos (catalog-agent-daniela,catalog-server-1,k3s-agent-edgar) |
| E-02 | `finalizar-20261127T234739Z-255268-669690/02-pods-por-nodo.txt` | **PASS** | Infraestructura, operadores y los 8 servicios de catalog Running/Ready distribuidos en los 3 nodos operativos |
| E-05 | `finalizar-20261127T234739Z-255268-669690/05-metallb-y-traefik.txt` | **PASS** | VIP 192.168.1.50, L2Advertisement=lab y speakers Ready en 3/3 nodos (VIP MetalLB (192.168.1.50:443)) |
| PNG-finalizar | `finalizar-20261127T234739Z-255268-669690/../capturas/` | **PENDIENTE_PNG** | PENDIENTE_PNG (finalizar-20261127T234739Z-255268-669690-3de3): sin sesión gráfica activa en ed-VirtualBox (DISPLAY/WAYLAND_DISPLAY vacíos). Conservar log textual real y capturar PNG desde el anfitrión con interfaz gráfica. |
| E-03 | `finalizar-20261127T234739Z-255268-669690/03-malla-internodo.txt` | **PASS** | Malla completa en los 3 nodos operativos: 6/6 pares DNS=OK TCP=OK HTTP=OK |
| E-04 | `finalizar-20261127T234739Z-255268-669690/04-https-tls-estricto.txt` | **PASS** | TLS estricto ssl_verify_result=0 y datos reales verificados en /, healthz, readyz, deep y cheapest?nocache=1 vía VIP MetalLB (192.168.1.50:443) |
| E-06 | `finalizar-20261127T234739Z-255268-669690/06-fluxcd-gitops.txt` | **PASS** | 4/4 controladores Ready y 1 GitRepository + 1 Kustomization reconciliados con revision activa |
| E-09 | `finalizar-20261127T234739Z-255268-669690/09-mariadb-galera.txt` | **PASS** | Galera 3/3 nodos operativos (wsrep=3/Primary/Synced/ON), MaxScale Ready y 12 productos replicados |
| E-10 | `finalizar-20261127T234739Z-255268-669690/10-mongodb-replicaset.txt` | **PASS** | ReplicaSet Running en los 3 nodos operativos: 1 Primary + 2 Secondaries sanos |
| E-11 | `finalizar-20261127T234739Z-255268-669690/11-redis-sentinel.txt` | **PASS** | 3 pods (2/2 Ready) en los 3 nodos operativos, PING=PONG, connected_slaves=2 y 3 sentinels activos |
| E-12 | `finalizar-20261127T234739Z-255268-669690/12-rabbitmq-cluster.txt` | **PASS** | AllReplicasReady=True, 3 nodos operativos, 3 running_nodes, 0 alarmas/particiones y 9 cola(s) quorum/durables |
| E-13 | `finalizar-20261127T234739Z-255268-669690/13-aplicacion-e-idempotencia.txt` | **PASS** | web=3/3 y api=3/3 en los 3 nodos operativos, worker Ready, seed Complete e idempotencia AMQP verificada |
| E-14 | `finalizar-20261127T234739Z-255268-669690/14-failover-sesion-actual.txt` | **PENDIENTE** | Superados 5/6 (pod-api(fallos=0/29,rec=2s), pod-galera(fallos=0/53,rec=3s), pod-mongo(fallos=0/36,rec=3s), redis-failover(fallos=0/12,rec=0s), pod-rabbit(fallos=0/89,rec=0s)); faltan ejecutar en esta sesion: nodo-agente |
| E-15 | `finalizar-20261127T234739Z-255268-669690/15-persistencia-y-respaldos.txt` | **PASS** | 20 PVCs Bound en los 3 nodos operativos + respaldos Galera OK + respaldo lógico íntegro |
| E-16 | `finalizar-20261127T234739Z-255268-669690/16-cliente-windows-daniela.txt` | **PASS** | Último ensayo de frontend/API/rendimiento aprobado; 6 corridas registradas; 1 corrida(s) anterior(es) con fallos conservadas como evidencia |
| E-17 | `finalizar-20261127T234739Z-255268-669690/17-recursos-y-eventos.txt` | **INFO** | Métricas y eventos finales registrados |
| PNG-Sesion | `finalizar-20261127T234739Z-255268-669690/../capturas/*.png` | **PASS** | 2 captura(s) PNG reales no vacías en la sesión |
