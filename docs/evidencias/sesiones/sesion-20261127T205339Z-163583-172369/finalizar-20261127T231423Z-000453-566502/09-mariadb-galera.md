> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: MariaDB Galera (wsrep + conteo SQL replicado en galera-0..2)
# Etapa ID: 20261127T231423Z-000453-566502 | Fecha UTC: 2026-11-27T23:14:59Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: SHOW STATUS wsrep + COUNT(catalog.products)

NAME           READY   STATUS    RESTARTS       AGE    IP            NODE                    NOMINATED NODE   READINESS GATES
pod/galera-0   2/2     Running   0              136m   10.42.2.7     catalog-agent-daniela   <none>           <none>
pod/galera-1   2/2     Running   0              65m    10.42.0.113   catalog-server-1        <none>           <none>
pod/galera-2   2/2     Running   12 (42m ago)   136m   10.42.1.19    k3s-agent-edgar         <none>           <none>
== galera-0 ==
wsrep_local_state_comment	Synced
wsrep_cluster_size	3
wsrep_cluster_status	Primary
wsrep_ready	ON
products_count	12
== galera-1 ==
wsrep_local_state_comment	Synced
wsrep_cluster_size	3
wsrep_cluster_status	Primary
wsrep_ready	ON
products_count	12
== galera-2 ==
wsrep_local_state_comment	Synced
wsrep_cluster_size	3
wsrep_cluster_status	Primary
wsrep_ready	ON
products_count	12
```
