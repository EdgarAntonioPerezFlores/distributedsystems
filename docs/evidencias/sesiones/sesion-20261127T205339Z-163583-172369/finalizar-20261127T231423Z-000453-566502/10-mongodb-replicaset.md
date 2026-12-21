> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
# Evidencia: MongoDB ReplicaSet (db.hello + rs.status en reviews-0..2)
# Etapa ID: 20261127T231423Z-000453-566502 | Fecha UTC: 2026-11-27T23:15:05Z | Inicio sesion: 20261127T205339Z | Modo: finalizar | Host: ed-VirtualBox
# Endpoint HTTPS: VIP MetalLB (192.0.2.50:443) | Origen: mongosh db.hello() y rs.status() en los 3 miembros

error: selectors and the all flag cannot be used when passing resource/name arguments
== reviews-0 ==
{"setName":"reviews","isWritablePrimary":false,"secondary":true,"hosts":3,"badMembers":0,"okPing":1}
== reviews-1 ==
{"setName":"reviews","isWritablePrimary":true,"secondary":false,"hosts":3,"badMembers":0,"okPing":1}
== reviews-2 ==
MongoServerSelectionError: Server selection timed out after 2000 ms
command terminated with exit code 1
Warning: Could not access file: EACCES: permission denied, mkdir '/data/db/.mongodb'
```
