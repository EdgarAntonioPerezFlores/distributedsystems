# Recuperación y cambio de red

Las comprobaciones habituales están en la [guía del lunes](GUIA-EJECUCION-UNIVERSIDAD-30NOV.md). Los procedimientos de recuperación que cambian el clúster requieren autorización.


**Universidad del Caribe · Sistemas Distribuidos**
**Propósito:** Guía de respuesta rápida ante reinicios completos de máquinas virtuales/laptops, cambio de subred LAN (casa → universidad), bloqueo de MetalLB L2 o pérdida de quórum tras apagado simultáneo. **Ningún procedimiento borra PVCs ni datos.**

---

## 1. Verificación Inmediata al Encender (`Solo Lectura`)

Después de encender primero `sistemas` (`catalog-server-1`), luego `k3s-agent-edgar` y WSL2 en la laptop sustituta (`catalog-agent-daniela`), ejecutar en `sistemas`:

```bash
export KUBECONFIG="$HOME/.kube/catalog-dev"
bash scripts/k3s-arranque-verificacion.sh
```

Si la tabla final imprime **`ARRANQUE: OK`**, el clúster está listo para presentar sin tocar nada. Si reporta `FAIL` o usa la contingencia NodePort, comprueba desde Windows antes de cambiar la configuración.

---

## 2. Cambio de Red (Casa → Universidad del Caribe) sin Reinstalar K3s

Si el script indica `FAIL IP del servidor`, ejecuta primero `bash scripts/k3s-actualizar-ip-lan.sh detectar` desde el servidor. Compara su `InternalIP` con la IPv4 de la interfaz activa. Si solo falla la VIP, prueba primero NodePort desde Windows.

Si la IP del servidor cambió y los tres equipos siguen siendo alcanzables entre sí, ensaya los comandos `server`, `agent`, `kubeconfig` y `vip` de abajo **sin** `--confirmar`. Así puedes revisar las direcciones propuestas sin escribir archivos. Los pasos siguientes cambian configuración y reinician servicios. Requieren respaldos recuperables, acceso comprobado a las consolas y autorización.

1. **Obtener las nuevas IPv4 entregadas por DHCP:**
   - En `sistemas` (`catalog-server-1`): `ip -4 -brief addr show dev enp0s9`
   - En `k3s-agent-edgar`: `ip -4 -brief addr show dev enp0s8`
   - En el entorno WSL2 de la laptop sustituta (`catalog-agent-daniela`): `ip -4 -brief addr show dev eth0` (con `networkingMode=mirrored`).
2. **Actualizar el servidor y su `kubeconfig`:**
   ```bash
   sudo bash scripts/k3s-actualizar-ip-lan.sh server enp0s9 catalog-server-1 --confirmar
   sudo systemctl restart k3s
   export KUBECONFIG="$HOME/.kube/catalog-dev"
   bash scripts/k3s-actualizar-ip-lan.sh kubeconfig <NUEVA_IP_SERVIDOR> default --confirmar
   ```
3. **Actualizar cada agente:**
   - En `k3s-agent-edgar`:
     ```bash
     sudo bash scripts/k3s-actualizar-ip-lan.sh agent enp0s8 <NUEVA_IP_SERVIDOR> k3s-agent-edgar --confirmar
     sudo systemctl restart k3s-agent
     ```
   - En `catalog-agent-daniela` (WSL2):
     ```bash
     sudo bash scripts/k3s-actualizar-ip-lan.sh agent <IFACE_WSL2> <NUEVA_IP_SERVIDOR> catalog-agent-daniela --confirmar
     sudo systemctl restart k3s-agent
     ```
4. **Actualizar la VIP de MetalLB:**
   ```bash
   bash scripts/k3s-actualizar-ip-lan.sh vip <NUEVA_LAB_VIP> <CIDR_SUBRED_LAN> --confirmar
   ```
   *(Los certificados TLS `lab-ca`, `catalog-tls` y `catalog-demo-tls` están emitidos para el DNS `catalog.lab.test` y siguen siendo válidos sin reemitirse).*

