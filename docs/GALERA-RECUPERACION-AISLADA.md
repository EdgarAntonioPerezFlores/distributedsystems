# Ensayo de recuperación aislada de Galera

**Universidad del Caribe · Sistemas Distribuidos · 23 de noviembre de 2026**

> [!CAUTION]
> **Ninguna operación de este documento modifica los volúmenes originales de producción.**
> Los volúmenes `distributed-ha-lab_galera{1,2,3}-data` y los respaldos en
> `backups/galera-resguardo/`, `backups/galera23-*/` y `/home/ed/respaldo-galera/`
> permanecen **intactos**. El bootstrap de cualquier contenedor sobre volúmenes
> de producción requiere autorización explícita del operador.

---

## 1. Estado verificado al 23 de noviembre de 2026

### 1.1 Respaldos en frío

Tres copias independientes verificadas con SHA-256:

| Ubicación | Contenido | Estado de integridad |
|---|---|---|
| `backups/galera-resguardo/galera{1,2,3}.tar.gz` | Volcados físicos de los 3 nodos | ✅ Verificado al 23/11/2026 |
| `/home/ed/respaldo-galera/galera{1,2,3}.tar.gz` | Segunda copia (fuera del proyecto) | ✅ Verificado al 23/11/2026 |
| `backups/galera23-20261121T213923Z-oFgSzye2/galera{2,3}.tar.gz` | Copia datada con operacion.txt | ✅ Verificado por SHA256SUMS interno |
| `backups/galera23-20261121T213923Z-oFgSzye2/galera{2,3}.sql` | Volcado lógico SQL | Presente — no regenerar sin autorización |

> [!NOTE]
> Las sumas de `galera-resguardo` y de `/home/ed/respaldo-galera` difieren entre sí.
> Ambas son copias legítimas tomadas en momentos distintos. La copia datada (`oFgSzye2`)
> tiene su propio `SHA256SUMS` verificado por el script de cierre ordenado.

**Sumas SHA-256 verificadas el 23/11/2026:**

```
# backups/galera-resguardo/
1e8114355b7af8896ed1099cf4bfbf640fd73e7c109288daa469c7caf3677dcc  galera1.tar.gz
cca22ed0081dfc61a1c3bd79c1f3b3214fc14db67a379b9b352d3a398effbc6c  galera2.tar.gz
24a148fef7fe48304a6ff41fdc2b830492b5488d339a1deafe8dbd936d5d4b08  galera3.tar.gz

# /home/ed/respaldo-galera/
56b415db1f83416ea82e7b0dba7c20b2e55cc6313b6aab968ec940a70a351152  galera1.tar.gz
b948a148b011b447bd8eeaf333ae1517ae4f9b5968c93aa2ad7be9417b2b0907  galera2.tar.gz
372e5fed97e2bf7612283ac145a17be1f1aa7fc6d574cada9d3d329d7131c261  galera3.tar.gz
```

### 1.2 Estado del volumen activo (lectura no destructiva, 23/11/2026)

Leído con:
```bash
docker run --rm --network none --read-only \
  -v distributed-ha-lab_galera2-data:/origen:ro \
  alpine:3.21 cat /origen/data/grastate.dat
```

Resultado:
```
# GALERA saved state
version: 2.1
uuid:    ae06cb5a-d142-11f1-856b-9aa9bd0e24f4
seqno:   186
safe_to_bootstrap: 0
```

> [!IMPORTANT]
> `safe_to_bootstrap: 0` es el estado esperado después de un cierre ordenado cuando el
> clúster tenía más de un miembro activo. **No indica corrupción.** El nodo con `seqno: 186`
> es el candidato a semilla para la recuperación. El valor 0 en `safe_to_bootstrap` evita
> un bootstrap accidental si se reinicia solo un nodo; debe establecerse a 1 manualmente
> y solo en el nodo semilla, antes del bootstrap.

### 1.3 Estado de los contenedores Galera (sin reiniciar)

| Contenedor | Estado al 23/11/2026 | Notas |
|---|---|---|
| `distributed-ha-lab-galera1-1` | **Exited (137)** | Detenido por decisión del operador |
| `distributed-ha-lab-galera2-1` | **Exited (0)** | Cierre limpio |
| `distributed-ha-lab-galera3-1` | **Exited (0)** | Cierre limpio |
| `galera-recuperacion` | **Exited (139)** (hace ~4 semanas) | Contenedor de ensayo anterior — no tocar |

Sondas activas (independientes de SQL, no afectan Galera):

