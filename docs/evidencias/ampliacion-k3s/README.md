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

## GitHub y FluxCD

La fuente GitRepository/catalog-github-repo usa origin/main. Su Kustomization despliega una web aislada en catalog-gitops-github. La primera descarga tuvo un error DNS transitorio; Flux reintentó y descargó el commit 17d1c5f. La web respondió github-v1. El commit d94c6bf cambió la página a github-v2 y Flux la desplegó automáticamente. El rollback se publicó con git revert en 76eb4ee. La fuente Git local original conserva sus recursos y namespace.

[Respuesta v1](gitops-v1.txt) y [respuesta v2](gitops-v2.txt). El [rollback](gitops-rollback.txt) volvió a servir github-v1. **REALIZADO** para la actualización y reversión del demo desde GitHub. La promoción del catálogo y la automatización de imágenes siguen pendientes.
