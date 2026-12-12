param(
    [Parameter(Mandatory=$true)][string]$Snapshot,
    [Parameter(Mandatory=$true)][ValidatePattern('^pinsav[A-Za-z0-9_]{1,35}$')][string]$Slot,
    [Parameter(Mandatory=$true)][string]$Destination
)
# Stage only to a new directory. Never write over a live profile.
$ErrorActionPreference='Stop'
$src=(Resolve-Path -LiteralPath $Snapshot).Path
if (Test-Path -LiteralPath "$src\by-slot\$Slot") {$src=Join-Path $src "by-slot\$Slot"}
if (Test-Path -LiteralPath $Destination) {throw 'Choose a new recovery folder'}
$plan=@{}
foreach ($part in $Slot,'pinpro') {
    $name=if ($part -eq 'pinpro') {'profile.txt'} else {'save.txt'}
    $plan["$part\$name"]="00000001\$part\$name"
    $plan["$part.header"]="Headers\00000001\$part.header"
    if (Test-Path -LiteralPath "$src\$part\__thumbnail.png") {
        $plan["$part\__thumbnail.png"]="00000001\$part\__thumbnail.png"
    }
}
foreach ($relative in $plan.Keys) {
    $file=Get-Item -LiteralPath (Join-Path $src $relative)
    if (!$file.Length -or $file.LinkType -or $file.PSIsContainer) {throw "Invalid recovery input $relative"}
}
$output=New-Item -Path $Destination -ItemType Directory
$title=Join-Path $output.FullName 'B13EBABEBABEBABE\4D53085F'
foreach ($relative in $plan.Keys) {
    $from=Join-Path $src $relative
    $to=Join-Path $title $plan[$relative]
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
    [IO.File]::Copy($from,$to,$false)
    if ((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash) {
        throw 'Incomplete copy. Do not use this output.'
    }
}
Write-Output "Staged $Slot in $($output.FullName). Verify game progress before using this copy."
