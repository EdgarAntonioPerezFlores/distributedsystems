# Fase 5 (Reincorporada Voluntariamente): GitOps con FluxCD en K3s

> [!IMPORTANT]
> **Naturaleza de esta implementación:**
> El 23 de noviembre de 2026, el profesor indicó que la **Fase 5 (GitOps con FluxCD)** ya no era obligatoria para la entrega y podía sustituirse por despliegue directo con Helm y Kustomize (`docs/DESPLIEGUE-DIRECTO.md`).
> No obstante, tras verificar que el servidor principal `catalog-server-1` cuenta con **`15 GiB` de RAM asignados (~`10 GiB` disponibles)** y amplio margen tras la instalación de los operadores de datos, **el equipo decidió voluntariamente reincorporar FluxCD como mejora técnica**, preservando simultáneamente el registro histórico del 23/11/2026 y la compatibilidad total con la arquitectura en funcionamiento.

---

## 1. Medición Real de Recursos y Viabilidad Técnica (25 de noviembre de 2026)

Antes de preparar e instalar FluxCD, se midió el consumo real de recursos en el laboratorio tras el reinicio de las máquinas virtuales:

| Métrica / Componente | Valor Medido Real (`free -h`, `kubectl top`, `docker stats`) | Análisis de Capacidad |
|---|---|---|
| **RAM Total en `catalog-server-1` (`192.168.1.88`)** | `15.11 GiB` (`15 GiB`) | Servidor K3s en Ubuntu 26.04.1 LTS (4 vCPU). |
| **RAM Usada / Libre / Disponible en `catalog-server-1`** | Usada: `4.7 GiB` · Libre: `4.3 GiB` · **Disponible: `10 GiB`** (`0 B` Swap) | Más del `66%` de la memoria del servidor está disponible. |
| **RAM Utilizada por los 27 Contenedores Docker Compose** | **`1501.94 MiB` (`1.47 GiB`)** | Los 27 contenedores originales están `Up`; los 3 de Galera permanecen `Exited` e intactos. |
| **RAM Utilizada por Pods de Infraestructura K3s** | **`858 MiB`** (`coredns` 81Mi, `local-path` 54Mi, `metrics-server` 90Mi, `traefik` 197Mi, `metallb` 288Mi, `cert-manager` 225Mi, `demo-web` 4Mi) | Infraestructura base estabilizada. |
| **RAM Utilizada por los 3 Operadores (MariaDB, MongoDB, RabbitMQ)** | **`227 MiB`** (`mariadb-operator` 3 pods = 105Mi, `mongodb-kubernetes-operator` = 59Mi, `rabbitmq-cluster-operator` = 63Mi) | Consumo ligero en espera de CRs de 3 réplicas. |
| **Consumo en `k3s-agent-edgar` (`192.168.1.91`)** | CPU: `101m` (`10%`) · RAM: `808Mi` (`49%` de `2 GiB`) | Agente secundario de 1 vCPU y 2 GiB RAM. |
| **Espacio Libre en Disco (`catalog-server-1`)** | **`118 GiB` libres** de `164 GiB` (`26%` usado en `/dev/sda2`) | Margen holgado para imágenes y artefactos Git de Flux. |
| **Consumo Estimado vs. Real de FluxCD (4 controladores base)** | **Medido real (`kubectl top pods -n flux-system`):** **`56 MiB` RSS en total** (`helm-controller` 11Mi, `kustomize-controller` 13Mi, `notification-controller` 17Mi, `source-controller` 15Mi) y **`9m` CPU en total** (`2m`+`2m`+`2m`+`3m`) · (Requests reservados: `256 MiB` RAM / `100m` CPU; Límites: `1536 MiB` RAM / `2000m` CPU) | Representa solo **`0.55%`** de los `10 GiB` disponibles en `catalog-server-1`. |
| **Margen Restante en el Clúster (tras instalar FluxCD)** | **`free -h`:** `10 GiB` disponibles (`5.0 GiB` usados, `3.1 GiB` libres, `7.0 GiB` buff/cache, `0 B` swap)<br>**`kubectl top nodes`:** `catalog-server-1` `813m` CPU (`20%`) / `8532Mi` RAM (`55%`); `k3s-agent-edgar` `90m` CPU (`9%`) / `809Mi` RAM (`49%`) | **Veredicto: INSTALADO Y VERIFICADO (`PASS`).** Al fijar los controladores de Flux a `catalog-server-1` mediante `nodeSelector`, **`k3s-agent-edgar` (2 GiB RAM) consume `0 MiB` adicionales**. *(Nota: La diferencia entre `free -h` y `kubectl top nodes` se debe a que `kubectl top` mide el WorkingSet de cgroups incluyendo caché activa, mientras que `free -h` descuenta la caché de páginas reclamable).* |

