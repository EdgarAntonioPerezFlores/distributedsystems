> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 03: CONECTIVIDAD LAN, COREDNS Y FLANNEL VXLAN ENTRE CATALOG-SERVER-1 (192.0.2.88) Y K3S-AGENT-EDGAR (192.0.2.91) ===
Fecha UTC: 2026-11-26T02:42:27Z
============================================================
  Prueba de Conectividad LAN para Clúster K3s
  Destino: 192.0.2.91 (Rol esperado: agent)
  Fecha UTC: 2026-11-26T02:42:27Z
============================================================

[1/4] Prueba ICMP Ping a 192.0.2.91...
PING 192.0.2.91 (192.0.2.91) 56(84) bytes of data.
64 bytes from 192.0.2.91: icmp_seq=1 ttl=64 time=1.02 ms
64 bytes from 192.0.2.91: icmp_seq=2 ttl=64 time=0.732 ms
64 bytes from 192.0.2.91: icmp_seq=3 ttl=64 time=0.928 ms

--- 192.0.2.91 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2035ms
rtt min/avg/max/mdev = 0.732/0.892/1.016/0.118 ms
  -> Ping: ÉXITO. Hay conectividad L3 directa en la LAN.
El agente no expone la API en 6443

[3/4] Prueba de puerto 10250/TCP (Kubelet)...
  -> Puerto 10250: TCP ABIERTO.

[4/4] Verificación de requisitos Flannel VXLAN (8472/UDP)...
  Nota: Flannel usa 8472/UDP para la red overlay entre pods de distintos nodos.
  Comprueba que no existan reglas iptables/UFW bloqueando UDP 8472 entre ambas IPs.
Confirmar UDP en ambos sentidos mediante captura en el receptor o tráfico entre pods en nodos distintos.

============================================================
  Diagnóstico de conectividad finalizado.
============================================================

--- Petición HTTP inter-nodo desde catalog-server-1 hacia pod gitops-demo-web en k3s-agent-edgar via Service ClusterIP ---
NAME                                  READY   STATUS    RESTARTS   AGE   IP           NODE               NOMINATED NODE   READINESS GATES
gitops-demo-web-9d6b48f69-c4ktj       1/1     Running   0          27m   10.42.1.7    k3s-agent-edgar    <none>           <none>
gitops-http-server-58b6875dbf-ntjbd   1/1     Running   0          61m   10.42.0.44   catalog-server-1   <none>           <none>
<html lang="es"><meta charset="utf-8"><title>Demostración GitOps FluxCD</title><h1>Catálogo de Laboratorio — GitOps FluxCD</h1><p id="gitops-version">Versión gitops-demo-v1</p><p>Estado: Administrado declarativamente mediante FluxCD (Fase 5 Reincorporada Voluntariamente)</p></html>

--- Malla automatizada sin privilegios entre los 2 nodos K3s (2026-11-26T04:47:09Z, tests/lan-k3s/probar-pods-entre-nodos.sh) ---
Seguridad de los pods de sonda: runAsNonRoot=true, runAsUser=65532, readOnlyRootFilesystem=true, allowPrivilegeEscalation=false, capabilities.drop=[ALL], seccompProfile=RuntimeDefault.
Nota técnica sobre ICMP: el applet 'ping' de busybox:1.37.0 utiliza exclusivamente sockets SOCK_RAW (requiere UID 0 / CAP_NET_RAW), por lo que para conservar los pods sin privilegios se emplea 'nc -z' (handshake TCP L4 sobre el túnel Flannel VXLAN 8472/UDP) además de DNS y HTTP.
=== Malla de pods entre 2 nodos: catalog-server-1 k3s-agent-edgar (ns net-verify-1795668407-697610) ===
ORIGEN -> DESTINO                      DNS    TCP    HTTP
catalog-server-1 -> k3s-agent-edgar    OK     OK     OK
k3s-agent-edgar -> catalog-server-1    OK     OK     OK
RESULTADO: PASS (DNS + TCP + HTTP sin privilegios entre todos los pares de nodos)
Limpieza verificada: namespace temporal net-verify-1795668407-697610 eliminado automáticamente.
```