---

## 3. Contingencia cuando la VIP no responde

Si la VIP falla y NodePort responde, usa la IP real de `catalog-server-1` y el puerto informado por el script. Los ejemplos usan el puerto `32711` de la LAN probada. Si Windows tampoco alcanza NodePort, comprueba ruta, aislamiento de clientes y firewall desde ese equipo antes de cambiar K3s.
- **Desde Ubuntu:**
  ```bash
  curl -sS -D - --cacert /tmp/lab-ca.crt --resolve "catalog.lab.test:32711:<IP_SERVIDOR>" https://catalog.lab.test:32711/api/health/deep
  ```
- **Desde Windows 11 en la laptop sustituta (`Probar-Catalogo.ps1`):**
  ```powershell
  .\scripts\windows\Probar-Catalogo.ps1 -Prueba api -Direccion "<IP_SERVIDOR>" -Puerto 32711 -Certificado .\lab-ca.crt
  ```

---

## 4. Recuperación de Persistencia y Quórum Tras Apagado Completo de los 3 Nodos

El arranque desde un apagado completo sigue pendiente de ensayo. Los volúmenes `local-path` persisten en el disco del nodo donde fueron creados (`catalog-server-1`, `k3s-agent-edgar`, `catalog-agent-daniela`). Al reencender los 3 nodos:

1. **Verificar vinculación de PVCs (jamás borrarlos):**
   ```bash
   kubectl -n catalog get pvc,pv
   ```
   Todos los PVCs (`storage-galera-0..2`, `data-volume-reviews-0..2`, `redis-data-cache-node-0..2`, `persistence-broker-server-0..2`) deben estar en `Bound`.
2. **MongoDB ReplicaSet, Redis Sentinel y RabbitMQ:** Comprueba el quórum de cada servicio por separado después del arranque. Haber recuperado dos nodos `Ready` no confirma que las réplicas con datos estén listas.
3. **MariaDB Galera (`wsrep_cluster_size`):**
   - `mariadb-operator v0.38.1` incluye recuperación automática de clúster Galera cuando `spec.galera.enabled: true`.
   - Si tras un apagado brusco de las 3 máquinas `galera-0..2` no forman quórum después de 3 minutos, inspeccionar el estado del recurso sin borrar PVCs:
     ```bash
     kubectl -n catalog describe mariadb galera | tail -n 35
     kubectl -n operators logs deploy/mariadb-operator --tail=50
     ```
   - Si el operador aguarda confirmación de recuperación tras caída total, habilitar la recuperación controlada declarativa del operador (`spec.galera.recovery.enabled: true`) sin eliminar ningún `PersistentVolumeClaim`:
     ```bash
     kubectl -n catalog patch mariadb galera --type=merge -p '{"spec":{"galera":{"recovery":{"enabled":true}}}}'
     kubectl -n catalog wait --for=condition=Ready mariadb/galera --timeout=600s
     ```

---

## 5. Operación sin conexión a Internet

1. **Aplicación (`catalog-api` y `catalog-web`):**
   - Usar el overlay local `deploy/overlays/lab-local` (por defecto en `scripts/k3s-bloque11.sh`), cuyas imágenes `catalog-api:local-verify` y `catalog-web:local-verify` se importan directamente con `scripts/k3s-importar-imagenes-locales.sh` sin consultar registros externos.
2. **Chart de Redis HA + Sentinel:**
   - Almacenado localmente en `~/.cache/catalog-charts/redis-20.13.4.tgz`; `scripts/k3s-bloque11.sh` lo utiliza automáticamente si el archivo existe.
3. **Imágenes de bases de datos y operadores en los 3 nodos:**
   - Consultar el inventario con `bash scripts/k3s-precargar-imagenes.sh estado`. Si la recuperación requiere imágenes ausentes, precargarlas con Internet desde una fuente verificada usando el subcomando `ejecutar`. Comprueba que Windows conserve al menos 4 GiB de RAM física libre y que haya espacio en el nodo.
