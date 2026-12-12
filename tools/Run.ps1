param([ValidatePattern('^[A-Za-z0-9_]+$')][string]$Name='baseline',[switch]$Drive,[switch]$Fresh,[switch]$WithAP,[switch]$APFirst,[switch]$BlockBackup,[switch]$Expand,[switch]$Show,[int]$Seconds=0,[ValidateRange(0,1444)][int]$Items=0,[ValidateRange(0,160)][int]$Animals=0)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$config=Get-Content -Raw -LiteralPath "$root\.local\paths.json" | ConvertFrom-Json
if (Get-Process retip -ErrorAction SilentlyContinue) { throw 'Another ReTiP session exists' }
$game=$config.game
if ($APFirst) { $WithAP=$true; $Name+='_first' }
if ($WithAP) { $Name+='_ap' }
$runtime=Join-Path $root ".local\runs\$Name"
$profile=Join-Path $runtime 'profile'
if ($BlockBackup -and (Test-Path -LiteralPath $runtime)) {throw 'Use a new lab name to simulate an unavailable backup directory'}
if (!(Test-Path -LiteralPath $runtime)) {
    New-Item -ItemType Directory -Path "$runtime\logs","$runtime\mods",$profile | Out-Null
    New-Item -ItemType Junction -Path "$runtime\assets" -Target "$game\assets" | Out-Null
    Set-Content -LiteralPath "$runtime\retip.toml" -Encoding ASCII -Value @('ShowLaunchMenu = false','fullscreen = false','mnk_mode = true','EnableShadows = false','EnableReflections = false','EnableSceneEffects = false')
    if (!$Fresh) {
        $archive=Join-Path $config.archive 'B13EBABEBABEBABE\4D53085F'
        New-Item -ItemType Directory -Path "$profile\B13EBABEBABEBABE" | Out-Null
        Copy-Item -LiteralPath $archive -Destination "$profile\B13EBABEBABEBABE" -Recurse
    }
    if ($BlockBackup) {New-Item -ItemType File -Path "$profile\UnlimitedGardenSpacePlus" | Out-Null}
    if ($WithAP) {Copy-Item -LiteralPath "$game\mods\VivaAP" -Destination "$runtime\mods" -Recurse}
    if ($APFirst) {
        Set-Content -LiteralPath "$runtime\mods\mods.json" -Encoding ASCII -Value '{"disabled":[],"load_order":["VivaAP","UnlimitedGardenSpacePlus","GardenLab"]}'
    }
    Set-Content -LiteralPath "$runtime\.ugs-lab" -Value $Name -Encoding ASCII
}
if ((Get-Content -LiteralPath "$runtime\.ugs-lab") -cne $Name) {throw 'Not a UGS+ lab'}
foreach ($dir in $runtime,$profile,"$runtime\mods") {
    if ((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected link' }
}
foreach ($file in 'retip.exe','rexruntimerd.dll','amd_fidelityfx_dx12drel.dll','dxcompiler.dll','dxil.dll','sentry-wer.dll','TracyClientrd.dll') {
    $to=Join-Path $runtime $file
    if (!(Test-Path -LiteralPath $to)) {Copy-Item -LiteralPath (Join-Path $game $file) -Destination $to}
    if ((Get-Item -LiteralPath $to).Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Unexpected runtime link'}
}
& "$PSScriptRoot\Deploy.ps1" -Game $runtime
$info=[Diagnostics.ProcessStartInfo]::new()
$info.FileName="$runtime\retip.exe"
$info.WorkingDirectory=$runtime
$info.UseShellExecute=$false
if (!$Show) {$info.WindowStyle='Hidden';$info.CreateNoWindow=$true}
$envs=$info.EnvironmentVariables
foreach ($key in @($envs.Keys)) {if ($key -match '^(AP_|REX_|UGSP_)') {$envs.Remove($key)}}
$envs['REX_USER_DATA_ROOT']=$profile
$envs['UGSP_LAB']=$runtime
if ($Drive) {
    $header=Get-ChildItem -LiteralPath "$profile\B13EBABEBABEBABE\4D53085F\Headers\00000001" -Filter 'pinsav*.header' | Where-Object { $_.BaseName -notmatch '_jff$' } | Select-Object -First 1
    if (!$header) { throw 'Drive needs a disposable existing garden' }
    Copy-Item -LiteralPath $header.FullName -Destination "$runtime\garden.header"
    $lab="$runtime\mods\GardenLab"
    New-Item -ItemType Directory -Path "$lab\scripts" -Force | Out-Null
    Set-Content -LiteralPath "$lab\mod.toml" -Encoding ASCII -Value @('manifest_version = 1','name = "Garden Lab"','version = "0.1.0"')
    Copy-Item -LiteralPath "$PSScriptRoot\lab.lua" -Destination "$lab\scripts\lab.lua"
    $envs['UGSP_DRIVE']='1'
    $envs['UGSP_ITEMS']=[string]$Items
    $envs['UGSP_ANIMALS']=[string]$Animals
}
if ($Expand) {$envs['UGSP_EXPAND']='1'}
if ($WithAP) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip=[IO.Compression.ZipFile]::OpenRead($config.apFixture)
    try {
        $reader=[IO.StreamReader]::new($zip.GetEntry('session.json').Open())
        try { $data=$reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
    } finally {$zip.Dispose()}
    $envs['AP_LAUNCHED']='1'
    $envs['AP_SERVER']='127.0.0.1'
    $envs['AP_PORT']='1'
    $envs['AP_PLAYER']='1'
    $envs['AP_SEED']=$data.seed
    $envs['AP_SLOT']=$data.slot
    $envs['AP_PASSWORD']=''
    $envs['AP_WORLD_CONFIG']=($data.configuration | ConvertTo-Json -Compress)
}
$proc=[Diagnostics.Process]::Start($info)
Write-Output "Started PID $($proc.Id) in $runtime"
if ($Seconds -gt 0) {
    if (!$proc.WaitForExit(1000*$Seconds)) { $proc.Kill();$proc.WaitForExit() }
    $log=Get-ChildItem -LiteralPath "$runtime\logs" -Filter 'retip_*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    Get-Content -LiteralPath $log.FullName | Select-String -Pattern 'UGSP|managed entry returned|Activated .*managed|error\]' | Select-Object -Last 30 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(240,$_.Line.Length)) }
}
