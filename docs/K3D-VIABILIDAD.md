# Viabilidad de k3d como alternativa al clúster K3s de tres nodos

**Universidad del Caribe · Sistemas Distribuidos · 23 de noviembre de 2026**
**Repositorio:** `checkout-k3s` — rama `main`, commit `3e9706c`

---

## 1. ¿Qué es k3d?

k3d es una utilidad que ejecuta K3s **dentro de contenedores Docker** mediante
Docker-in-Docker (DinD). Permite crear clústeres de múltiples nodos (servidores +
agentes) en un solo host sin provisionar VMs adicionales.

```
anfitrión (esta VM Ubuntu / i5-9300H)
└── Docker Engine 29.8.0
    ├── k3d-catalog-server-0  (contenedor DinD ← servidor etcd + plano de control)
    ├── k3d-catalog-server-1  (contenedor DinD ← servidor etcd)
    ├── k3d-catalog-server-2  (contenedor DinD ← servidor etcd)
    └── k3d-catalog-lb        (contenedor nginx ← balanceador de API 6443)
```

---

## 2. Inventario actual del equipo

| Recurso | Valor medido (23/11/2026) |
|---|---:|
| CPU | Intel i5-9300H, 4 vCPU |
| RAM total | 15 GiB |
| RAM disponible (con Compose activo) | **9.3 GiB** |
| Disco libre `/` | **121 GiB** |
| Docker Engine | 29.8.0 (Snap) |
| k3d instalado | No (pendiente de autorización) |

> [!NOTE]
> El Compose activo (Galera detenido, resto Up) ocupa ~1.7 GiB de RAM y ~36 GiB en disco.
> Los respaldos Galera no se modifican en ningún escenario de este análisis.

---

## 3. Estimación de recursos para k3d con 3 nodos servidor

### 3.1 RAM

| Componente | Por nodo | × 3 nodos |
|---|---:|---:|
| k3s server + etcd | ~350–500 MiB | 1.05–1.5 GiB |
| Traefik (1 réplica schedulada en 1 nodo) | — | ~128 MiB |
| CoreDNS | — | ~50 MiB |
| Flannel/kindnet | ~30 MiB | ~90 MiB |
| k3d load-balancer nginx | — | ~10 MiB |
| **Subtotal plataforma k3d** | | **~1.3–1.75 GiB** |
| Compose activo (baseline) | — | ~1.7 GiB |
| Ubuntu + servicios host | — | ~1.5 GiB |
| **Total estimado en uso** | | **~4.5–5 GiB** |
| **Margen disponible** | | **~4.3–4.8 GiB restantes** |

Con este margen cabría desplegar la capa de aplicaciones ligera
(web×3 + API×3 ≈ 672 MiB de request declarado) y Redis Sentinel (≈ 750 MiB),
**sin** operadores de base de datos ni RabbitMQ completo.

> [!IMPORTANT]
> Con los operadores MariaDB + MongoDB + RabbitMQ activos (estimados en 6–9 GiB
> adicionales), la suma supera la RAM disponible y causaría OOM o paginación.
> Para la demo con datos: usar el Compose existente como capa de datos y solo la
> capa de aplicación en k3d, o reducir réplicas al mínimo.

### 3.2 CPU

k3s server en modo DinD no tiene overhead apreciable de CPU en reposo. Los picos
ocurren en scheduling, reconciliación inicial y bajo carga. Con 4 vCPU disponibles y
Compose usando ~8–15 % de CPU durante la demo, hay margen suficiente para el clúster
k3d más la demo web.

### 3.3 Almacenamiento

| Ítem | Tamaño estimado |
|---|---:|
| Imagen `rancher/k3s:v1.32.x` | ~200–300 MiB |
| Datos etcd por nodo (clúster de demo) | ~50–150 MiB por nodo |
| PVC locales (local-path) | Variable; 121 GiB libres disponibles |
| **Total estimado adicional** | ~1–2 GiB |

---

## 4. Capacidad funcional de k3d vs. tres servidores independientes

| Criterio | k3d (3 nodos en 1 host) | 3 VMs/máquinas independientes |
|---|---|---|
| HA real de host | ❌ No: fallo del host elimina los 3 nodos | ✅ Tolerancia a fallo de un servidor físico |
| Quórum etcd | ✅ Funciona lógicamente (3 miembros) | ✅ Quórum real entre hosts |
| Redes entre nodos | Simulada por red Docker interna | Real: Ethernet/Wi-Fi entre equipos |
| Tolerancia a partición de red | ❌ No simulable | ✅ Verificable cortando el cable |
| Scheduling multi-nodo | ✅ Funcional (3 nodos separados en k8s) | ✅ Funcional |
| PodDisruptionBudget / TopologySpread | ✅ Verificable lógicamente | ✅ Verificable con hosts reales |
| Failover de pod | ✅ Funcional | ✅ Funcional entre hosts |
| Failover de nodo completo | ⚠️ Simulable (`docker stop k3d-node`) | ✅ Verificable apagando una VM |
| VIP LAN con MetalLB | ⚠️ L2 en red Docker interna, no en LAN real | ✅ MetalLB L2 en LAN física |
| TLS con IP de LAN real | ⚠️ Requiere configuración adicional | ✅ Natural |
| Facilidad de setup | ✅ Un comando, sin VMs | ⚠️ Requiere provisionar hosts |
| Recursos adicionales requeridos | ✅ Un solo equipo disponible | ❌ Requiere 2–3 equipos/VMs |

