param([Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z0-9_]+$')][string]$Name)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$dir=Join-Path $root ".local\runs\$Name"
if ((Get-Content -LiteralPath "$dir\.ugs-lab") -cne $Name) {throw 'Expected disposable runtime'}
$files=Get-ChildItem -LiteralPath "$dir\logs" -Filter 'retip_*.log' | Sort-Object LastWriteTime
foreach ($file in $files) {
    Write-Output "[$($file.Name)]"
    Get-Content -LiteralPath $file.FullName | Where-Object {$_ -match 'UGSP |Activated .*managed|VivaAP.*managed entry returned'} | ForEach-Object {
        $_ -replace '\] .*UGSP ','] UGSP ' -replace ' root=.*$',''
    }
}
Get-ChildItem -LiteralPath "$dir\profile" -Filter 'save.txt' -Recurse | ForEach-Object {
    $kind=if ($_.FullName.StartsWith("$dir\profile\UnlimitedGardenSpacePlus\")) {'backup'} else {'garden'}
    Write-Output "$kind size=$($_.Length) sha256=$((Get-FileHash -LiteralPath $_.FullName).Hash)"
}