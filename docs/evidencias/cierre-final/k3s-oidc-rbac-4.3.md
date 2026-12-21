> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29
API server K3s v1.33.5+k3s1 efímero. Emisor HTTPS del laboratorio con RS256 y JWKS.
namespace/oidc-lab created
configmap/catalog created
role.rbac.authorization.k8s.io/reader created
role.rbac.authorization.k8s.io/writer created
rolebinding.rbac.authorization.k8s.io/reader created
rolebinding.rbac.authorization.k8s.io/writer created
NAME      DATA   AGE
catalog   1      5s
reader: Forbidden
expired: Unauthorized
wrong-audience: Unauthorized
altered: Unauthorized
configmap/catalog patched
Kubernetes audit: oidc:reader get configmap/catalog HTTP 200
Kubernetes audit: oidc:reader patch configmap/catalog HTTP 403
Kubernetes audit: oidc:writer patch configmap/catalog HTTP 200
```
