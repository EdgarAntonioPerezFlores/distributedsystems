# Reevaluación de entrega · 39 de 49

Se revisaron los criterios pendientes y las evidencias ya obtenidas. Los tres primeros candidatos permitirían avanzar en aislamiento una vez resueltas sus dependencias.

| Requisito | Evidencia conservada | Condición para cerrar |
|---|---|---|
| 1.1 | Cuatro módulos, plan LAN 4/0/0, red real aislada y bootstrap Flux comprobado por separado. | Tres hosts SSH desechables y un destino GitOps de prueba para aplicar y retirar la integración completa. |
| 1.2 | Tres servidores K3s en k3d con etcd, quórum 2/3 y reincorporación 3/3. | Tres VMs separadas para instalar K3s y validar el quórum ante la pérdida de una VM. El entorno principal tiene un servidor y dos agentes. |
| 4.3 | OIDC RS256/JWKS y RBAC de Kubernetes verificados. | Proveedor o registro autorizado que acepte federación desde GitHub Actions. En la ruta AWS prevista faltan el rol federado y el backend de prueba. |
| 7.1 | Pila Wazuh comprobada en Docker y DaemonSets preparados. | K3s aislado con capacidad para la pila y margen de inotify. Verificar manager, indexer, dashboard y agentes en cada nodo. |
| 7.6 | SOPS en laboratorio y pruebas separadas de privilegios mínimos. | Migrar los secretos y las cuentas de las cargas con respaldo y reversión aprobados. |
| 8.1 | Tráfico gradual 90/10, 50/50 y 100 % hacia K3s en laboratorio. | Recuperar con seguridad el Compose histórico y comprobar ambos extremos antes del corte DNS ponderado autorizado. |
| 8.2 | Recuperaciones lógicas verificadas y artefactos físicos parciales. | Copias consistentes verificadas y ensayo de pérdida de nodo con SLO en infraestructura aislada. |

Los siete requisitos conservan su estado Parcial. Se preservaron las evidencias de 7.2, 7.4 y 5.2. La preparación de entrega fue local.
