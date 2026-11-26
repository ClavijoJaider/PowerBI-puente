[Console]::OutputEncoding = [Text.Encoding]::UTF8
$d = "$env:USERPROFILE\Downloads"
$base = (Get-ChildItem "$d\Filantrop*Apoyos.pbix" | Select-Object -First 1).BaseName
$dest = Join-Path $d "$base (dim).pbix"
if (Test-Path -LiteralPath $dest) { "ya existe $dest"; exit 1 }
Copy-Item -LiteralPath "$env:PUENTE\filantropia-corregido.pbix" $dest
Start-Process "$env:ProgramFiles\Microsoft Power BI Desktop\bin\PBIDesktop.exe" -ArgumentList "`"$dest`""
Start-Sleep 50
Get-Process PBIDesktop | Select-Object Id, MainWindowTitle | Format-Table -AutoSize
