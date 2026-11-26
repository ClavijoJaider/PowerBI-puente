[Console]::OutputEncoding = [Text.Encoding]::UTF8
$abierto = Get-Process PBIDesktop -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -like "Filantrop*"
if (-not $abierto) {
  $f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*Apoyos.pbix" | Select-Object -First 1
  Start-Process "$env:ProgramFiles\Microsoft Power BI Desktop\bin\PBIDesktop.exe" -ArgumentList "`"$($f.FullName)`""
  foreach ($i in 1..30) { Start-Sleep 3; $abierto = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*"; if ($abierto) { break } }
  Start-Sleep 20
}
if (-not $abierto) { "no cargo a tiempo"; exit }
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $abierto.Id }
$port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.AdomdClient.dll"
$s = New-Object Microsoft.AnalysisServices.Tabular.Server; $s.Connect("localhost:$port"); $m = $s.Databases[0].Model
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
"puerto $port"
foreach ($t in $m.Tables | Where-Object Name -notmatch "DateTable") {
  $cmd = $c.CreateCommand(); $cmd.CommandText = "EVALUATE ROW(`"n`", COUNTROWS('$($t.Name)'))"; $r = $cmd.ExecuteReader(); $null = $r.Read(); $n = $r.GetValue(0); $r.Close()
  "=== $($t.Name) ($n filas): " + (($t.Columns | Where-Object { $_.Type -ne "RowNumber" } | ForEach-Object { if ($_.Type -eq "Calculated") { "$($_.Name){=$($_.Expression)}" } else { $_.Name } }) -join "; ")
  if ($t.Name -notmatch "^Dim_") { foreach ($p in $t.Partitions) { $p.Source.Expression } }
  foreach ($x in $t.Measures) { "MEDIDA $($x.Name) = $($x.Expression)" }
}
"=== RELACIONES"
foreach ($r in $m.Relationships) { if ($r.ToTable.Name -notmatch "DateTable") { "$($r.FromTable.Name)[$($r.FromColumn.Name)] -> $($r.ToTable.Name)[$($r.ToColumn.Name)] activa=$($r.IsActive) $($r.CrossFilteringBehavior)" } }
"=== EXPRESIONES"; $m.Expressions | ForEach-Object { "$($_.Name): $($_.Expression)" }
$c.Close(); $s.Disconnect()
Copy-Item -LiteralPath (Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*Apoyos.pbix").FullName "$env:PUENTE\respaldo-filantropia.pbix" -Force
