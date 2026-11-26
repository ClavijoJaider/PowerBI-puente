"""clic.py X Y : clic en Windows (coordenadas de la captura original) y nueva captura."""
import sys, subprocess
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import pbi
x, y = map(int, sys.argv[1:3])
pbi.ps(f'''Add-Type 'using System; using System.Runtime.InteropServices; public class M {{ [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }}'
$null = [M]::SetProcessDPIAware()
$null = [M]::SetForegroundWindow((Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*").MainWindowHandle)
Start-Sleep 1; $null = [M]::SetCursorPos({x}, {y}); Start-Sleep -Milliseconds 200
[M]::mouse_event(2,0,0,0,[UIntPtr]::Zero); [M]::mouse_event(4,0,0,0,[UIntPtr]::Zero); Start-Sleep 8''')
pbi.captura()
