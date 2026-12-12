# Interactive check only. New profile, passive observers and no timeout.
param([ValidatePattern('^[A-Za-z0-9_]+$')][string]$ImportLab)
$ErrorActionPreference='Stop'
$name='player_'+(Get-Date -Format 'yyyyMMdd_HHmmss')
$options=@{Name=$name; Show=$true; Expand=$true; Observe=$true}
if ($ImportLab) {$options.ImportLab=$ImportLab}
& "$PSScriptRoot\Run.ps1" @options
Write-Output "Disposable profile and logs in .local\runs\$name"
Write-Output "Close normally when finished. View the summary with .\tools\Diagnostics.ps1 -Name $name"