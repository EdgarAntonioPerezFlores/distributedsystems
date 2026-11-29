# Revisión CIS de K3s v1.33.5+k3s1

El paquete instalado de kube-bench v0.16.0 no incluye el perfil K3s CIS 1.11. Se usó su binario con los YAML oficiales fijados al commit verificado `e278a5915a982f2756026de6e2f9ca77077ef9f9`. Aqua lista ese perfil hasta K3s v1.32 y K3s documenta la autoevaluación 1.11 hasta v1.34. Para v1.33 se contrastaron manualmente los hallazgos con la guía K3s y el estado efectivo. [Perfil oficial](https://github.com/aquasecurity/kube-bench/tree/e278a5915a982f2756026de6e2f9ca77077ef9f9/cfg/k3s-cis-1.11) · [Matriz de Aqua](https://github.com/aquasecurity/kube-bench/blob/main/docs/platforms.md) · [Guía de K3s](https://docs.k3s.io/security/self-assessment-1.11).

Con sudo interactivo en sistemas se ejecutaron **32 controles diferenciales** de los 85 en `master,node`: resultados anteriores distintos de PASS, controles añadidos y controles con cambios en sus pruebas. El informe anterior conserva **57 PASS, 2 FAIL, 10 WARN y 14 INFO**. El informe 1.11 conserva **4 PASS, 3 FAIL, 11 WARN y 14 INFO**. Estos conteos corresponden a alcances distintos. Los JSON y las líneas de arranque se conservaron en privado.

| Control | Evaluación con evidencia |
|---|---|
| 1.1.20 | **PASS** en CIS 1.11. Los 13 certificados públicos observados tienen modo 644. El umbral 600 del informe 1.9 causó el FAIL anterior. Las guías K3s 1.11 y 1.12 admiten 644 o más restrictivo. [K3s 1.11](https://docs.k3s.io/security/self-assessment-1.11#1120-ensure-that-the-kubernetes-pki-certificate-file-permissions-are-set-to-644-or-more-restrictive-automated) · [K3s 1.12](https://docs.k3s.io/security/self-assessment-1.12). |
| 1.2.26 | **No aplica al backend actual.** El arranque de la invocación activa muestra socket Unix y el proceso de K3s tiene abierto `state.db` de SQLite. El API server usa Kine local. El perfil exige encontrar `etcd-cafile` y devuelve FAIL, aunque este backend carece de una conexión TLS hacia etcd que requiera ese archivo. [Guía de K3s 1.11](https://docs.k3s.io/security/self-assessment-1.11). |
| 4.2.4 | **Falso positivo en el servidor.** La salida del propio auditor registra `--read-only-port=0`. Se conserva el FAIL bruto y se documenta la comprobación manual. |
| 1.2.30 | **Desviación real.** Los argumentos de arranque carecen de `--service-account-extend-token-expiration=false`. Kubernetes v1.33 usa `true` por defecto. La comprobación fue de argumentos; no se emitieron ni se inspeccionaron tokens. [Referencia de Kubernetes v1.33](https://v1-33.docs.kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/). |

## WARN revisados

| Controles | Estado efectivo y alcance |
|---|---|
| 1.2.3 | El plugin DenyServiceExternalIPs no está declarado. Se contaron cero Services con `spec.externalIPs`. Falta definir cómo se impedirían altas futuras. |
| 1.2.9 y 1.2.11 | EventRateLimit y AlwaysPullImages no están en la lista explícita de plugins. Requieren decisión de política y pruebas de capacidad y operación sin Internet. |
| 1.2.17–1.2.19 | Hay ruta de auditoría y límites explícitos de 3 copias y 50 MB. La edad máxima no está declarada. Falta justificar la retención para el volumen real de eventos. |
| 1.2.20 y 1.3.1 | Los argumentos de arranque no declaran `request-timeout` ni `terminated-pod-gc-threshold`. Falta validar que los valores por defecto sean adecuados para la carga. |
| 4.2.12 | `configz` no mostró lista explícita TLS en ninguno de los tres kubelets. La lectura no acredita todos los cifrados negociables. |
| 4.2.13 | **Desviación real:** `podPidsLimit=-1` en los tres nodos. No se aplica un límite de PID por pod en kubelet. |
| 4.2.14 | **Desviación real:** `seccompDefault=false` en los tres nodos. Falta cobertura por defecto. Los perfiles declarados por cargas concretas se evalúan por separado. |

## Requisitos pendientes

En `catalog`, PSA sigue en `enforce=baseline` con `audit=restricted` y `warn=restricted`. Las excepciones documentadas en los operadores deben resolverse antes de exigir `restricted`. Quedan pendientes la política de tokens, límites PID dimensionados, seccomp por defecto, los WARN de política y completar la auditoría compatible de los agentes. Las comprobaciones de esta sesión fueron de lectura.

Como seguimiento de 7.6, en `catalog` hay 22 pods Running y 10 declaran un volumen con token proyectado. Web, API y worker suman 7 pods Running y ninguno declara ese volumen. La comprobación leyó metadatos de pod. El alcance de las cuentas de los operadores y la transición de cuentas de base de datos siguen pendientes.

Se observaron tres nodos Ready y 21/21 PVC Bound. Los requisitos 7.4 y 7.6 siguen Parcial.
