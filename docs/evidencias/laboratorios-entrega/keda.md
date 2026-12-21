> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
2026-11-28 UTC | k3d efímero en GitHub Actions, run 46178310191
python3 -u tests/keda-worker-lab.py
2026-11-28T18:55:34.7987518Z PASS cola vacía inicial: 1 réplicas Ready
2026-11-28T18:55:37.6208803Z PASS 12 mensajes enrutados a reviews.created
2026-11-28T18:55:56.0597197Z PASS cola con mensajes: 3 réplicas Ready
2026-11-28T18:55:56.0687553Z PASS 12 mensajes verificados y drenados por el comprobador
2026-11-28T18:56:23.7034306Z PASS cola drenada: 1 réplicas Ready
2026-11-28T18:56:23.7044739Z PASS KEDA QueueLength 1 → 3 → 1 en k3d; worker de sonda
El despliegue operativo conserva su número de réplicas. Se comprobó que su AMQP_URL apunta al hostname broker.catalog.svc sin imprimir credenciales.
```
