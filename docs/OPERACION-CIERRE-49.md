# Cierre seguro del plan de migración (49 requisitos)

La fuente canónica del estado es [estado-plan/README.md](estado-plan/README.md),
contrastada con las casillas de [PLATFORM-MIGRATION-PLAN.md](../PLATFORM-MIGRATION-PLAN.md).
Las etiquetas **Realizado** solo se aplican con ejecución y evidencia verificable.
No se dan por realizadas pruebas de la universidad con evidencias de la red de casa.

## Procedimiento de operación

Reutilizar los scripts existentes, revisar solamente los archivos relevantes y no
repetir ensayos que ya tengan evidencia vigente. Ejecutar y documentar lotes
pequeños, con salidas resumidas y los registros íntegros en el área privada de
evidencias. Si un requisito se bloquea, registrar la causa y continuar.

Trabajar en el checkout K3s actual; **no mezclar** el repositorio histórico
`/home/ed/distributedsystems`. Antes de escribir: revisar `git status`, HEAD y
comparación con `origin/main`, sin sobrescribir cambios locales. No duplicar
trabajos ya publicados en GitHub.

**PROTECCIÓN:** 20 PVC en tres nodos (7/7/6), con almacenamiento `local-path`.
No borrar PV/PVC, no restablecer WSL, no hacer `docker compose down -v`, no escalar
bases a cero, no desactivar quórum, no detener ni reiniciar nodos, no aplicar
Terraform al clúster operativo y no modificar credenciales productivas. No ejecutar pruebas de caída
de nodo ni apagado completo sin copias **restauradas y comprobadas**, control de
las consolas de VirtualBox y ventana de recuperación. El lunes debe quedar solo
encender y comprobar, sin implementar soluciones nuevas.

## Lotes para completar lo verificable en Ubuntu

| Orden | Casillas | Trabajo y prueba mínima exigida |
|---|---|---|
| 1 | 2.5 | Matriz completa de NetworkPolicies en entorno aislado o sondas temporales no disruptivas. Registrar flujos permitidos/rechazados, DNS e ingress, sin imponer default-deny a ciegas. |
| 2 | 6.2, 6.3 | Una escritura de reseña autorizada e idempotente con `traceparent`, correlación real navegador → ingreso → API → AMQP → worker → MongoDB y recepción OTLP/Tempo/Loki/Mimir. No asumir spans por separado como traza única. |
| 3 | 6.4 | Verificar métricas y paneles de caché, Galera y saturación; adicionar solo consultas con series reales. Conservar capturas y consultas verificadas. |
| 4 | 7.4, 7.6 | Inventario de namespaces, PSA, seccomp, RBAC, root FS y permisos de usuarios; CIS/kube-bench sin aplicar cambios incompatibles. Gestión de secretos solo con datos ficticios en laboratorio. |
| 5 | 5.3, 5.6, 5.7 | **PASS aislados**: ImageRepository/ImagePolicy/ImageUpdateAutomation (commit Git temporal), SOPS/age y GitHub status. No promover imágenes ni migrar secretos reales al catálogo principal sin una validación separada. |
| 6 | 7.8 | **PASS aislado:** la política Kyverno real permitió imagen GHCR firmada y rechazó referencia no verificable en K3s desechable. Dependabot está configurado; revisar PR reales cuando se generen. No instalar Kyverno en el catálogo operativo sin revisar capacidad y ventana. |
| 7 | 6.1 | Comprobar qué cargas LGTM son gestionadas por Helm/Flux y su persistencia; no confundir manifiesto directo con gestión GitOps. |
| 8 | 8.2 | Inventariar y respaldar/restituir los PV en un destino recuperable; probar acceso al hipervisor; solo entonces planear pérdida de nodo y arranque integral. |
| 9 | 1.1, 1.3, 4.3, 4.4 | Validar Terraform/CI sin aplicar al clúster operativo. El bootstrap Flux via Terraform ya tiene PASS en K3s efímero. El locking remoto se comprobó con un endpoint S3 emulado. OIDC y la protección de entornos siguen requiriendo cuenta, rol y runner reales. |
| 10 | 1.2, 7.1, 7.2, 7.3, 8.1 | Tres servidores independientes, Wazuh completo en K3s y corte gradual DNS requieren capacidad/infraestructura y una ventana aislada. No declarar PASS por una simulación de un solo host. |
| Escalado y CI local | 3.5, 4.5 | KEDA pasó con RabbitMQ de laboratorio. Jenkins ejecutó el job de validación local. [Evidencias](evidencias/laboratorios-entrega/README.md). |

## Comprobación inicial y final (solo lectura)

```bash
export KUBECONFIG="$HOME/.kube/catalog-dev"
git status --short --branch
git rev-parse HEAD
kubectl get nodes -o wide
kubectl get pvc -A
kubectl -n catalog get deploy,statefulset,pods
kubectl get pv -o json | python3 scripts/k3s-pv-inventory.py
python3 scripts/k3s-offline-audit.py
bash scripts/k3s-arranque-verificacion.sh
```

La auditoría offline no certifica el arranque sin Internet. Las verificaciones del
sistema de archivos y el acceso a las VM siguen pendientes hasta ejecutar sus
pruebas reales. Conservar las evidencias privadas fuera de Git si contienen
claves, datos personales o rutas locales.

## Criterio de cierre

Antes de actualizar un `[ ]` a `[x]`, documentar: comando, entorno real,
resultado/fecha de la prueba, archivo de evidencia y restricciones. El
conteo de las casillas debe coincidir con `docs/estado-plan/README.md`
mediante `python3 scripts/check-plan-integrity.py`. No publicar credenciales
ni inventar resultados de HA, offline, red universitaria o restauración.
