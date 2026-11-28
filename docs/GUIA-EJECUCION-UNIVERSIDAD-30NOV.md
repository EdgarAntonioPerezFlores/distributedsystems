# Lunes · encendido y comprobación

1. Enciende la VM `sistemas` y espera a que `systemctl is-active k3s` indique `active`. Enciende la VM `k3s-agent-edgar` y abre la distribución WSL2 existente en la laptop sustituta. Comprueba `systemctl is-active k3s-agent` en ambos agentes. Si una unidad existente sigue inactiva, inicia esa unidad con `sudo systemctl start`.
2. Desde el servidor, con el contexto existente, comprueba:

   ```bash
   kubectl get nodes
   kubectl -n catalog get deploy,pods,pvc
   kubectl -n kube-system get svc traefik
   kubectl -n flux-system get gitrepositories,kustomizations
   ```

   Espera 3 nodos `Ready`, web y API a 3/3, 20 PVC `Bound`, VIP en Traefik y la fuente y reconciliación local de Flux `Ready`. Comprueba también los pods de Galera, MaxScale, MongoDB, Redis, RabbitMQ y el worker.

3. Desde Windows, abre el catálogo con la CA del laboratorio ya confiada. Usa la VIP observada y una copia de la CA pública del laboratorio:

   ```powershell
   $vip = Read-Host 'VIP de Traefik'
   curl.exe -fsS --cacert .\lab-ca.crt --resolve "catalog.lab.test:443:${vip}" https://catalog.lab.test/api/health/deep
   ```

   Comprueba HTTP 200 y salud de SQL, MongoDB y caché. Si la VIP no responde en la red disponible, registra el bloqueo y revisa el [plan de recuperación de red](PLAN-RECUPERACION-PRESENTACION.md).

Mantén activo `catalog-agent-daniela` en la laptop sustituta. Sus siete PVC locales dependen de ese nodo. La demostración usa la instalación existente y se limita a comprobaciones de estado y una consulta de salud.
