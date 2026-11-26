[Console]::OutputEncoding = [Text.Encoding]::UTF8
if (Get-Process PBIDesktop -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -like "Filantrop*") { "SIGUE ABIERTO" } else {
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*Apoyos.pbix" | Select-Object -First 1
"guardado $($f.LastWriteTime)"; Copy-Item -LiteralPath $f.FullName "$env:PUENTE\filantropia-guardado.pbix" -Force }
