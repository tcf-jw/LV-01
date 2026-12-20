$ErrorActionPreference='Stop'
$source=Join-Path $PSScriptRoot '..\src'
. (Join-Path $source 'lid-vibe-sleep.ps1')
$script:passed=0
function Assert { param($Condition,[string]$Name) if(-not $Condition){throw ('FAIL '+$Name)}; $script:passed++; 'PASS '+$Name }

# Every Windows boundary is replaced. These checks never suspend the computer or hold it awake.
$script:log=[Collections.Generic.List[string]]::new()
$script:sleepHold={ $script:log.Add('hold') }
$script:sleepEnter={ $script:log.Add('sleep') }
function Show-AwakeTimer { }
function Set-VisualState { param($State,$Detail) $script:state=$State }
function Reset-Case {
    $script:preferences=@{NightSleep=$true}; $script:nightOverride=$false; $script:sleepWhenStopped=$false
    $script:timerHours=0; $script:timerEnd=$null; $script:state='On'; $script:log.Clear()
}
$night=[datetime]'2026-12-21T02:00:00'; $now=[datetime]'2026-12-20T11:00:00'

Reset-Case
Assert (-not (Test-NightHold $night.AddSeconds(-1)) -and (Test-NightHold $night)) 'night starts at 02:00'
Assert ((Test-NightHold $night.AddMinutes(239)) -and -not (Test-NightHold $night.AddHours(4))) 'night ends at 06:00'
Assert ((Get-NightAction $night.AddSeconds(-1) $true 600) -eq 'None') 'nothing happens before 02:00'
Assert ((Get-NightAction $night $true 10) -eq 'Sleep') 'lid closed and idle: sleep'
Assert ((Get-NightAction $night $true 9.9) -eq 'Wait') 'lid closed but in use: wait'
Assert ((Get-NightAction $night $false 600) -eq 'Release') 'lid open: hand back to Windows without a sleep request'
$script:preferences.NightSleep=$false
Assert ((Get-NightAction $night $true 600) -eq 'None') 'setting off: keeps running all night'
Reset-Case
$script:nightOverride=$true
Assert ((Get-NightAction $night.AddMinutes(30) $true 600) -eq 'None') 'pressing Stay Awake at night keeps it on'
[void](Test-NightHold $night.AddHours(4))
Assert (Test-NightHold $night.AddDays(1)) 'that choice ends in the morning'

$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('lid-vibe-sleep-test-'+[guid]::NewGuid())
New-Item -ItemType Directory -Path $testRoot | Out-Null
try {
    $script:stopFile=Join-Path $testRoot 'stop'; $script:sessionId='test-session'; $script:sleepIdle={ 600 }
    Reset-Case; $script:sleepLidClosed={ $true }
    Invoke-NightCheck $night
    Assert ((Get-Content -LiteralPath $script:stopFile) -eq 'test-session' -and $script:state -eq 'Stopping' -and $script:log.Count -eq 0) 'night stops Stay Awake first, before any sleep request'
    Complete-NightStop $true
    Assert (($script:log -join ',') -eq 'sleep') 'sleeps once Windows settings are restored'
    Complete-NightStop $true
    Assert ($script:log.Count -eq 1) 'a later stop does not sleep again'
    Reset-Case; Invoke-NightCheck $night; Complete-NightStop $false; Complete-NightStop $true
    Assert ($script:log.Count -eq 0) 'failed restore never leads to sleep'
    Reset-Case; $script:sleepLidClosed={ $false }; Invoke-NightCheck $night; Complete-NightStop $true
    Assert ($script:state -eq 'Stopping' -and $script:log.Count -eq 0) 'lid open: stops without sleeping'
} finally {
    Get-ChildItem -LiteralPath $testRoot -File | Remove-Item -Force
    Remove-Item -LiteralPath $testRoot
}

Reset-Case
$hours=@(1..8 | ForEach-Object { Step-AwakeTimer $now; $script:timerHours })
Assert (($hours -join ',') -eq '1,2,3,4,6,8,0,1') 'each press steps through the hours, then off'
Assert ($script:timerEnd -eq $now.AddHours(1)) 'the chosen hours count from the press'
Update-AwakeTimer $now.AddMinutes(59) $false
Assert (($script:log -join ',') -eq 'hold') 'stays awake until the time is up'
Update-AwakeTimer $now.AddHours(1) $false; Update-AwakeTimer $now.AddHours(1).AddSeconds(1) $false
Assert (($script:log -join ',') -eq 'hold,sleep' -and $null -eq $script:timerEnd) 'sleeps once when the time is up'
Reset-Case; Step-AwakeTimer $now; Update-AwakeTimer $now.AddHours(3) $false
Assert ($script:log.Count -eq 0 -and $null -eq $script:timerEnd) 'time passed while asleep: waking does not sleep again'
Reset-Case; Step-AwakeTimer $now; Update-AwakeTimer $now.AddMinutes(1) $true
Assert ($script:log.Count -eq 0 -and $null -eq $script:timerEnd) 'connecting the charger ends the timer without sleeping'

Add-Type -Path (Join-Path $source 'lid-vibe-sleep.cs')
[LV01.SleepControl]::WatchLid()
Assert ([LV01.SleepControl]::LidState -in @(-1,0,1) -and [LV01.SleepControl]::ModernStandby -is [bool] -and [LV01.SleepControl]::IdleMinutes() -ge 0) 'Windows lid, standby type and idle time are readable'
$code=(Get-Content -LiteralPath (Join-Path $source 'lid-vibe-sleep.ps1') -Raw)+(Get-Content -LiteralPath (Join-Path $source 'lid-vibe-sleep.cs') -Raw)
Assert ($code -notmatch 'powercfg|shutdown\.exe|setdcvalueindex' -and $code -match 'SetSuspendState\(0, 0, 0\)') 'never hibernates, shuts down or writes power settings'
"$script:passed sleep checks passed. No sleep request was sent."
