$m = conectar "Filantrop*(dim)*"
# su Excel apunta a una ruta que no existe: se conserva lo cargado y no bloquea Actualizar
$m.Tables["Becas y apoyo Financiero"].ExcludeFromModelRefresh = $true; $null = $m.SaveChanges(); "Becas excluida de la actualizacion"
"antes: $(conteos $m)"
foreach ($t in $m.Tables | Where-Object { $_.Partitions[0].SourceType -eq "M" -and -not $_.ExcludeFromModelRefresh }) { $t.RequestRefresh("Full") }
$m.RequestRefresh("Calculate")
try { $null = $m.SaveChanges(); "actualizacion OK" } catch { "actualizacion FALLO: $($_.Exception.Message)" }
$m = conectar "Filantrop*(dim)*"; "despues: $(conteos $m)"
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection "Data Source=localhost:$port"; $c.Open(); $cmd = $c.CreateCommand()
$cmd.CommandText = "EVALUATE ROW(`"n`", COUNTROWS(FILTER('Filantropía', ISBLANK('Filantropía'[programa_sk])))+0)"; $r = $cmd.ExecuteReader(); $null = $r.Read(); "sin programa: $($r.GetValue(0))"; $c.Close()