> [!WARNING]
> k3d **no demuestra alta disponibilidad a nivel de host físico**. Si el criterio de
> evaluación incluye la tolerancia a la pérdida de un servidor físico o la separación
> de los planos de control en máquinas distintas, k3d no cumple ese requisito por sí solo.

---

## 5. Limitaciones críticas frente al requisito académico

El plan del profesor establece **tres nodos K3s**. Las limitaciones de k3d son:

1. **Un solo punto de fallo físico:** todos los "nodos" viven en el mismo proceso Docker
   del mismo host. Un kernel panic, OOM o corte de luz elimina el clúster completo.

2. **Red no independiente:** los nodos se comunican por red virtual Docker (`172.x.x.x`),
   no por la LAN del laboratorio. No es posible probar particiones de red físicas.

3. **Almacenamiento local-path:** con k3d, `local-path-provisioner` vincula los PVC al
   directorio del host Docker. Un fallo del nodo elimina ese almacenamiento.

4. **Acceso desde Daniela (Windows):** MetalLB en k3d anuncia una VIP en la red Docker
   (`172.x.x.x`), no alcanzable directamente desde otra computadora en la LAN. Requiere
   port-forward del host, Tailscale o proxy externo.

---

## 6. Escenarios posibles con 1 equipo disponible

### Escenario A — k3d, demo funcional (3 nodos lógicos)

**Factible sin instalar K3s real:**
- 3 servidores K3s en contenedores DinD
- Traefik, cert-manager, MetalLB (modo L2 en red Docker)
- Web × 3 réplicas, API × 3 réplicas, Redis Sentinel
- Galera **como servicio externo vía Compose** (no replicado en k3d)
- Acceso local por port-forward; Daniela vía Tailscale o SSH tunnel

**RAM adicional requerida:** ~2–3 GiB (factible con 9.3 GiB disponibles)
**Limitación académica:** no demuestra HA de host físico real

### Escenario B — K3s nodo único + Compose como backends

**Factible técnicamente**, pero aún más limitado en HA:
- 1 servidor K3s real instalado en esta VM
- Compose gestiona Galera, MongoDB, Redis (ya probado y validado)
- K3s gestiona la capa de aplicación

**RAM adicional requerida:** ~1–1.5 GiB (factible)
**Limitación académica:** clúster de 1 nodo, sin HA de plano de control

### Escenario C — 3 VMs en este mismo host (VirtualBox)

**No recomendado actualmente:** requeriría 3 × 2 GiB = 6 GiB adicionales para las VMs
Ubuntu mínimas, dejando margen muy ajustado con Compose activo. Además, si las 3 VMs
corren en el mismo host físico, la HA sigue siendo relativa.

### Escenario D — Escenario académico completo (con 2–3 equipos reales)

Requiere que Daniela o un tercer equipo puedan aportar un nodo. Condicionado a
coordinación con el equipo. El código preparado funciona sin cambios en hardware real.

---

## 7. Pregunta académica recomendada al profesor

Antes de decidir entre k3d y hardware separado, se sugiere consultar:

> _"El requisito establece tres nodos K3s. Con un solo equipo disponible, tenemos dos opciones:
> (a) k3d con tres nodos lógicos en contenedores Docker sobre este equipo, que demuestra
> scheduling multi-nodo, PodDisruptionBudget y failover de pod pero no tolerancia a fallo
> de host físico; o (b) esperar acceso a un segundo equipo para distribuir nodos reales.
> ¿Es k3d suficiente para la entrega del 30 de noviembre o se requieren máquinas físicas
> separadas?"_

La recomendación técnica es avanzar con el **Escenario A (k3d)** para preparar todos los
manifiestos, scripts y validaciones. Si el profesor autoriza k3d, el despliegue es inmediato.
Si requiere hardware separado, el mismo código funciona sin cambios.

---

## 8. Pasos para instalar k3d (pendientes de autorización)

```bash
# 1. Instalar k3d (un binario, sin modificar el sistema)
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# 2. Crear clúster de 3 nodos servidor (sin agentes adicionales)
k3d cluster create catalog \
  --servers 3 \
  --k3s-arg "--disable=traefik@server:0" \
  --port "8443:443@loadbalancer" \
  --port "8080:80@loadbalancer" \
  --image rancher/k3s:v1.32.5-k3s1

# 3. Verificar tres nodos Ready
kubectl get nodes -o wide
```

> [!CAUTION]
> No ejecutar hasta recibir autorización. Descarga ~300 MiB de imagen y crea el clúster.

---

## Referencias

- [k3d documentación oficial](https://k3d.io/)
- [K3s requerimientos mínimos](https://docs.k3s.io/installation/requirements)
- [Quórum etcd con K3s embebido](https://docs.k3s.io/datastore/ha-embedded)
- [Capacidad medida del equipo](CAPACIDAD-K3S.md)
- [Plan de despliegue directo](DESPLIEGUE-DIRECTO.md)
- [Estado del tercer parcial](ESTADO-PARCIAL-3.md)
