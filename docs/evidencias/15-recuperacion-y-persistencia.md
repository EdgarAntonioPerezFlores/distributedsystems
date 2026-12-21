> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 15: PRUEBA REAL DE PERSISTENCIA Y RECUPERACION DE PVC LOCAL-PATH TRAS ELIMINAR Y RECREAR POD ===
Fecha UTC: 2026-11-26T02:43:11Z
--- [0/3] Verificando ausencia de namespaces residuales pvc-verify-* ---
--- [1/3] Validando estructura YAML, rutas y referencias de los 3 workflows de GitHub Actions ---
Workflow YAML OK: .github/workflows/ci.yml -> jobs: ['check']
Workflow YAML OK: .github/workflows/medicion-web.yml -> jobs: ['medir']
Workflow YAML OK: .github/workflows/release.yml -> jobs: ['publish']
Workflow YAML OK: .github/workflows/terraform.yml -> jobs: ['operate']
PASS: Archivos y Dockerfiles referenciados por GitHub Actions verificados localmente.
--- [2/3] Prueba real de persistencia de datos con PVC local-path ante recreación de pod ---
namespace/pvc-verify-1795660991-465477 created
persistentvolumeclaim/test-pvc created
pod/writer created
PVC estado: Bound | PV: pvc-21c8221a-9df6-4255-9761-7cf307ac152e | Pod writer nodo: catalog-server-1
pod "writer" deleted
pod/reader created
Pod reader nodo: catalog-server-1 | SHA-256 original: fd8ae3c2750df967e5cc56b1bfd5ba1edd298504bf753a9385097bf1ed378e75 | SHA-256 leído: fd8ae3c2750df967e5cc56b1bfd5ba1edd298504bf753a9385097bf1ed378e75
--- [3/3] Limpieza de recursos temporales (vía trap) y verificación final de nodos y HTTPS ---
pod "reader" deleted
persistentvolumeclaim "test-pvc" deleted
namespace "pvc-verify-1795660991-465477" deleted
NAME               STATUS   ROLES                  AGE   VERSION        INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION     CONTAINER-RUNTIME
catalog-server-1   Ready    control-plane,master   29h   v1.33.5+k3s1   192.0.2.88   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic   containerd://2.1.4-k3s1
k3s-agent-edgar    Ready    <none>                 29h   v1.33.5+k3s1   192.0.2.91   <none>        Ubuntu 26.04.1 LTS   7.0.0-44-generic   containerd://2.1.4-k3s1
Verificación HTTPS catalog-demo: HTTP 200
PASS: Bloque 8 completado exitosamente.
```
