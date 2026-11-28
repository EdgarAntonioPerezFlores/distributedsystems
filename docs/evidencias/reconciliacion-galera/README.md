# Reconciliación y controles de entrega

| Área | Prueba y resultado observado | Estado | Registro |
|---|---|---|---|
| Galera | Git, el recurso MariaDB y el StatefulSet coincidieron. Con `OnDelete`, el operador reconcilió el umbral 18 → 19 → 18. Galera conservó tres réplicas Ready. Los UID, reinicios, PVC y PV quedaron iguales. | PASS | [Registro](reconciliacion.txt). Sin sesión gráfica de terminal. |
| 4.4 | El nuevo control bloquea `apply` antes de asignar el runner administrativo si no puede verificar main protegida, rama de despliegue protegida y revisión independiente en GitHub. Cuatro pruebas cubrieron las condiciones. GitHub no mostró un entorno `catalog-apply` configurado. | PARCIAL | [Pruebas](terraform-guard.txt). No se ejecutó apply. |
| 5.2 | Se obtuvo el commit exacto del PR #3 y se renderizó su overlay prod en un directorio temporal. Web, API y worker apuntaron a la versión 1.0.12. El PR sigue abierto y en borrador. | PARCIAL | [Render](promocion.txt). Sin merge ni despliegue. |
| 7.4 | Docker no expuso la ruta del host K3s como bind mount. Se preparó un runner efímero con K3s de la misma versión para ejecutar kube-bench sin acceso al catálogo. | PARCIAL | Falta la auditoría de los hosts operativos. |
| Entrega | `local-path`, ausencia de API VolumeSnapshot, timer de métricas activo y NodePort detectado sin modificar la red. Quay respondió al servidor Ubuntu. Los tres Galera de Compose estaban detenidos, así que no se lanzó el benchmark. | PARCIAL | [Preflight](preflight.txt). |

El acceso a Quay desde Ubuntu no prueba la descarga desde los agentes ni el arranque offline. El catálogo todavía necesita una copia completa y una restauración verificada de sus PV. El preflight tampoco comprueba la red universitaria.

[Protecciones de entornos de GitHub](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [Referencia de kube-bench](https://github.com/aquasecurity/kube-bench/blob/main/docs/platforms.md)
