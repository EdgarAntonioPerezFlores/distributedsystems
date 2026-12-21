> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== EVIDENCIA 14: PRUEBA REAL DE FAILOVER MULTI-NODO DE POD CON TRAFICO HTTPS CONTINUO (15/15 HTTP 200, 0 FALLOS) ===
NAME       ENDPOINTS                        AGE
demo-web   10.42.0.12:8080,10.42.1.4:8080   65m
NAME                        READY   STATUS    RESTARTS   AGE   IP           NODE               NOMINATED NODE   READINESS GATES
demo-web-65bbd6bb69-rfdd6   1/1     Running   0          65m   10.42.0.12   catalog-server-1   <none>           <none>
demo-web-65bbd6bb69-smk5t   1/1     Running   0          3s    10.42.1.4    k3s-agent-edgar    <none>           <none>
NAME                        READY   STATUS        RESTARTS   AGE   IP           NODE               NOMINATED NODE   READINESS GATES
demo-web-65bbd6bb69-lp9cz   1/1     Running       0          16s   10.42.0.18   catalog-server-1   <none>           <none>
demo-web-65bbd6bb69-rfdd6   1/1     Terminating   0          65m   10.42.0.12   catalog-server-1   <none>           <none>
demo-web-65bbd6bb69-smk5t   1/1     Running       0          20s   10.42.1.4    k3s-agent-edgar    <none>           <none>
NAME                        READY   STATUS        RESTARTS   AGE   IP           NODE               NOMINATED NODE   READINESS GATES
demo-web-65bbd6bb69-lp9cz   1/1     Terminating   0          17s   10.42.0.18   catalog-server-1   <none>           <none>
demo-web-65bbd6bb69-rfdd6   1/1     Terminating   0          65m   10.42.0.12   catalog-server-1   <none>           <none>
demo-web-65bbd6bb69-smk5t   1/1     Running       0          21s   10.42.1.4    k3s-agent-edgar    <none>           <none>
Pod eliminado: demo-web-65bbd6bb69-rfdd6 (catalog-server-1) | Total: 15 | HTTP 200: 15 | Fallos: 0 | Disponibilidad: 100% | Ventana: 16s
utc,http_code,time_total_s
2026-11-25T02:08:50Z,200,0.021015
2026-11-25T02:08:51Z,200,0.026139
2026-11-25T02:08:52Z,200,0.019158
2026-11-25T02:08:53Z,200,0.028415
2026-11-25T02:08:54Z,200,0.009302
2026-11-25T02:08:55Z,200,0.024204
2026-11-25T02:08:56Z,200,0.013112
2026-11-25T02:08:57Z,200,0.017708
2026-11-25T02:08:59Z,200,0.015463
2026-11-25T02:09:00Z,200,0.011742
2026-11-25T02:09:01Z,200,0.012152
2026-11-25T02:09:02Z,200,0.011571
2026-11-25T02:09:03Z,200,0.012272
2026-11-25T02:09:04Z,200,0.012555
2026-11-25T02:09:05Z,200,0.012292
```
