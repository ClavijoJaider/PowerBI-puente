# Puente de Power BI para Windows

Se corre dentro de Windows, sin máquina virtual. Necesita Python 3.10 o más nuevo y Power BI Desktop.

    python pbi.py captura
    python pbi.py ps "Get-Process PBIDesktop"
    python pbi.py run scripts\estado.ps1
    python pbi.py clic 28 290
    python pbi.py teclas "^s" "nombre del informe"

Si `python` abre la Microsoft Store o no se reconoce, usa `py` en su lugar. Los scripts `.py` se corren desde esta carpeta. Los respaldos quedan en `compartida`.

Antes de usar `scripts\entrega.ps1`, cambia la ruta `C:\Users\Unibague\...` si tu usuario de Windows es otro.
