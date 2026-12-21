> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== PSA BASELINE & RESTRICTED DRY-RUN ===
namespace/catalog labeled (server dry run)
=== RBAC LEAST PRIVILEGE CHECK ===
default SA can-i get secrets: no
default SA can-i list secrets: no
default SA can-i create pods: no
default SA can-i create pods/exec: no
default SA can-i delete pvc: no
=== REAL HOST K3s CIS POSTURE (catalog-server-1) ===
root        1732       1 26 nov27 ?        07:03:52 /usr/local/bin/k3s server
ls: no se puede abrir el archivo '/etc/rancher/k3s': Permiso denegado
ls: no se puede abrir el archivo '/var/lib/rancher/k3s/server/cred': Permiso denegado
ls: no se puede abrir el archivo '/var/lib/rancher/k3s/server/tls': Permiso denegado
stat: cannot statx '/etc/rancher/k3s/k3s.yaml': Permission denied
600 usuario-local:usuario-local /home/usuario-local/.kube/catalog-dev
aquasec/kube-bench:v0.16.0
=== APPLY PSA LABELS ON catalog ===
namespace/catalog labeled
=== VERIFY catalog NS LABELS ===
NAME      STATUS   AGE     LABELS
catalog   Active   3d20h   kubernetes.io/metadata.name=catalog,pod-security.kubernetes.io/audit=restricted,pod-security.kubernetes.io/enforce=baseline,pod-security.kubernetes.io/warn=restricted
=== TEST PSA RESTRICTED ON APPS (isolated ns) ===
namespace/psa-restricted-lab created
namespace/psa-restricted-lab labeled
deployment.apps/web created (server dry run)
service/web created (server dry run)
poddisruptionbudget.policy/web created (server dry run)
horizontalpodautoscaler.autoscaling/web created (server dry run)
deployment.apps/api created (server dry run)
service/api created (server dry run)
poddisruptionbudget.policy/api created (server dry run)
horizontalpodautoscaler.autoscaling/api created (server dry run)
deployment.apps/worker created (server dry run)
job.batch/catalog-seed-v1 created (server dry run)
configmap/catalog-env created (server dry run)
networkpolicy.networking.k8s.io/web created (server dry run)
networkpolicy.networking.k8s.io/api created (server dry run)
ingress.networking.k8s.io/catalog created (server dry run)
```
