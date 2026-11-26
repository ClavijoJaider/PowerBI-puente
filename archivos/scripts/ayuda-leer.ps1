$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
Get-ChildItem $bin -Filter "*PowerBI*Tabular*.dll" | ForEach-Object Name
Add-Type -Path "$bin\Microsoft.PowerBI.Tabular.dll"
$port = (Get-NetTCPConnection -OwningProcess (Get-Process msmdsrv | Select-Object -First 1).Id -State Listen | Select-Object -First 1).LocalPort
$s = New-Object Microsoft.AnalysisServices.Tabular.Server; $s.Connect("localhost:$port")
$m = $s.Databases[0].Model
foreach ($t in $m.Tables | Where-Object Name -match "emprendimiento|^Dim_") { "=== $($t.Name)"; foreach ($p in $t.Partitions) { "[$($p.SourceType) $($p.Mode) $($p.State)]"; $p.Source.Expression }; if ($t.Name -notmatch "^Dim_") { $t.Columns | ForEach-Object { "col $($_.Name) $($_.DataType) src=$($_.SourceColumn)" } } }
"=== expresiones: $(($m.Expressions | ForEach-Object Name) -join ', ')"
$s.Disconnect()
