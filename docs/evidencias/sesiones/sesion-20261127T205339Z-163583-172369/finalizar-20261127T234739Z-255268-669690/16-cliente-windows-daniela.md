> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Pruebas HTTPS desde Windows PowerShell (Probar-Catalogo.ps1)
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:49:12Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: resumen.txt + mediciones.csv en docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690

=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/api-2efdd3aaa46749c798bcdc63c6b16dcf/resumen.txt ===
HTTP correctas=3 fallidas=0 p95_ms=261.362 fallos_totales=0 CSV=mediciones.csv
=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/frontend-47fa9c010de14d819112fd018b3275eb/resumen.txt ===
HTTP correctas=1 fallidas=0 p95_ms=36.525 fallos_totales=0 CSV=mediciones.csv
=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/frontend-c27c211a42ce4075ba894e437a5d358f/resumen.txt ===
HTTP correctas=1 fallidas=0 p95_ms=41.261 fallos_totales=0 CSV=mediciones.csv
=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/rendimiento-166e3a0f4fb146349bf17e3e4e576b4b/resumen.txt ===
HTTP correctas=29 fallidas=1 p95_ms=157.998 fallos_totales=1 CSV=mediciones.csv
=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/rendimiento-d2f273ad0d6c4e5d865327deaee9a19b/resumen.txt ===
HTTP correctas=30 fallidas=0 p95_ms=256.678 fallos_totales=0 CSV=mediciones.csv
=== docs/evidencias/sesiones/sesion-20261127T205339Z-163583-172369/windows-daniela-20261127T234739Z-255268-669690/rendimiento-ea77a5ae9cce47248f41ecdfa04b62b0/resumen.txt ===
HTTP correctas=30 fallidas=0 p95_ms=174.78 fallos_totales=0 CSV=mediciones.csv
PASS: Último ensayo de frontend/API/rendimiento aprobado; 6 corridas registradas; 1 corrida(s) anterior(es) con fallos conservadas como evidencia
```
