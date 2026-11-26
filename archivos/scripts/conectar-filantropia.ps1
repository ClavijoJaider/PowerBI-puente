[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
Add-Type -Path "$bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -Path "$bin\Microsoft.PowerBI.AdomdClient.dll"
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*"
if (-not $p) { throw "no veo abierto Filantropia" }
$srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $p.Id }
$port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
$T = "Microsoft.AnalysisServices.Tabular"
$s = New-Object "$T.Server"; $s.Connect("localhost:$port"); $db = $s.Databases[0]; $m = $db.Model
$f = $m.Tables["Filantropía"]
$dp = @($m.Tables | Where-Object Name -like "Dim_Programa*"); $df = @($m.Tables | Where-Object Name -like "Dim_Facultad*")
if ($dp.Count -ne 1 -or $df.Count -ne 1) { throw "tablas dim: $(($m.Tables | ForEach-Object Name) -join ', ')" }
$dp = $dp[0]; $df = $df[0]
if ($f.Columns.Contains("programa_sk")) { "ya estaba aplicado"; exit }
function dax($q) { $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open(); $cmd = $c.CreateCommand(); $cmd.CommandText = $q; $t = New-Object System.Data.DataTable; $null = (New-Object Microsoft.AnalysisServices.AdomdClient.AdomdDataAdapter $cmd).Fill($t); $c.Close(); ,$t }

# palabra clave -> nombre oficial (el orden importa)
$reglas = @(
 @("FINANC","Administración Financiera"), @("NEGOCIOS","Administración de Negocios Internacionales"), @("PRESAS","Administración de Empresas"),
 @("CONTADUR","Contaduría Pública"), @("ECONOM","Economía"), @("MERCADEO","Mercadeo"), @("SISTEMAS","Ingeniería de Sistemas"),
 @("INDUSTRIAL","Ingeniería Industrial"), @("ELECTR","Ingeniería Electrónica"), @("CIVIL","Ingeniería Civil"), @("MEC","Ingeniería Mecánica"),
 @("ANAL","Ingeniería en Analítica de Datos"), @("PSICOLOG","Psicología"), @("COMUNICAC","Comunicación Social y Periodismo"),
 @("DISE","Diseño"), @("BIOLOG","Biología Ambiental"), @("CIENCIA POL","Ciencia Política"), @("DERECHO","Derecho"), @("ARQUITECT","Arquitectura"))
function oficial($t) { foreach ($r in $reglas) { if ("$t".IndexOf($r[0], [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $r[1] } }; "" }

$esperado = @{}
foreach ($r in (dax "EVALUATE SUMMARIZECOLUMNS('Filantropía'[Programa], `"n`", COUNTROWS('Filantropía'))").Rows) { $esperado[(oficial $r[0])] += [int]$r[1] }
$nombres = (dax "EVALUATE VALUES('$($dp.Name)'[nombre_oficial])").Rows | ForEach-Object { $_[0] }
$faltan = @($esperado.Keys | Where-Object { $nombres -cnotcontains $_ })
if ($faltan.Count) { throw "sin pareja en la dimension: [$($faltan -join '] [')] filas=$(($faltan | ForEach-Object { $esperado[$_] }) -join ',')" }
$total = [int](dax "EVALUATE ROW(`"n`", COUNTROWS('Filantropía'))").Rows[0][0]

$bak = "$env:PUENTE\filantropia-antes-$(Get-Date -Format HHmmss).bim"
[IO.File]::WriteAllText($bak, [Microsoft.AnalysisServices.Tabular.JsonSerializer]::SerializeDatabase($db)); "respaldo $bak"

$e = New-Object "$T.NamedExpression"; $e.Name = "Origen filantropia"; $e.Kind = "M"; $e.Expression = $f.Partitions[0].Source.Expression
$m.Expressions.Add($e)
$lista = ($reglas | ForEach-Object { "{`"$($_[0])`", `"$($_[1])`"}" }) -join ", "
$f.Partitions[0].Source.Expression = @"
let
    Base = #"Origen filantropia",
    Reglas = {$lista},
    Oficial = (t) => List.First(List.Select(Reglas, each Text.Contains(t ?? "", _{0}, Comparer.OrdinalIgnoreCase)), {null, null}){1},
    Normalizado = Table.AddColumn(Base, "oficial", each Oficial([Programa]), type text),
    Dimension = Table.SelectColumns($($dp.Name), {"programa_sk", "nombre_oficial"}),
    Cruce = Table.NestedJoin(Normalizado, {"oficial"}, Dimension, {"nombre_oficial"}, "d", JoinKind.LeftOuter),
    Codigo = Table.ExpandTableColumn(Cruce, "d", {"programa_sk"}),
    Tipo = Table.TransformColumnTypes(Codigo, {{"programa_sk", Int64.Type}}),
    Final = Table.RemoveColumns(Tipo, {"Programa", "Facultad", "oficial"})
in
    Final
"@
foreach ($n in "Programa", "Facultad") { $f.Columns.Remove($n) }
$c = New-Object "$T.DataColumn"; $c.Name = "programa_sk"; $c.SourceColumn = "programa_sk"; $c.DataType = $dp.Columns["programa_sk"].DataType; $c.SummarizeBy = "None"; $c.IsHidden = $true
$f.Columns.Add($c)
function relacionar($desde, $hacia) { if (-not ($m.Relationships | Where-Object { $_.FromColumn.Table.Name -eq $desde.Table.Name -and $_.ToColumn.Table.Name -eq $hacia.Table.Name })) { $r = New-Object "$T.SingleColumnRelationship"; $r.Name = [guid]::NewGuid().ToString(); $r.FromColumn = $desde; $r.ToColumn = $hacia; $m.Relationships.Add($r) } }
relacionar $c $dp.Columns["programa_sk"]
relacionar $dp.Columns["facultad_sk"] $df.Columns["facultad_sk"]
$f.RequestRefresh("Full"); $m.RequestRefresh("Calculate")
$null = $m.SaveChanges(); "cambios aplicados"

$despues = @{}
foreach ($r in (dax "EVALUATE SUMMARIZECOLUMNS('$($dp.Name)'[nombre_oficial], `"n`", COUNTROWS('Filantropía'))").Rows) { $despues["$($r[0])"] = [int]$r[1] }
$mal = 0
foreach ($k in (@($esperado.Keys) + @($despues.Keys) | Sort-Object -Unique)) { $ok = $esperado[$k] -eq $despues[$k]; if (-not $ok) { $mal++ }; "$(if ($ok) {'OK '} else {'MAL'}) $k : $($esperado[$k]) / $($despues[$k])" }
"--- facultad"
(dax "EVALUATE SUMMARIZECOLUMNS('$($df.Name)'[facultad], `"n`", COUNTROWS('Filantropía'))").Rows | ForEach-Object { "$($_[0]) : $($_[1])" }
"filas antes $total despues $((dax "EVALUATE ROW(`"n`", COUNTROWS('Filantropía'))").Rows[0][0])  diferencias $mal"
$s.Disconnect()
