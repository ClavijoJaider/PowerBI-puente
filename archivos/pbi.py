"""Puente de Power BI para Windows. Uso: pbi.py captura | ps "comando" | run archivo.ps1 | clic X Y [titulo] | teclas "^s" [titulo]"""
import os, subprocess, sys, tempfile
from pathlib import Path

BASE = Path(__file__).resolve().parent
COMP = BASE / "compartida"  # respaldos y entregas; los scripts la leen como $env:PUENTE
UTF8 = "[Console]::OutputEncoding = [Text.Encoding]::UTF8\n"
FOTO = """Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type 'using System.Runtime.InteropServices; public class D { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }'
$null = [D]::SetProcessDPIAware()
$r = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$b = New-Object System.Drawing.Bitmap $r.Width, $r.Height
[System.Drawing.Graphics]::FromImage($b).CopyFromScreen($r.Location, [System.Drawing.Point]::Empty, $r.Size)
$b.Save($env:FOTO)"""

# Trae al frente la ventana de Power BI y no hace nada si no lo logra: así no se escribe en otra ventana.
FRENTE = """$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms
Add-Type 'using System; using System.Runtime.InteropServices; public class M { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e); [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e); [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p); }'
$null = [M]::SetProcessDPIAware()
$v = @(Get-Process PBIDesktop -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like "*$env:TITULO*" })
if ($v.Count -ne 1) { throw "Hay $($v.Count) ventanas de Power BI que coinciden con '$env:TITULO'; se necesita exactamente una." }
$h = $v[0].MainWindowHandle
if ([M]::IsIconic($h)) { $null = [M]::ShowWindow($h, 9) }
# Una pulsacion de Alt permite a un proceso de fondo cambiar la ventana activa.
[M]::keybd_event(0x12,0,0,[UIntPtr]::Zero); $null = [M]::SetForegroundWindow($h); [M]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
Start-Sleep 1
$duenio = [uint32]0; $null = [M]::GetWindowThreadProcessId([M]::GetForegroundWindow(), [ref]$duenio)
if ($duenio -ne $v[0].Id) { throw "No se pudo poner Power BI al frente; no se envio nada." }
"""

def clic(x, y, titulo=""):
    ps(FRENTE + f"""$null = [M]::SetCursorPos({int(x)}, {int(y)}); Start-Sleep -Milliseconds 200
[M]::mouse_event(2,0,0,0,[UIntPtr]::Zero); [M]::mouse_event(4,0,0,0,[UIntPtr]::Zero); Start-Sleep 3""", titulo=titulo)
    captura()

def teclas(texto, titulo=""):
    ps(FRENTE + "[System.Windows.Forms.SendKeys]::SendWait($env:TECLAS); Start-Sleep 3", titulo=titulo, teclas=texto)
    captura()

def ps(comando, espera=60, titulo="", teclas=""):
    for s in (sys.stdout, sys.stderr): s.reconfigure(encoding="utf-8")
    COMP.mkdir(exist_ok=True)
    env = {**os.environ, "PUENTE": str(COMP), "FOTO": str(BASE / "pantalla.png"), "TITULO": titulo, "TECLAS": teclas}
    with tempfile.TemporaryDirectory() as d:
        orden = Path(d) / "orden.ps1"
        orden.write_text(UTF8 + comando, encoding="utf-8-sig")
        try:
            r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(orden)],
                               env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=espera)
        except subprocess.TimeoutExpired:
            sys.exit(f"PowerShell no terminó en {espera} s.")
    print(r.stdout.decode("utf-8-sig", errors="replace"), end="")
    if r.returncode: sys.exit(r.returncode)

def run(archivo):
    f = Path(archivo)
    if not f.is_file(): f = BASE / archivo  # también desde otra carpeta
    if not f.is_file(): sys.exit(f"No existe el script: {archivo}")
    ps(f.read_text(encoding="utf-8-sig"), espera=300)

def captura():
    ps(FOTO)
    print(BASE / "pantalla.png")

if __name__ == "__main__":
    match sys.argv[1:]:
        case ["captura"]: captura()
        case ["ps", comando]: ps(comando)
        case ["run", archivo]: run(archivo)
        case ["clic", x, y, *t] if len(t) < 2: clic(x, y, *t)
        case ["teclas", texto, *t] if len(t) < 2: teclas(texto, *t)
        case _: sys.exit(__doc__)
