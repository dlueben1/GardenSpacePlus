param([Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z0-9_]+$')][string]$Name,
    [ValidateRange(0,99999)][int]$Run=0,[switch]$Validate,[switch]$RequireWrite,[switch]$RequireTravel,[int]$MinRestoredAnimals=0)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$dir=Join-Path $root ".local\runs\$Name"
$marker=if (Test-Path "$dir\.gsp-lab") {'.gsp-lab'} else {'.ugs-lab'}
if ((Get-Content -LiteralPath "$dir\$marker") -cne $Name) {throw 'Expected disposable runtime'}
$files=Get-ChildItem -LiteralPath "$dir\logs" -Filter 'retip_*.log' | Sort-Object LastWriteTime
if ($Run) {
    $fileName='retip_{0:D3}.log' -f $Run
    $files=$files | Where-Object Name -eq $fileName
    if (!$files) {throw "Missing $fileName"}
}
if ($Validate -or $RequireWrite -or $RequireTravel -or $MinRestoredAnimals) {
    if (!$files) {throw 'No trace'}
    $latest=@($files)[-1]
    $trace=Get-Content -LiteralPath $latest.FullName -Raw
    if ($trace -match 'Unhandled guest access violation|GSP (startup_blocked|load_rejected|save_rejected|allocation_failed|backup_failed)|Match=0') {
        throw "Failure in $($latest.Name)"
    }
    $audit=[regex]::Matches($trace,'GSP reader_audit nodes=(\d+) nodeMatch=1 payloadMatch=1 rootMatch=1')
    $maps=[regex]::Matches($trace,'GSP restore nextRef=(\d+) highest=(\d+) tableBytes=(\d+)')
    $restored=[regex]::Matches($trace,'GSP budget source=restored .*?classes=(\d+),')
    if (!$audit.Count -or $audit.Count -ne $maps.Count -or $maps.Count -ne $restored.Count) {throw 'Missing completed restore or audit'}
    for ($i=0;$i -lt $maps.Count;$i++) {
        $m=$maps[$i].Groups
        $n=[int64]$m[1].Value
        if ($n -ne 1+[int64]$m[2].Value -or $n*8 -gt [int64]$m[3].Value) {throw 'Inconsistent reference table usage'}
        $animals=[int]$restored[$i].Groups[1].Value
        if ($animals -lt $MinRestoredAnimals) {throw "Restored only $animals animals"}
        Write-Output "verified $($latest.Name) restore=$i animals=$animals nodes=$($audit[$i].Groups[1].Value) refs=$($n-1)"
    }
    if ($RequireTravel -and ($maps.Count -lt 2 -or $trace -notmatch 'GSP retained reader source=')) {throw 'Missing retained reload'}
    $done=[regex]::Matches($trace,'GSP unit type=0 state=1->2 error=0')
    if ($RequireWrite -and (!$done.Count -or $done[-1].Index -lt $maps[-1].Index)) {throw 'No completed garden write after last restore'}
    Write-Output "verified completed garden writes=$($done.Count)"
    return
}
foreach ($file in $files) {
    Write-Output "[$($file.Name)]"
    Get-Content -LiteralPath $file.FullName | Where-Object {$_ -match 'U?GSP |Activated .*managed|VivaAP.*managed entry returned'} | ForEach-Object {
        $_ -replace '\] .*U?GSP ','] GSP ' -replace ' root=.*$',''
    }
}
Get-ChildItem -LiteralPath "$dir\profile" -Filter 'save.txt' -Recurse | ForEach-Object {
    $kind=if ($_.FullName -match '\\profile\\(Unlimited)?GardenSpacePlus\\') {'backup'} else {'garden'}
    Write-Output "$kind size=$($_.Length) sha256=$((Get-FileHash -LiteralPath $_.FullName).Hash)"
}