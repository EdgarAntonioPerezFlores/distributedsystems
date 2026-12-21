> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Controladores FluxCD y reconciliaciones activas
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:48:17Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: flux check + GitRepository/Kustomization

► checking prerequisites
✗ flux 2.5.1 <2.10.1 (new CLI version is available, please upgrade)
✔ Kubernetes 1.33.5+k3s1 >=1.30.0-0
► checking version in cluster
✔ distribution: flux-v2.5.1
✔ bootstrapped: false
► checking controllers
✔ helm-controller: deployment ready
► ghcr.io/fluxcd/helm-controller:v1.2.0
✔ kustomize-controller: deployment ready
► ghcr.io/fluxcd/kustomize-controller:v1.5.1
✔ notification-controller: deployment ready
► ghcr.io/fluxcd/notification-controller:v1.5.0
✔ source-controller: deployment ready
► ghcr.io/fluxcd/source-controller:v1.5.0
► checking crds
✔ alerts.notification.toolkit.fluxcd.io/v1beta3
✔ buckets.source.toolkit.fluxcd.io/v1
✔ gitrepositories.source.toolkit.fluxcd.io/v1
✔ helmcharts.source.toolkit.fluxcd.io/v1
✔ helmreleases.helm.toolkit.fluxcd.io/v2
✔ helmrepositories.source.toolkit.fluxcd.io/v1
✔ kustomizations.kustomize.toolkit.fluxcd.io/v1
✔ ocirepositories.source.toolkit.fluxcd.io/v1beta2
✔ providers.notification.toolkit.fluxcd.io/v1beta3
✔ receivers.notification.toolkit.fluxcd.io/v1
✔ all checks passed

NAMESPACE  	NAME                	REVISION          	SUSPENDED	READY	MESSAGE                                           
flux-system	catalog-gitops-local	main@sha1:98884c6b	False    	True 	stored artifact for revision 'main@sha1:98884c6b'	

NAMESPACE  	NAME                     	REVISION          	SUSPENDED	READY	MESSAGE                              
flux-system	catalog-gitops-demo-local	main@sha1:98884c6b	False    	True 	Applied revision: main@sha1:98884c6b	
```
