# Behavior and recovery

## Everyday changes

| State 1 | State 2 | Result |
|---|---|---|
| Auto ready, plugged in, Wi-Fi connected | Two successful checks, or click Stay Awake | AC lid-close becomes Do nothing; idle sleep is prevented. |
| On, plugged in | Close or reopen the lid | Work keeps running. The screen may turn off normally. |
| On, lid open | Unplug the charger | Stay Awake turns off after the next power check, normally within one second. Windows handles battery use normally. The app does not request Sleep or hibernation. |
| On, plugged in | Wi-Fi disconnects | Stay Awake turns off at the next Wi-Fi check, normally within five seconds. Windows controls sleep again. |
| On | Click Turn Off or close the panel | The idle-sleep request is released and the previous AC lid action is restored. Turn Off pauses auto; closing exits the app. |

## Night sleep and the battery timer

| State 1 | State 2 | Result |
|---|---|---|
| On at 2 AM, lid closed | No input for 10 minutes | Stay Awake turns off, the AC lid action is restored, then LV-01 asks Windows to sleep. If restoring fails, it shows a warning and does not ask. |
| On at 2 AM, lid closed | Still in use, such as on an external screen | Waits until there has been no input for 10 minutes. |
| On at 2 AM, lid open | Next five-second check | Stay Awake turns off. Windows sleep timers and lid action apply. No sleep request. |
| Between 2 AM and 6 AM | Power and Wi-Fi available | Auto waits until 6 AM. Pressing Stay Awake overrides this for the rest of the night. |
| 2 AM sleep cleared in Settings | 2 AM | Nothing changes. Stay Awake keeps running. |
| On battery | Press TIMER | Stays awake with the screen on for 1, 2, 3, 4, 6 or 8 hours from that press. The next press after 8 turns it off. |
| Timer running | Time is up | LV-01 asks Windows to sleep once. |
| Timer running | Close the lid | The Windows battery lid action applies. If time is left when you reopen it, the timer continues; if the time has passed, it ends without sleeping again. |
| Timer running | Connect the charger, press Turn Off, or close LV-01 | The timer ends without sleeping. Turn Off cancels only the timer and leaves auto as it was. |

On Modern Standby laptops LV-01 sleeps by turning the screen off, which is how Windows enters standby there. Other computers get a normal suspend request. It never asks for hibernation, although Windows may hibernate later under its own rules.

