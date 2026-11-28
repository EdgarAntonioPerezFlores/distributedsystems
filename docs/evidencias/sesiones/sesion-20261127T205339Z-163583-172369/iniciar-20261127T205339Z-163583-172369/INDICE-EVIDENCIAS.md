# Índice de Evidencias — Apertura de Sesión

- **Sesión:** `sesion-20261127T205339Z-163583-172369` (inicio UTC: `20261127T205339Z`)
- **Etapa única:** `iniciar-20261127T205339Z-163583-172369` · **Nodos operativos:** `3/3`

| Código | Archivo | Estado Verificado | Comprobación Semántica |
|---|---|---|---|
| E-01 | `iniciar-20261127T205339Z-163583-172369/01-nodos-k3s-ready.txt` | **PASS** | 3 nodos operativos, programables, con IP y machineID distintos (catalog-agent-daniela,catalog-server-1,k3s-agent-edgar) |
| E-02 | `iniciar-20261127T205339Z-163583-172369/02-pods-por-nodo.txt` | **PENDIENTE** | Infraestructura/operadores Ready en 3 nodo(s); servicios distribuidos pendientes en 3 nodos: galera,reviews,cache,broker,web,api |
| E-05 | `iniciar-20261127T205339Z-163583-172369/05-metallb-y-traefik.txt` | **PASS** | VIP 192.168.1.50, L2Advertisement=lab y speakers Ready en 3/3 nodos (VIP MetalLB (192.168.1.50:443)) |
| PNG-iniciar | `iniciar-20261127T205339Z-163583-172369/../capturas/` | **PENDIENTE_PNG** | PENDIENTE_PNG (iniciar-20261127T205339Z-163583-172369-3de3): sin sesión gráfica activa en ed-VirtualBox (DISPLAY/WAYLAND_DISPLAY vacíos). Conservar log textual real y capturar PNG desde el anfitrión con interfaz gráfica. |
