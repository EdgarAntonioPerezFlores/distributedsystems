#!/usr/bin/env bash
# Comprueba roles MongoDB con datos ficticios, sin red ni almacenamiento operativo.
set -euo pipefail
umask 077
name="catalog-mongo-priv-$(openssl rand -hex 4)"
export MONGO_INITDB_ROOT_USERNAME=fixture-admin
export MONGO_INITDB_ROOT_PASSWORD="$(openssl rand -hex 20)"
export MONGO_FIXTURE_READER="$(openssl rand -hex 20)"
export MONGO_FIXTURE_WRITER="$(openssl rand -hex 20)"
docker run -d --rm --name "$name" --network none --memory 640m --cpus 1 --pull never \
  --tmpfs /data/db:size=384m --tmpfs /data/configdb:size=32m \
  -e MONGO_INITDB_ROOT_USERNAME -e MONGO_INITDB_ROOT_PASSWORD \
  -e MONGO_FIXTURE_READER -e MONGO_FIXTURE_WRITER \
  mongo:7.0.45-jammy --wiredTigerCacheSizeGB 0.25 >/dev/null
trap 'docker stop --time 10 "$name" >/dev/null' EXIT
admin() {
  docker exec "$name" sh -c '
    exec mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" \
      --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --eval "$1"
  ' _ "$1"
}
for _ in $(seq 1 45); do
  if admin '(async()=>{if ((await db.runCommand({ping:1})).ok !== 1) quit(1)})()' >/dev/null 2>&1; then break; fi
  sleep 1
done
admin '(async()=>{
  const catalog=db.getSiblingDB("catalog")
  await catalog.product_reviews.insertOne({_id:"existing",rating:5})
  await catalog.other_fixture.insertOne({_id:"private"})
  for (const [role,actions] of [["reviewReader",["find"]],["reviewWriter",["insert","update"]]]) {
    const result=await catalog.runCommand({createRole:role,roles:[],
      privileges:[{resource:{db:"catalog",collection:"product_reviews"},actions}]})
    if (result.ok!==1) quit(1)
  }
  for (const [user,role,pwd] of [["reader","reviewReader",process.env.MONGO_FIXTURE_READER],
                                ["writer","reviewWriter",process.env.MONGO_FIXTURE_WRITER]]) {
    const result=await catalog.runCommand({createUser:user,pwd,roles:[{role,db:"catalog"}]})
    if (result.ok!==1) quit(1)
  }
})()' >/dev/null
as_account() {
  local account="$1"
  shift
  docker exec "$name" sh -c '
    case "$1" in reader) pwd="$MONGO_FIXTURE_READER";; writer) pwd="$MONGO_FIXTURE_WRITER";; *) exit 2;; esac
    exec mongosh --quiet catalog --username "$1" --password "$pwd" --authenticationDatabase catalog --eval "$2"
  ' _ "$account" "$1"
}
as_account reader '(async()=>{
  if ((await db.product_reviews.findOne({_id:"existing"})).rating!==5) quit(1)
  async function denied(run) {
    try { await run() } catch (error) { if (error.code===13) return }
    quit(1)
  }
  await denied(async()=>await db.other_fixture.findOne())
  await denied(async()=>await db.product_reviews.insertOne({_id:"denied"}))
  print("PASS MongoDB lector: solo lectura de product_reviews; otra colección y escritura rechazadas")
})()'
as_account writer '(async()=>{
  if (!(await db.product_reviews.insertOne({_id:"writer",rating:4})).acknowledged) quit(1)
  const update=await db.product_reviews.updateOne({_id:"message-key"},{$setOnInsert:{rating:5}},{upsert:true})
  if (update.upsertedCount!==1) quit(1)
  const repeat=await db.product_reviews.updateOne({_id:"message-key"},{$setOnInsert:{rating:5}},{upsert:true})
  if (repeat.upsertedCount!==0) quit(1)
  async function denied(run) {
    try { await run() } catch (error) { if (error.code===13) return }
    quit(1)
  }
  await denied(async()=>await db.product_reviews.deleteOne({_id:"existing"}))
  await denied(async()=>await db.product_reviews.createIndex({rating:1}))
  await denied(async()=>await db.other_fixture.insertOne({_id:"denied"}))
  print("PASS MongoDB escritor: insert y upsert idempotente; borrado, índices y otra colección rechazados")
})()'