| Contenedor | Estado |
|---|---|
| `distributed-ha-lab-galera-check1-1` | Up — sonda HTTP solamente |
| `distributed-ha-lab-galera-check2-1` | Up — sonda HTTP solamente |
| `distributed-ha-lab-galera-check3-1` | Up — sonda HTTP solamente |

---

## 2. Análisis de la situación

### ¿Por qué Galera fue detenido intencionalmente?

Galera fue cerrado en sesión anterior para:

1. Proteger los datos ante una posible inconsistencia WSREP.
2. Tomar las tres copias en frío con el clúster quieto.
3. Dejar el sistema en estado conocido y verificable para la entrega.

La última posición recuperada con `wsrep_recover`:
`ae06cb5a-d142-11f1-856b-9aa9bd0e24f4:186`

Esta posición coincide con el `seqno: 186` del `grastate.dat` de galera2.

### ¿Por qué `safe_to_bootstrap: 0` en todos los nodos?

Después de un cierre ordenado de un clúster de 3 miembros, Galera establece
`safe_to_bootstrap: 0` en todos los nodos para **prevenir un bootstrap accidental**.
Este es el comportamiento de seguridad correcto. Para reiniciar el clúster se debe:

1. Identificar el nodo con `seqno` más alto (en este caso: galera2 con seqno=186).
2. Establecer `safe_to_bootstrap: 1` **solo en ese nodo** de forma manual.
3. Iniciar ese nodo en modo bootstrap antes de que los demás nodos se unan.

---

## 3. Plan del ensayo de recuperación aislada

El objetivo es verificar que las **copias en frío son recuperables** sin tocar los
volúmenes originales. Se usan volúmenes nuevos y una red Docker aislada sin salida.

### 3.1 Precondiciones (verificar antes de cada ensayo)

- [ ] Volúmenes originales `distributed-ha-lab_galera{1,2,3}-data` siguen montados en sus contenedores Exited (sin modificación).
- [ ] Los contenedores `galera1-1`, `galera2-1`, `galera3-1` siguen en estado Exited.
- [ ] Copia verificada disponible en `backups/galera23-20261121T213923Z-oFgSzye2/`.
- [ ] No hay contenedores activos usando volúmenes con nombre `galera-ensayo-*`.
- [ ] Al menos 3 GiB libres en disco para los volúmenes de prueba.

### 3.2 Procedimiento

> [!WARNING]
> Las fases A y B son **solo lectura o escritura en volúmenes nuevos**. No modifican
> producción. La Fase C (bootstrap del contenedor de ensayo) requiere autorización.

#### Fase A — Preparar volúmenes de ensayo a partir de las copias en frío

```bash
# Red Docker aislada (sin Internet, sin conexión a Compose)
docker network create --internal galera-ensayo-net

# Volúmenes nuevos (no tocan producción)
docker volume create galera-ensayo-1-data
docker volume create galera-ensayo-2-data
docker volume create galera-ensayo-3-data

# Restaurar galera2 desde la copia datada (la de seqno más alto conocido)
docker run --rm --network none \
  -v /home/ed/distributedsystems/backups/galera23-20261121T213923Z-oFgSzye2:/src:ro \
  -v galera-ensayo-2-data:/dest \
  alpine:3.21 sh -c 'cd /dest && tar xzf /src/galera2.tar.gz'

# Restaurar galera3 desde la copia datada
docker run --rm --network none \
  -v /home/ed/distributedsystems/backups/galera23-20261121T213923Z-oFgSzye2:/src:ro \
  -v galera-ensayo-3-data:/dest \
  alpine:3.21 sh -c 'cd /dest && tar xzf /src/galera3.tar.gz'

# Restaurar galera1 desde galera-resguardo
docker run --rm --network none \
  -v /home/ed/distributedsystems/backups/galera-resguardo:/src:ro \
  -v galera-ensayo-1-data:/dest \
  alpine:3.21 sh -c 'cd /dest && tar xzf /src/galera1.tar.gz'
```

#### Fase B — Verificar grastate.dat de los volúmenes de ensayo (solo lectura)

```bash
for n in 1 2 3; do
  echo "=== galera-ensayo-$n ==="
  docker run --rm --network none --read-only \
    -v galera-ensayo-${n}-data:/origen:ro \
    alpine:3.21 cat /origen/data/grastate.dat
done
```

Resultado esperado: UUID `ae06cb5a-d142-11f1-856b-9aa9bd0e24f4`, seqno ≥ 186 en galera2.

#### Fase C — Bootstrap del clúster de ensayo (REQUIERE AUTORIZACIÓN)

