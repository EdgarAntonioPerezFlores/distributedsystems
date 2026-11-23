# Migración del catálogo a K3s — entrega 30 de noviembre

**Alcance vigente · Fase 5 — No requerida por indicación del profesor, 23/11/2026.** [Despliegue directo con Helm y Kustomize](DESPLIEGUE-DIRECTO.md). Las referencias a Flux documentan el plan anterior.

Base: `f018537` (congelada en `segundo-parcial`). La rama `proyecto-ha-virtualbox` conserva el ensayo de web1; el informe de main ya registra sus 144/145 muestras y la correlación temporal. No mezclar el Compose del parcial 2 con los archivos de este despliegue. Los cambios sin commit dentro de las VMs no son visibles en GitHub: revisar allí `git status -sb`, `git log --oneline --all -8` y `git stash list` antes de cambiar de rama.

## Diseño e implementación
Tres servidores Ubuntu con K3s/etcd; MetalLB asigna una IP LAN a Traefik. Traefik termina TLS y entrega a tres Nginx; /api pasa al Service api. La API consulta Galera vía MaxScale, MongoDB con SCRAM y Redis con Sentinel. Las escrituras de reseñas en K3s devuelven 202 tras confirmación del broker. El worker escribe por clave de idempotencia y reintenta tras 5 s; después de tres reintentos el mensaje pasa a la DLQ. catalog.changed invalida la caché y catalog.refresh la precarga con un consumidor. Compose conserva escritura directa si AMQP_URL no está definida. Los datos y volúmenes de Compose no se importan al instalar; el Job sólo carga el catálogo de muestra. Ver [plan original](../PLATFORM-MIGRATION-PLAN.md).

| Fase | Archivos y alcance | Validación pendiente en el equipo |
|---|---|---|
| 0–2 | Dockerfiles sin root, healthz/readyz, Terraform sobre tres Ubuntu existentes, Flux, overlays, HPA/PDB, distribución de pods y operadores. Local-path queda ligado al nodo. | Probar quórum y recuperación con un host físico caído, PVC y capacidad de cada VM. |
| 3 | Colas quorum persistentes, confirmación del publicador, reintentos y DLQ. Un worker para evitar lecturas SQL concurrentes al recalentar. | Verificar doble POST, reinicio del consumidor, backlog y DLQ. |
| 4–5 | CI valida código, imágenes e IaC. Release publica GHCR con SHA, SBOM y firma; actualiza el overlay dev. Flux ordena operadores → datos/colas → apps. | Ejecutar CI, configurar permisos GHCR, protección de ramas/aprobación y notificaciones. Para prod promover el SHA probado mediante PR a release; no desplegar candidate. |
| 6 | SDK Node, colector con k8sattributes, agente de logs y LGTM compacto de laboratorio sin persistencia. | Verificar una traza HTTP/AMQP, métricas y logs en Grafana. Se instrumentan fetch en navegador y Nginx (ngx_otel_module); faltan validar dashboards RED, alertas y persistencia antes de producción. |
| 7 | TLS y autenticación de escrituras en Traefik, auditoría de K3s, roles de BD, FS de sólo lectura en pods de app, políticas de entrada y salida de aplicaciones, Wazuh con credenciales aleatorias. | Probar agentes e ingestión, añadir políticas de los operadores de datos, SOPS para secretos declarativos, Kyverno y CIS. |
| 8 | Scripts comparables y procedimientos de reversión. | Ejecutar carga, ensayos de fallo, restauración y cambio gradual de tráfico. Mantener Compose hasta entonces. |

[Aceptación, caos y restauración](VALIDACION-K3S.md) · [Secretos con SOPS y age](SECRETOS-K3S.md).

