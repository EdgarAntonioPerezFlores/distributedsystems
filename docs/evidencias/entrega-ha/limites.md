> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Primer laboratorio con kubelet: containerd no pudo crear un monitor CNI (fsnotify: too many open files). El límite fs.inotify.max_user_instances del host permaneció en 128. El cambio temporal requería autenticación interactiva de sudo.
Laboratorio sin kubelet: el iniciador de k3d esperaba el mensaje de containerd, que este modo no produce. Los dos servidores adicionales se iniciaron directamente y se consultaron sus API con el kubeconfig del laboratorio.
Caída del servidor aislado: una solicitud de creación de ConfigMap agotó el plazo de 3 segundos al esperar cabeceras HTTP. El reintento creó el objeto con el servidor aislado aún detenido.
```
