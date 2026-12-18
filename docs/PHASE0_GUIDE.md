# Phase 0 guide: test your Dell with Linux, without changing anything

Phase 0 checks that your Dell works with Linux before anything is installed. You start Linux from a USB stick, run some checks, and save a report. Then you restart into Windows, exactly as before.

What this does not do: it does not install anything on the laptop, it does not touch Windows or your files, and it does not change BIOS settings. Everything you do in the USB session is forgotten when you shut down, unless you save it to a USB stick.

Facts checked on 18 December 2026: the current version is Fedora KDE Plasma Desktop 45. The download is 3.3 GB.

## Before you start

* Charge the laptop to at least half, and keep the charger nearby.
* Have your Wi-Fi name and password.
* A USB stick of 8 GB or more that can be erased. Everything on it will be deleted.
* A second USB stick (any size) for the SulbOS files and the report. Optional: with only one stick, follow "If you have only one USB stick" below.
* About 45 minutes, plus download time. The Fedora download uses 3.3 GB of data.
* Your Claude login (for the preferred way in Part F).
* If Windows on this laptop uses BitLocker encryption, save your recovery key first. Open https://aka.ms/myrecoverykey, sign in with your Microsoft account, and write down any key listed for this laptop. Starting from USB normally does not ask for it, but it is the safety net.
* Optional, for more tests: wired headphones, an HDMI or USB-C cable with a monitor or TV, a pen if you own one, Bluetooth earbuds.

## If you have only one USB stick

Skip Part A and the steps that mention the second stick. Do Part B on Windows as written. After Part E (Wi-Fi) in the USB session:

1. Open the browser in the USB session and go to https://github.com/youcallmejoaz/sulbos. You should see: the SulbOS project page.
2. Click Code, then Download ZIP. You should see: the download finishes in the Downloads folder.
3. Open Dolphin, go to Downloads, right-click the zip and choose Extract, Extract archive here. You should see: a folder named `sulbos-main`.
4. Open that folder and continue with Part F from step 3. Everything you save there is lost at shutdown, so before you shut down, send `HARDWARE_REPORT.md` to Claude through claude.ai in the browser (Part G, step 7).

## Part A: Put the SulbOS files on the second USB stick (on Windows)

The SulbOS files are a folder named `sulbos`. Claude gives it to you as a zip file. Later, when the project is on your GitHub, you can download it there with Code, then Download ZIP.

1. Plug the second USB stick into the laptop. You should see: it appears in File Explorer.
2. If you have a zip file, right-click it and choose Extract All, then click Extract. You should see: a folder named `sulbos`.
3. Copy the `sulbos` folder onto the second USB stick. You should see: the stick now contains `sulbos`, and inside it folders such as `docs` and `tools`.

## Part B: List your Windows apps (on Windows, about 2 minutes)

1. In File Explorer, open the `sulbos` folder, then the `tools` folder. You should see: a file named `windows-apps.ps1`.
2. Click the address bar at the top of the File Explorer window, type `powershell`, and press Enter. You should see: a PowerShell window opens.
3. Paste this line into PowerShell and press Enter:

   ```
   powershell -NoProfile -ExecutionPolicy Bypass -File .\windows-apps.ps1
   ```

   You should see: "Saved ... entries to: ...\Desktop\windows-apps.csv" and a short list of important apps. This changes nothing on your PC. The Bypass part applies only to this one run.
4. Press Enter to close the window. You should see: a file named `windows-apps.csv` on your Desktop.
5. Send `windows-apps.csv` to Claude in your SulbOS chat. Do not upload it to GitHub, because the project is public.
6. Also tell Claude: do you have hourly Upwork contracts right now that use the Upwork time tracker?

## Part C: Make the Fedora USB stick (on Windows)