## Instalación en VirtualBox
1. En cada computadora del equipo crear al menos un nodo del clúster. Para tres integrantes: una VM Ubuntu por computadora. Con dos equipos, una VM en cada uno y una tercera VM adicional: si dos servidores comparten host, perder ese host pierde la mayoría etcd; confirmar con el docente si exige tres equipos físicos. Usar adaptador **puente**, IPv4 estables en la misma LAN, hora sincronizada y una VIP libre fuera de DHCP. Una red sólo-anfitrión no comunica computadoras distintas. Registrar PC→VM→IP y recursos reales. Usar Ubuntu con CPU compatible con MongoDB y espacio para imágenes, volúmenes y logs; vigilar RAM con los operadores y Wazuh.
2. Desde el equipo administrador preparar Git, SSH por llave con host keys verificadas y sudo sin contraseña en las VMs dedicadas; instalar Terraform >=1.10, kubectl, Flux CLI, curl, openssl, python3 y apache2-utils. Permitir entre nodos API 6443/TCP, etcd 2379–2380/TCP, kubelet 10250/TCP, Flannel 8472/UDP y speakers 7946/TCP+UDP sólo en la LAN del laboratorio. No usar la VM Compose existente como servidor nuevo. Usar una deploy key SSH con escritura para Flux y un backend S3 privado con versionado y bloqueo, por entorno.
3. En una copia nueva del fork:
   ```bash
   git clone --branch main https://github.com/EdgarAntonioPerezFlores/distributedsystems.git catalog-k3s
   cd catalog-k3s/infra/terraform
   cp lab.tfvars.example lab.tfvars
   # Editar IP, usuario y rutas. Exportar TF_STATE_BUCKET y AWS_REGION del backend.
   terraform init -backend-config="bucket=$TF_STATE_BUCKET" -backend-config="region=$AWS_REGION" -backend-config="key=catalog/terraform.tfstate" -backend-config="use_lockfile=true"
   terraform workspace select -or-create dev
   terraform apply -target=module.storage -var-file=lab.tfvars
   terraform plan -var-file=lab.tfvars -out=lab.tfplan
   terraform apply lab.tfplan
   cd ../..
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   kubectl get nodes -o wide
   flux get helmreleases -A
   ```
   El primer apply separado crea el kubeconfig antes de que el proveedor Flux lo lea. Terraform configura VMs existentes; no crea ni borra máquinas en las computadoras. Para producción usar workspace y cluster independientes y rama protegida release. El endpoint administrativo inicial usa la primera IP; para operar si ese servidor cae, utilizar el kubeconfig del servidor superviviente o un balanceador de API dedicado.
4. Publicar imágenes desde el workflow **Publish lab images** en `main`. Permitir paquetes públicos para el laboratorio o configurar imagePullSecrets. Confirmar que los dos newTag de dev dicen sha-… y existen en GHCR. Si la publicación no pudo escribir en Git, actualizar esos newTag al SHA publicado por PR. Para el bootstrap de desarrollo usar `main`; `segundo-parcial` conserva Compose.
5. Una vez disponibles cert-manager y MetalLB:
   ```bash
   export LAB_VIP=192.168.1.240   # sustituir por la IP reservada
   bash scripts/k3s-prepare.sh
   flux get kustomizations -A
   kubectl -n catalog get pods,pvc,hpa,pdb,ingress -o wide
   kubectl -n catalog wait --for=condition=complete job/catalog-seed-v1 --timeout=10m
   kubectl -n catalog get secret catalog-tls -o jsonpath='{.data.tls\.crt}' | base64 -d > /tmp/catalog-lab.crt
   ```
   Agregar VIP y catalog.lab.test al DNS o /etc/hosts del cliente. Exportar `CURL_CA_BUNDLE=/tmp/catalog-lab.crt` en ese cliente (transferir sólo el certificado público). Abrir https://catalog.lab.test. Si el clúster no converge, consultar `flux logs --all-namespaces --level=error`, pods y eventos; comprobar imágenes Redis legacy y no sustituir versiones sin prueba.
6. Wazuh en nodos con capacidad suficiente: instalar python3-yaml y python3-bcrypt en el administrador; ejecutar `bash scripts/k3s-wazuh.sh` una sola vez. Construir la imagen con `docker build -f deploy/platform/wazuh/agent.Dockerfile -t ghcr.io/edgarantonioperezflores/distributedsystems-wazuh-agent:lab .`, publicarla con docker push y ejecutar `kubectl apply -f deploy/platform/wazuh/agent.yaml`. Verificar un agente por nodo y un evento de auditoría en el dashboard. Los servicios quedan internos; usar port-forward. Guardar copias cifradas de certificados, configuración y secretos antes de cualquier reinstalación.

