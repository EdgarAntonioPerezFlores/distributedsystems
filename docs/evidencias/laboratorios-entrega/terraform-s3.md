> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28 UTC | Terraform 1.10.5 y LocalStack S3 4.4.0
bash tests/terraform-s3-lock-lab.sh
La imagen MinIO no estuvo disponible por Quay ni por Docker Hub. Se usó un endpoint S3 emulado aislado.
PASS S3: el segundo cliente recibió Error acquiring the state lock
PASS S3: el segundo cliente recuperó el acceso después del apply
PASS workspaces y tfvars dev/prod: estados S3 separados y valores distintos
Los clientes usaron archivos, credenciales y estado ficticios. No se usó una cuenta AWS ni el estado del catálogo.
```
