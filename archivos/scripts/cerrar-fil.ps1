[Console]::OutputEncoding = [Text.Encoding]::UTF8
$p = Get-Process PBIDesktop | Where-Object MainWindowTitle -like "Filantrop*(dim)*"
$null = $p.CloseMainWindow(); if (-not $p.WaitForExit(30000)) { "SIGUE ABIERTO"; exit }
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*(dim).pbix"; "cerrado, guardado $($f.LastWriteTime)"
Copy-Item -LiteralPath $f.FullName "$env:PUENTE\filantropia-antes-entrega.pbix" -Force
