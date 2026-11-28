# Auditoría previa de imágenes para arranque sin Internet

Esta auditoría **solo lee** los objetos Node y Pod del clúster. No crea pods, no descarga
imágenes, no accede a secretos, no reinicia servicios y no escribe datos persistentes.

Desde la máquina con `kubectl` configurado:

```bash
export KUBECONFIG="$HOME/.kube/catalog-dev"
python3 scripts/k3s-offline-audit.py
python3 scripts/k3s-offline-audit.py --all-nodes
```

`--all-nodes` es una revisión **conservadora**: pregunta por todas las imágenes de
los pods actuales en cada nodo, aunque no todos esos pods vayan a programarse allí.
Así ayuda a encontrar riesgos si se reubican cargas.

Para analizar una exportación existente **sin conectar a Kubernetes**:

```bash
kubectl get nodes -o json > nodes.json
kubectl get pods -A -o json > pods.json
python3 scripts/k3s-offline-audit.py --nodes-json nodes.json --pods-json pods.json
```

No publiques esos JSON sin revisarlos; los objetos pueden revelar nombres o
configuración interna. Los archivos son privados y se deben conservar fuera de Git.

## Cómo interpretar los resultados

- `PULL_ALWAYS`: el contenedor puede consultar un registro cuando se recrea.
- `NO_REPORTADA_EN_CACHE`: esa referencia no figura en `Node.status.images`,
  **no prueba** que falte en containerd; Kubernetes puede truncar el listado.
- `NO_READY`, `POD_SIN_NODO` y `NODO_NO_ENCONTRADO`: requieren diagnóstico.
- Exit 0 = sin alertas en el inventario visible; **no es un PASS de arranque offline**.
- Exit 1 = alguna alerta de revisión; exit 2 = error de consulta/entrada.

Para corroborar imágenes, revisar **en cada nodo** el inventario de containerd
(`sudo k3s ctr -n k8s.io images list`; en un agente, puede usarse
`sudo k3s-agent ctr -n k8s.io images list` solo si la instalación lo admite).
Comprobar digests, arquitecturas y `imagePullPolicy`. El script existente
`scripts/k3s-precargar-imagenes.sh estado` sirve como inventario adicional.

La precarga con Internet, la restauración y las pruebas de un apagado completo
requieren una ventana segura, respaldos recuperables y acceso al hipervisor.
**Hasta ejecutar una prueba real sin Internet, este requisito sigue pendiente.**

Para preparar la contingencia, comprobar desde cada consola `sudo k3s crictl images`
y el espacio libre con `df -h /var/lib/rancher/k3s`. Registrar los digests y
verificar que el destino tenga espacio antes de exportar o importar archivos de
imágenes. Conservar el archivo y su SHA-256 fuera de Git. La importación
precarga capas sin cambiar manifiestos ni políticas de descarga.

MongoDB conserva diez referencias a Quay con `Always`. Ensayar primero en un
clúster aislado un registro local con los mismos digests o una política compatible
con imágenes precargadas. Volver al manifiesto original si falla el ensayo.
Para la presentación, conservar acceso a Quay si se necesita recrear un pod y
evitar una prueba de desconexión en el catálogo. [Última comprobación](evidencias/preflight-lunes/README.md).
