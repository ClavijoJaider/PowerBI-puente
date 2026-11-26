---
name: powerbi-puente
description: Leer, modificar, actualizar, guardar y verificar informes abiertos en Power BI Desktop en este Windows. Úsalo cuando pidan trabajar con un .pbix, su modelo, medidas, relaciones, actualización de datos o comprobar el resultado en pantalla.
---

# Puente de Power BI

Está en `%USERPROFILE%\powerbi-puente`. Se usa desde PowerShell:

    cd $env:USERPROFILE\powerbi-puente
    python pbi.py captura                      # guarda pantalla.png; léelo para ver
    python pbi.py ps "Get-Process PBIDesktop"
    python pbi.py run scripts\ayuda-modelo.ps1 # tablas, relaciones y DAX (solo lectura)
    python pbi.py clic X Y "nombre"            # coordenadas de la captura
    python pbi.py teclas "^s" "nombre"         # guardar; sintaxis de SendKeys

`clic` y `teclas` exigen una sola ventana de Power BI que coincida con el nombre.

## Modificar el modelo

`scripts\comun.ps1` define `conectar "*nombre*"` (devuelve el modelo TOM) y `conteos`. En un .ps1 propio, cárgalo así, cambia el modelo y llama `$m.SaveChanges()`:

    Invoke-Expression (Get-Content "$env:USERPROFILE\powerbi-puente\scripts\comun.ps1" -Raw -Encoding UTF8)

Actualizar datos: `$tabla.RequestRefresh("Full"); $m.SaveChanges()`. Después guarda con `teclas "^s"`: sin eso el cambio no queda en el archivo.

## Reglas

- Antes de modificar, copia el .pbix (respaldo en `compartida`) y di qué vas a cambiar.
- Muchos scripts de `scripts` son de un informe concreto y sobrescriben archivos de Descargas: léelos antes de ejecutarlos.
- Verifica siempre: consulta los conteos antes y después, y mira una captura.
- Un error "suave" de PowerShell puede salir con código 0: lee la salida o usa `$ErrorActionPreference = "Stop"`.
