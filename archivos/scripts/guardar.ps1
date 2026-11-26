Add-Type -AssemblyName System.Windows.Forms
Add-Type 'using System; using System.Runtime.InteropServices; public class M { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }'
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*(dim)*"
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*(dim).pbix"; $antes = $f.LastWriteTime
$null = [M]::SetForegroundWindow($p.MainWindowHandle); Start-Sleep 1; [Windows.Forms.SendKeys]::SendWait("^s"); Start-Sleep 20
$f.Refresh(); "guardado $($f.LastWriteTime) (antes $antes)"
