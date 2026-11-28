# Matriz de validación de K3s

| Escenario de resiliencia | Resultado | Sondas fallidas |
|---|---|---:|
| API | PASS | 0/29 |
| Galera | PASS | 0/53 |
| MongoDB | PASS | 0/36 |
| Redis Sentinel | PASS | 0/12 |
| RabbitMQ | PASS | 0/89 |
| Caída completa de un nodo agente | **PENDIENTE** | Sin ejecución |

La [evidencia de resiliencia](evidencias/README.md#sesión-k3s) incluye el registro de la acción y la recuperación por escenario aprobado. La [guía del lunes](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md) comprueba los servicios en el clúster existente.

## Antecedentes de preparación

## 1. Pruebas Completadas y Verificadas en Etapa 1 (2 Nodos K3s + FluxCD Local)

| ID | Objetivo | Comando Ejecutado | Resultado Esperado | Resultado Real Comprobado | Estado | Evidencia Correspondiente | Equipo Ejecutor |
|---|---|---|---|---|---|---|---|
| **P-01** | Integridad de 8 respaldos en frío de Galera y lectura pasiva de `grastate.dat` | `bash scripts/galera-verificar-respaldos.sh` | 8 archivos `.tar.gz` con SHA-256 `OK`; `seqno: 186`, `safe_to_bootstrap: 0` | 8 sumas SHA-256 `OK`; `uuid: ae06cb5a-d142-11f1-856b-9aa9bd0e24f4`, `seqno: 186`, `safe_to_bootstrap: 0` | **PASS** | `docs/evidencias/01-respaldos-galera.txt` | `catalog-server-1` (Edgar) |
| **P-02** | Salud de nodos K3s en Etapa 1 (`catalog-server-1` y `k3s-agent-edgar`) | `EXPECTED_NODES=2 bash tests/lan-k3s/verificar-cluster.sh` | 2 nodos en estado `Ready` (`v1.33.5+k3s1`), CoreDNS y `local-path` `Running` | `catalog-server-1` (`192.168.1.88`) y `k3s-agent-edgar` (`192.168.1.91`) `Ready`; `Nodos totales: 2 \| Nodos Ready: 2` | **PASS** | `results/evidencias-lan-20261125T012048Z/01-nodos.txt` | `catalog-server-1` (Edgar) |
| **P-03** | Comunicación inter-nodo de pods, CoreDNS y túnel Flannel VXLAN | Creación de `pod-server` (`10.42.0.5`) y `pod-agent` (`10.42.1.2`), `nslookup`, `wget` y `ping -c 4` | Resolución DNS exitosa, HTTP 200 entre VMs y `0% packet loss` en VXLAN | CoreDNS `10.43.0.10:53` OK; `wget` devolvió `pod-server`; `ping` `0% packet loss` (`avg 3.031 ms`) | **PASS** | `docs/evidencias/03-red-internodo-vxlan.txt` | `catalog-server-1` + `k3s-agent-edgar` |
| **P-04** | Ingreso HTTPS con Traefik, VIP MetalLB `192.168.1.50` y validación TLS real con `lab-ca.crt` | `curl -sS -D - --cacert /tmp/lab-ca.crt --resolve catalog.lab.test:443:192.168.1.50 https://catalog.lab.test/` | Respuesta `HTTP/2 200` sin usar `-k` y certificado firmado por `lab-ca-issuer` | `HTTP/2 200` (`<title>Catálogo de laboratorio</title>...<p>Versión demo-1</p>`); SHA-256 CA `911f03a2...238e7` | **PASS** | `docs/evidencias/04-traefik-https-tls.txt` | `catalog-server-1` (Edgar) |
| **P-05** | Operadores de datos y colas instalados (`MariaDB`, `MongoDB`, `RabbitMQ`) | `kubectl get pods -n operators -n catalog -n rabbitmq-system` | Los 3 operadores en estado `1/1 Running` y CRDs registrados | `mariadb-operator v0.38.1` (3 pods), `community-operator v0.13.0` (1 pod) y `rabbitmq-cluster-operator v2.12.1` (1 pod) `Running` | **PASS** | `results/evidencias-lan-20261125T012048Z/03-pods-todos.txt` | `catalog-server-1` (Edgar) |
| **P-06** | Validación `--dry-run=server` de los 6 módulos de 3 réplicas contra webhooks reales | `kubectl apply -k <target> --dry-run=server` (`direct`, `queues`, `observability`, `dev`, `prod`, `redis`) | 6/6 validaciones aprobadas por el API Server sin crear pods de 3 réplicas | **6/6 PASS** (`MariaDB/galera`, `MaxScale/sql-proxy`, `MongoDBCommunity/reviews`, `RabbitmqCluster/broker`, `Redis HA`, `observability`, `dev`, `prod`) | **PASS** | `docs/evidencias/02-pods-distribuidos.txt` | `catalog-server-1` (Edgar) |
| **P-07** | Validación de perfiles Terraform (`2` y `3` nodos) y validador estático de 35 servicios | `terraform validate`, `terraform plan` (2 y 3 nodos) y `python3 scripts/validate-static.py` | Perfiles válidos; plan 2 nodos = 3 recursos; plan 3 nodos = 4 recursos; 35 servicios `PASS` | `Success! The configuration is valid.` · Planes `3 to add` y `4 to add` · `PASS: 35 services` | **PASS** | `docs/evidencias/07-terraform-validacion.txt` | `catalog-server-1` (Edgar) |
| **P-08** | Failover multi-nodo real por eliminación controlada de pod con tráfico HTTPS continuo | Escalado de `demo-web` a 2 nodos, `kubectl delete pod` en servidor y 15 sondas HTTPS a `192.168.1.50` | `15/15` respuestas `HTTP 200` servidas vía Flannel VXLAN por la réplica en `k3s-agent-edgar` | **`15 / 15 HTTP 200` (`0` fallos, `100%` disponibilidad observada en ventana de 16 s)**; pod recreado en 16 s | **PASS** | `results/failover-demo-20261125T020810Z/` | `catalog-server-1` + `k3s-agent-edgar` |
| **P-09** | Persistencia real de volumen PVC `local-path` tras eliminar y recrear pod | `bash scripts/k3s-pvc-persistence-test.sh` | PVC `64Mi` `Bound`; pod `reader` lee exactamente el mismo SHA-256 escrito por `writer` | PVC `pvc-84220385-8f5b-4ae4-9e40-227799f81f51` `Bound`; SHA-256 escrito y leído idéntico: `0cb74f08...600fb6` | **PASS** | `task-462.log` | `catalog-server-1` (Edgar) |
| **P-10** | Construcción local de imágenes K3s (`catalog-api`, `catalog-web`), permisos no-root, `nginx -t` y pruebas unitarias AMQP | `docker build` + `docker run --read-only --network none` (`node --test` y `nginx -t`) | Imágenes no-root legibles con `umask 077`; `events.test.mjs` `2/2 pass` con `amqplib` real; `nginx -t` OK | `catalog-api:local-verify` (`12d5fa1e1f14`, `1000:1000`) y `catalog-web:local-verify` (`92228c107624`, `101:101`); `2 tests, 2 pass, 0 fail`; `nginx -t` OK | **PASS** | `task-74.log` | `catalog-server-1` (Edgar) |
| **P-11** | Instalación de **FluxCD `v2.5.1`** (Fase 5 reincorporada voluntariamente) en `catalog-server-1` | `bash scripts/k3s-flux-gitops.sh install-cluster` y `flux check` | 4 controladores `1/1 Running` en `catalog-server-1`, `0` reinicios, `flux check` `all checks passed` | 4 controladores `1/1 Running` en `catalog-server-1`, consumo total **`56 MiB` RAM / `9m` CPU** (`0 MiB` en agente); `✔ all checks passed` | **PASS** | `docs/evidencias/06-fluxcd-gitops.txt` (`task-112.log`) | `catalog-server-1` (Edgar) |
| **P-12** | Demostración GitOps automática de 7 pasos (`v1 → v2 → rollback v1`) con FluxCD y Gitea Smart HTTP en `catalog-gitops-demo` | `bash scripts/k3s-flux-gitops.sh demo-local` | Reconciliación automática sin `flux reconcile` manual para commits `v1`, `v2` y `revert (v1)` | **`v1` (`4fcbc691`) → `v2` (`e309c1f4`) → `rollback v1` (`98884c6b`)** reconciliados automáticamente (`Ready=True`) y verificados en `/www/index.html` | **PASS** | `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt` | `catalog-server-1` (Edgar) |
| **P-12b** | Arranque en 2 nodos, contingencia HTTPS `NodePort 32711`, malla no-root (`DNS+TCP+HTTP`) y verificación SHA-256/estructural del paquete USB | `bash scripts/k3s-arranque-verificacion.sh`, `bash tests/lan-k3s/probar-pods-entre-nodos.sh` y verificación de `results/paquete-daniela-usb/` | `ARRANQUE: OK`, `HTTP 200` en `32711`, malla `DNS/TCP/HTTP OK` (`UID 65532`, `drop=[ALL]`, limpieza OK) y `12/12 SHA256SUMS OK` | `ARRANQUE: OK`; `NodePort 32711 -> HTTP 200`; malla bidireccional `OK/OK/OK` (ICMP dentro de `busybox` no se usa por requerir `SOCK_RAW`); `12/12` archivos verificados y sin secretos evidentes en manifiestos/capas | **PASS (2 nodos)** | `docs/evidencias/03-red-internodo-vxlan.txt`, `results/paquete-daniela-usb/SHA256SUMS` | `catalog-server-1` + `k3s-agent-edgar` |

---

## Comprobaciones del cierre en casa

| Requisito | Ensayo | Estado | Evidencia |
|---|---|---|---|
| 2.5 / 7.4 | 28 sondas con default-deny y PSA restricted | PASS aislado | [Log](evidencias/mision-final/politicas.txt) |
| 6.2 | Correlación de reseña hasta MongoDB, sin span Nginx | PARCIAL | [Tempo](evidencias/mision-final/tempo.png) |
| 6.4 | RabbitMQ visible y consultas RED nuevas comprobadas en Mimir | PARCIAL | [Grafana](evidencias/mision-final/grafana.png) y [consultas](evidencias/mision-final/mimir.txt) |
| Entrega | Portada, HTTPS, productos, nodos y PVC | PASS en casa | [Captura](evidencias/mision-final/catalogo.png) y [salud](evidencias/mision-final/salud.txt) |
| Offline | MongoDB conserva diez referencias Always | BLOQUEADO | [Inventario](evidencias/mision-final/offline.txt) |
