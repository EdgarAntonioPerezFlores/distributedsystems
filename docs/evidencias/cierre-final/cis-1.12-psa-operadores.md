# CIS 1.12 y admisión Restricted de operadores

Para K3s v1.33.5 se usó la referencia oficial de 1.12. Se conservaron los resultados efectivos ya comprobados en [CIS 1.11](cis-k3s-1.11.md): certificados públicos 644, Kine/SQLite por Unix y puerto de solo lectura 0 en el servidor. Esta revisión cubre controles seleccionados y un ensayo de admisión. [Autoevaluación K3s CIS 1.12](https://docs.k3s.io/security/self-assessment-1.12).

## Auditoría de solo lectura

| Control | Evidencia |
|---|---|
| 1.2.30 y 5.1.6, tokens | El arranque del API server conservado en CIS 1.11 carece del flag que desactiva la extensión de tokens. En los pods Running de catalog, los metadatos declararon tres solicitudes de 3600 s y siete de 3607 s. La vigencia de los JWT queda fuera del alcance. No se emitieron ni leyeron tokens. [Flags de Kubernetes v1.33](https://v1-33.docs.kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/). |
| 4.2.13 y 4.2.14, PID y seccomp | Los dos agentes accesibles por el API de kubelet devolvieron `podPidsLimit=-1` y `seccompDefault=false`, iguales a la evaluación anterior. No hay límite PID por pod ni perfil seccomp por defecto en esos kubelets. |
| Alcance de agentes | `configz` reportó `cgroupDriver=systemd` en Daniela y Edgar. `rotateCertificates` y `serverTLSBootstrap` no aparecieron en la respuesta. Se conserva la auditoría anterior de autorización Webhook y autenticación anónima desactivada. Queda pendiente la auditoría de archivos y flags en los hosts agente. |

## Pod Security Admission de operadores

Se levantó un K3s v1.33.5 efímero, sin agentes, montajes del host ni puertos publicados. Se evaluaron formas de pods Running de los controladores y de sus cargas reales. Se conservaron campos de seguridad, volúmenes y contextos de contenedores e init containers. Se quitaron datos de aplicación y se usó la cuenta local del laboratorio. Las solicitudes fueron `--dry-run=server` en namespaces del laboratorio con `enforce-version=v1.33`. El control negativo privilegiado fue rechazado y el control sin restricciones se admitió en las 19 formas. La prueba cubre admisión PodSecurity, sin iniciar operadores, pods de datos ni PVC. [Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/).

| Familia | Admitidos Restricted | Rechazados Restricted | Barreras observadas |
|---|---:|---:|---|
| Redis | 3 | 0 | — |
| Controlador MariaDB | 0 | 3 | Escalada, non-root, seccomp y capabilities |
| Controlador MongoDB | 0 | 1 | Escalada, seccomp y capabilities |
| Controlador RabbitMQ | 0 | 1 | Escalada, non-root, seccomp y capabilities |
| Galera | 0 | 3 | Escalada, seccomp y capabilities |
| MongoDB | 0 | 3 | Seccomp y capabilities |
| RabbitMQ | 0 | 3 | Escalada, non-root, seccomp y capabilities |
| MaxScale | 0 | 2 | Escalada, seccomp y capabilities |

**Total: 3 admitidos y 16 rechazados.** Se preservó `enforce=baseline` en producción. Faltan remediar o justificar excepciones de los operadores, comprobar su ejecución aislada con los ajustes y cerrar los controles efectivos de PID, seccomp y tokens. El requisito 7.4 sigue Parcial.

## Prueba protegida Terraform 4.4

Se reforzó la sonda local para ejecutar la guarda de `catalog-apply` antes del plan aislado. Se comprobó el orden, los permisos de lectura del plan y que el job de revisión conserva `permissions: {}` por defecto y ejecuta únicamente `echo`. Se reutilizó el plan local anterior de 1 alta, 0 cambios y 0 bajas. La sonda también prepara un plan aislado en el PR y lo deja en el resumen del job. El job de revisión permanece exclusivo de main protegida mediante ejecución manual. La espera de revisión del entorno queda pendiente hasta incorporar la sonda. No se despachó ningún apply.

El laboratorio quedó retirado. La comprobación final confirmó ARRANQUE OK, 3 Ready, Galera 3 Primary Synced, RabbitMQ, HTTPS VIP y 21/21 PVC Bound.


## Ajustes de admisión probados en K3s efímero

El modo `--candidate` de [la prueba de operadores](../../../scripts/k3s-psa-operators-lab.sh) prepara las muestras con `RuntimeDefault` donde falta perfil, `allowPrivilegeEscalation: false`, `runAsNonRoot: true` y `capabilities.drop: [ALL]` o equivalente. Conserva los UID, las capacidades añadidas y los tipos de volumen. El alcance de los ajustes es solo la muestra en memoria. El laboratorio usa una cuenta efímera sin automontaje de token y se retira al terminar.

El primer arranque encontró la cuenta `default` aún sin crear en el namespace efímero. Se corrigió creando de forma explícita la cuenta de la prueba. Con K3s v1.33.5 y PSA `restricted`, el dry-run admitió **19/19** muestras corregidas: Galera 3, MongoDB 3, Redis 3, RabbitMQ 3, MaxScale 2 y cinco muestras de controladores. El ensayo base de 3/19 se conserva.

Faltan las pruebas de arranque y operación de cada carga con su UID, la raíz de solo lectura y permisos mínimos. Siguen pendientes los ajustes efectivos de PID, seccomp y tokens. Se mantuvieron intactos Galera, los PVC y la configuración productiva. **7.4 queda Parcial.**
