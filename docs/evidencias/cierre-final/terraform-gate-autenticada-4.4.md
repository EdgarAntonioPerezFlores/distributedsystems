> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Verificación UTC: 2026-11-29T01:38:43Z

GET /user HTTP 200 (credencial autenticada).
GET main y protección HTTP 200: protected=true, check obligatorio, SHA 1d3f00e929304f05668330366bff0d24ce4aabfc
Rama main enforce_admins: False
GET catalog-apply HTTP 200: DanielaFernandez21, prevent_self_review=true, can_admins_bypass=false, protected_branches=true, custom_branch_policies=false.
PASS protección de rama y revisores de catalog-apply confirmados
Workflow: Platform CI define check. El job operate depende de guard y apply usa catalog-apply antes de ejecutar en el runner.
GET ejecuciones del workflow Terraform HTTP 200: total_count = 0

Pruebas locales de la guarda:
test_admin_bypass_enabled_or_unverifiable (test_terraform_apply_gate.TerraformGateTest.test_admin_bypass_enabled_or_unverifiable) ... ok
test_environment_missing_or_without_reviewers (test_terraform_apply_gate.TerraformGateTest.test_environment_missing_or_without_reviewers) ... ok
test_protected_main_and_reviewers (test_terraform_apply_gate.TerraformGateTest.test_protected_main_and_reviewers) ... ok
test_self_review_and_open_deployment_branches (test_terraform_apply_gate.TerraformGateTest.test_self_review_and_open_deployment_branches) ... ok
test_unprotected_or_alternative_ref (test_terraform_apply_gate.TerraformGateTest.test_unprotected_or_alternative_ref) ... ok

----------------------------------------------------------------------
Ran 5 tests in 0.001s

OK

La guarda valida la política. GitHub exige la aprobación del entorno antes de asignar el job operate. La barrera se comprobó por configuración y por el YAML del workflow. La API no mostró ejecuciones de este workflow para observar apply en espera o rechazado ni un plan publicado en un PR. No se solicitó apply ni aprobación.
```
