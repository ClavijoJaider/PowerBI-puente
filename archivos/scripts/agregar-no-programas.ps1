[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
Add-Type -Path "$bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -Path "$bin\Microsoft.PowerBI.AdomdClient.dll"
$port = (Get-NetTCPConnection -OwningProcess (Get-Process msmdsrv | Select-Object -First 1).Id -State Listen | Select-Object -First 1).LocalPort
$s = New-Object Microsoft.AnalysisServices.Tabular.Server; $s.Connect("localhost:$port")
$m = $s.Databases[0].Model; $p = $m.Tables["Dim_Programa1"].Partitions[0]
if ($p.Source.Expression -match "NoProgramas") { "ya estaba aplicado" } else {
  [IO.File]::WriteAllText("$env:PUENTE\modelo-antes-$(Get-Date -Format HHmmss).bim", [Microsoft.AnalysisServices.Tabular.JsonSerializer]::SerializeDatabase($s.Databases[0]))
  # filas propias del informe (no existen en el flujo de datos); codigos negativos para no chocar
  $nueva = @'
in
    let
        NoProgramas = Table.FromRecords({
            [programa_sk = -1, nombre_oficial = "Intercambio", nombre_corto = "Intercambio"],
            [programa_sk = -2, nombre_oficial = "Curso Libre", nombre_corto = "Curso Libre"]}),
        Faltan = Table.SelectRows(NoProgramas, each not List.Contains(Dim_Programa1_[nombre_oficial], [nombre_oficial]))
    in
        Table.Combine({Dim_Programa1_, Faltan})
'@
  $viejo = $p.Source.Expression
  $p.Source.Expression = [regex]::Replace($viejo, "in\s+Dim_Programa1_\s*$", { $nueva })
  if ($p.Source.Expression -eq $viejo) { throw "la consulta no tiene la forma esperada" }
  $m.Tables["Dim_Programa1"].RequestRefresh("Full"); $m.Tables["Opción de emprendimiento"].RequestRefresh("Full"); $m.RequestRefresh("Calculate")
  $null = $m.SaveChanges(); "cambios aplicados"
}
$s.Disconnect()
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
$cmd = $c.CreateCommand()
$cmd.CommandText = @'
EVALUATE
VAR v = ADDCOLUMNS(VALUES(Dim_Programa1[nombre_oficial]), "e", CALCULATE(SUM('Opción de emprendimiento'[Estudiantes matriculados en los módulos ])), "n", CALCULATE(COUNTROWS('Opción de emprendimiento')))
RETURN UNION(
  SELECTCOLUMNS(FILTER(v, Dim_Programa1[nombre_oficial] IN {"Intercambio", "Curso Libre", BLANK()}), "k", Dim_Programa1[nombre_oficial] & "", "n", [n], "e", [e]),
  ROW("k", "TOTAL", "n", COUNTROWS('Opción de emprendimiento'), "e", SUM('Opción de emprendimiento'[Estudiantes matriculados en los módulos ])),
  ROW("k", "SIN CODIGO", "n", COUNTROWS(FILTER('Opción de emprendimiento', ISBLANK('Opción de emprendimiento'[programa_sk]))), "e", 0),
  ROW("k", "FILAS DIMENSION", "n", COUNTROWS(Dim_Programa1), "e", 0))
'@
$r = $cmd.ExecuteReader(); while ($r.Read()) { "$($r.GetValue(0)): filas=$($r.GetValue(1)) estudiantes=$($r.GetValue(2))" }; $c.Close()
