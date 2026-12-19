# ButtAlarm 🦴

An obnoxious macOS menu-bar app that forces you to stand up and walk every hour.

When time is up, it covers every screen with a full-screen alarm: a siren, a heartbeat, stamps that crack the "glass", and short animations of what sitting does to your spine, neck and blood flow. To close it, you must **grab the slumped skeleton by its head and pull it upright**. Let go halfway and the spine slumps back. The snooze button runs away from your cursor, and after two snoozes it is gone.

Already standing up? The small **"Already up?"** skeleton at the bottom works the same way from the very first second. Or just walk away: if you don't touch the mouse or keyboard for 1 minute while the alarm is open, it counts as a walk and closes itself.

![The final screen: GET UP. WALK.](docs/get-up.jpg)

| Your spine | Your neck | Your blood |
|:---:|:---:|:---:|
| ![Spine animation: discs crushed, 185% pressure](docs/spine.jpg) | ![Neck animation: head tilted 60°, 27 kg load](docs/neck.jpg) | ![Blood animation: flow drops to 6%, clot forms](docs/blood.jpg) |

## Features
- Menu-bar countdown (`🦴 42`) with pause options (30 min / 1 h / 2 h)
- If you are idle for 5 minutes, the timer resets: it assumes you already got up
- Escape does nothing. Emergency exit: hold **⌘⇧Esc** for 2 seconds (then it comes back in 15 min)
- Languages: English and Azerbaijani (menu → Language)

## Install
Requires macOS 12+ and the Xcode command-line tools.

```sh
./build.sh
```

This compiles the app, installs it to `~/Applications/ButtAlarm.app` and registers a LaunchAgent, so it starts on login.

Options for testing:
```sh
~/Applications/ButtAlarm.app/Contents/MacOS/ButtAlarm --now --interval 60 --lang en
```

## Uninstall
```sh
launchctl bootout gui/$(id -u)/com.buttalarm.reminder
rm ~/Library/LaunchAgents/com.buttalarm.reminder.plist
rm -rf ~/Applications/ButtAlarm.app
```

---

**AZ:** Hər saat səni durub gəzməyə məcbur edən, zəhlətökən macOS xatırladıcısı. Quraşdırmaq üçün `./build.sh`. Dili menyudan dəyişmək olar.
