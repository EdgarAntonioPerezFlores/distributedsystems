> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== 7.4 DRY-RUN NAMESPACE PSA ===
namespace/catalog configured (server dry run)
=== 7.6 DRY-RUN LEAST-PRIV MANIFESTS ===
user.k8s.mariadb.com/catalog-api created (server dry run)
grant.k8s.mariadb.com/catalog-api-least-priv created (server dry run)
configmap/cache-acl-least-priv created (server dry run)
=== 7.6 REDIS ACL ISOLATED TEST (redis:7.4-alpine) ===
OK
OK
ok
Warning: Using a password with '-a' or '-u' option on the command line interface may not be safe.
NOPERM User catalog-api has no permissions to run the 'flushall' command

Warning: Using a password with '-a' or '-u' option on the command line interface may not be safe.
NOPERM No permissions to access a key

=== 7.6 MARIADB LEAST-PRIV ISOLATED TEST (mariadb:11.4.5) ===
ERROR 2002 (HY000): Can't connect to local server through socket '/run/mysqld/mysqld.sock' (111)
ERROR 2002 (HY000): Can't connect to local server through socket '/run/mysqld/mysqld.sock' (111)
=== 7.6 MARIADB LEAST-PRIV ISOLATED TEST (mariadb:11.4.5) ===
id	name
1	ok
--------------
DROP TABLE items
--------------

ERROR 1142 (42000) at line 1: DROP command denied to user 'catalog_api'@'localhost' for table `catalog`.`items`
--------------
DELETE FROM items WHERE id=1
--------------

ERROR 1142 (42000) at line 1: DELETE command denied to user 'catalog_api'@'localhost' for table `catalog`.`items`
```
