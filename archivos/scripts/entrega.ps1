[Console]::OutputEncoding = [Text.Encoding]::UTF8
$d = "$env:USERPROFILE\Downloads"
foreach ($x in @(@("Opci*emprendimiento.pbix","entrega-emp.pbix"), @("Filantrop*(dim).pbix","entrega-fil.pbix"))) {
  $f = Get-ChildItem (Join-Path $d $x[0]) | Select-Object -First 1
  "$($f.Name) guardado $($f.LastWriteTime)"; Copy-Item -LiteralPath $f.FullName "$env:PUENTE\$($x[1])" -Force }
"abiertos: " + ((Get-Process PBIDesktop -ErrorAction SilentlyContinue | ForEach-Object MainWindowTitle) -join " | ")
"Excel de Becas existe en la ruta del informe: " + (Test-Path "C:\Users\Unibague\Downloads\Becas y Apoyo Financiero.xlsx")
Get-ChildItem $env:USERPROFILE -Recurse -Filter "Becas y Apoyo Financiero*.xlsx" -ErrorAction SilentlyContinue | ForEach-Object FullName