---

## 2. Arquitectura GitOps Compatible con el Clúster Actual

### 2.1 Auditoría de la Configuración Histórica y Prevención de Conflictos

Durante la revisión de los archivos históricos (`infra/terraform/antecedentes/flux-bootstrap/`, `clusters/{demo,dev,prod}/`, `deploy/platform/operators/install.yaml`, `deploy/platform/data/resources.yaml`, `deploy/platform/promotion/flux-images.yaml` y `deploy/platform/policies/flux-alert.yaml`), se identificaron tres riesgos que hemos neutralizado en la nueva arquitectura:

1. **Protección de componentes ya instalados por Helm (`MetalLB`, `cert-manager`, `Traefik` y Operadores):**
   - El archivo histórico `deploy/platform/operators/install.yaml` definía objetos `HelmRelease` para `metallb`, `cert-manager`, `mariadb-operator` y `community-operator`. Si Flux reconciliara ese archivo directamente sin ajustes, `helm-controller` competiría con las releases de Helm ya instaladas en los Bloques 2 y 4.
   - **Solución:** No apuntamos ninguna `Kustomization` activa de Flux a `deploy/platform/operators` ni a Traefik. Los componentes críticos ya verificados permanecen intactos.
2. **Bloqueo preventivo del Bloque 11 (Bases de datos y colas de 3 réplicas):**
   - Los archivos históricos `clusters/dev/stages.yaml` y `clusters/prod/stages.yaml` encadenaban automáticamente `operators` → `data` (Galera, MongoDB, Redis) → `queues` (RabbitMQ) → `apps` (`dev`/`prod`).
   - **Solución:** Ninguna `Kustomization` activa de Flux apunta a `deploy/platform/data`, `deploy/direct`, `deploy/platform/queues` ni `deploy/overlays/dev` mientras el tercer nodo (`catalog-agent-daniela`, Bloque 10) no esté incorporado y el operador no autorice el Bloque 11.
3. **Protección de `k3s-agent-edgar` (2 GiB RAM):**
   -En `deploy/platform/flux-system/kustomization.yaml` se aplica un parche declarativo a los 4 controladores (`source-controller`, `kustomize-controller`, `helm-controller`, `notification-controller`) con `nodeSelector: {kubernetes.io/hostname: catalog-server-1}` y límites estrictos de memoria (`requests: 64Mi`, `limits: 384Mi` por controlador).

### 2.2 Componentes y Configuración Seleccionada

- **Versión de FluxCD:** **`v2.5.1`** (compatible con Kubernetes / K3s `v1.33.5+k3s1`).
- **Namespace:** `flux-system`.
- **Controladores instalados (4):**
  1. `source-controller` (`GitRepository`, `HelmRepository`, `HelmChart`, `Bucket`).
  2. `kustomize-controller` (`Kustomization` de Flux con reconciliación continua, `prune` y `wait`).
  3. `helm-controller` (`HelmRelease` de Flux).
  4. `notification-controller` (`Provider`, `Alert`, `Receiver`).
  *(Se omiten por ahora `image-reflector-controller` e `image-automation-controller` para ahorrar RAM y evitar commits automáticos no autorizados).*
