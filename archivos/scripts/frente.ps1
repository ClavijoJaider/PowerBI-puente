Add-Type 'using System; using System.Runtime.InteropServices; public class M { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); }'
Get-Process WindowsTerminal -ErrorAction SilentlyContinue | ForEach-Object { $null = [M]::ShowWindow($_.MainWindowHandle, 6) }
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*(dim)*"
$null = [M]::SetForegroundWindow($p.MainWindowHandle); $null = $p.CloseMainWindow(); Start-Sleep 12
