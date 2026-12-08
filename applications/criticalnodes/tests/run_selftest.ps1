# Opens the real window, saves pictures to ..\shots and quits.
Set-Location (Split-Path $PSScriptRoot)
$env:Path = "B:\ring\bin;" + $env:Path
New-Item -ItemType Directory -Force shots | Out-Null
& B:\ring\bin\ring.exe main.ring --shots shots 2>&1 | Select-Object -First 30
Get-ChildItem shots | Select-Object Name,Length
