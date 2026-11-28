# Sistemas Distribuidos K3s

Catálogo distribuido con tres nodos K3s, acceso HTTPS y almacenamiento persistente. La implementación usa Helm y Kustomize para el despliegue directo y FluxCD para una demostración GitOps aislada. El repositorio incluye los perfiles de infraestructura en Terraform y conserva el laboratorio anterior de Docker Compose.

| Nodo | Entorno | Rol |
|---|---|---|
| `catalog-server-1` | VM Ubuntu `sistemas` | Único servidor K3s |
| `k3s-agent-edgar` | VM Ubuntu | Agente |
| `catalog-agent-daniela` | WSL2 en la laptop nueva de Edgar, usada como sustituta | Agente temporal activo con 7 PVC locales |

La sesión de cierre registró **3/3 nodos Ready**, **6/6 rutas de malla**, **web y API con 3/3 réplicas cada una** y **20 PVC Bound**. El ingreso, TLS, FluxCD, Galera, MongoDB, Redis, RabbitMQ y respaldos pasaron. La resiliencia de servicios pasó **5 de 6** escenarios y la caída de un nodo completo sigue **PENDIENTE**. El plano de control tiene un solo servidor.

Las pruebas de tres nodos se realizaron en casa, en la LAN doméstica. La laptop nueva de Edgar sustituyó a la de Daniela y sirvió como cliente Windows. En rendimiento se observaron 29/30 respuestas correctas con un HTTP 503 y dos repeticiones de 30/30.

- [Guía breve de encendido y verificación para el lunes](docs/GUIA-EJECUCION-UNIVERSIDAD-30NOV.md)
- [Cumplimiento detallado del plan y motivos de los pendientes](docs/CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md)
- [Arquitectura](docs/ARQUITECTURA.md) e [implementación](docs/AVANCES-IMPLEMENTACION-K3S.md)
- [Demostración GitOps](docs/GITOPS-FLUXCD.md)
- [Resultados](docs/RESULTADOS.md), [matriz K3s](docs/MATRIZ-PRUEBAS-PRESENCIALES.md) e [índice de evidencias](docs/evidencias/README.md)
- [Entrega histórica de Docker Compose](docs/ENTREGA.md)
