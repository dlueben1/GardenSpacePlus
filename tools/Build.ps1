param([string]$Header=$env:REXFABRIC_HEADER)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (!$Header) { $Header=Join-Path $root '.local\api.h' }
$hash=(Get-FileHash -LiteralPath $Header -Algorithm SHA256).Hash
if ($hash -ne '7CD0AB3BB55DA4642550139AB3CC50D5F497B8B3278D86043152A1657977D4ED') { throw 'Expected pinned RexFabric v1 header. See AGENTS.md.' }
cmake -S $root -B "$root\build" -G 'Visual Studio 17 2022' -A x64 "-DREXFABRIC_HEADER=$Header"
if ($LASTEXITCODE) { throw 'Configure failed' }
cmake --build "$root\build" --config Release --parallel
if ($LASTEXITCODE) { throw 'Build failed' }
cmake --install "$root\build" --prefix "$root\dist" --config Release
if ($LASTEXITCODE) { throw 'Install failed' }
$folder=Join-Path $root 'dist\UnlimitedGardenSpacePlus'
Compress-Archive -LiteralPath $folder -DestinationPath "$folder.zip" -Force
Get-FileHash "$folder.zip"
