$m = conectar "*emprendimiento*"
"antes: $(conteos $m)"
foreach ($t in $m.Tables | Where-Object { $_.Partitions[0].SourceType -eq "M" }) { $t.RequestRefresh("Full") }
$m.RequestRefresh("Calculate"); $null = $m.SaveChanges()
"actualizacion OK"; "despues: $(conteos $m)"