- **Seguridad y RBAC:**
  - `NetworkPolicy` habilitadas (`allow-scraping`, `allow-webhooks`, `allow-egress`).
  - `SecurityContext` no-root (`runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `seccompProfile: RuntimeDefault`, `capabilities.drop: ["ALL"]`).
  - ServiceAccounts independientes por controlador en `flux-system`.

---

## 3. Estructura GitOps del Repositorio

```text
deploy/
├── platform/
│   ├── flux-system/
│   │   ├── gotk-components.yaml     # Manifiestos oficiales exportados de Flux v2.5.1
│   │   └── kustomization.yaml       # Parches de nodeSelector (catalog-server-1) y recursos (64Mi-384Mi)
│   ├── operators/                   # (Histórico preservado, no reconciliado automáticamente)
│   ├── data/                        # (Reservado para Bloque 11 tras autorización)
│   ├── queues/                      # (Reservado para Bloque 11 tras autorización)
│   ├── promotion/flux-images.yaml   # (Políticas históricas ImageRepository/ImagePolicy)
│   └── policies/flux-alert.yaml     # (Notificaciones históricas GitHub Provider/Alert)
└── overlays/
    ├── demo/                        # Demo HTTPS actual en catalog-demo (VIP 192.168.1.50, intacta)
    ├── gitops-demo/                 # Caso demostrativo aislado para FluxCD (namespace catalog-gitops-demo)
    │   ├── kustomization.yaml
    │   ├── workload.yaml
    │   └── index.html
    ├── dev/                         # Aplicación completa (reservada para Bloque 11)
    └── prod/                        # Overlay de producción
clusters/
├── gitops-demo/                     # Punto de entrada GitOps seguro (GitRepository + Kustomization)
│   ├── kustomization.yaml
│   └── stages.yaml
├── demo/                            # Punto de entrada histórico demo
├── dev/                             # Punto de entrada histórico dev (suspendido hasta Bloque 11)
└── prod/                            # Punto de entrada histórico prod
```

---

## 4. Caso de Uso Demostrativo GitOps (`catalog-gitops-demo`)

Para demostrar el ciclo completo de GitOps en la entrega **sin tocar `catalog-demo` (que sirve `https://catalog.lab.test/`), ni los operadores, ni las bases de datos**, se preparó el entorno aislado `deploy/overlays/gitops-demo` en el namespace `catalog-gitops-demo`:

1. **Recurso administrado por FluxCD:** `Kustomization/catalog-gitops-demo` en `flux-system` que reconcilia `Deployment/gitops-demo-web`, `Service/gitops-demo-web` y `ConfigMap/gitops-demo-page` en el namespace `catalog-gitops-demo`.
2. **Cambio de configuración en Git:** Modificación declarativa de `deploy/overlays/gitops-demo/index.html` (de `Versión gitops-demo-v1` a `Versión gitops-demo-v2`) mediante un commit en el repositorio Git observado por `source-controller`.
3. **Detección del cambio:** `source-controller` detecta la nueva revisión SHA-1 del commit y actualiza el artefacto del objeto `GitRepository`.
4. **Reconciliación automática:** `kustomize-controller` regenera el `ConfigMap` con hash actualizado y realiza un *rolling update* del `Deployment/gitops-demo-web` (además de corregir cualquier *drift* manual si alguien edita el Deployment con `kubectl`).
5. **Comprobación del resultado:** Verificación del estado `Ready: True` con `flux get kustomizations` y consulta HTTP al servicio `gitops-demo-web` confirmando `Versión gitops-demo-v2`.
6. **Reversión controlada (Rollback):** Ejecución de `git revert HEAD` en la fuente Git.
7. **Recuperación del estado esperado:** `source-controller` y `kustomize-controller` detectan el commit de reversión y restauran automáticamente `Versión gitops-demo-v1`.

### 4.1 Evidencia Real de la Demostración Automática Ejecutada (`DEMOSTRACIÓN GITOPS LOCAL: PASS`)

El 25 de noviembre de 2026 se ejecutaron y verificaron los 7 pasos en el namespace aislado `catalog-gitops-demo` utilizando un servidor Git Smart HTTP (`gitea/gitea:1.22.6-rootless`, no-root `1000:1000`, usuario no-admin `fluxdemo` con `--random-password` y token en archivos `0600` internos sin exposición en `argv` ni URLs) y reconciliación 100% automática (`interval: 15s`, sin invocar `flux reconcile`):

| Etapa de la Demostración | Commit SHA-1 en Gitea (`fluxdemo/catalog-gitops`) | Revisión Detectada por `GitRepository/catalog-gitops-local` | Revisión Aplicada por `Kustomization/catalog-gitops-demo-local` | Contenido Real en `deploy/gitops-demo-web` (`/www/index.html`) | Estado |
|---|---|---|---|---|---|
| **Pasos 1 y 2: Despliegue Inicial (`v1`)** | `4fcbc691065cfd84c0faaf483df8faa599345edc`<br>(`feat(gitops-demo): initial state v1`) | `main@sha1:4fcbc691` (`Ready=True`) | `main@sha1:4fcbc691` (`Ready=True`) | `<p id="gitops-version">Versión gitops-demo-v1</p>` | **VERIFICADO / PASS** |
| **Pasos 3, 4 y 5: Actualización Automática (`v1 → v2`)** | `e309c1f4756a307d0d8715b608ccf25760a8694d`<br>(`feat(gitops-demo): update index page to v2`) | `main@sha1:e309c1f4` (`Ready=True`) | `main@sha1:e309c1f4` (`Ready=True`) | `<p id="gitops-version">Versión gitops-demo-v2</p>` | **VERIFICADO / PASS** |
| **Pasos 6 y 7: Reversión Automática (`git revert → v1`)** | `98884c6b7fb87c3fffe8b550b302f2ce915216b4`<br>(`Revert "feat(gitops-demo): update index page to v2"`) | `main@sha1:98884c6b` (`Ready=True`) | `main@sha1:98884c6b` (`Ready=True`) | `<p id="gitops-version">Versión gitops-demo-v1</p>` | **VERIFICADO / PASS** |

- **Evidencia guardada:** `docs/evidencias/06-fluxcd-gitops-reconciliacion.txt` (y logs de tareas `task-275.log` y `task-286.log`).

> [!NOTE]
> **Distinción entre prueba local en clúster y reconciliación remota desde GitHub:**
> Como existen 10 commits locales y cambios en el árbol de trabajo pendientes de autorización para `git commit` y `git push` hacia `EdgarAntonioPerezFlores/distributedsystems`, la reconciliación remota directa desde GitHub (`clusters/gitops-demo/stages.yaml`) queda **PREPARADA Y PENDIENTE DE PUSH AUTORIZADO**.
> Mientras no se autorice publicar en GitHub, el ciclo GitOps real de 7 pasos puede ejecutarse y demostrarse íntegramente dentro del clúster contra un repositorio Git servible en `flux-system` (`catalog-gitops-local`) o habilitarse hacia GitHub inmediatamente después de autorizar el `git push`.

---

## 5. Procedimientos de Control, Suspensión y Reversión (Rollback)

- **Suspender reconciliaciones de FluxCD:**
  ```bash
  export KUBECONFIG="$HOME/.kube/catalog-dev"
  flux suspend kustomization catalog-gitops-demo -n flux-system
  # O suspender todos los recursos GitOps:
  bash scripts/k3s-flux-gitops.sh suspend-all
  ```
- **Reanudar reconciliaciones:**
  ```bash
  export KUBECONFIG="$HOME/.kube/catalog-dev"
  flux resume kustomization catalog-gitops-demo -n flux-system
  ```
- **Reversión total de FluxCD sin pérdida de datos:**
  ```bash
  export KUBECONFIG="$HOME/.kube/catalog-dev"
  bash scripts/k3s-flux-gitops.sh uninstall-flux
  ```
  Este procedimiento elimina únicamente `catalog-gitops-demo` y `flux-system`, dejando intactos K3s, Traefik, MetalLB, cert-manager, los operadores y `catalog-demo`.