```bash
# 1. Marcar el nodo semilla (galera-ensayo-2) como seguro para bootstrap
docker run --rm --network none \
  -v galera-ensayo-2-data:/dest \
  alpine:3.21 \
  sed -i 's/safe_to_bootstrap: 0/safe_to_bootstrap: 1/' /dest/data/grastate.dat

# 2. Verificar el cambio
docker run --rm --network none --read-only \
  -v galera-ensayo-2-data:/origen:ro \
  alpine:3.21 grep safe_to_bootstrap /origen/data/grastate.dat
# Debe mostrar: safe_to_bootstrap: 1

# 3. Iniciar galera2-ensayo en modo bootstrap (comando exacto por determinar
#    según la imagen y variables del docker-compose del proyecto)
#    Usar --name galera-ensayo-semilla y los volúmenes de ensayo.
#    NO usar los volúmenes originales distributed-ha-lab_galera*-data.
```

#### Fase D — Verificar consistencia del clúster de ensayo

```bash
# Una vez los 3 nodos de ensayo estén Primary/Synced:
docker exec galera-ensayo-semilla sh -c \
  'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -h127.0.0.1 -uroot -NBe \
   "SELECT variable_name, variable_value FROM information_schema.global_status
    WHERE variable_name IN (
      \"wsrep_cluster_status\",\"wsrep_cluster_size\",
      \"wsrep_local_state_comment\",\"wsrep_ready\")"'

# Verificar conteo de productos (esperado: 12 por nodo)
docker exec galera-ensayo-semilla sh -c \
  'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -h127.0.0.1 -uroot -NBe \
   "SELECT COUNT(*) FROM catalog.products"'
```

#### Fase E — Limpieza (ejecutar siempre al finalizar)

```bash
docker stop galera-ensayo-{1,2,3} galera-ensayo-semilla 2>/dev/null || true
docker rm   galera-ensayo-{1,2,3} galera-ensayo-semilla 2>/dev/null || true
docker network rm galera-ensayo-net 2>/dev/null || true
docker volume rm galera-ensayo-{1,2,3}-data 2>/dev/null || true
echo "Limpieza completada. Volúmenes originales intactos."
```

---

## 4. Verificación de integridad de los respaldos (ejecutable en cualquier momento)

```bash
# Verificar galera-resguardo
cd /home/ed/distributedsystems/backups/galera-resguardo
sha256sum -c <<'EOF'
1e8114355b7af8896ed1099cf4bfbf640fd73e7c109288daa469c7caf3677dcc  galera1.tar.gz
cca22ed0081dfc61a1c3bd79c1f3b3214fc14db67a379b9b352d3a398effbc6c  galera2.tar.gz
24a148fef7fe48304a6ff41fdc2b830492b5488d339a1deafe8dbd936d5d4b08  galera3.tar.gz
EOF

# Verificar la copia datada (incluye SHA256SUMS interno verificado en el cierre)
cd /home/ed/distributedsystems/backups/galera23-20261121T213923Z-oFgSzye2
sha256sum -c SHA256SUMS
```

---

## 5. Autorización requerida para cada operación

| Operación | Autorización | Justificación |
|---|---|---|
| Fase A: restaurar copias en volúmenes nuevos | No requerida | Solo crea nuevos volúmenes Docker desde copias |
| Fase B: leer grastate.dat de ensayo | No requerida | Alpine en modo read-only sobre volúmenes nuevos |
| Verificación de sumas SHA-256 | No requerida | Solo lectura de archivos existentes |
| Fase C: bootstrap del contenedor de ensayo | **Sí — operador** | Arranca un proceso MariaDB Galera |
| Fase D: verificar conteos SQL en ensayo | No requerida (tras Fase C autorizada) | Consulta de solo lectura sobre clúster de ensayo |
| Fase E: limpieza | No requerida | Elimina solo recursos de ensayo |
| Cualquier operación sobre volúmenes originales | **Sí — operador** | Prohibido sin autorización explícita |
| Bootstrap de los contenedores originales | **Sí — operador** | Prohibido sin autorización explícita |

---

## 6. Referencias

- [Script de cierre ordenado](../scripts/galera-ciclo-vm.sh)
- [Servicio systemd Galera](../ops/catalogo-ciclo.service) — aún sin instalar
- [Capacidad del equipo y protección de datos](CAPACIDAD-K3S.md)
- [Resultados de verificación del segundo parcial](RESULTADOS.md)
- [Estado del tercer parcial](ESTADO-PARCIAL-3.md)
