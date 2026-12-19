# Phase 3 guide: install SulbOS next to Windows

Phase 3 puts SulbOS on your Dell next to Windows (D-009, D-029). You install Fedora Kinoite 45 from the USB stick, then one command switches it to SulbOS. You choose Windows or SulbOS each time the laptop starts.

You start with the plain SulbOS desktop. The Mac look arrives later through Software Update, with no reinstall (D-030).

## Before you start

* Your files are backed up (anything not already in OneDrive or another cloud).
* The Brave sync code is saved (Brave on Windows: Settings, then Sync).
* The USB stick holds Fedora Kinoite 45, written and checked by Fedora Media Writer with no errors.
* The laptop is charged to at least half and on its charger.
* About one hour, and Wi-Fi.
* BitLocker is off (checked 19 Dec 2026), so no recovery key is needed.

## Part A: make room in Windows (10 minutes)

This is the only step that changes the disk. Windows does it itself, and your files stay where they are.

1. In Windows, press Windows key + X and choose **Disk Management**. You should see your disk with a large NTFS part marked (C:).
2. Right-click **(C:)** and choose **Shrink Volume**. You should see a small window that works out how much can be freed.
3. In "Enter the amount of space to shrink in MB", type `81920` (80 GB). Click **Shrink**. You should see a new black bar labelled "80.00 GB Unallocated". Leave it empty.
4. Turn off Fast Startup, so Windows fully shuts down and the two systems never fight over the disk: open **Control Panel**, **Power Options**, **Choose what the power buttons do**, **Change settings that are currently unavailable**, untick **Turn on fast startup**, then **Save changes**.

## Part B: install Fedora Kinoite (about 20 minutes)

5. Plug in the USB stick. Restart the laptop and press **F12** repeatedly when the Dell logo shows. You should see the one-time boot menu.
6. Choose the USB stick (it starts with "UEFI:"). You should see the Fedora start menu, then the installer.
7. Pick your language and click **Next**.
8. Under the installation destination, make sure only the internal disk (about 240 GB) is selected, not the USB stick.
9. Choose **Share disk with other operating system**. Leave **Reclaim space** unticked. Click **Next**. The installer puts Fedora in the 80 GB you freed and leaves Windows untouched. It makes a separate /boot part, which SulbOS needs for updates (K-15).
10. Disk encryption: leave it off unless you want to type a disk password at every start. If you want it, tell Claude first.
11. Check the summary: Windows is listed as kept. Click **Install**. You should see a progress bar. It takes about 15 minutes.
12. When it says it is done, click **Restart**, and pull out the USB stick when the screen goes dark.

## Part C: first start and the switch to SulbOS (about 20 minutes)

13. You should see a start menu with Fedora at the top and Windows Boot Manager below. Let it start Fedora.
14. The setup wizard asks for language, keyboard, Wi-Fi, and your name and password. Fill them in. You should see the Fedora desktop.
15. Open **Konsole** from the app menu. Type this and press Enter:
    ```
    findmnt /boot
    ```
    You should see a line with `/boot` and `ext4`. Send Claude a photo of it.
16. Type this, press Enter, and type your password when asked:
    ```
    sudo bootc switch ghcr.io/youcallmejoaz/sulbos:stable
    ```
    You should see it download SulbOS (about 4 GB) and end without an error.
17. Restart from the app menu. You should see SulbOS start, with the same account and password.
18. Tell Claude it started. Claude then walks you through the first checks in `TEST_CHECKLIST.md`.

If anything looks different from what this guide says, stop and send Claude a photo. Windows stays on the laptop the whole time: choose Windows Boot Manager in the start menu to use it.
