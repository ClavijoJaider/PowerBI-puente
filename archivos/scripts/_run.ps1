[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"
$bin = "$env:ProgramFiles\Microsoft Power BI Desktop\bin"
Add-Type -Path "$bin\Microsoft.PowerBI.Tabular.dll"
Add-Type -Path "$bin\Microsoft.PowerBI.AdomdClient.dll"
function conectar($titulo) {
  $script:p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like $titulo
  if (-not $script:p) { throw "no esta abierto $titulo" }
  $srv = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "msmdsrv.exe" -and $_.ParentProcessId -eq $script:p.Id }
  $script:port = (Get-NetTCPConnection -OwningProcess $srv.ProcessId -State Listen | Select-Object -First 1).LocalPort
  $s = New-Object Microsoft.AnalysisServices.Tabular.Server; $s.Connect("localhost:$($script:port)"); $s.Databases[0].Model }
function conteos($m) {
  $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open()
  ($m.Tables | Where-Object Name -notmatch "DateTable" | Sort-Object Name | ForEach-Object {
    $q = "EVALUATE ROW(`"n`", COUNTROWS('$($_.Name)'))"
    if ($_.Name -eq "Opción de emprendimiento") { $q = "EVALUATE ROW(`"n`", COUNTROWS('$($_.Name)') & `" est=`" & SUM('$($_.Name)'[Estudiantes matriculados en los módulos ]))" }
    $cmd = $c.CreateCommand(); $cmd.CommandText = $q; $r = $cmd.ExecuteReader(); $null = $r.Read(); "$($_.Name)=$($r.GetValue(0))"; $r.Close() }) -join "; "
  $c.Close() }
$m = conectar "*emprendimiento*"
"antes: $(conteos $m)"
foreach ($t in $m.Tables | Where-Object { $_.Partitions[0].SourceType -eq "M" }) { $t.RequestRefresh("Full") }
$m.RequestRefresh("Calculate"); $null = $m.SaveChanges()
"actualizacion OK"; "despues: $(conteos $m)"
