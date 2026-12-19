# Changelog

Plain English notes for Joel. Newest first. Each entry ends with what you must do on your PC.

## 19 December 2026: lock screen like your Mac

* The lock screen now matches your Mac photo: a smaller date and clock at the top, your picture and name low on the screen, the name in white, and the password field under it.
* With the on-screen keyboard open in tablet mode, the password field moves up above the keyboard.
* What you must do on your PC: install it from Software Update, then restart.

## 19 December 2026: the Mac look

* A thin see-through menu bar at the top with the SulbOS menu, the app's name and menus, Wi-Fi, battery, sound and the clock.
* A glass Dock at the bottom with your apps and the Trash.
* Calendar and weather widgets on the desktop. Type your city once in the weather widget.
* New colours, window frames, icons and the Inter font everywhere. Settings offers SulbOS light and dark.
* A new lock screen with the date and a large clock. Its picture, name and password field still get a small fix in the next update.
* Your old desktop settings are saved first, and come back if you go back to the previous version.
* What you must do on your PC: install it from Software Update (about 740 MB, and it includes the start menu and Wi-Fi fix), then restart.

## 19 December 2026: start menu with Windows, steadier Wi-Fi

* When your PC starts, a menu now shows for 5 seconds with SulbOS and Windows on it. If you do nothing, SulbOS starts.
* Wi-Fi power saving is off for your laptop's Wi-Fi chip, so the connection should no longer drop and say the network was deactivated.
* Install it from Software Update (about 107 MB), then restart.

## 19 December 2026: SulbOS is ready to install

* The first stable version of SulbOS is published. It is the plain desktop that passed every test; the Mac look comes later as an update.
* In a test machine, a fresh Fedora Kinoite switched to SulbOS with one command and kept the account, files and computer name.
* What you must do on your PC: follow the install guide when you are ready (docs/PHASE3_GUIDE.md).

## 19 December 2026: your Dell passed the hardware test (Phase 0)

* Your Dell was tested with Linux from a USB stick. Wi-Fi, Bluetooth, speakers, microphone, camera, touchscreen, touchpad gestures, brightness, volume and keyboard-light keys, battery, flipping into tablet mode, and screen rotation all work.
* One thing does not work yet: in tablet mode the keyboard behind the screen still types. SulbOS will switch it off while you use tablet mode.
* Not tested yet: wired headphones and an external screen.
* What you must do on your PC: no action.

## 19 December 2026: Software Update works in the test machine (Phase 2)

* A new Software Update page in System Settings shows your version, checks for updates, downloads them, and installs them at your next restart. It warns you before a big download on a metered connection.
* Every update's signature is checked before it is downloaded. An unsigned image is refused.
* "Restore Previous Version" brings the version you had before back at the next restart, and a broken update is still undone by itself.
* Each build now has its own version number (for example 45.20261219.12), so the page never offers the version you already have.
* Before you download an update, the page shows "What's New": the plain notes for that version, like these.
* What you must do on your PC: no action. Nothing is installed on your PC yet.

## 18 December 2026: the build pipeline and safety net work (Phase 1)

* SulbOS now builds automatically on GitHub and is tested in a virtual machine before anything is published: it starts, reaches the login screen, and passes its health check.
* Updates are tested too: an update installs after a restart, "restore previous version" brings the old one back, and a deliberately broken update is undone by itself.
* Brave is built in. The automatic updaters of the base system are switched off, so the coming Software Update panel will be the only way updates arrive.
* What you must do on your PC: no action. Nothing is installed on your PC yet.

## 18 December 2026: project started (Phase 0 preparation)

* Created the SulbOS project records: the full plan, rules for Claude, progress, decisions, known issues and test checklists.
* Prepared the Phase 0 kit:
  * A step by step guide to test your Dell from a USB stick without changing anything on it.
  * A hardware check script for the Fedora live session. It only reads information and asks you simple questions.
  * A Windows script that lists your installed apps, so each one can be matched to a SulbOS option.
* Checked the latest facts (December 2026) on the Upwork tracker, your Dell model, the base image, the update system, themes, the on-screen keyboard and Brave.
* What you must do on your PC: no action yet. Nothing has been installed or changed on your PC.
