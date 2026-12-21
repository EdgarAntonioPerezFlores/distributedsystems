> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fecha UTC: 2026-11-29
Controladores Flux del clúster con Git y ConfigMaps en un namespace temporal. dev siguió main y prod siguió release.
Kustomize-controller utilizó una cuenta limitada a ConfigMaps del namespace de prueba. El rollback avanzó release a un commit de git revert.
Candidato del repositorio: 204685db5d6307d4d53b693bb24231e068a5ede8
dev main@sha1:55e646efcc2ecd4518635e09ed281d281960971a version=1.0.12
prod release@sha1:3a6527d643c01eb77a4d619a6d24914648cf592d version=candidate
prod release@sha1:0327b642c17eb0fd401db5a8d27f7edc0d3f9d5d version=1.0.12
prod release@sha1:2dc13c8b0ca6f87e1235c7a6ce6ae9e12d02b1ed version=candidate
dev main@sha1:55e646efcc2ecd4518635e09ed281d281960971a version=1.0.12
```
