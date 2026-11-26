Add-Type 'using System; using System.Runtime.InteropServices; public class W { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); }'
foreach ($w in (New-Object -ComObject Shell.Application).Windows()) { $null = [W]::ShowWindow([IntPtr]$w.HWND, 6) }
Start-Sleep 3
