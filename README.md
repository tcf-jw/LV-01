# LV-01

A small Windows awake controller with a pixel cow, tactile keys and a little too much personality.

Keep working with the lid closed while your laptop has AC power and Wi-Fi. Unplug it or lose Wi-Fi and LV-01 releases its overrides so Windows behaves normally. It asks Windows to sleep in two cases: at 2 AM if Stay Awake is still on, which you can turn off, and when a battery timer you set runs out. It never hibernates, shuts down or changes battery settings.

<p align="center">
  <img src="assets/light.png" width="340" alt="LV-01 in light mode, showing the pixel cow" />
  <img src="assets/dark.png" width="340" alt="LV-01 in dark mode, showing the orbit scene" />
</p>

## Download

**[Download LV-01 for Windows](https://github.com/tcf-jw/LV-01/releases)** · [MIT license](LICENSE)

1. Download `LV-01-v0.6.0-windows-x64.zip` from Releases and extract it.
2. Open `LV-01.exe`. There is no installer or sign-in.
3. Connect AC power and Wi-Fi. Wait for **AWAKE** before closing the lid.

The app stays running when minimized. Closing it turns Stay Awake off and restores the previous AC lid action. Keep your laptop ventilated; use Windows **Shut down** before putting it in a bag.

Requires Windows 11 x64 with Windows PowerShell 5.1 and .NET Framework 4.8 or later available. The app runs as your user and does not ask for administrator access. This first release is **unsigned**, so Windows may show an unknown-publisher warning. Managed computers may block the app or its power-setting changes. SHA-256 checksums accompany each release.

## Controls

| Control | What it does |
| --- | --- |
| **▶ / ■** | Start Stay Awake / turn it off and pause automatic starts. |
| **☾ TIMER** | On battery, stay awake for 1, 2, 3, 4, 6 or 8 hours, then sleep. Each press moves to the next choice, then off. **■** cancels it. |
| **⏮ / ⏯ / ⏭ MEDIA** | Previous, play/pause and next for the player Windows selects. |
| **VOL** | Windows main output volume. Drag, scroll or use arrow keys; mute stays unchanged. |
| **A / B / C** or **SCENE** | Choose the pixel cow, orbiting moons or synthetic waveforms. |
| **✳ FX / Ⅱ FREEZE** | Play a scene effect / pause only the artwork. Power monitoring continues. |
| **DISPLAY / TEMPO** | Adjust the device display brightness / animation speed. Drag, scroll or use arrow keys. Double-click resets. |
| **Wrench** | Open FIX: restart a stuck Search, Start menu or taskbar, or end or restart one of your apps. See which scripts are running and what started them. |
| **☰ / ⓘ** | Choose light/dark, five accents, motion and the 2 AM sleep / open the quick guide. |

Hover a control to see its meaning on the display. Keyboard focus works too. The clock and power/Wi-Fi/battery indicators reflect the laptop; the artwork is decorative. The miniature device icon comes in seven Windows sizes.

## Sleep timers

**2 AM sleep, on the charger.** If Stay Awake is still on at 2 AM, LV-01 turns it off and restores your lid setting. With the lid closed, it then puts the laptop to sleep, once there has been no keyboard or mouse input for 10 minutes. With the lid open, it leaves sleep to your Windows settings so it does not interrupt you.

Stay Awake does not start by itself again until 6 AM. Press **▶** during the night to keep it on until you stop it or the next 2 AM comes around. For a job that has to run overnight, open **☰** and clear **Sleep at 2 AM if Stay Awake is still on**. Scripts, downloads and remote sessions stop while the laptop sleeps.

**TIMER, on battery.** Press TIMER until the key shows the hours you want. The display shows when the laptop will sleep. The screen stays on until then, because Windows drops other stay-awake requests on battery, so expect faster battery drain. Closing the lid still follows your Windows battery setting. Connecting the charger or closing LV-01 ends the timer without sleeping.

LV-01 has to be open for either one to work. Another app that is keeping Windows awake can delay sleep.

## Music and video

The three MEDIA keys send the same commands as keyboard media keys. Windows chooses the receiver, including compatible Spotify and browser/YouTube sessions. They work even when Stay Awake is off or the laptop is on battery.

Previous/next means a track or playlist item, not a fixed number of seconds. A player may restart the current track, skip, or ignore an unsupported command. With no eligible player, nothing happens. Enable media-key support in your browser/player if needed. LV-01 confirms that the key was sent; it does not claim that a particular player accepted it or display a guessed playing state.

Media-key delivery follows normal Windows input restrictions. The app does not request elevated access or change the selected player. Hover/focus explains the keys, and power-recovery warnings take priority over media feedback.

The VOL fader controls the default Windows output, including other apps using that output. It follows keyboard volume changes and output-device switches within about one second. It shows **MUTE** when Windows has muted the output; moving VOL leaves mute on. Unmute using Windows or your keyboard. Apps routed to a different output have their own volume.

Opening or closing LV-01 never resets volume. If the output disconnects, VOL dims and retries automatically. The fader also works on battery and with Stay Awake off.

## Fix stuck things

The wrench key in the title bar opens a FIX window with three lists.

The WINDOWS list restarts Search, the Start menu, the taskbar and File Explorer, notifications, or the emoji and touch keyboard. Windows relaunches each of these by itself, so nothing is lost. Restarting Explorer closes any open folder windows, so that button asks for a second click. If Windows has not brought the taskbar back after three seconds, LV-01 starts it.

The YOUR APPS list shows your eight busiest apps, grouped by program, with CPU and memory use. Apps that Windows marks as not responding come first, in red. **End** asks the app to close, waits three seconds, then ends whatever is still running; hung and windowless apps are ended straight away. **Restart** does the same, then opens the program again without its original command-line arguments. Both buttons ask for a second click, and any unsaved work in that app is lost.

The list only includes programs outside the Windows folder that run in your own sign-in, and LV-01 never lists or ends itself. Without administrator rights, Windows hides system processes from LV-01, so you can't end one by accident. An app running as administrator shows NEEDS ADMIN instead. Some Microsoft Store apps refuse to start from their program file; LV-01 then reports the app as ended and asks you to reopen it from Start. The list refreshes every three seconds while the window is open.

### Running scripts

The SCRIPTS RUNNING list shows what is behind a blank PowerShell or command window. It covers PowerShell, cmd, Python, Node and Windows Script Host programs in your own sign-in. Each row shows the script, how long it has been running, its folder, and what started it:

- **Task: name** is a Windows scheduled task.
- **Claude**, **Terminal window** or another program name is the program that launched it.
- **You, or sign-in startup** means it was opened from the desktop, Start menu or Startup folder.
- **Launcher has closed** means the program that started it is gone, so Windows no longer knows.

When a script runs other scripts, they share one row that names the current step. Identical scripts share a row with a count. Point at a row to see the full command line; the list holds still while you do. This list is view only. Command lines are read on this computer and never saved or sent.

## Power behavior

| From | To | Result |
| --- | --- | --- |
| Ready, plugged in with Wi-Fi | Two successful checks | Automatically starts, normally within 5–10 seconds. |
| Awake, lid open | Charger unplugged | Releases Stay Awake, normally within one second. Windows handles battery use. |
| Awake | Wi-Fi disconnected | Releases Stay Awake, normally within five seconds. |
| Stopped by a connection loss | Power and Wi-Fi return | Restarts after two successful checks. |
| Awake at 2 AM, lid closed | No input for 10 minutes | Restores settings, then sleeps. |
| Awake at 2 AM, lid open | Straight away | Restores settings. Windows decides when to sleep. |
| Battery timer running | Time is up | Sleeps. |
| Any active state | **■** or close | Restores settings. **■** pauses auto until **▶** or a fresh launch. |

Only the AC lid-close action is temporarily changed to **Do nothing**, together with a Windows idle-sleep prevention request. The previous AC setting is saved before changes and restored afterward. Battery lid actions and timers are never changed. Wi-Fi detection checks a connected interface with an IP address; it does not prove internet or VPN access.

**Physical closed-lid operation remains unverified.** Modern Standby, firmware and organization policy can affect behavior. If the lid is already closed when a connection is lost, Windows may not receive another lid-close event, so immediate sleep is not guaranteed. See [all transitions and recovery behavior](docs/behavior.md).

## Privacy and local files

No account, telemetry, cloud calls, service or startup task. The app bundles its own code and artwork. It uses Windows components already on the computer.

The executable stores preferences and recovery information in `%LOCALAPPDATA%\LV-01`, with bundled app files in a content-addressed `app` subfolder. New builds reuse the same preferences and recovery journal. Do not delete a pending recovery journal. If both app and worker terminate unexpectedly, reopen LV-01 to restore the saved AC lid setting.

To uninstall, close the app, verify normal power behavior, and delete the executable. After restoration succeeds, its `%LOCALAPPDATA%\LV-01` folder can also be removed. There is no registry uninstall entry or automatic updater.

## Build and test

Clone this repository on Windows and run:

```powershell
powershell.exe -NoProfile -File .\build.ps1 -Test
```

This builds the multi-size icon and `dist/LV-01.exe`, packages a ZIP with the license and quick guide, and writes SHA-256 checksums. It uses the .NET Framework compiler and Windows PowerShell already installed on Windows; no npm, .NET SDK or third-party packages are needed.

The executable hosts the existing PowerShell/WPF interface in a Windows GUI process. Its power monitor runs separately so it can restore settings if the window process exits. Source lives in `src/`; packaging is in `packaging/`. Direct development launch:

```powershell
powershell.exe -NoProfile -STA -File .\src\lid-vibe-ui.ps1 -StartPaused
```

Run the safe logic suites with `tests/test-lid-vibe.ps1`, `tests/test-lid-vibe-auto.ps1`, `tests/test-lid-vibe-design.ps1`, `tests/test-media.ps1`, `tests/test-volume.ps1`, `tests/test-fix.ps1` and `tests/test-sleep.ps1`. They cover 119 transition, automation, preference, media/volume, FIX and sleep checks. The EXE suite adds eight packaging checks plus WPF interaction/render checks. Tests never intentionally suspend the host, change its real power or volume settings, send media keys to running players, or end any process except throwaway copies the FIX test starts itself. GitHub Actions builds and tests on Windows.

For screenshots without touching power settings:

```powershell
.\dist\LV-01.exe --preview "$PWD\preview.png" --test-data "$PWD\build\preview-data"
```

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## License and design

Copyright © 2026 Joel Wu. Code and original vector artwork are available under the [MIT license](LICENSE). You may use, modify and redistribute them, including commercially, while retaining the copyright and license notice. The software is provided without warranty.

The visual reference is the [teenage engineering K.O. II](https://teenage.engineering/products/ep-133). LV-01 is an independent project with its own interface and artwork; it is not a teenage engineering product.

Media controls follow Microsoft's [virtual-key definitions](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes) and [SendInput contract](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput).
Master volume uses the Windows [EndpointVolume API](https://learn.microsoft.com/en-us/windows/win32/api/endpointvolume/nn-endpointvolume-iaudioendpointvolume) for the default render endpoint.
