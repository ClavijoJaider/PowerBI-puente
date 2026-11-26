[Console]::OutputEncoding = [Text.Encoding]::UTF8
if (Get-Process PBIDesktop -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -like "Filantrop*(dim)*") { "SIGUE ABIERTO"; exit 1 }
$f = Get-ChildItem "$env:USERPROFILE\Downloads\Filantrop*(dim).pbix"
Copy-Item -LiteralPath "$env:PUENTE\filantropia-filtrado.pbix" $f.FullName -Force
Start-Process "$env:ProgramFiles\Microsoft Power BI Desktop\bin\PBIDesktop.exe" -ArgumentList "`"$($f.FullName)`""
Start-Sleep 55
Get-Process PBIDesktop | Select-Object MainWindowTitle | Format-Table -AutoSize
