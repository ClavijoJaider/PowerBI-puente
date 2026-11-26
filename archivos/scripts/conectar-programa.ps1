[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
Add-Type -Path "$bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -Path "$bin\Microsoft.PowerBI.AdomdClient.dll"
$port = (Get-NetTCPConnection -OwningProcess (Get-Process msmdsrv | Select-Object -First 1).Id -State Listen | Select-Object -First 1).LocalPort
$T = "Microsoft.AnalysisServices.Tabular"
$s = New-Object "$T.Server"; $s.Connect("localhost:$port")
$db = $s.Databases[0]; $m = $db.Model
$f = $m.Tables["Opción de emprendimiento"]; $d = $m.Tables["Dim_Programa1"]
if ($f.Columns.Contains("programa_sk")) { "ya estaba aplicado"; exit }
$v = "Estudiantes matriculados en los módulos "
function dax($q) { $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open(); $cmd = $c.CreateCommand(); $cmd.CommandText = $q; $t = New-Object System.Data.DataTable; $null = (New-Object Microsoft.AnalysisServices.AdomdClient.AdomdDataAdapter $cmd).Fill($t); $c.Close(); ,$t }
function resumen($col) { $h = @{}; foreach ($r in (dax "EVALUATE SUMMARIZECOLUMNS($col, `"n`", COUNTROWS('$($f.Name)'), `"e`", SUM('$($f.Name)'[$v]))").Rows) { $h["$($r[0])"] = @([int]$r[1], [int]$r[2]) }; $h }
$antes = resumen "'$($f.Name)'[Programa]"

# respaldo del modelo (definicion, sin datos)
$bak = "$env:PUENTE\modelo-antes-$(Get-Date -Format HHmmss).bim"
[IO.File]::WriteAllText($bak, [Microsoft.AnalysisServices.Tabular.JsonSerializer]::SerializeDatabase($db))
"respaldo $bak"

# la lectura del Excel va en una consulta aparte para no chocar con el firewall de Power Query
$e = New-Object "$T.NamedExpression"; $e.Name = "Origen emprendimiento"; $e.Kind = "M"; $e.Expression = $f.Partitions[0].Source.Expression
$m.Expressions.Add($e)
$f.Partitions[0].Source.Expression = @'
let
    Base = #"Origen emprendimiento",
    Alias1 = Table.ReplaceValue(Base, "Comunicación Social-Periodismo", "Comunicación Social y Periodismo", Replacer.ReplaceValue, {"Programa"}),
    Alias2 = Table.ReplaceValue(Alias1, "Administración Ambiental", "Administración Ambiental (convenio)", Replacer.ReplaceValue, {"Programa"}),
    Dimension = Table.SelectColumns(Dim_Programa1, {"programa_sk", "nombre_oficial"}),
    Cruce = Table.NestedJoin(Alias2, {"Programa"}, Dimension, {"nombre_oficial"}, "d", JoinKind.LeftOuter),
    Codigo = Table.ExpandTableColumn(Cruce, "d", {"programa_sk"}),
    Tipo = Table.TransformColumnTypes(Codigo, {{"programa_sk", Int64.Type}}),
    Final = Table.RemoveColumns(Tipo, {"Programa"})
in
    Final
'@
$f.Columns.Remove("Programa")
$c = New-Object "$T.DataColumn"; $c.Name = "programa_sk"; $c.SourceColumn = "programa_sk"; $c.DataType = $d.Columns["programa_sk"].DataType; $c.SummarizeBy = "None"; $c.IsHidden = $true
$f.Columns.Add($c)
$r = New-Object "$T.SingleColumnRelationship"; $r.Name = [guid]::NewGuid().ToString(); $r.FromColumn = $c; $r.ToColumn = $d.Columns["programa_sk"]
$m.Relationships.Add($r)
$f.RequestRefresh("Full"); $m.RequestRefresh("Calculate")
$null = $m.SaveChanges()
"cambios aplicados"

# verificacion: mismo total y mismos valores programa por programa
$despues = resumen "Dim_Programa1[nombre_oficial]"
$alias = @{ "Comunicación Social-Periodismo" = "Comunicación Social y Periodismo"; "Administración Ambiental" = "Administración Ambiental (convenio)"; "Intercambio" = ""; "Curso Libre" = "" }
$esperado = @{}
foreach ($k in $antes.Keys) { $n = if ($alias.ContainsKey($k)) { $alias[$k] } else { $k }; if (-not $esperado[$n]) { $esperado[$n] = @(0,0) }; $esperado[$n] = @(($esperado[$n][0] + $antes[$k][0]), ($esperado[$n][1] + $antes[$k][1])) }
$mal = 0
foreach ($k in (@($esperado.Keys) + @($despues.Keys) | Sort-Object -Unique)) {
  $a = "$($esperado[$k] -join '/')"; $b = "$($despues[$k] -join '/')"; $ok = $a -eq $b; if (-not $ok) { $mal++ }
  "$(if ($ok) {'OK '} else {'MAL'}) $(if ($k) {$k} else {'(en blanco)'}): antes $a  despues $b"
}
$tot = (dax "EVALUATE ROW(`"n`", COUNTROWS('$($f.Name)'), `"e`", SUM('$($f.Name)'[$v]))").Rows[0]
"filas $($tot[0])  estudiantes $($tot[1])  diferencias $mal"
$s.Disconnect()
