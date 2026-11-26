[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -AssemblyName System.Windows.Forms
Add-Type 'using System; using System.Runtime.InteropServices; public class M { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }'
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*(dim)*"
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $p.Id }
$port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
$s = New-Object Microsoft.AnalysisServices.Tabular.Server; $s.Connect("localhost:$port"); $m = $s.Databases[0].Model
$t = $m.Tables["Filantropía"]
if (-not $t.Measures.Contains("Registros con apoyo")) { $x = New-Object Microsoft.AnalysisServices.Tabular.Measure; $x.Name = "Registros con apoyo"; $x.Expression = "COUNTROWS('Filantropía')"; $x.FormatString = "0"; $t.Measures.Add($x); $null = $m.SaveChanges(); "medida creada" }
$s.Disconnect(); Start-Sleep 3
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*(dim).pbix"; $antes = $f.LastWriteTime
$null = [M]::SetForegroundWindow($p.MainWindowHandle); Start-Sleep 1
[Windows.Forms.SendKeys]::SendWait("{ESC}"); [Windows.Forms.SendKeys]::SendWait("^s"); Start-Sleep 15
$f.Refresh(); if ($f.LastWriteTime -le $antes) { "NO SE GUARDO"; exit 1 }
"guardado $($f.LastWriteTime)"
$null = $p.CloseMainWindow(); if (-not $p.WaitForExit(30000)) { "SIGUE ABIERTO"; exit 1 }
Copy-Item -LiteralPath $f.FullName "$env:PUENTE\filantropia-antes-filtro.pbix" -Force; "cerrado y respaldado"
