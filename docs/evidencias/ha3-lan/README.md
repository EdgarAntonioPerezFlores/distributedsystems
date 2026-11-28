# Variante de 3 servidores: evidencias y limites

- [Ejecución exitosa en GitHub Actions (run 46201670927)](https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/46201670927)
- [Workflow con tres servidores K3s y prueba 2/3](../../../.github/workflows/k3s-ha3-lab.yml)
- [Validador de servidores reales](../../../tests/lan-k3s/verificar-servidores-ha.py)
- [Registro y comparativa de arquitectura HA](../../evidencias/cierre-final/ha-3-servidores-1.2.txt)

**Aun no existe una prueba ejecutada en tres VM de la LAN local.**
Tras una ejecucion exitosa del workflow, el artefacto de GitHub Actions
incluira logs autenticos, no capturas fabricadas. Las capturas de la LAN
se agregaran solo al realizar pruebas reales con esos equipos.
