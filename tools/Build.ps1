param([string]$Header=$env:REXFABRIC_HEADER)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (!$Header) {
    $Header=Join-Path $root '.local\api.h'
    if (!(Test-Path -LiteralPath $Header)) {
        New-Item -ItemType Directory -Path "$root\.local" -Force | Out-Null
        $url='https://raw.githubusercontent.com/SolarCookies/RexFabric/5389cd5b9e0c7f6efe56912db3b57faa271b94dc/include/rexfabric/api.h'
        Invoke-WebRequest -Uri $url -UseBasicParsing -OutFile $Header
    }
}
$hash=(Get-FileHash -LiteralPath $Header -Algorithm SHA256).Hash
if ($hash -ne '7CD0AB3BB55DA4642550139AB3CC50D5F497B8B3278D86043152A1657977D4ED') { throw 'Expected pinned RexFabric v1 header. See AGENTS.md.' }
if (Test-Path -LiteralPath "$root\build\gsp\CMakeCache.txt") {
    $cachedSource=(Get-Content "$root\build\gsp\CMakeCache.txt" | Select-String '^CMAKE_HOME_DIRECTORY:INTERNAL=').Line -replace '^CMAKE_HOME_DIRECTORY:INTERNAL=',''
    if ($cachedSource -ne $root.Replace('\','/')) {$fresh='--fresh'}
}
$flags=@()
if ($fresh) {$flags+='--fresh'}
cmake @flags -S $root -B "$root\build\gsp" -G 'Visual Studio 17 2022' -A x64 "-DREXFABRIC_HEADER=$Header"
if ($LASTEXITCODE) { throw 'Configure failed' }
cmake --build "$root\build\gsp" --config Release --parallel
if ($LASTEXITCODE) { throw 'Build failed' }
ctest --test-dir "$root\build\gsp" -C Release --output-on-failure
if ($LASTEXITCODE) { throw 'Packer tests failed' }
cmake --install "$root\build\gsp" --prefix "$root\dist" --config Release
if ($LASTEXITCODE) { throw 'Install failed' }
$folder=Join-Path $root 'dist\GardenSpacePlus'
# Publish only named artifacts, even when a previous install left other files.
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tmp="$folder.$([guid]::NewGuid()).zip"
$zip=[IO.Compression.ZipFile]::Open($tmp,[IO.Compression.ZipArchiveMode]::Create)
try {
    $files=@(
        'README.md','icon.png','manifest.json','mod.toml','plugins/GardenSpacePlus.dll','scripts/counters.lua'
        'docs/technical.md','docs/recovery.md','docs/testing.md','docs/garden-statistics.png'
    )
    foreach ($file in $files) {
        $path=Join-Path $folder $file
        if ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Linked artifact'}
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$path,"GardenSpacePlus/$file")
    }
} finally { $zip.Dispose() }
Move-Item -LiteralPath $tmp -Destination "$folder.zip" -Force
Get-FileHash "$folder.zip"
