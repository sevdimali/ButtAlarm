# ButtAlarm 🦴

An obnoxious macOS menu-bar app that forces you to stand up and walk every hour.

When time is up, it covers every screen with a full-screen alarm: a siren, a heartbeat, stamps that crack the "glass", and short animations of what sitting does to your spine, neck and blood flow. To close it, you have to fix what sitting broke. Each alarm picks a different challenge:
- 🦴 **Spine**: grab the slumped skeleton by its head and pull it upright
- 🙆 **Neck**: lift the head that is bent toward the laptop back up
- 🩸 **Clot**: rub the clot back and forth until the blood flows again

Give up halfway and it slumps (or clots) back. The snooze button runs away from your cursor, and after two snoozes it is gone.

Already standing up? The small **"Already up?"** version of the challenge at the bottom works from the very first second. Or just walk away: if you don't touch the mouse or keyboard for 1 minute while the alarm is open, it counts as a walk and closes itself.

![The final screen: GET UP. WALK., with the spine challenge](docs/get-up.jpg)

| Your spine | Your neck | Your blood |
|:---:|:---:|:---:|
| ![Spine animation: discs crushed, 185% pressure](docs/spine.jpg) | ![Neck animation: head tilted 60°, 27 kg load](docs/neck.jpg) | ![Blood animation: flow drops to 6%, clot forms](docs/blood.jpg) |

**The three fix challenges** (one per alarm, in rotation):

| 🦴 Straighten the spine | 🙆 Lift the head | 🩸 Rub away the clot |
|:---:|:---:|:---:|
| ![Spine challenge](docs/get-up.jpg) | ![Neck challenge](docs/fix-neck.jpg) | ![Clot challenge](docs/fix-clot.jpg) |

## Features
- Menu-bar countdown (`🦴 42`) with pause options (30 min / 1 h / 2 h)
- If you are idle for 5 minutes, the timer resets: it assumes you already got up
- Said you walked but went straight back to the mouse? For the next 5 minutes ButtAlarm notices, and a small, friendly message pops up in the corner ("Was that a walk or a chair-to-chair transfer?"). At most 3 messages, click to dismiss

  ![A friendly nudge in the corner](docs/toast.png)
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
~/Applications/ButtAlarm.app/Contents/MacOS/ButtAlarm --toast   # show one nudge message
```

## Uninstall
```sh
launchctl bootout gui/$(id -u)/com.buttalarm.reminder
rm ~/Library/LaunchAgents/com.buttalarm.reminder.plist
rm -rf ~/Applications/ButtAlarm.app
```

---

**AZ:** Hər saat səni durub gəzməyə məcbur edən, zəhlətökən macOS xatırladıcısı. Quraşdırmaq üçün `./build.sh`. Dili menyudan dəyişmək olar.
