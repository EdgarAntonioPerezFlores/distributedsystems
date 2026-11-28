# Despliegue directo de K3s

El perfil operativo usa un servidor y dos agentes, Helm para los operadores y Kustomize para las cargas. La [guía de encendido](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md) cubre el sistema ya instalado. La [demostración FluxCD](GITOPS-FLUXCD.md) se reconcilia desde una fuente Git local en un namespace separado.

## Antecedentes y opciones de despliegue

1. Preservar Compose en sistemas. El perfil de tres servidores (2 vCPU, 4 GiB y 30 GiB por servidor) necesita 13 GiB disponibles en Windows de Edgar frente a 6.42 medidos. Daniela necesita 8.50 GiB disponibles frente a 1.89 y 50 GiB libres en C frente a 41.52. Posponer el piloto hasta acreditar margen. La caída del host con dos miembros de etcd deja un solo voto.
2. Usar backend y workspace nuevos. Para un estado previo consultar primero `terraform state list`, guardar una copia privada y revisar proveedores, reemplazos y eliminaciones. Si figura flux_bootstrap, detener esa migración hasta decidir su tratamiento y preservar la configuración original.
3. Tras verificar tres servidores Ready y el contexto, aplicar `kubectl apply -k deploy/overlays/demo`. K3s incluye Traefik. Para HTTPS se requiere el Secret catalog-demo-tls en catalog-demo. Validar por port-forward y certificado de confianza; para Daniela se requiere además acceso privado y nombre estable.
4. Cuando se autorice el ingreso LAN, ejecutar `bash scripts/k3s-helm.sh ingreso`, reservar la VIP y ejecutar `bash scripts/k3s-prepare.sh` con sus variables. Verificar la IP de Traefik y la confianza TLS en Windows.
5. Con margen y datos de ensayo instalar `bash scripts/k3s-helm.sh operadores-datos`, comprobar CRD/webhooks, aplicar `kubectl apply -k deploy/direct` y ejecutar `bash scripts/k3s-helm.sh redis`. Para la cola, instalar el operador desde la URL v2.12.1 de deploy/platform/operators/kustomization.yaml, esperar el controlador y luego aplicar `kubectl apply -k deploy/platform/queues`. Verificar estado de cada base, broker y PVC antes de publicar el catálogo.
6. Actions construye, firma y publica imágenes. Fijar las referencias publicadas en el overlay; revisar `kubectl diff -k deploy/overlays/dev`, aplicar con `kubectl apply -k deploy/overlays/dev` y verificar rollout, referencias y salud profunda. Promover mediante revisión explícita de prod. Los Jobs inmutables requieren revisión antes de sustituirlos.
7. Tras un reinicio autorizado verificar quórum, despliegues, endpoints, PVC y su contenido, salud profunda y HTTPS desde PowerShell. Conservar tiempos y referencias de imagen. Usar la prueba frontend para la demo estática. La validación anterior de CI corresponde a otra revisión.

## Verificación local del 23 de noviembre

Terraform 1.10.5 validó el módulo raíz con su proveedor integrado. Un plan sobre un estado temporal vacío y sin refrescar infraestructura produjo dos altas (instalación y comprobación de almacenamiento), cero cambios y cero eliminaciones. Kustomize renderizó 5 recursos demo, 21 dev, 21 prod y 3 recursos directos de datos. Los seis charts fijados de MetalLB, cert-manager, operadores MariaDB y MongoDB y Redis se renderizaron localmente. La aceptación en Kubernetes, el acceso HTTPS desde Windows y una nueva ejecución remota de CI están pendientes.
