[Console]::OutputEncoding = [Text.Encoding]::UTF8
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Opci*emprendimiento.pbix" | Select-Object -First 1
"guardado $($f.LastWriteTime)"
Copy-Item -LiteralPath $f.FullName "$env:PUENTE\revision.pbix" -Force