## Evidencias y aceptación
Desde el mismo cliente y en las mismas condiciones registrar topología física, SHA de imágenes, versiones, CPU/RAM, ruta y caché. Ejecutar:
```bash
export BASE_URL=https://catalog.lab.test PLATFORM=k3s
bash scripts/k3s-review-test.sh
bash scripts/k3s-performance.sh
```
El script guarda AB completo, CSV, salud posterior, nodos, pods y uso de recursos en results/. Conservar el informe incluso si se incumple el umbral. Revisar que dure 600 s, p95 <200 ms, cero fallos AB y cero no-2xx. Para comparar desde la misma máquina repetir con PLATFORM=compose y la URL LAN anterior. Copiar los resultados revisados (sin credenciales) a docs/evidencias/k3s/ en un commit.

| Plataforma y cliente | c / duración | Solicitudes | Req/s | p95 / p99 | Evidencia |
|---|---:|---:|---:|---:|---|
| Compose anterior, cliente en la VM | 20 / 600.002 s | 302663 | 504.44 | 87 / 134 ms | [Medición histórica; AB reportó cero fallidas](RESULTADOS.md) |
| K3s/k3d, sólo web estática, un runner, sin keep-alive | 20 / 30.000 s | 190065 | 6335.50 | 5 / 8 ms | [AB completo](evidencias/k3s/web-c20-20261120.txt). 70930 fallidas por longitud; **no cumple integridad**. |
| K3s/k3d, web estática con keep-alive y NodePort | 20 / 30.000 s | 663638 | 22121.24 | 2 / 3 ms | [AB y sonda](evidencias/k3s/web-c20-keepalive-20261120.txt). 0 fallidas, 100/100 respuestas 200 de longitud esperada. |
| K3s/k3d, Nginx 1.30.7 instrumentado, NodePort con keep-alive | 20 / 30.000 s | 709035 | 23634.44 | 2 / 3 ms | [AB y verificación HTTP](evidencias/k3s/web-instrumentada-20261120.txt); cero fallidas y 100/100 sondas correctas. |
| K3s, cliente de la LAN | 20 / 600 s previstos | — | — | — | Pendiente de ejecución en las computadoras del equipo. |

La medición aislada usa GET / sin pasar por API ni datos. No es comparable con la medición Compose del catálogo y no acredita HA entre computadoras. 6335.50 req/s incluye respuestas fallidas.

Para el failover, mantener una sonda externa, registrar UTC antes y después de retirar **un** pod web, comprobar réplicas Ready, HTTP y tiempo de recuperación; repetir por separado para un servidor sólo después de verificar tres miembros sanos. No declarar HA de host con tres VMs en la misma PC. Mantener Nagios en el equipo externo apuntando a la VIP y registrar HTTP, certificado y API. En Grafana (port-forward svc/lgtm 3000:3000 -n observability) revisar errores, latencia y saturación. Si crece la cola, comprobar worker, Mongo y DLQ antes de reintentar; no purgar mensajes para ocultar errores.

**Corte y reversión:** tomar backups de datos y definiciones, ensayar restauración en un namespace aislado, detener escrituras o establecer sincronización antes de repartir tráfico entre plataformas. Probar primero con hosts/DNS de laboratorio. Ante degradación, volver DNS a Compose, conservar los volúmenes y conciliar las reseñas aceptadas después del corte. Para código, revertir en Git el cambio de imagen, esperar la reconciliación y verificar /api/health/deep y una reseña. No ejecutar docker compose down -v ni terraform destroy como rollback. Ante alerta de seguridad preservar auditoría, limitar acceso al componente afectado y rotar el secreto comprometido.

**Acceso de escritura:** antes de ejecutar k3s-prepare, definir CATALOG_WRITER_PASSWORD (por ejemplo con `read -rs CATALOG_WRITER_PASSWORD; export CATALOG_WRITER_PASSWORD`). Sólo se guarda el hash bcrypt en catalog-writers. Traefik exige auth para POST y limita solicitudes; las lecturas del catálogo siguen públicas en el laboratorio. Para probar las reseñas crear un archivo netrc privado (modo 600) con `machine catalog.lab.test login writer password TU_CLAVE` y exportar CATALOG_NETRC con su ruta. Las políticas limitan las conexiones salientes de la aplicación a DNS y sus dependencias; los operadores/data requieren políticas adicionales antes de producción.

