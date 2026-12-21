> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== 4.3 OIDC DISCOVERY & JWKS ===
issuer: http://127.0.0.1:38303 | jwks kid: lab-key-1 alg: RS256
1_no_token -> HTTP 401 missing_token
2_expired_token -> HTTP 401 token_expired
3_tampered_token -> HTTP 401 invalid_signature
4_reader_role -> HTTP 403 insufficient_role
5_writer_role -> HTTP 200 authorized_oidc_writer
```
