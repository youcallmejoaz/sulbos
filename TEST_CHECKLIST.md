# Test checklist

Plain-language checks for each phase. Claude walks Joel through the list at the end of each phase. Each line says what to do and what should happen. Tick the box when it works, or write what happened instead.

## Phase 0: proof on real hardware (live USB session, nothing installed)

The browser in the live USB session is only used to check that websites work. SulbOS itself will use Brave.

### Start and basics

- [ ] Start from the Fedora USB stick with F12 at the Dell logo. Expected: the KDE Plasma desktop appears within about two minutes.
- [ ] Connect to Wi-Fi from the network icon at the bottom right. Expected: "Connected", and a website opens in the browser.
- [ ] Look at the Bluetooth icon at the bottom right. Expected: Bluetooth is on. Optional: pair earbuds and play a sound through them.
- [ ] Play a test sound (System Settings, Sound, Test). Expected: you hear it from the speakers.
- [ ] Plug in wired headphones and play the sound again. Expected: you hear it in the headphones only.
- [ ] Record your voice (the audit script does this). Expected: you hear your voice played back.
- [ ] Open the camera (the audit script does this). Expected: a live picture.
- [ ] Tap the menu button with your finger. Expected: the menu opens where you tapped.
- [ ] If you own a pen: write on the screen. Expected: the pen works.
- [ ] Use the touchpad: move, tap to click, scroll with two fingers, swipe up with four fingers. Expected: all work, and the four-finger swipe opens the Overview.
- [ ] Press the brightness keys. Expected: the screen gets darker and brighter.
- [ ] Press the volume and mute keys. Expected: the volume changes and an on-screen indicator appears.
- [ ] If the keyboard has a light: press the keyboard light key. Expected: the light changes.

### Tablet mode

- [ ] Fold the screen all the way back. Expected: within a second or two, Plasma switches to tablet mode (the audit reports this).
- [ ] In tablet mode, hold the laptop upright and turn it sideways. Expected: the screen turns and the text stays upright.
- [ ] In tablet mode, tap a text box with your finger. Expected: an on-screen keyboard appears.
- [ ] In tablet mode, press keys and touch the touchpad. Expected: nothing happens.
- [ ] Fold it back to laptop mode. Expected: keyboard and touchpad work again, and the screen stops turning.

### Power, screens, storage

- [ ] Look at the battery icon. Expected: it shows a percentage. The report shows the battery health.
- [ ] Plug in a monitor or TV with HDMI or USB-C. Expected: a picture on the external screen.
- [ ] Close the lid for 10 seconds, then open it. Expected: the screen comes back and Wi-Fi reconnects within about 20 seconds.
- [ ] If the laptop has a fingerprint reader: check the report. Expected: Linux can use it.
- [ ] Check the report for the internal SSD. Expected: it is visible, with its size. Do not open it.

### Work apps in the browser

- [ ] Open claude.ai and send a message. Expected: it works.
- [ ] Open Gmail, Google Docs and Google Sheets. Expected: they open and edit normally.
- [ ] Open web.whatsapp.com and link your phone with the QR code. Expected: chats load.
- [ ] Open upwork.com and your messages. Expected: they load.
- [ ] Open meet.google.com and start a test meeting. Expected: camera and microphone work.
- [ ] Claude Code was installed in the live session and can read the `sulbos` folder on the USB stick. Expected: it answered your message there.

### Back to Windows

- [ ] Shut down, remove the USB sticks, and start the laptop. Expected: Windows starts as before, with all your files.

## Phase 1: pipeline and safety net

To be written when Phase 1 starts. Example of the style: "Click Restore Previous Version and restart. Expected: the previous SulbOS version starts, and About This PC shows its version number."

## Phase 2: Software Update

To be written when Phase 2 starts.

## Phase 3: install on Joel's PC

First checks after the switch to SulbOS (19 Dec 2026). Short steps, one at a time.

### It is SulbOS, and it can go back

- [ ] Open Konsole, type `sudo bootc status`, press Enter. Expected: "Booted image: ghcr.io/youcallmejoaz/sulbos:stable", and a "Rollback" line with Fedora Kinoite.
- [ ] In Konsole, type `systemctl status greenboot-healthcheck` and press Enter. Expected: green "active (exited)" and no red lines.
- [ ] Open System Settings and find Software Update. Expected: the page opens and says SulbOS is up to date, or offers a newer version.

### Everyday basics

- [ ] Click the network icon. Expected: your Wi-Fi is connected and a website opens in Brave.
- [ ] Open Brave, then Settings, then Sync, and join with your sync code from Windows. Expected: your bookmarks and passwords appear within a few minutes.
- [ ] Play a sound or a YouTube video. Expected: you hear it, including the very start of short sounds.
- [ ] Press the volume keys. Expected: the volume changes and a small indicator appears on screen.
- [ ] Press the brightness keys all the way down. Expected: the screen gets dark but never fully black.
- [ ] Close the lid for 10 seconds, then open it. Expected: the screen comes back and Wi-Fi reconnects within about 20 seconds.

### Windows is still there

- [ ] Restart and press F12 at the Dell logo, then pick Windows Boot Manager. Expected: Windows starts with all your files. (After the next update, a menu with Windows shows by itself at every start, D-039.)

### Speed against Windows

- [ ] Time the same steps as on Windows with one stopwatch run: power button to login, login to a usable desktop, then opening Brave, Files and Settings. Expected: under Windows' 50 to 55 seconds. Then open System Monitor and note the memory in use. Expected: well under Windows' 4.2 GB.

## Phase 4: macOS look

To be written when Phase 4 starts.

## Phase 5: iPad mode

To be written when Phase 5 starts. Example from the spec: "Flip the screen. The dock changes to the iPad dock within one second."

## Phase 6 to 8

To be written when each phase starts.
