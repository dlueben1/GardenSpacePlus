param([ValidatePattern('^[A-Za-z0-9_]+$')][string]$Name='baseline',[switch]$Drive,[switch]$Observe,[switch]$Menus,[switch]$Fresh,[switch]$WithAP,[switch]$APFirst,[switch]$BlockBackup,[switch]$Expand,[switch]$Show,[int]$Seconds=0,[ValidateRange(0,1444)][int]$Items=0,[ValidateRange(0,160)][int]$Animals=0,[switch]$Mixed,[switch]$Jff,[switch]$Court,[switch]$Travel,[switch]$SwitchGarden,[switch]$Farm,
    [string]$RestoreFrom,[switch]$InterruptWrite,
    [ValidateSet('GSP','Stock','Original')][string]$Producer='GSP',
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$ImportLab,
    [ValidateSet('None','First','Last','Disabled','Persisted','Hook','Version','Allocation','Reader','Corrupt')][string]$Check='None')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$config=Get-Content -Raw -LiteralPath "$root\.local\paths.json" | ConvertFrom-Json
if (Get-Process retip -ErrorAction SilentlyContinue) { throw 'Another ReTiP session exists' }
$game=$config.game
if ($APFirst) { $WithAP=$true; $Name+='_first' }
if ($WithAP) { $Name+='_ap' }
$runtime=Join-Path $root ".local\runs\$Name"
$profile=Join-Path $runtime 'profile'
if ($Menus) {
    if (!$Drive -or $Court -or $Travel -or $Farm -or $InterruptWrite) {throw 'Menus requires its own -Drive run'}
    $SwitchGarden=$true
}
if ($Observe -and ($Drive -or !$Show -or !$Expand -or $Seconds -or (Test-Path -LiteralPath $runtime))) {
    throw 'Observation requires -Show -Expand, a new lab, no driver and no timeout'
}
if ($Producer -ne 'GSP' -and ($Expand -or $WithAP -or $Fresh -or $RestoreFrom -or $ImportLab -or $Check -ne 'None' -or (Test-Path -LiteralPath $runtime))) {
    throw 'Stock and original-mod production require a new archive-only lab'
}
if ($ImportLab) {
    if (!$Expand -or $RestoreFrom -or $Fresh -or (Test-Path -LiteralPath $runtime)) {throw 'Use a new expanded import lab'}
    $source=Join-Path $root ".local\runs\$ImportLab"
    if ((Get-Content -LiteralPath "$source\.gsp-lab") -cne $ImportLab) {throw 'Expected a marked source lab'}
}
if ($RestoreFrom -and (Test-Path -LiteralPath $runtime)) {throw 'Restore only to a new lab'}
if ($InterruptWrite -and (!$RestoreFrom -or !$Drive -or !$Expand -or $Seconds -lt 1)) {
    throw 'Interruption test requires a new restored lab, -Drive, -Expand and a timeout'
}
if ($BlockBackup -and (Test-Path -LiteralPath $runtime)) {throw 'Use a new lab name to simulate an unavailable backup directory'}
if (!(Test-Path -LiteralPath $runtime)) {
    New-Item -ItemType Directory -Path "$runtime\logs","$runtime\mods" | Out-Null
    if ($RestoreFrom) {
        $slots=if (Test-Path -LiteralPath "$RestoreFrom\by-slot") {Join-Path $RestoreFrom 'by-slot'} else {$RestoreFrom}
        $slot=Get-ChildItem -LiteralPath $slots -Directory -Filter 'pinsav*' | Where-Object { ($_.Name.EndsWith('_jff')) -eq [bool]$Jff } | Select-Object -First 1
        if (!$slot) {throw 'Missing snapshot slot'}
        & "$PSScriptRoot\Recover.ps1" -Snapshot $RestoreFrom -Slot $slot.Name -Destination $profile
    } else {New-Item -ItemType Directory -Path $profile | Out-Null}
    New-Item -ItemType Junction -Path "$runtime\assets" -Target "$game\assets" | Out-Null
    Set-Content -LiteralPath "$runtime\retip.toml" -Encoding ASCII -Value @('ShowLaunchMenu = false','fullscreen = false','mnk_mode = true','EnableShadows = false','EnableReflections = false','EnableSceneEffects = false')
    if (!$Fresh -and !$RestoreFrom) {
        $archive=Join-Path $config.archive 'B13EBABEBABEBABE\4D53085F'
        if ($ImportLab) { $archive=Join-Path $source 'profile\B13EBABEBABEBABE\4D53085F' }
        New-Item -ItemType Directory -Path "$profile\B13EBABEBABEBABE" | Out-Null
        Copy-Item -LiteralPath $archive -Destination "$profile\B13EBABEBABEBABE" -Recurse
    }
    if ($BlockBackup) {New-Item -ItemType File -Path "$profile\GardenSpacePlus" | Out-Null}
    if ($WithAP) {Copy-Item -LiteralPath "$game\mods\VivaAP" -Destination "$runtime\mods" -Recurse}
    if ($APFirst) {
        Set-Content -LiteralPath "$runtime\mods\mods.json" -Encoding ASCII -Value '{"disabled":[],"load_order":["VivaAP","GardenSpacePlus","GardenLab"]}'
    }
    Set-Content -LiteralPath "$runtime\.gsp-lab" -Value $Name -Encoding ASCII
}
if ((Get-Content -LiteralPath "$runtime\.gsp-lab") -cne $Name) {throw 'Not a GSP lab'}
foreach ($dir in $runtime,$profile,"$runtime\mods") {
    if ((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected link' }
}
foreach ($file in 'retip.exe','rexruntimerd.dll','amd_fidelityfx_dx12drel.dll','dxcompiler.dll','dxil.dll','sentry-wer.dll','TracyClientrd.dll') {
    $to=Join-Path $runtime $file
    if (!(Test-Path -LiteralPath $to)) {Copy-Item -LiteralPath (Join-Path $game $file) -Destination $to}
    if ((Get-Item -LiteralPath $to).Attributes -band [IO.FileAttributes]::ReparsePoint) {throw 'Unexpected runtime link'}
}
if ($Producer -eq 'GSP') {
    & "$PSScriptRoot\Deploy.ps1" -Game $runtime
} elseif ($Producer -eq 'Original') {
    Copy-Item -LiteralPath "$game\mods\UnlimitedGardenSpace" -Destination "$runtime\mods" -Recurse
}
if ($Check -in 'First','Last','Disabled','Persisted') {
    $original='UnlimitedGardenSpace'
    if (!(Test-Path -LiteralPath "$runtime\mods\$original")) {
        Copy-Item -LiteralPath "$game\mods\$original" -Destination "$runtime\mods" -Recurse
    }
    $list=@{disabled=@();load_order=@($original,'GardenSpacePlus')}
    if ($Check -eq 'Last') {$list.load_order=@('GardenSpacePlus',$original)}
    if ($Check -in 'Disabled','Persisted') {$list.disabled=@('unlimitedgardenspace')}
    $list | ConvertTo-Json | Set-Content -LiteralPath "$runtime\mods\mods.json" -Encoding ASCII
    if ($Check -eq 'Persisted') {Add-Content -LiteralPath "$runtime\retip.toml" -Encoding ASCII -Value 'UnlimitedGardenSpace = true'}
}
$info=[Diagnostics.ProcessStartInfo]::new()
$info.FileName="$runtime\retip.exe"
$info.WorkingDirectory=$runtime
$info.UseShellExecute=$false
if (!$Show) {$info.WindowStyle='Hidden';$info.CreateNoWindow=$true}
$envs=$info.EnvironmentVariables
foreach ($key in @($envs.Keys)) {if ($key -match '^(AP_|REX_|GSP_)') {$envs.Remove($key)}}
$envs['REX_USER_DATA_ROOT']=$profile
$envs['GSP_LAB']=$runtime
$envs['GSP_FAILURE']=$Check.ToLowerInvariant()
if ($Observe -or ($Drive -and ($Court -or $Menus))) {
    $watch="$runtime\mods\GardenObserver"
    New-Item -ItemType Directory -Path "$watch\scripts" -Force | Out-Null
    Set-Content -LiteralPath "$watch\mod.toml" -Encoding ASCII -Value @('manifest_version = 1','name = "Garden Observer"','version = "0.2.0"')
    Copy-Item -LiteralPath "$PSScriptRoot\observe.lua" -Destination "$watch\scripts\observe.lua"
    $envs['GSP_OBSERVE']='1'
}
if ($Drive) {
    $header=Get-ChildItem -LiteralPath "$profile\B13EBABEBABEBABE\4D53085F\Headers\00000001" -Filter 'pinsav*.header' | Where-Object { ($_.BaseName -match '_jff$') -eq [bool]$Jff } | Select-Object -First 1
    if (!$header) { throw 'Drive needs a disposable existing garden' }
    Copy-Item -LiteralPath $header.FullName -Destination "$runtime\garden.header"
    if ($SwitchGarden) {
        $other=Get-ChildItem -LiteralPath "$profile\B13EBABEBABEBABE\4D53085F\Headers\00000001" -Filter 'pinsav*.header' | Where-Object { ($_.BaseName -match '_jff$') -ne [bool]$Jff } | Select-Object -First 1
        if (!$other) {throw 'SwitchGarden needs both regular and JFF slots'}
        Copy-Item -LiteralPath $other.FullName -Destination "$runtime\other.header"
    }
    $lab="$runtime\mods\GardenLab"
    New-Item -ItemType Directory -Path "$lab\scripts" -Force | Out-Null
    Set-Content -LiteralPath "$lab\mod.toml" -Encoding ASCII -Value @('manifest_version = 1','name = "Garden Lab"','version = "0.2.0"')
    Copy-Item -LiteralPath "$PSScriptRoot\lab.lua" -Destination "$lab\scripts\lab.lua"
    $envs['GSP_DRIVE']='1'
    foreach ($mode in 'Mixed','Jff','Court','Travel','SwitchGarden','Farm','Menus') {
        if ((Get-Variable -Name $mode -ValueOnly).IsPresent) {$envs['GSP_'+$mode.ToUpperInvariant()]='1'}
    }
    $envs['GSP_ITEMS']=[string]$Items
    $envs['GSP_ANIMALS']=[string]$Animals
}
if ($Expand) {$envs['GSP_EXPAND']='1'}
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
    if ($InterruptWrite) {
        $watch=[Diagnostics.Stopwatch]::StartNew()
        while (!$proc.HasExited -and $watch.Elapsed.TotalSeconds -lt $Seconds) {
            $current=Get-ChildItem -LiteralPath "$runtime\logs" -Filter 'retip_*.log' | Select-Object -First 1
            if ($current -and (Select-String -LiteralPath $current.FullName -SimpleMatch 'GSP unit type=0 state=0->1' -Quiet)) {
                $proc.Kill()
                $proc.WaitForExit()
                Write-Output "Stopped disposable child after garden submission"
                break
            }
            Start-Sleep -Milliseconds 80
        }
        $Seconds=0
    }
    if (!$proc.WaitForExit(1000*$Seconds)) { $proc.Kill();$proc.WaitForExit() }
    Write-Output "result=$Name exit=$($proc.ExitCode)"
    $log=Get-ChildItem -LiteralPath "$runtime\logs" -Filter 'retip_*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    Get-Content -LiteralPath $log.FullName | Select-String -Pattern 'GSP|managed entry returned|Activated .*managed|error\]' | Select-Object -Last 30 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(240,$_.Line.Length)) }
}
