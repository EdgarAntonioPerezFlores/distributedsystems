> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 06: FLUXCD v2.5.1 Y DEMOSTRACION GITOPS AUTOMATICA (v1 -> v2 -> rollback v1) ===
Fecha UTC: 2026-11-26T02:42:30Z

--- 1. FLUX CHECK ---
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

--- 2. PODS Y METRICAS EN FLUX-SYSTEM (catalog-server-1) ---
NAME                                       READY   STATUS    RESTARTS   AGE    IP           NODE               NOMINATED NODE   READINESS GATES
helm-controller-7dbf5dbc45-s6xgl           1/1     Running   0          175m   10.42.0.40   catalog-server-1   <none>           <none>
kustomize-controller-77b8c8f755-t9ts2      1/1     Running   0          175m   10.42.0.38   catalog-server-1   <none>           <none>
notification-controller-75f5bc6df6-56zvb   1/1     Running   0          175m   10.42.0.41   catalog-server-1   <none>           <none>
source-controller-59bb66688b-b8smf         1/1     Running   0          175m   10.42.0.39   catalog-server-1   <none>           <none>
NAME                                       CPU(cores)   MEMORY(bytes)
helm-controller-7dbf5dbc45-s6xgl           2m           11Mi
kustomize-controller-77b8c8f755-t9ts2      9m           21Mi
notification-controller-75f5bc6df6-56zvb   3m           18Mi
source-controller-59bb66688b-b8smf         4m           20Mi

--- 3. ESTADO DE GITREPOSITORY Y KUSTOMIZATION ---
NAME                	REVISION          	SUSPENDED	READY	MESSAGE
catalog-gitops-local	main@sha1:98884c6b	False    	True 	stored artifact for revision 'main@sha1:98884c6b'
NAME                     	REVISION          	SUSPENDED	READY	MESSAGE
catalog-gitops-demo-local	main@sha1:98884c6b	False    	True 	Applied revision: main@sha1:98884c6b

--- 4. HISTORIAL DE LOS 3 COMMITS EN EL SERVIDOR GITEA SMART HTTP (catalog-gitops-demo) ---
98884c6 Revert "feat(gitops-demo): update index page to v2"
e309c1f feat(gitops-demo): update index page to v2
4fcbc69 feat(gitops-demo): initial state v1

--- 5. RECURSOS Y CONTENIDO ACTUAL RECONCILIADO EN CATALOG-GITOPS-DEMO ---
NAME                                      READY   STATUS    RESTARTS   AGE   IP           NODE               NOMINATED NODE   READINESS GATES
pod/gitops-demo-web-9d6b48f69-c4ktj       1/1     Running   0          27m   10.42.1.7    k3s-agent-edgar    <none>           <none>
pod/gitops-http-server-58b6875dbf-ntjbd   1/1     Running   0          61m   10.42.0.44   catalog-server-1   <none>           <none>

NAME                         TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE    SELECTOR
service/gitops-demo-web      ClusterIP   10.43.207.60   <none>        80/TCP     54m    app=gitops-demo-web
service/gitops-http-server   ClusterIP   10.43.33.164   <none>        3000/TCP   151m   app=gitops-http-server

NAME                                    DATA   AGE
configmap/gitops-demo-page-htb9f5985m   1      27m
configmap/kube-root-ca.crt              1      151m
<html lang="es"><meta charset="utf-8"><title>Demostración GitOps FluxCD</title><h1>Catálogo de Laboratorio — GitOps FluxCD</h1><p id="gitops-version">Versión gitops-demo-v1</p><p>Estado: Administrado declarativamente mediante FluxCD (Fase 5 Reincorporada Voluntariamente)</p></html>
```
