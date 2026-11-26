# Lista tablas y medidas del modelo abierto. Solo lectura.
$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
$dll = Get-ChildItem $bin -Filter "*AdomdClient*.dll" | Select-Object -First 1
if (-not $dll) { Get-ChildItem $bin -Filter "*Analysis*.dll" | ForEach-Object Name; "sin AdomdClient"; exit }
Add-Type -Path $dll.FullName
$ns = if ($dll.Name -like "*PowerBI*") { "Microsoft.AnalysisServices.AdomdClient" } else { "Microsoft.AnalysisServices.AdomdClient" }
Get-Process msmdsrv | ForEach-Object {
  $port = (Get-NetTCPConnection -OwningProcess $_.Id -State Listen | Select-Object -First 1).LocalPort
  $c = New-Object "$ns.AdomdConnection" "Data Source=localhost:$port"
  $c.Open()
  function q($s) { $cmd = $c.CreateCommand(); $cmd.CommandText = $s; $t = New-Object System.Data.DataTable; $null = (New-Object "$ns.AdomdDataAdapter" $cmd).Fill($t); ,$t }
  "puerto $port ($($dll.Name))"
  $t = q 'SELECT [ID],[Name] FROM $SYSTEM.TMSCHEMA_TABLES'
  $cols = q 'SELECT [ID],[TableID],[ExplicitName],[InferredName],[Type] FROM $SYSTEM.TMSCHEMA_COLUMNS'
  $tn = @{}; foreach ($r in $t.Rows) { $tn["$($r.ID)"] = $r.Name }
  $cn = @{}; foreach ($r in $cols.Rows) { $cn["$($r.ID)"] = if ("$($r.ExplicitName)") { $r.ExplicitName } else { $r.InferredName } }
  foreach ($r in $t.Rows) { if ($r.Name -match "DateTable") { continue }
    $n = (q "EVALUATE ROW(`"n`", COUNTROWS('$($r.Name)'))").Rows[0][0]
    "- $($r.Name) ($n filas): " + (($cols.Rows | Where-Object { $_.TableID -eq $r.ID -and $_.Type -ne 3 } | ForEach-Object { $cn["$($_.ID)"] }) -join '; ') }
  "RELACIONES"
  foreach ($r in (q 'SELECT * FROM $SYSTEM.TMSCHEMA_RELATIONSHIPS').Rows) { if ($tn["$($r.ToTableID)"] -match "DateTable") { continue }
    "$($tn["$($r.FromTableID)"])[$($cn["$($r.FromColumnID)"])] -> $($tn["$($r.ToTableID)"])[$($cn["$($r.ToColumnID)"])] activa=$($r.IsActive) cardinal=$($r.FromCardinality):$($r.ToCardinality) filtro=$($r.CrossFilteringBehavior)" }
  "DAX"
  foreach ($r in (q 'SELECT [TableID],[Name],[Expression] FROM $SYSTEM.TMSCHEMA_MEASURES').Rows) { "$($r.Name) = $($r.Expression)" }
  foreach ($r in $cols.Rows | Where-Object Type -eq 2) { $e = (q "SELECT [Expression] FROM `$SYSTEM.TMSCHEMA_COLUMNS WHERE [ID]=$($r.ID)").Rows[0][0]; "col $($tn["$($r.TableID)"])[$($cn["$($r.ID)"])] = $e" }
  $c.Close()
}
