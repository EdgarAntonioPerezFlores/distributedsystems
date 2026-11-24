# Entrega del 30 de noviembre · despliegue directo

**Perfil presencial vigente.** Un servidor en sistemas y dos agentes en Linux independientes. Revisar el [procedimiento de plan, red y recuperación](PLAN-PRUEBAS-LAN-K3S.md) y la [comparación de opciones de aislamiento](AUDITORIA-LAN-K3S.md). El perfil histórico de tres servidores etcd permanece disponible por separado. La validación de infraestructura en ejecución sigue pendiente.


> **Auditoría LAN del 23 de noviembre.** Para el encuentro rigen los bloqueos, límites de capacidad y verificaciones de [la auditoría LAN](AUDITORIA-LAN-K3S.md). Las validaciones previas corresponden a sus revisiones históricas.

**Fase 5 — No requerida por indicación del profesor, 23/11/2026.** Los archivos de clusters y el módulo de bootstrap se conservan como antecedentes. La ruta de entrega usa Terraform para los tres servidores y su almacenamiento, Helm para los operadores y Kustomize para las aplicaciones.

1. Preservar Compose en sistemas. El perfil de tres servidores (2 vCPU, 4 GiB y 30 GiB por servidor) necesita 13 GiB disponibles en Windows de Edgar frente a 6.42 medidos. Daniela necesita 8.50 GiB disponibles frente a 1.89 y 50 GiB libres en C frente a 41.52. Posponer el piloto hasta acreditar margen. La caída del host con dos miembros de etcd deja un solo voto.
2. Usar backend y workspace nuevos. Para un estado previo consultar primero `terraform state list`, guardar una copia privada y revisar proveedores, reemplazos y eliminaciones. Si figura flux_bootstrap, detener esa migración hasta decidir su tratamiento y preservar la configuración original.
3. Tras verificar tres servidores Ready y el contexto, aplicar `kubectl apply -k deploy/overlays/demo`. K3s incluye Traefik. Para HTTPS se requiere el Secret catalog-demo-tls en catalog-demo. Validar por port-forward y certificado de confianza; para Daniela se requiere además acceso privado y nombre estable.
4. Cuando se autorice el ingreso LAN, ejecutar `bash scripts/k3s-helm.sh ingreso`, reservar la VIP y ejecutar `bash scripts/k3s-prepare.sh` con sus variables. Verificar la IP de Traefik y la confianza TLS en Windows.
5. Con margen y datos de ensayo instalar `bash scripts/k3s-helm.sh operadores-datos`, comprobar CRD/webhooks, aplicar `kubectl apply -k deploy/direct` y ejecutar `bash scripts/k3s-helm.sh redis`. Para la cola, instalar el operador desde la URL v2.12.1 de deploy/platform/operators/kustomization.yaml, esperar el controlador y luego aplicar `kubectl apply -k deploy/platform/queues`. Verificar estado de cada base, broker y PVC antes de publicar el catálogo.
6. Actions construye, firma y publica imágenes. Fijar las referencias publicadas en el overlay; revisar `kubectl diff -k deploy/overlays/dev`, aplicar con `kubectl apply -k deploy/overlays/dev` y verificar rollout, referencias y salud profunda. Promover mediante revisión explícita de prod. Los Jobs inmutables requieren revisión antes de sustituirlos.
7. Tras un reinicio autorizado verificar quórum, despliegues, endpoints, PVC y su contenido, salud profunda y HTTPS desde PowerShell. Conservar tiempos y referencias de imagen. Usar la prueba frontend para la demo estática. La validación anterior de CI corresponde a otra revisión.

## Verificación local del 23 de noviembre

Terraform 1.10.5 validó el módulo raíz con su proveedor integrado. Un plan sobre un estado temporal vacío y sin refrescar infraestructura produjo dos altas (instalación y comprobación de almacenamiento), cero cambios y cero eliminaciones. Kustomize renderizó 5 recursos demo, 21 dev, 21 prod y 3 recursos directos de datos. Los seis charts fijados de MetalLB, cert-manager, operadores MariaDB y MongoDB y Redis se renderizaron localmente. La aceptación en Kubernetes, el acceso HTTPS desde Windows y una nueva ejecución remota de CI están pendientes.
