# Guía de Configuración del Cliente Windows 11 (Daniela)

**Universidad del Caribe · Sistemas Distribuidos · Entrega: 30 de noviembre de 2026**  
**Destinataria:** Ana Daniela Fernandes Altamirano  
**Objetivo:** Instrucciones paso a paso para configurar la resolución de nombres, confiar en la Autoridad Certificadora del laboratorio y ejecutar las pruebas de validación HTTPS desde Windows 11 sin omitir la seguridad TLS.

---

## 1. Requisitos Previos en Windows 11

* Computadora con Windows 11 conectada a la misma red local que la computadora de Edgar.
* Disponer de permisos de Administrador en Windows.
* Contar con el archivo de certificado de la CA del laboratorio: `lab-ca.crt` (proporcionado por Edgar al desplegar el clúster).

---

## 2. Paso 1: Configurar la Resolución del Nombre `catalog.lab.test`

Dado que `catalog.lab.test` es un dominio privado de laboratorio, Windows debe saber a qué dirección IP enviar las solicitudes.

1. Abrir el menú Inicio de Windows y buscar **Bloc de notas** (o Notepad).
2. Hacer clic derecho sobre el Bloc de notas y seleccionar **Ejecutar como administrador**.
3. En el Bloc de notas, ir a `Archivo -> Abrir...` y navegar a la siguiente ruta:
   ```
   C:\Windows\System32\drivers\etc
   ```
4. En el selector de tipo de archivo (esquina inferior derecha), cambiar de "Documentos de texto (*.txt)" a **"Todos los archivos (*.*)"**.
5. Seleccionar y abrir el archivo **`hosts`**.
6. Al final del archivo, agregar una nueva línea con la IP de Edgar obtenida durante la sesión presencial:
   ```text
   <IP_DE_EDGAR>    catalog.lab.test
   ```
   *Ejemplo real:* `192.168.1.150    catalog.lab.test`
7. Guardar el archivo (`Ctrl + S`) y cerrar el Bloc de notas.

### Comprobación:
Abrir una terminal de Windows PowerShell y ejecutar:
```powershell
ping catalog.lab.test
```
Debe responder o intentar conectarse a la dirección IP de Edgar.

---

## 3. Paso 2: Importar la CA de Laboratorio en el Almacén de Windows

Para que Windows 11 (incluyendo Google Chrome, Microsoft Edge y PowerShell) confíe plenamente en el certificado HTTPS sin mostrar advertencias rojas ni requerir opciones inseguras (`--insecure`), se debe instalar el certificado raíz `lab-ca.crt` en las entidades de confianza.

### Método Rápido (PowerShell como Administrador):
1. Abrir Windows PowerShell como **Administrador**.
2. Ejecutar el siguiente comando indicando la ruta donde se guardó el archivo `lab-ca.crt`:
   ```powershell
   Import-Certificate -FilePath "C:\ruta\hacia\lab-ca.crt" -CertStoreLocation Cert:\LocalMachine\Root
   ```
3. La consola responderá confirmando que el certificado fue importado en `Root` (Entidades de certificación raíz de confianza).

### Método Visual Alternativo:
1. Hacer doble clic sobre el archivo `lab-ca.crt`.
2. En la ventana que aparece, hacer clic en **Instalar certificado...**.
3. Seleccionar **Equipo local** y hacer clic en Siguiente.
4. Seleccionar la opción **Colocar todos los certificados en el siguiente almacén**.
5. Hacer clic en **Examinar...** y elegir **Entidades de certificación raíz de confianza**.
6. Hacer clic en Aceptar, Siguiente y **Finalizar**. Aparecerá un mensaje indicando que la importación fue correcta.

---

## 4. Paso 3: Ejecutar las Pruebas de Funcionamiento con Validación TLS Estricta

Una vez que Traefik esté activo en el clúster de Edgar y el certificado importado:

1. Abrir Windows PowerShell en la carpeta del repositorio:
   ```powershell
   cd \ruta\hacia\checkout-k3s\scripts\windows
   ```
2. Ejecutar la prueba automatizada:
   ```powershell
   .\Probar-Windows-Cliente.ps1 -Direccion "<IP_DE_EDGAR>" -NombreTLS "catalog.lab.test" -Certificado "C:\ruta\hacia\lab-ca.crt" -TipoPrueba "todas" -Muestras 20
   ```

### Qué valida este script:
* **Validez TLS estricta:** No utiliza banderas de evasión; comprueba que la cadena de certificación sea íntegra.
* **Códigos de respuesta:** Verifica que `/`, `/api/healthz`, `/api/readyz`, `/api/health/deep` y `/api/products/cheapest` respondan con código `HTTP 200`.
* **Cálculo de Percentiles:** Mide la latencia de cada solicitud y calcula el percentil **p95** (el objetivo del proyecto es mantener `p95 < 200 ms`).
* **Generación de Evidencias:** Guarda un informe en formato CSV dentro de la carpeta `resultados/` para adjuntar a la entrega.

---

## 5. Solución de Problemas Comunes

| Síntoma | Causa Probable | Solución |
|---|---|---|
| `curl: (7) Failed to connect to catalog.lab.test port 443` | El firewall de Windows o de la VM de Edgar está bloqueando el puerto 443. | En la VM de Edgar, verificar con `sudo ufw status` o permitir el puerto con `sudo ufw allow 443/tcp`. |
| `curl: (60) SSL certificate problem: unable to get local issuer certificate` | El certificado `lab-ca.crt` no se importó en el almacén de entidades raíz o la ruta del archivo es errónea. | Repetir el Paso 2 verificando que se instale en `Cert:\LocalMachine\Root` o pasar `-Certificado "ruta\completa\lab-ca.crt"`. |
| `ping catalog.lab.test` no responde a la IP esperada | Error de edición o falta de permisos al guardar el archivo `hosts`. | Abrir el Bloc de notas expresamente como Administrador y verificar que no se haya guardado como `hosts.txt`. |
