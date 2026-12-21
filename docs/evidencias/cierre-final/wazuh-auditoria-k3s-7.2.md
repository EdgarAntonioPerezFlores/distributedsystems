> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29
API server K3s aislado y manager Wazuh 4.14.11 aislado.
Se exportó una proyección del evento de auditoría Metadata que conserva el ID, el recurso y el resultado.
Kubernetes audit: oidc:writer patch configmap/catalog HTTP 200
Kubernetes audit ID exported: c5149d67-9f5f-450e-aab4-283ef6254d07
Wazuh rule 100102 ingested Kubernetes audit ID: c5149d67-9f5f-450e-aab4-283ef6254d07


Preparación de recolección automática, prueba local:
El manifiesto previo exigía en todos los nodos los archivos de auditoría del
API server. Se separaron los DaemonSets para servidores y agentes de K3s.
Solo los servidores montan el log y la configuración de auditoría en solo lectura.

PASS: kubectl kustomize renderizó dos DaemonSets. Se verificaron las cuatro
combinaciones de etiquetas control-plane y master, con una sola plantilla
asignada por combinación en Linux y sin montajes de auditoría en agentes.
PASS: bash -n y configuración del agente con archivos temporales. Dos arranques
de la configuración no duplicaron las entradas y el perfil de agente omitió
las rutas de auditoría del servidor.

El manifiesto y el script se validaron localmente. Quedan pendientes compilar
y desplegar la imagen revisada en K3s aislado, comprobar envío automático,
logs de contenedores, actualización del feed y resultados CVE. 7.2 sigue Parcial.
```
