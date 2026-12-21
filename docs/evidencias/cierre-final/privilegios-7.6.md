> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== MARIADB GRANTS EN CATALOG ===
NAME                             USER                DB        TABLE             PRIVS
galera-mariadb-sys-global-priv   mariadb.sys         mysql     global_priv       [SELECT UPDATE DELETE]
galera-user-all                  catalog             catalog   *                 [ALL PRIVILEGES]
sql-proxy-client                 sql-proxy-client    *         *                 [SELECT INSERT UPDATE DELETE]
sql-proxy-monitor                sql-proxy-monitor   *         *                 [SLAVE MONITOR]
sql-proxy-server-databases       sql-proxy-server    *         *                 [SHOW DATABASES]
sql-proxy-server-mysql           sql-proxy-server    mysql     *                 [SELECT]
sql-proxy-sync                   sql-proxy-sync      mysql     maxscale_config   [SELECT INSERT UPDATE CREATE DROP]
=== DRY-RUN GRANT MINIMO (SELECT, INSERT, UPDATE) ===
grant.k8s.mariadb.com/galera-api-least-priv-dryrun created (server dry run)
=== MONGODB & REDIS SECRETS/ROLES ===
catalog db=admin roles=[{"db":"catalog","name":"readWrite"}]
broker-default-user Opaque
broker-erlang-cookie Opaque
catalog-auth Opaque
catalog-scram-scram-credentials Opaque
catalog-tls kubernetes.io/tls
catalog-writers Opaque
galera-ca Opaque
galera-ca-bundle Opaque
galera-client-cert kubernetes.io/tls
galera-server-cert kubernetes.io/tls
reviews-admin-catalog Opaque
reviews-agent-password Opaque
reviews-config Opaque
reviews-keyfile Opaque
sh.helm.release.v1.cache.v1 helm.sh/release.v1
sh.helm.release.v1.community-operator.v1 helm.sh/release.v1
sql-proxy-admin Opaque
sql-proxy-client Opaque
sql-proxy-config Opaque
sql-proxy-monitor Opaque
sql-proxy-server Opaque
sql-proxy-sync Opaque
```
