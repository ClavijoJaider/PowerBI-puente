[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.AdomdClient.dll"
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*(dim)*"
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $p.Id }
$port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
$cmd = $c.CreateCommand()
$cmd.CommandText = @'
EVALUATE
VAR prog = ADDCOLUMNS(VALUES(Dim_Programa1[programa_sk]), "n", CALCULATE(COUNTROWS('Filantropía')))
VAR fac = ADDCOLUMNS(VALUES(Dim_Facultad2[facultad_sk]), "n", CALCULATE(COUNTROWS('Filantropía')))
VAR s = TREATAS({"2026A"}, 'Filantropía'[Semestre])
RETURN UNION(
 ROW("k", "filas", "n", COUNTROWS('Filantropía')),
 ROW("k", "sin programa", "n", COUNTROWS(FILTER('Filantropía', ISBLANK('Filantropía'[programa_sk])))+0),
 ROW("k", "suma filtro programa", "n", SUMX(prog, [n])),
 ROW("k", "suma filtro facultad", "n", SUMX(fac, [n])),
 ROW("k", "2026A filas", "n", CALCULATE(COUNTROWS('Filantropía'), s)),
 ROW("k", "2026A suma por facultad", "n", SUMX(VALUES(Dim_Facultad2[facultad_sk]), CALCULATE(COUNTROWS('Filantropía'), s))),
 ROW("k", "programa duplicado en dimension", "n", COUNTROWS(Dim_Programa1) - DISTINCTCOUNT(Dim_Programa1[programa_sk])))
'@
$r = $cmd.ExecuteReader(); while ($r.Read()) { "$($r.GetValue(0)): $($r.GetValue(1))" }; $c.Close()
