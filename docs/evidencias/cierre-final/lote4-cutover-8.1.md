> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== 8.1 ISOLATED GRADUAL CUTOVER LAB (Compose -> K3s) ===
--- Phase weight compose=90 k3s=10 (20 requests) ---
     18 COMPOSE_V1
      2 K3S_V2
--- Phase weight compose=50 k3s=50 (20 requests) ---
     12 COMPOSE_V1
      8 K3S_V2
--- Phase weight compose=1 k3s=100 (20 requests) ---
     20 K3S_V2
```
