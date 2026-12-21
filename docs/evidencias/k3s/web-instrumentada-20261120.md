> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
Fuente: https://github.com/EdgarAntonioPerezFlores/distributedsystems/actions/runs/44681215160
Revisión de la imagen construida y ejecutada en el ensayo: 997ab338b1436250e4f16159512862529160ed5b
Tres servidores K3s en un runner, tres réplicas web con Nginx instrumentado, ruta GET / estática vía NodePort. AB con -k y sonda independiente: 100/100 respuestas 200 de 1810 bytes.

Server Software:        nginx/1.30.7
Server Hostname:        127.0.0.1
Server Port:            18080

Document Path:          /
Document Length:        1810 bytes

Concurrency Level:      20
Time taken for tests:   30.000 seconds
Complete requests:      709035
Failed requests:        0
Keep-Alive requests:    708334
Total transferred:      1476916400 bytes
HTML transferred:       1283353350 bytes
Requests per second:    23634.44 [#/sec] (mean)
Time per request:       0.846 [ms] (mean)
Time per request:       0.042 [ms] (mean, across all concurrent requests)
Transfer rate:          48076.58 [Kbytes/sec] received

Connection Times (ms)
              min  mean[+/-sd] median   max
Connect:        0    0   0.0      0       1
Processing:     0    1   0.7      1      73
Waiting:        0    1   0.7      1      73
Total:          0    1   0.7      1      73

Percentage of the requests served within a certain time (ms)
  50%      1
  66%      1
  75%      1
  80%      1
  90%      2
  95%      2
  98%      2
  99%      3
 100%     73 (longest request)
```
