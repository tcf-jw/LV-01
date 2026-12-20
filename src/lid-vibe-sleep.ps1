# The only module that asks Windows to sleep: the 2 AM end of Stay Awake, and the battery timer.
# Windows is reached only through the $script:sleep* blocks, so tests never suspend a computer.
$script:nightStart=2; $script:nightEnd=6; $script:nightIdleMinutes=10
$script:nightOverride=$false; $script:sleepWhenStopped=$false
$script:timerSteps=@(1,2,3,4,6,8); $script:timerHours=0; $script:timerEnd=$null
$script:sleepHold={ [LV01.SleepControl]::HoldAwake() }
$script:sleepEnter={ [LV01.SleepControl]::Sleep([Windows.Interop.WindowInteropHelper]::new($window).Handle) }
$script:sleepLidClosed={ [LV01.SleepControl]::LidState -eq 0 }
$script:sleepIdle={ [LV01.SleepControl]::IdleMinutes() }

function Test-NightHold {
    param([datetime]$Now)
    # Pressing Stay Awake keeps it on for the rest of that night only.
    if ($Now.Hour -lt $script:nightStart -or $Now.Hour -ge $script:nightEnd) { $script:nightOverride=$false; return $false }
    return $script:preferences.NightSleep -and -not $script:nightOverride
}

function Get-NightAction {
    param([datetime]$Now,[bool]$LidClosed,[double]$IdleMinutes)
    if (-not (Test-NightHold $Now)) { return 'None' }
    # Lid open: hand sleep back to Windows rather than cutting off whoever is using it.
    if (-not $LidClosed) { return 'Release' }
    # Lid closed but still in use, such as on an external screen and keyboard.
    if ($IdleMinutes -lt $script:nightIdleMinutes) { return 'Wait' }
    return 'Sleep'
}

function Invoke-NightCheck {
    param([datetime]$Now)
    $action=Get-NightAction $Now (& $script:sleepLidClosed) (& $script:sleepIdle)
    if ($action -notin @('Release','Sleep')) { return }
    Set-Content -LiteralPath $script:stopFile -Value $script:sessionId
    $script:sleepWhenStopped=$action -eq 'Sleep'
    Set-VisualState 'Stopping' 'Night sleep. Restoring your Windows settings.'
}

# Sleep only after the worker has restored the Windows lid setting.
function Complete-NightStop {
    param([bool]$Restored)
    $sleep=$script:sleepWhenStopped; $script:sleepWhenStopped=$false
    if ($sleep -and $Restored) { & $script:sleepEnter }
}

function Show-AwakeTimer {
    $window.FindName('TimerLabel').Text=if ($script:timerEnd) { '{0}H' -f $script:timerHours } else { 'TIMER' }
    Set-VisualState $script:state $script:lastDetail
}

function Clear-AwakeTimer {
    $script:timerHours=0; $script:timerEnd=$null
    Show-AwakeTimer
}

function Get-NextTimerStep { return [int](@($script:timerSteps | Where-Object { $_ -gt $script:timerHours }) + 0)[0] }

function Step-AwakeTimer {
    param([datetime]$Now)
    $script:timerHours=Get-NextTimerStep
    if ($script:timerHours -eq 0) { Clear-AwakeTimer; return }
    $script:timerEnd=$Now.AddHours($script:timerHours)
    Show-AwakeTimer
}

function Update-AwakeTimer {
    param([datetime]$Now,[bool]$OnAC)
    if (-not $script:timerEnd) { return }
    if ($OnAC) { Clear-AwakeTimer; return }
    if ($Now -lt $script:timerEnd) { & $script:sleepHold; return }
    # If the time passed while the laptop was already asleep, do not send it back to sleep on waking.
    $missed=($Now-$script:timerEnd).TotalSeconds -gt 60
    Clear-AwakeTimer
    if (-not $missed) { & $script:sleepEnter }
}

function Initialize-SleepControls {
    Add-Type -Path (Join-Path $PSScriptRoot 'lid-vibe-sleep.cs')
    if ($isTest) {
        $script:sleepLog=[Collections.Generic.List[string]]::new()
        $script:sleepHold={ $script:sleepLog.Add('hold') }
        $script:sleepEnter={ $script:sleepLog.Add('sleep') }
    } else { [LV01.SleepControl]::WatchLid() }
    $window.FindName('TimerButton').Add_Click({ Step-AwakeTimer ([datetime]::UtcNow) })
}

function Test-SleepControls {
    if (-not $isTest) { throw 'Sleep tests require smoke/preview mode.' }
    $priorState=$script:state; $priorDetail=$script:lastDetail; $priorPaused=$script:autoPaused; $priorStart=$script:canStart
    $press={ param($Name) $window.FindName($Name).RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent)) }
    try {
        $script:canStart=$false; Set-VisualState 'Off' 'Battery mode'
        & $press 'TimerButton'; & $press 'TimerButton'
        if ($window.FindName('TimerLabel').Text -ne '2H' -or $statusTitle.Text -ne 'AWAKE' -or $statusDetail.Text -notmatch '^Battery\. Sleeps at \d\d.\d\d$') { throw 'Timer key did not show the chosen hours.' }
        if ($window.FindName('SignalLabel').Text -ne 'running') { throw 'Timer did not light the activity display.' }
        Update-AwakeTimer ([datetime]::UtcNow) $false
        if (($script:sleepLog -join ',') -ne 'hold') { throw 'Running timer did not keep the laptop awake.' }
        & $press 'OffButton'
        if ($script:timerEnd -or $statusTitle.Text -ne 'STANDBY' -or $window.FindName('TimerLabel').Text -ne 'TIMER' -or $script:autoPaused -ne $priorPaused) { throw 'Turn Off did not cancel only the timer.' }
        & $press 'TimerButton'
        Update-AwakeTimer ([datetime]::UtcNow.AddHours(1).AddSeconds(1)) $false
        if (($script:sleepLog -join ',') -ne 'hold,sleep' -or $script:timerEnd) { throw 'Timer end did not request sleep once.' }
        Set-DeviceHint 'Timer'
        if ($statusTitle.Text -ne 'SLEEP TIMER') { throw 'Timer hover hint missing.' }
        Set-DeviceHint ''
    } finally {
        $script:canStart=$priorStart; $script:timerHours=0; $script:timerEnd=$null; $script:sleepLog.Clear()
        Set-DeviceHint ''; Set-VisualState $priorState $priorDetail; Show-AwakeTimer
    }
    'Sleep timer interactions: OK (hours, display, hold, cancel, one sleep request)'
}