**Telemetría:** el gateway también envía métricas a Mimir con volumen de 4 Gi y consulta /metrics/per-object de los tres brokers. Grafana incluye el dashboard Catálogo: colas y consumidores. Confirmar muestras y nombres de series antes de interpretar valores vacíos. El despliegue compacto de Loki/Tempo/Grafana sigue siendo de laboratorio.

**Creación opcional de VMs.** En cada anfitrión Linux con VirtualBox y cloud-image-utils, scripts/virtualbox-node.sh crea una VM nueva desde un VDI de Ubuntu cloud preparado por el equipo. Ejemplo: `VM_NAME=catalog-1 BRIDGE=enp3s0 BASE_VDI=/ruta/ubuntu-cloud.vdi ADMIN_PUBKEY=$HOME/.ssh/id_ed25519.pub bash scripts/virtualbox-node.sh`. Elegir identificadores distintos y reservar las IP por DHCP; Terraform instala el clúster por SSH sobre esas IP. Para anfitriones Windows se puede crear la VM desde la interfaz de VirtualBox con los mismos parámetros.

**Operación de Terraform en CI.** Configurar el runner privado catalog-admin con acceso SSH, kubeconfig y /etc/catalog/prod.tfvars. Crear los entornos protegidos catalog-plan/catalog-apply (revisor obligatorio para apply), limitar las ramas a main, y configurar rol OIDC y variables de backend. La ejecución manual plan permite enlazar en un PR el plan de la revisión confiable de main; no ejecuta código de contribuyentes en las computadoras del equipo.

**Políticas opcionales con prerrequisitos.** Con Kyverno instalado, comprobar primero la firma `cosign verify --certificate-identity-regexp '^https://github.com/EdgarAntonioPerezFlores/distributedsystems/.github/workflows/release.yml@refs/heads/' --certificate-oidc-issuer https://token.actions.githubusercontent.com IMAGEN@DIGEST`. Aplicar después deploy/platform/policies/verify-images.yaml. Revisar eventos de admisión al renovar pods. Para notificaciones, crear el Secret catalog-github-status (clave token, permiso limitado a estados del repo) en flux-system e instalar deploy/platform/policies/flux-alert.yaml. No subir el token. En Grafana se provisionan reglas para backlog, mensajes sin ACK y DLQ; configurar el destino de avisos y comprobarlas con datos reales.

**Promoción por versión.** Cuando dev pase las pruebas, crear la rama protegida release a partir de la revisión aprobada y publicar un tag semver, por ejemplo v1.0.0. Configurar el bootstrap prod para seguir release, no main. deploy/platform/promotion/flux-images.yaml contiene las políticas y la automatización opcional: con acceso de lectura a los dos paquetes y escritura de la deploy key, Flux propone tags semver en catalog-promotion. Abrir PR de esa rama a release y comprobar que las dos imágenes corresponden a la misma versión probada antes de aprobar. La automatización de dev permanece en release.yml para que no existan dos procesos escribiendo el mismo overlay.

**Sin cuenta de AWS:** para estado remoto compartido con bloqueo, usar un bucket S3 compatible en la LAN, con versionado y TLS, y adaptar infra/terraform/backend-lan.hcl.example. Dar acceso al administrador por variables de entorno, no mediante Git. Inicializar con `terraform init -backend-config=/ruta/backend-lan.hcl`. Para la primera práctica de una sola persona administradora, `bash scripts/terraform-dev-local.sh` crea una copia dev privada de Terraform con estado local bloqueado en su computadora. Editar lab.tfvars allí y continuar desde los dos apply del paso 3; después volver al directorio del repositorio para los scripts Kubernetes. El modo local no satisface el requisito de estado remoto colaborativo: no usarlo en dos computadoras contra el mismo clúster ni para la entrega que lo exija. Conservar el estado fuera de Git y respaldarlo cifrado.