1. Unplug the second USB stick, so you cannot mix the two up. You should see: it disappears from File Explorer.
2. Open https://fedoraproject.org/kde/download in your browser. You should see: the Fedora KDE Plasma Desktop download page.
3. Find Fedora Media Writer on that page and click the download for Windows. You should see: a file like `FedoraMediaWriter-win64-5.3.2.exe` in your Downloads folder.
4. Open that file and install it with the default options. If Windows asks whether to allow changes, click Yes. You should see: Fedora Media Writer is installed (find it in the Start menu if it does not open by itself).
5. Plug in the USB stick that can be erased (8 GB or more). You should see: it appears in File Explorer.
6. Open Fedora Media Writer. You should see: a window titled Fedora Media Writer, asking you to select the image source.
7. Choose "Download automatically", then click Next. You should see: a list of Fedora versions.
8. Under Official Editions, choose "KDE Plasma Desktop", then click Next. You should see: a page with Version, Hardware Architecture and USB Drive.
9. Check the three settings: version 45, architecture Intel/AMD 64 bit (x86_64), and your USB stick as the drive. You should see: the button "Download & Write".
10. Click "Download & Write". You should see: a warning that everything on the stick will be erased.
11. Confirm the warning. You should see: the download starts (3.3 GB), then writing, then a check.
12. Wait until it says the image was successfully written, then click Finish. You should see: the window closes or returns to the start.
13. If Windows now says the drive must be formatted, click Cancel. Never format it. This message is normal for Linux USB sticks.

## Part D: Start the Dell from the USB stick

1. Save your work and close all apps. You should see: nothing open.
2. Hold the Shift key and click Start, Power, Shut down. Keep holding Shift until the screen goes black. You should see: the laptop is fully off. (Shift makes it a full shutdown.)
3. Plug in the Fedora USB stick, and the second USB stick with the SulbOS files. You should see: nothing yet, the laptop is off.
4. Press the power button, then immediately tap the F12 key again and again. You should see: a Dell boot menu with a list of devices. If Windows starts instead, shut down again as in step 2 and tap F12 sooner.
5. Use the arrow keys to select the entry with your USB stick's name (it may start with "UEFI"), then press Enter. You should see: a black screen with a short text menu.
6. Choose the first line in that menu and press Enter (it also starts by itself after a short wait). You should see: Fedora starting, then after one or two minutes the KDE Plasma desktop.
7. If any window offers to install Fedora, close it. Never click "Install to Hard Drive". You should see: the normal desktop with a panel at the bottom.

If something goes wrong here:

* No USB entry in the F12 menu: try another USB port. If it is still missing, stop and tell Claude. Do not change BIOS settings yourself.
* Black screen for more than 3 minutes: hold the power button for 10 seconds, start again with F12, and in the black text menu choose Troubleshooting, then the basic graphics option.
* An error that mentions Secure Boot: take a photo of the screen and tell Claude.

## Part E: Connect to Wi-Fi

1. Click the network icon at the bottom right of the screen. You should see: a list of Wi-Fi networks.
2. Click your network, click Connect, type the password and press Enter. You should see: "Connected".

If no Wi-Fi networks appear at all, that is an important result. Write it down for Claude. To get online anyway, connect your Android phone with a USB cable and turn on USB tethering (on Samsung: Settings, Connections, Mobile Hotspot and Tethering, USB tethering).

## Part F (preferred): Run the checks with Claude Code

1. Click the menu button at the bottom left of the screen, type `Dolphin`, and press Enter. You should see: the file manager.
2. On the left side, click your second USB stick, then open the `sulbos` folder. You should see: `CLAUDE.md`, and the folders `docs` and `tools`.
3. Right-click an empty area inside the folder and choose "Open Terminal Here". You should see: a terminal window.
4. Paste this line and press Enter. In the terminal, paste is Ctrl+Shift+V.

   ```
   curl -fsSL https://claude.ai/install.sh | bash && ~/.local/bin/claude
   ```

   You should see: a pause with no progress while it downloads, then Claude Code starts and asks a few setup questions.
5. Answer the setup questions, and choose to log in with your Claude account. A browser window opens. Sign in and approve. You should see: the terminal again, with Claude Code ready for a message.
6. If Claude Code asks whether you trust the files in this folder, choose yes. You should see: the message box.
7. Type this message and press Enter:

   ```
   Read CLAUDE.md and docs/PHASE0_GUIDE.md. Run the Phase 0 hardware checks with me now. Tell me exactly when to flip, rotate or plug things in. Save HARDWARE_REPORT.md in this folder.
   ```

   You should see: Claude starts checking and tells you what to do, one thing at a time.
