[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.AdomdClient.dll"
$port = (Get-NetTCPConnection -OwningProcess (Get-Process msmdsrv | Select-Object -First 1).Id -State Listen | Select-Object -First 1).LocalPort
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
function q($s) { $cmd = $c.CreateCommand(); $cmd.CommandText = $s; $t = New-Object System.Data.DataTable; $null = (New-Object Microsoft.AnalysisServices.AdomdClient.AdomdDataAdapter $cmd).Fill($t); ,$t }
$col = "Estudiantes matriculados en los m$([char]0xF3)dulos "
$tabla = "Opci$([char]0xF3)n de emprendimiento"
# El modelo ya guarda programa_sk (no el nombre) en la tabla de hechos.
$fact = (q "EVALUATE SUMMARIZECOLUMNS('$tabla'[programa_sk], `"n`", COUNTROWS('$tabla'), `"est`", SUM('$tabla'[$col]))").Rows
$dim = (q "EVALUATE Dim_Programa1").Rows
$porSk = @{}; foreach ($d in $dim) { $porSk["$($d['Dim_Programa1[programa_sk]'])"] = $d }
"programas en hechos: $($fact.Count)  total estudiantes: $(($fact | ForEach-Object { $_[2] } | Measure-Object -Sum).Sum)"
foreach ($f in $fact) {
  $d = $porSk["$($f[0])"]
  "sk=$($f[0]) | filas=$($f[1]) est=$($f[2]) | " + $(if ($d) { "'$($d['Dim_Programa1[nombre_corto]'])' $($d['Dim_Programa1[nivel_formacion]']) $($d['Dim_Programa1[estado]']) fac=$($d['Dim_Programa1[facultad_sk]'])" } else { "SIN PROGRAMA EN LA DIMENSION" })
}
"--- DIM"
$dim | ForEach-Object { "$($_['Dim_Programa1[programa_sk]'])|$($_['Dim_Programa1[nombre_oficial]'])|$($_['Dim_Programa1[nombre_corto]'])|$($_['Dim_Programa1[nivel_formacion]'])|$($_['Dim_Programa1[estado]'])" } | Where-Object { $_ -match "Pregrado|Profesional|Universitari|Tecn" }
"--- FACULTAD"
(q "EVALUATE Dim_Facultad2").Rows | ForEach-Object { "$($_[0])|$($_[1])|$($_[2])" }
$c.Close()
