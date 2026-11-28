# Sistemas Distribuidos K3s

Migramos el catálogo de Docker Compose a un clúster K3s de tres nodos con acceso HTTPS y almacenamiento persistente. Desplegamos el catálogo con Helm y Kustomize y usamos FluxCD para una demostración GitOps aislada. El repositorio incluye los perfiles de Terraform y conserva el laboratorio original de Compose.

| Nodo | Entorno | Rol |
|---|---|---|
| `catalog-server-1` | VM Ubuntu `sistemas` | Único servidor K3s |
| `k3s-agent-edgar` | VM Ubuntu | Agente |
| `catalog-agent-daniela` | WSL2 en la laptop nueva de Edgar, usada como sustituta | Agente temporal activo con 7 PVC locales |

Al cierre comprobamos **3/3 nodos Ready**, **6/6 rutas entre nodos**, **3/3 réplicas de web y de API** y **20 PVC Bound**. También verificamos el ingreso con TLS, FluxCD con Git local, Galera, MongoDB, Redis, RabbitMQ y los respaldos. Pasaron **5 de 6 pruebas de resiliencia**. La caída de un nodo completo sigue **PENDIENTE** y el plano de control depende de un solo servidor.

Probamos los tres nodos en la red de casa. La laptop nueva de Edgar sustituyó a la de Daniela y sirvió como cliente Windows. En la primera prueba de rendimiento recibimos 29 de 30 respuestas correctas y un HTTP 503. Las dos repeticiones dieron 30/30.

- [Guía breve de encendido y verificación para el lunes](docs/GUIA-EJECUCION-UNIVERSIDAD-30NOV.md)
- [Casillas del profesor: qué se hizo y por qué faltan los demás requisitos](docs/estado-plan/README.md)
- [Cumplimiento detallado del plan y motivos de los pendientes](docs/CUMPLIMIENTO-PLATFORM-MIGRATION-PLAN.md)
- [Arquitectura](docs/ARQUITECTURA.md) e [implementación](docs/AVANCES-IMPLEMENTACION-K3S.md)
- [Demostración GitOps](docs/GITOPS-FLUXCD.md)
- [Resultados](docs/RESULTADOS.md), [matriz K3s](docs/MATRIZ-PRUEBAS-PRESENCIALES.md) e [índice de evidencias](docs/evidencias/README.md)
- [Entrega histórica de Docker Compose](docs/ENTREGA.md)
