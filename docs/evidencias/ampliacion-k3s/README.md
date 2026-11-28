# Ampliación de requisitos

## Preparación y Terraform

Lectura del clúster realizada el 28 de noviembre de 2026 a las 02:24 UTC. Tres nodos Ready y 20 PVC Bound en catalog. Los dos juegos de respaldos locales pasaron SHA-256 y las copias SQL y MongoDB pasaron gzip.

| Nodo | CPU usada | RAM usada | RAM disponible observada |
|---|---:|---:|---:|
| catalog-server-1 | 1310m | 6129Mi | 10 GiB según free |
| k3s-agent-edgar | 263m | 1036Mi | 649007104 bytes según kubelet |
| catalog-agent-daniela | 196m | 2081Mi | 5753106432 bytes según kubelet |

El agente Edgar tiene 3081048064 bytes disponibles en su sistema de archivos. WSL informa capacidad virtual del VHDX, que requiere cotejo con el disco físico de Windows antes de asignar nuevos volúmenes.

Ambas configuraciones pasaron terraform validate, con salida Success! The configuration is valid.

- terraform -chdir=infra/terraform-lan validate
- terraform -chdir=infra/terraform validate

**Fase A — PARCIAL.** Los perfiles se validan con el hardware actual. El perfil LAN instala un servidor y dos agentes. El perfil de tres servidores exige tres destinos Linux con recursos suficientes y una migración del plano de control autorizada. El backend S3 y su bloqueo necesitan un destino y credenciales operativas. Los recursos y el estado actuales se preservaron.
