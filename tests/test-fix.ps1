$ErrorActionPreference='Stop'
$fixScript=Join-Path $PSScriptRoot '..\src\lid-vibe-fix.ps1'
. $fixScript
function Assert { param($Condition,[string]$Name) if(-not $Condition){throw ('FAIL '+$Name)}; 'PASS '+$Name }
function New-Fake { param([int]$Id,[string]$Name,[string]$Path,[double]$Cpu=1,[long]$Memory=10MB,[bool]$Responding=$true,[bool]$Window=$false,[int]$Session=$script:fixSession)
    [pscustomobject]@{ Id=$Id; ProcessName=$Name; Path=$Path; CPU=$Cpu; WorkingSet64=$Memory; Responding=$Responding; MainWindowHandle=$(if ($Window) {[IntPtr]::new(1)} else {[IntPtr]::Zero}); SessionId=$Session }
}
function Use-Fakes { param([object[]]$Processes)
    $script:fixFakes=$Processes; $script:fixLog=[Collections.Generic.List[string]]::new()
    $script:fixPaths=@{}; $script:fixLastCpu=@{}; $script:fixLastSample=$null
    $script:fixList={ $script:fixFakes }
    $script:fixPathOf={ param($Process) $Process.Path }
    $script:fixClose={ param($Process) $script:fixLog.Add('close:'+$Process.Id) }
    $script:fixStop={ param($Process) $script:fixLog.Add('stop:'+$Process.Id); $script:fixFakes=@($script:fixFakes | Where-Object { $_.Id -ne $Process.Id }) }
    $script:fixStart={ param([string]$Path) $script:fixLog.Add('start:'+$Path) }
    $script:fixWait={ param([int]$Milliseconds) }
}
$windows=$env:WINDIR.TrimEnd('\')

Use-Fakes @(
    (New-Fake 1 'SearchHost' "$windows\SystemApps\SearchHost.exe"),
    (New-Fake 2 'chrome' 'C:\Apps\chrome.exe' 5 700MB $true $true),
    (New-Fake 3 'chrome' 'C:\Apps\chrome.exe' 5 300MB),
    (New-Fake 4 'Notes' 'C:\Apps\Notes.exe' 1 20MB $false $true),
    (New-Fake 5 'Hidden' $null),
    (New-Fake $PID 'LV-01' 'C:\Apps\LV-01.exe'),
    (New-Fake 6 'Other' 'C:\Apps\Other.exe' 1 10MB $true $true ($script:fixSession+1))
)
$rows=@(Get-FixAppRows)
Assert ((($rows | ForEach-Object Name) -join ',') -eq 'Notes,chrome') 'only own, visible, non-Windows apps are listed; hung apps first'
Assert ($rows[1].Processes -eq 2 -and $rows[1].Memory -eq 1000MB) 'processes of one app are grouped'
Assert ($null -eq $rows[0].Percent) 'first sample shows no CPU rate'
$script:fixLastSample=[datetime]::UtcNow.AddSeconds(-2)
foreach ($fake in $script:fixFakes) { if ($fake.ProcessName -eq 'chrome') { $fake.CPU+=[Environment]::ProcessorCount*0.5 } }
$rate=(@(Get-FixAppRows) | Where-Object Name -eq 'chrome').Percent
Assert ($rate -gt 45 -and $rate -lt 55) 'CPU rate is a share of the whole machine'
Use-Fakes @(1..12 | ForEach-Object { New-Fake (100+$_) "App$_" "C:\Apps\App$_.exe" 1 ($_*1MB) })
Assert (@(Get-FixAppRows).Count -eq 8 -and (@(Get-FixAppRows)[0]).Name -eq 'App12') 'list keeps the top eight'

Use-Fakes @((New-Fake 10 'explorer' "$windows\explorer.exe" 1 10MB $true $true))
Assert ((Restart-FixShellPart 'Explorer') -eq 'Restarted' -and ($script:fixLog -join ',') -eq "stop:10,start:$windows\explorer.exe") 'explorer is started when Windows does not relaunch it'
Use-Fakes @((New-Fake 10 'explorer' "$windows\explorer.exe" 1 10MB $true $true))
$script:fixWait={ param([int]$Milliseconds) $script:fixFakes=@(New-Fake 11 'explorer' "$windows\explorer.exe") }
Assert ((Restart-FixShellPart 'Explorer') -eq 'Restarted' -and $script:fixLog -notmatch '^start:') 'no second explorer when Windows relaunches the shell'
Use-Fakes @()
Assert ((Restart-FixShellPart 'Search') -eq 'NotRunning') 'a part that is not running is reported, not started'
Use-Fakes @((New-Fake 12 'SearchHost' "$windows\SystemApps\SearchHost.exe"))
$script:fixStop={ param($Process) throw [ComponentModel.Win32Exception]::new(5) }
Assert ((Restart-FixShellPart 'Search') -eq 'NeedsAdmin') 'access denied is reported'
$script:fixStop={ param($Process) throw [InvalidOperationException]::new('exited') }
Assert ((Restart-FixShellPart 'Search') -eq 'Restarted') 'a process that already exited is not a failure'

Use-Fakes @((New-Fake 20 'Word' 'C:\Apps\Word.exe' 1 10MB $true $true),(New-Fake 21 'Word' 'C:\Apps\Word.exe'))
Assert ((Request-FixAppClose 'C:\Apps\Word.exe') -eq 'Waiting' -and ($script:fixLog -join ',') -eq 'close:20') 'responsive windows are asked to close first'
Use-Fakes @((New-Fake 22 'Tool' 'C:\Apps\Tool.exe'))
Assert ((Request-FixAppClose 'C:\Apps\Tool.exe') -eq 'Force') 'windowless apps are ended directly'
Use-Fakes @((New-Fake 23 'Hung' 'C:\Apps\Hung.exe' 1 10MB $false $true))
Assert ((Request-FixAppClose 'C:\Apps\Hung.exe') -eq 'Force' -and -not $script:fixLog.Count) 'hung apps are ended directly'
Assert ((Request-FixAppClose 'C:\Apps\Missing.exe') -eq 'Gone') 'an app that already closed is reported'
Use-Fakes @((New-Fake $PID 'LV-01' 'C:\Apps\LV-01.exe'))
Assert ((Stop-FixApp 'C:\Apps\LV-01.exe') -eq 'Ended' -and -not $script:fixLog.Count) 'LV-01 never ends itself'
$script:fixStart={ param([string]$Path) throw 'Store apps refuse direct launch' }
Assert ((Start-FixApp 'C:\Apps\Store.exe') -eq 'StartFailed') 'a failed relaunch is reported'

# SCRIPTS list: what each PowerShell, cmd, Python or Node process runs, and what started it.
$start=[datetime]'2026-01-01 12:00'
function New-Script { param([int]$Id,[int]$Parent,[string]$Name,[string]$Command,[int]$Second=0,[int]$Session=$script:fixSession)
    [pscustomobject]@{ Id=$Id; Parent=$Parent; Name=$Name; Command=$Command; Started=$start.AddSeconds($Second); Session=$Session }
}
function Get-Label { param([string]$Name,[string]$Command) $about=Get-FixScriptAbout (New-Script 1 0 $Name $Command); "$($about.Label)|$($about.Folder)" }
Assert ((Get-Label 'powershell.exe' '"C:\Windows\powershell.exe" -NoProfile -File "C:\My Jobs\sync.ps1" -Fast') -eq 'sync.ps1|C:\My Jobs') 'a quoted script path with spaces is read'
Assert ((Get-Label 'cmd.exe' 'C:\Windows\cmd.exe /c ""C:\jobs\run_all.bat""') -eq 'run_all.bat|C:\jobs') 'Task Scheduler batch files are read'
Assert ((Get-Label 'powershell.exe' "powershell.exe -Command `"`$p='x'; & `$p -File 'C:\jobs\pull.ps1'; exit 1`"") -eq 'pull.ps1|C:\jobs') 'a script inside a command string is read'
Assert ((Get-Label 'python.exe' '.venv\Scripts\python.exe  -m jobs.dispatcher --once') -eq 'jobs.dispatcher|') 'Python modules are read'
Assert ((Get-Label 'cmd.exe' 'C:\Windows\cmd.exe /d /s /c "npx ^"tool@latest^""') -eq 'npx tool@latest|') 'a command without a script shows the command'
Assert ((Get-Label 'cmd.exe' 'C:\Windows\cmd.exe /c ""C:\Apps\v1\helper.exe" --pipe"') -eq 'helper.exe --pipe|') 'a program run through cmd is named without its folder'
Assert ((Get-Label 'pwsh.exe' 'pwsh.exe -NoProfile -EncodedCommand dAByAGEA') -eq 'pwsh, encoded command|') 'encoded commands are named, not guessed'
Assert ((Get-Label 'powershell.exe' 'C:\Windows\powershell.exe') -eq 'powershell, no script|' -and (Get-Label 'cmd.exe' '') -eq 'cmd, no script|') 'a bare prompt or hidden command line is labelled'
$data=[pscustomobject]@{ Tasks=@{ 20='Nightly jobs' }; Processes=@(
    (New-Script 10 1 'svchost.exe' '' 0 0),
    (New-Script 20 10 'cmd.exe' 'cmd.exe /c ""C:\jobs\run_all.bat""' 10),
    (New-Script 21 20 'python.exe' 'python -m jobs.dispatcher' 11),
    (New-Script 22 21 'cmd.exe' 'cmd.exe /c "python -m jobs.probe --once"' 12),
    (New-Script 23 22 'python.exe' 'python -m jobs.probe --once' 13),
    (New-Script 30 1 'claude.exe' 'claude' 1),
    (New-Script 31 30 'python.exe' 'python C:/tools/server.py' 2),
    (New-Script 32 30 'python.exe' 'python C:/tools/server.py' 5),
    (New-Script 40 999 'powershell.exe' 'powershell -File C:\watch\vpn.ps1' 3),
    (New-Script 50 51 'pwsh.exe' 'pwsh -File C:\a\b.ps1' 4),
    (New-Script 51 1 'notepad.exe' 'notepad' 60),
    (New-Script 60 10 'cmd.exe' 'cmd /c other.bat' 1 ($script:fixSession+1)),
    (New-Script $PID 1 'powershell.exe' 'powershell -File C:\a\lv.ps1' 1)
) }
$scripts=@(Get-FixScriptRows $data)
Assert ((($scripts | ForEach-Object Label) -join ',') -eq 'run_all.bat,b.ps1,vpn.ps1,server.py') 'one row per script tree: tasks first, then newest; other users and LV-01 itself are left out'
Assert ($scripts[0].Source -eq 'Task: Nightly jobs' -and $scripts[0].Now -eq 'jobs.probe') 'a scheduled task is named, with the step it is on now'
Assert ($scripts[3].Source -eq 'Claude' -and $scripts[3].Count -eq 2 -and $scripts[3].Started -eq $start.AddSeconds(2)) 'identical scripts are counted once, from the oldest start'
Assert ($scripts[1].Source -eq 'Launcher has closed' -and $scripts[2].Source -eq 'Launcher has closed') 'a missing launcher or a reused process ID is not blamed'
Assert (@(Get-FixScriptRows ([pscustomobject]@{ Tasks=@{}; Processes=@() })).Count -eq 0) 'no scripts gives no rows'
Assert ((Format-FixAge ([timespan]::FromSeconds(42))) -eq '42s' -and (Format-FixAge ([timespan]::FromMinutes(27))) -eq '27m' -and (Format-FixAge ([timespan]::FromHours(11.5))) -eq '11h 30m') 'run times are short'

# Live check against throwaway processes only: a sleeping console app compiled into a temp folder.
. $fixScript
$selfRow=@(& $script:fixScriptQuery).Processes | Where-Object { $_.Id -eq $PID }
Assert ($selfRow -and $selfRow.Name -match '^(powershell|pwsh)\.exe$' -and $selfRow.Session -eq $script:fixSession -and $selfRow.Started -is [datetime]) 'the live process query returns real processes'
$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('LV01-fix-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
$dummy=Join-Path $testRoot 'lv01-fix-dummy.exe'
try {
    Set-Content -LiteralPath (Join-Path $testRoot 'dummy.cs') -Value 'class P { static void Main() { System.Threading.Thread.Sleep(120000); } }'
    & (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe') /nologo /target:exe ('/out:'+$dummy) (Join-Path $testRoot 'dummy.cs') | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Dummy build failed.' }
    $first=Start-Process -FilePath $dummy -WindowStyle Hidden -PassThru
    $second=Start-Process -FilePath $dummy -WindowStyle Hidden -PassThru
    Start-Sleep -Milliseconds 500
    $row=@(Get-FixAppRows -Top 1000) | Where-Object Path -eq $dummy
    Assert ($row -and $row.Processes -eq 2) 'live processes are found and grouped'
    Assert ((Request-FixAppClose $dummy) -eq 'Force') 'live windowless app skips the polite close'
    Assert ((Stop-FixApp $dummy) -eq 'Ended' -and $first.WaitForExit(5000) -and $second.WaitForExit(5000)) 'live app is ended'
    Assert ((Start-FixApp $dummy) -eq 'Started') 'live app is started again'
    Start-Sleep -Milliseconds 500
    Assert (@(Get-FixAppProcesses $dummy).Count -eq 1) 'restarted app is running'
} finally {
    Get-Process -Name 'lv01-fix-dummy' -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $dummy } | Stop-Process -Force
    Start-Sleep -Milliseconds 300
    $absolute=[IO.Path]::GetFullPath($testRoot)
    if ((Split-Path $absolute -Leaf) -notlike 'LV01-fix-*') { throw 'Refusing cleanup outside the fix test folder.' }
    Remove-Item -LiteralPath $absolute -Recurse -Force
}
'36 fix checks passed; only throwaway test processes were ended.'