The timer keeps the screen on because Windows [ends other power requests on battery](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-powersetrequest#remarks) five minutes after the sleep timeout on Modern Standby. Critical-battery protection still applies.

## Other situations

| State 1 | State 2 | Result |
|---|---|---|
| On, lid already closed | Unplug or lose Wi-Fi | The app turns off. Windows resumes its normal rules. An already-closed lid may not cause a new lid-close event, so immediate sleep is not guaranteed. |
| Stopped after unplugging or Wi-Fi loss | Reconnect power and Wi-Fi | Restarts automatically after two successful checks, normally within 5–10 seconds. If you clicked Turn Off, it stays paused. |
| Off, battery power or no Wi-Fi | Try to start | Stay Awake is disabled. The command line also rejects this without changing power settings. |
| On | Minimize the panel or let the display turn off | Stay Awake continues while AC and Wi-Fi remain available. |
| On | Choose Sleep, Hibernate, or Shut down in Windows | Windows controls that action. LV-01 does not wake the laptop. After a manual wake, an existing session rechecks power and Wi-Fi. |

## Recovery and less common changes

| State 1 | State 2 | Result |
|---|---|---|
| On | Another connected Wi-Fi interface replaces the first | Continues if a connected Wi-Fi interface is present at the check. It does not require the same adapter. |
| On | Router loses internet but Wi-Fi stays connected | Continues. The guard checks a Wi-Fi interface with an IP address, not internet reachability or VPN health. |
| On | Power plan or AC lid setting changes | Turns off and pauses auto at the next five-second settings check. Restores its old plan if needed; preserves a new plan or a nonzero external lid setting. |
| On | Panel or worker crashes | A surviving worker notices a missing panel; a surviving panel restores settings after its worker exits. If both terminate, reopen LV-01 to recover the saved AC setting. |
| Starting or stopping | Windows denies a setting change | Shows a warning and blocks automatic retries. Click Stay Awake for a deliberate retry. Failed restoration keeps its recovery file so Turn Off can retry cleanup. |

Battery lid actions, battery timers, screen timeout, power-button behavior, and critical-battery protection are never changed. Your previously configured AC lid action is restored rather than replaced with a fixed Sleep value.

Use **Windows Shut down** before putting the laptop in a bag. Neither Wi-Fi nor charger state proves that the laptop is safe to pack.


## Volume behavior

The VOL fader uses Windows Core Audio's default render/console endpoint. It reads volume and mute every second and resolves the current endpoint for each gesture. Polling pauses during a drag so it cannot move the fader under the pointer. Startup, polling and exit never write volume or mute, and volume is not saved in LV-01 preferences. Only user input writes the master scalar; the existing mute setting stays unchanged. Failed reads or writes disable the fader and retry on the next poll. Audio failures do not change Stay Awake or pause automatic power handling.

| State 1 | State 2 | Result |
|---|---|---|
| App closed | Open LV-01 | Reads Windows volume without changing it. |
| Any power state | Move VOL | Changes default output volume; preserves mute. |
| VOL visible | Keyboard volume or default output changes | Fader follows within about one second. |
| Output available | Output disconnected | Fader dims; reconnecting restores it automatically. |

## Power recovery files

The executable stores these in `%LOCALAPPDATA%\LV-01`:

- `.lid-vibe-restore.json`: original plan and AC lid action, retained until restoration succeeds.
- `.lid-vibe-status.json`: worker state, PID, session ID and update time.
- `.lid-vibe.stop`: a session-specific stop signal.
- `.lid-vibe-preferences.json`: theme, accent, brightness, tempo, scene, motion and the 2 AM sleep choice.

The internal filenames retain the original project name for compatibility. Running the source scripts directly keeps these files beside the scripts unless `LV01_DATA_DIR` is explicitly set. The app and original Lid Vibe scripts share per-user mutex names so they cannot run duplicate panels or workers. Close the older version before opening the EXE.

If restoration is denied, the app keeps its journal and shows a warning. Use Turn Off to retry. If it remains blocked, check the lid action in Windows power settings. Do not clear the recovery file merely to dismiss a warning.

## FIX window behavior

FIX actions never change Stay Awake, automatic pausing or power settings. Their result shows on the display for two seconds, and power warnings keep priority.

| State 1 | State 2 | Result |
|---|---|---|
| Search, Start menu, notifications or keyboard running | Click Restart | The process ends and Windows relaunches it when needed. If it was not running, nothing changes. |
| Taskbar running | Click Restart, then Sure? | Explorer ends. If no new Explorer appears within three seconds, LV-01 starts one. Open folder windows close. |
| App responding, with a window | Click End, then Sure? | Its windows get a close request. After three seconds, any remaining processes of that program are ended. |
| App not responding, or with no window | Click End or Restart, then Sure? | All its processes end immediately. |
| App ended by Restart | Relaunch | The same program file starts with no arguments. If Windows refuses, the display says to reopen it from Start. |
| App running as administrator | Click End or Restart | Shows NEEDS ADMIN. Nothing is ended. |
| Script running | Window open | Listed with its source, folder and run time. Updated every three seconds, except while you point at the list. |
| Script finishes | Next refresh | Its row disappears. There is no history. |

YOUR APPS lists only programs outside the Windows folder in your own sign-in session, grouped by program file. SCRIPTS RUNNING covers PowerShell, cmd, Python, Node and Windows Script Host in the same session, and never ends them. LV-01 never lists or ends itself. Ending an app loses its unsaved work.
