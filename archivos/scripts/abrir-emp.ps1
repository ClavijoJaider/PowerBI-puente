$f = Get-ChildItem "$env:USERPROFILE\Downloads\Opci*emprendimiento.pbix"
Start-Process "$env:ProgramFiles\Microsoft Power BI Desktop\bin\PBIDesktop.exe" -ArgumentList "`"$($f.FullName)`""
Start-Sleep 90
