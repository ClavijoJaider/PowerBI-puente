[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\Microsoft.PowerBI.AdomdClient.dll"
function dax($titulo, $q) {
  $p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like $titulo
  $srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $p.Id }
  $port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
  $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
  $cmd = $c.CreateCommand(); $cmd.CommandText = $q; $t = New-Object System.Data.DataTable; $null = (New-Object Microsoft.AnalysisServices.AdomdClient.AdomdDataAdapter $cmd).Fill($t); $c.Close(); ,$t }
function norm($s) { (("$s".Normalize("FormD") -replace "\p{Mn}","") -replace "\s+"," ").Trim().ToUpper() }
$dim = (dax "*emprendimiento*" "EVALUATE Dim_Programa1").Rows
$h = (dax "Filantrop*" "EVALUATE SUMMARIZECOLUMNS('Filantropía'[Programa], 'Filantropía'[Facultad], `"n`", COUNTROWS('Filantropía'))").Rows
"combinaciones $($h.Count)"
foreach ($r in ($h | Sort-Object { $_[0] })) {
  $k = norm $r[0]
  $ex = @($dim | Where-Object { "$($_['Dim_Programa1[nombre_oficial]'])" -ceq "$($r[0])" })
  $ap = @($dim | Where-Object { (norm $_['Dim_Programa1[nombre_oficial]']) -eq $k -or (norm $_['Dim_Programa1[nombre_corto]']) -eq $k })
  $m = if ($ex.Count -eq 1) { "EXACTO sk=$($ex[0]['Dim_Programa1[programa_sk]'])" } elseif ($ap.Count) { "PARECIDO " + (($ap | ForEach-Object { "sk=$($_['Dim_Programa1[programa_sk]']) $($_['Dim_Programa1[nombre_oficial]'])" }) -join " / ") } else { "NO" }
  "[$($r[0])] [$($r[1])] n=$($r[2]) -> $m"
}
$t = (dax "Filantrop*" "EVALUATE ROW(`"f`", COUNTROWS('Filantropía'), `"n`", COUNT('Filantropía'[Nombre estudiante]), `"b`", COUNT('Filantropía'[Nombre beca]))").Rows[0]
"filas=$($t[0]) con nombre=$($t[1]) con beca=$($t[2])"
