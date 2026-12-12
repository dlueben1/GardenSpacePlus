param([Parameter(Mandatory=$true)][string]$Game)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$gameDir=(Resolve-Path -LiteralPath $Game).Path
if (Get-Process retip -ErrorAction SilentlyContinue) { throw 'Close ReTiP before deployment.' }
if ((Get-FileHash -LiteralPath "$gameDir\retip.exe").Hash -ne '7F9BA911BA83B592F7AAAC6CA173C595543162B9DC97C6686374E94472E5741D' -or
    (Get-FileHash -LiteralPath "$gameDir\rexruntimerd.dll").Hash -ne 'BB60CC6B9BF8D74EE8FCACA2317C9FBA6173CE60DA9DF5CE06BB64DD58FEED0A') { throw 'Unexpected host or runtime.' }
$mods=Join-Path $gameDir 'mods'
if (!(Test-Path -LiteralPath $mods)) { New-Item -ItemType Directory -Path $mods | Out-Null }
if ((Get-Item -LiteralPath $mods).Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Refusing redirected mods folder'}
foreach ($previous in 'UnlimitedGardenSpace','UnlimitedGardenSpacePlus') {
    if ((Test-Path -LiteralPath "$mods\$previous") -and
        (!(Test-Path -LiteralPath "$mods\mods.json") -or
        $previous -notin (Get-Content -Raw -LiteralPath "$mods\mods.json" | ConvertFrom-Json).disabled)) {
        throw "Disable $previous first."
    }
}
$name='GardenSpacePlus'
$target=Join-Path $mods $name
$files=@(
    'README.md','icon.png','mod.toml','manifest.json','plugins\GardenSpacePlus.dll','scripts\counters.lua'
    'docs\technical.md','docs\recovery.md','docs\testing.md','docs\garden-statistics.png'
)
foreach ($path in $target,"$target\plugins","$target\scripts","$target\docs") {
    if ((Test-Path -LiteralPath $path) -and ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Refusing redirected target'}
}
if (Test-Path -LiteralPath $target) {
    if ((Get-Content -LiteralPath "$target\manifest.json" -Raw | ConvertFrom-Json).name -cne $name) { throw 'Foreign destination' }
} else { New-Item -ItemType Directory -Path "$target\plugins" | Out-Null }
New-Item -ItemType Directory -Path "$target\scripts","$target\docs" -Force | Out-Null
foreach ($file in $files) {
    $dest=Join-Path $target $file
    if (Test-Path -LiteralPath $dest) {
        $item=Get-Item -LiteralPath $dest
        if ($item.PSIsContainer -or $item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Refusing linked or unexpected file'}
    }
    Copy-Item -LiteralPath "$root\dist\$name\$file" -Destination $dest
}
Write-Output "Deployed to $target"
