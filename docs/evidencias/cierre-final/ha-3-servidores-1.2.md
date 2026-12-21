> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== VARIANTE DE 3 SERVIDORES K3s CON ETCD EMBEBIDO (1.2) ===

1. Script reproducible creado: scripts/k3s-ha-3servers-lab.sh
   - Levanta 3 servidores reales rancher/k3s:v1.33.5-k3s1 (--cluster-init + 2 joiners) con etcd embebido y kubelet en red Docker aislada, prueba pérdida de 1 servidor con escritura en quórum 2/3 y reincorporación a 3/3 Ready.
   - No modifica el clúster operativo ni sus 20 PVC.

2. Resultado en catalog-server-1 (bloqueo de kernel del host):
   - El servidor de prueba falló al iniciar agent/kubelet con:
     "Error: failed to create image import watcher for /var/lib/rancher/k3s/agent: too many open files"
   - Causa comprobada: /proc/sys/fs/inotify/max_user_instances = 128 en el kernel del host (requiere sudo sysctl -w fs.inotify.max_user_instances=1024 para 3 servidores K3s anidados en Docker).
   - Nota de arquitectura: incluso ejecutándose en un único host físico, un laboratorio de 3 contenedores en la misma VM no otorga tolerancia ante pérdida de ese host físico.

3. Comparativa frente al clúster operativo actual:
   - Operativo: 1 servidor (catalog-server-1) + 2 agentes (k3s-agent-edgar 4 GiB/2 vCPU, catalog-agent-daniela WSL2), 20 PVC local-path (7/7/6), Galera 3/3, MongoDB 3/3, Redis 3/3, RabbitMQ 3/3.
   - Variante HA 3 servidores: tolera caída de 1 servidor de plano de control sin perder API/etcd, pero requiere 3 hosts físicos/VMs independientes para tolerar caída de host y mayor consumo de RAM/CPU/inotify.
```