8. Follow Claude's instructions until it says Phase 0 checks are done. You should see: `HARDWARE_REPORT.md` in the `sulbos` folder on the stick.

If your laptop has 4 GB of memory and things get slow, close the browser after logging in.

## Part G (fallback): Run the check script yourself

Use this if Claude Code does not work in the USB session.

1. Click the menu button at the bottom left, type `Konsole`, and press Enter. You should see: a terminal window.
2. Make sure the second USB stick is open once in Dolphin (Part F, steps 1 and 2). You should see: its files in Dolphin.
3. Paste this line into the terminal and press Enter:

   ```
   f=$(find /run/media -maxdepth 6 -name hw-audit.sh 2>/dev/null | head -n1); if [ -n "$f" ]; then bash "$f"; else echo "Open the USB stick in Dolphin first, then paste this again."; fi
   ```

   You should see: "SulbOS hardware audit" and a few lines of explanation.
4. If it offers to download missing test tools, type `y` and press Enter. They go into memory only. You should see: "Tools ready", then "Collecting information".
5. Answer each question with `y` (yes), `n` (no) or `s` (skip), then press Enter. It tells you when to flip the screen, turn the laptop, or press keys. You should see: one question at a time.
6. At the end, when it asks to copy the report to the USB stick, type `y` and press Enter. You should see: "Copied to ..." and the final list of results.
7. Share the report with Claude: open the browser, go to claude.ai, open your SulbOS chat, and attach `HARDWARE_REPORT.md` from the USB stick. You can also do this later from Windows.

## Part H: Go back to Windows

1. Click the menu button at the bottom left, then the power options, then Shut Down. You should see: the screen goes black. If it asks you to remove the installation medium, pull out the USB stick and press Enter.
2. Unplug both USB sticks. You should see: nothing, the laptop is off.
3. Press the power button. You should see: Windows starts as usual, with all your files and settings exactly as before.

Logins, Claude Code and downloads in the USB session are gone after shutdown. Only what you saved on the second USB stick stays.

## Do not do these in the USB session

* Do not click "Install to Hard Drive" or anything that offers to install Fedora.
* Do not open the laptop's own disk in Dolphin (it may show as "Windows", or by its size, such as 237.9 GiB). Opening it can touch Windows files.
* Do not change BIOS settings (the F2 key). If something seems to need a BIOS change, stop and ask Claude.

## After Phase 0

Claude turns the results into `HARDWARE_REPORT.md` and `APPS_REPORT.md`, with a plan for every FAIL. Phase 0 is finished when you agree that every FAIL is acceptable or has a plan. Then Phase 1 starts: building the update system and the safety net, before any of the macOS look.

## For Claude: running Phase 0 inside the live session

* Follow the Phase 0 rules in `CLAUDE.md`. Never write to, mount or repair the internal disk. Never change BIOS or firmware settings.
* Start with: `bash tools/hw-audit.sh --quick --out "$PWD"` (from the `sulbos` folder on the USB stick). If tools are missing, add `--install-tools` (live session only, into RAM).
* Guided parts: tell Joel exactly what to do and when, then run `bash tools/hw-audit.sh --watch-flip 30` while he flips the screen to tablet mode and back, and `bash tools/hw-audit.sh --watch-rotation 30` while he turns the laptop in tablet mode. Ask him the yes or no questions that `tools/hw-audit.sh` asks in its guided mode (sound, microphone, camera, touch, pen, touchpad gestures, brightness and volume keys, keyboard light, rotation direction, on-screen keyboard, keyboard ignored in tablet mode, external screen, sleep and wake).
* Record his answers in `HARDWARE_REPORT.md` in the same table format, with PASS, FAIL, WORKAROUND or UNKNOWN for each item. Keep it free of serial numbers, MAC addresses, Wi-Fi names and personal data.
* Before he shuts down, make sure the report is saved on the USB stick.
