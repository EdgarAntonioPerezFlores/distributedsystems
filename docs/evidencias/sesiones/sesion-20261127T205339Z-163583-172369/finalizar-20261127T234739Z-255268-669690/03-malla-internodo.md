> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: Malla sin privilegios DNS + TCP + HTTP entre nodos
# Etapa ID: 20261127T234739Z-255268-669690 | Fecha UTC: 2026-11-27T23:47:42Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: bash tests/lan-k3s/probar-pods-entre-nodos.sh

=== Malla de pods entre 3 nodos: catalog-agent-daniela catalog-server-1 k3s-agent-edgar (ns net-verify-1795823262-669971) ===
ORIGEN -> DESTINO                      DNS    TCP    HTTP  
catalog-agent-daniela -> catalog-server-1 OK     OK     OK    
catalog-agent-daniela -> k3s-agent-edgar OK     OK     OK    
catalog-server-1 -> catalog-agent-daniela OK     OK     OK    
catalog-server-1 -> k3s-agent-edgar    OK     OK     OK    
k3s-agent-edgar -> catalog-agent-daniela OK     OK     OK    
k3s-agent-edgar -> catalog-server-1    OK     OK     OK    
RESULTADO: PASS (DNS + TCP + HTTP sin privilegios entre todos los pares de nodos)
```
