> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 13: IMAGENES LOCALES K3S (CATALOG-API Y CATALOG-WEB NO-ROOT), NGINX -T Y --DRY-RUN=SERVER DE OVERLAYS DEV/PROD ===
Fecha UTC: 2026-11-26T02:43:00Z
REPOSITORY                                          TAG                   IMAGE ID       SIZE
catalog-api                                         local-verify          12d5fa1e1f14   342MB
catalog-web                                         local-verify          92228c107624   95MB
nginx: [alert] could not open error log file: open() "/var/log/nginx/error.log" failed (30: Read-only file system)
2026/11/26 02:43:02 [emerg] 1#1: host not found in resolver "kube-dns.kube-system.svc.cluster.local" in /etc/nginx/conf.d/default.conf:19
nginx: configuration file /etc/nginx/nginx.conf test failed
configmap/catalog-env created (server dry run)
service/api created (server dry run)
service/web created (server dry run)
deployment.apps/api created (server dry run)
deployment.apps/web created (server dry run)
deployment.apps/worker created (server dry run)
poddisruptionbudget.policy/api created (server dry run)
poddisruptionbudget.policy/web created (server dry run)
horizontalpodautoscaler.autoscaling/api created (server dry run)
horizontalpodautoscaler.autoscaling/web created (server dry run)
job.batch/catalog-seed-v1 created (server dry run)
ingress.networking.k8s.io/catalog created (server dry run)
networkpolicy.networking.k8s.io/api created (server dry run)
networkpolicy.networking.k8s.io/api-isolation created (server dry run)
networkpolicy.networking.k8s.io/seed-isolation created (server dry run)
networkpolicy.networking.k8s.io/web created (server dry run)
networkpolicy.networking.k8s.io/web-isolation created (server dry run)
networkpolicy.networking.k8s.io/worker-isolation created (server dry run)
ingressroute.traefik.io/catalog-writes created (server dry run)
middleware.traefik.io/throttle created (server dry run)
middleware.traefik.io/writer-auth created (server dry run)
configmap/catalog-env created (server dry run)
service/api created (server dry run)
service/web created (server dry run)
deployment.apps/api created (server dry run)
deployment.apps/web created (server dry run)
deployment.apps/worker created (server dry run)
poddisruptionbudget.policy/api created (server dry run)
poddisruptionbudget.policy/web created (server dry run)
horizontalpodautoscaler.autoscaling/api created (server dry run)
horizontalpodautoscaler.autoscaling/web created (server dry run)
job.batch/catalog-seed-v1 created (server dry run)
ingress.networking.k8s.io/catalog created (server dry run)
networkpolicy.networking.k8s.io/api created (server dry run)
networkpolicy.networking.k8s.io/api-isolation created (server dry run)
networkpolicy.networking.k8s.io/seed-isolation created (server dry run)
networkpolicy.networking.k8s.io/web created (server dry run)
networkpolicy.networking.k8s.io/web-isolation created (server dry run)
networkpolicy.networking.k8s.io/worker-isolation created (server dry run)
ingressroute.traefik.io/catalog-writes created (server dry run)
middleware.traefik.io/throttle created (server dry run)
middleware.traefik.io/writer-auth created (server dry run)
```
