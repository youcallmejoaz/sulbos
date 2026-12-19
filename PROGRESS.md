# Progress

Updated at the end of every session.

## Current phase

Phase 0 (hardware test) is done: run on Joel's Dell on 19 Dec 2026, 26 PASS, 1 FAIL with a plan (K-19), 3 not tested for lack of equipment (headphones, external screen) or time (sleep). Joel's agreement to the K-19 plan closes the exit (spec 13); asked 19 Dec. Phase 1 is done and Phase 2 is done in CI apart from one automated button test. Phase 4 runs on its own branch (D-022, D-030).

Before Phase 3 (install) can start, from Joel: the Windows app list (`windows-apps.csv`, Part B of the Phase 0 guide) so `APPS_REPORT.md` can be filled; the Windows speed baseline (D-027); the BitLocker recovery key saved if Windows is encrypted; a backup of his files; and his go-ahead. The USB stick's media check failed once during Phase 0 (the live session still worked), so the installer stick is written again and checked before installing.

Phase 3 inputs from Joel, 19 Dec 2026: Windows app list mapped in `APPS_REPORT.md` (raw list kept private); BitLocker off; 105 GB free on C:; Windows baseline in `docs/PERFORMANCE.md`. First published image: `ghcr.io/youcallmejoaz/sulbos:testing` at sha256:9aaa2971…, keyless signature verified in run 50436345453. Install path proven in CI run 50450947139 (D-029): stock Kinoite switches to SulbOS and keeps the account, files and computer name. Install steps: `docs/PHASE3_GUIDE.md`. Joel said "Publish it" on 19 Dec 2026 at 06:12 UTC: `stable` now points to the tested image sha256:9aaa2971… (tag testing-20261219-f668e15, run 50453241877), the same digest the install-path run 50452321509 switched to and passed. Joel can follow the install guide.

Phase 3 on the Dell, 19 Dec 2026: Joel switched the Dell from Fedora Kinoite to SulbOS stable (plain desktop, Brave). Two problems found on the Dell were fixed and released after Joel's "Release it" at 11:38 UTC: the start menu with Windows (K-20, D-039; the boot test caught that /boot is read-only, fixed with a private mount view) and Wi-Fi power saving (K-21). Gates passed in run 50474228916 (ca20f1c), including a new check that Brave loads a page as a normal user; promote run 50482769766 moved `stable` to sha256:a5e96cdb… (testing-20261219-ca20f1c), signature verified. Download from the first stable: 3 layers, 107 MB. CI test images now build in one step (some GitHub machines took up to 20 minutes per build step).

What Joel must do on his PC right now: Update when prompted (Software Update, Update Now, restart). One install brings the start menu fix and the Mac look.

Phase 4 (the Mac look), 19 Dec 2026: two preview runs on branch `phase4-prep` against macOS Tahoe and Joel's Mac photos (runs 50484815500 and 50490214735; side by sides in `screenshots/preview-2` in the project files). Root causes fixed: 52 px menu bar (D-040), tray extras, splash, lock screen falling back to Plasma's plain locker, Settings page icons, Breeze themes in Quick Settings. Joel saw the side by sides and said "Release it now" at 14:04 UTC, knowing the lock screen picture, name colour and spacing still need a fix (K-16, next update). Merged to `main` (aee17c9). Gates passed in run 50496781365, including the update test from an existing user with KDE's Breeze look ("PASS SulbOS look reached an existing Breeze user, old settings backed up"), rollback, greenboot auto-rollback, boot test, Brave and the start menu. Promote run 50505811632 moved `stable` to sha256:7bf850c5… (testing-20261219-aee17c9), signature verified. Download from either earlier stable: 22 layers, 740 MB. Next: the lock screen fix (stashed in the `phase4-prep` worktree: Complementary colours dark like Breeze).

Session 4, 19 Dec 2026 (Claude Code inside the Fedora KDE 45 live USB session on Joel's Dell; one-stick path, files in RAM under ~/Downloads/sulbos-main):

* Phase 0 hardware checks run on the real Dell Latitude 3390 2-in-1 (BIOS 1.35.1, UEFI, Secure Boot off, AHCI, i5-8250U, 8 GB, UHD 620, 224 GB TEAM SATA SSD, QCA6174 Wi-Fi and Bluetooth). Result in `HARDWARE_REPORT.md`: 26 PASS, 1 FAIL, 3 UNKNOWN.
* Evidence: `tools/hw-audit.sh --quick` output; `--watch-flip 30` showed KWin tablet mode false, true, false as Joel flipped and folded back; `monitor-sensor` plus `kscreen-doctor` recorded all four positions (normal, left-up, bottom-up, right-up) and screen rotations 1, 2, 4, 8, with Joel confirming upright text; sysfs logs of brightness, keyboard light and volume while Joel pressed the keys; Joel's answers for speakers, microphone, camera, touch, touchpad, on-screen keyboard.
* FAIL: built-in keyboard still types in tablet mode (K-19, plan: disable keyboard and touchpad through KWin while in tablet mode).
* UNKNOWN: headphones and external display (no equipment at hand), sleep and wake (run after saving the report).
* Found: script text bug on GNU Awk 5.4.1 mislabels rows 6 to 8 and says RAID instead of AHCI (K-17, rows corrected by hand). sudo asks for a password in this live session, so RAM slots and raw libinput events were not read. Small sound and brightness details to recheck (K-18).
* Not done: Part B (`windows-apps.csv`) and `APPS_REPORT.md` still wait on Joel.

Session 3, 18 to 19 Dec 2026 (cloud, branch `phase2-updater`; Phase 4 work on `phase4-prep`):

* Phase 2 Software Update: root helper with fixed actions (`sulbos-update-helper`), polkit rules, a check every 6 hours that never downloads by itself, keyless signature check before any download (D-023), metered-connection warning, Restore Previous Version, beta switch, and the System Settings page (C++ and QML, built against the base's own Qt and KDE Frameworks).
* Evidence, CI run 50416387366 (commit 6102362): signed image accepted and unsigned image refused (earlier run 50357299478); install v1, update offered and downloaded through the helper, applied at restart (v2), Restore Previous Version through the helper (v1), deliberately broken v3 undone by greenboot by itself; test user reaches the Plasma desktop and the Software Update page opens with the update waiting (screenshot reviewed).
* Found and fixed in the test setup: Fedora 45's first-start setup wizard (Plasma Setup) signs in its own account, and Plasma locks the screen when idle. Test machines skip both. Real installs keep the wizard, which creates Joel's account.
* Found and fixed: every build carried the base image's version number, so the page would have offered the version already running. Builds now get 45.<date>.<build number>.
* What's New: each build stores its newest changelog notes in the image; the page shows them before download (checked in the VM test).
* Phase 2 exit, still open: pressing the actual Restore button in an automated UI test (the test uses the same helper action the button calls).
* Phase 4 (D-022, D-031) started on its own branch in test machines only: design tokens and generators, colour schemes, fonts, window frame, original app icons, base icon theme with Apple look-alikes removed (full audit), menu bar and Dock layout, SulbOS menu, wallpaper, rounded corners effect. Not in any published image until after the plain install (D-030). Known gaps in K-16.

What Joel must do on his PC right now: no action.

Session 3, continued 19 Dec 2026 (branch `phase4-prep`, after Joel's review of the first look and his photos of a current Mac):

* Glass style (frosted rounded Dock, clear menu bar, frosted popups and widgets, soft shadows); our own Dock applet with dots under open apps (D-032); bold app name in the menu bar.
* Lock screen like his photo: date over a large time near the top, picture and password low (D-033, a zero-fuzz patch that fails the build if Plasma changes the file).
* Frosted Files sidebar and menus with the Darkly widget style from a pinned commit (D-034).
* Calendar and our own weather widget on the desktop (D-035); login screen wallpaper.
* Settings migrations (spec 6.5, D-036): the look reaches an existing account (Joel's, made on stock Kinoite) with a backup and an automatic undo on rollback. Unit tests pass (`tests/tools/test_sulbos_migrate.sh`, 13 checks). System name SulbOS; KDE Welcome Center no longer opens by itself.
* Optional live wallpaper (D-037), off by default, pauses on battery and behind full windows.
* CI: QML and desktop file checks inside the built image (gate 2).
* Evidence still owed: the phase4 CI run with screenshots of all of the above (in progress at the end of this session).

Session 2, 18 Dec 2026 (cloud, branch `phase1-pipeline`, merged to `main` for publishing):

* Image `sulbos` on `kinoite-main:45` pinned by digest (Fedora 45, Plasma 6.8.4, kernel 7.3.9, bootc 1.17.1), with Brave (D-010), greenboot with a local-only health check (D-008), Intel video driver, all automatic update timers masked (D-007).
* CI gates green on run 50334345508: static checks (gate 2), unit tests (gate 3), image build with `bootc container lint` (gate 1), image inspection, VM boot test (gate 4: login screen, health check passed, no failed units), update and rollback test (gate 6: install v1, update to v2, `bootc rollback` back to v1, deliberately broken v3 rolled back by greenboot by itself, 5 boots).
* Found and fixed: with /boot inside a Btrfs root, staged updates were silently dropped (K-15). Tests now use the real install layout.
* Publishing: `build.yml` runs all gates, then pushes `testing` tags to GHCR and signs keyless (D-023). `promote.yml` moves `stable` to a tested image when Joel runs it.
* Plan additions from Joel: `docs/SPEC_ADDITIONS.md` (D-024, D-025), quality rules D-026 to D-028, keyboard D-020, iPad Dock D-021.
* Joel's hardware from Windows screenshots: i5-8250U, 8 GB, UHD 620, 224 GB SSD (tight for dual boot, 512 GB recommended).

Next for Claude: confirm the first publish and signature; ISO build; then Phase 2 (Software Update, including the signature check in the updater, D-023).

## Done (with evidence)

Session 1, 18 Dec 2026 (cloud workspace, no access to Joel's PC):

* Project records created: `docs/SPEC.md` (byte-for-byte copy of the master prompt; SHA256 `6859c2c6ec1ece61a71affe1a9f7c0ceb89bc6b30ab68c833e6b9db5a608499a`, checked with `cmp`), `CLAUDE.md`, `DECISIONS.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md`, `TEST_CHECKLIST.md`, `README.md`, this file.
* Research for the questions Phase 0 must settle, with sources and dates: `docs/RESEARCH_NOTES.md`. Results folded into `DECISIONS.md` (D-001 to D-019) and `KNOWN_ISSUES.md` (K-07 to K-14).
* `tools/hw-audit.sh` (read-only hardware audit). Evidence:
  * `shellcheck` 0.9.0: no findings on all default checks at style severity; also none on all optional checks except three pure style codes (SC2250, SC2312, SC2249).
  * `tests/tools/test_hw_audit.sh`: 21 of 21 checks pass (privacy filter, tablet switch parsing, sound device parsing, sensor parsing, safe write locations).
  * Smoke tests in a container without laptop hardware: quick mode, guided mode with scripted answers (including an invalid answer), the flip test flow, watch modes, `--help`, root refusal, and running it piped into bash. All completed without errors. Every write goes to RAM or a USB stick; the script refused a disk-backed folder as expected.
  * Not yet run on real hardware. That is Phase 0 itself.
* `tools/windows-apps.ps1` (read-only Windows app list). Evidence: parsed with the tree-sitter PowerShell grammar 0.26.4 with zero errors; ASCII only; the only write is the CSV. Not run on Windows yet. PowerShell itself was not available for a syntax check (running a downloaded PowerShell binary was blocked in this workspace).
* `HARDWARE_REPORT.md` and `APPS_REPORT.md` templates.
* `docs/PHASE0_GUIDE.md` (Joel's step by step guide) and `docs/FEATURE_PARITY.md` (Macify behaviors mapped to phases).

## Next

For Joel:

1. Read the first message from Claude and answer the questions below.
2. Get the `sulbos` folder (zip from Claude, or from GitHub once the repository exists) and follow `docs/PHASE0_GUIDE.md`.
3. Share `windows-apps.csv` (privately) and `HARDWARE_REPORT.md`.

For Claude, next session:

1. Read `HARDWARE_REPORT.md` and `windows-apps.csv`. Fill in `APPS_REPORT.md`. Write a plan for every FAIL and UNKNOWN.
2. Settle the Upwork tracker layout with Joel (D-009) and the Brave rule (D-010).
3. Walk Joel through the Phase 0 part of `TEST_CHECKLIST.md`.
4. When Joel agrees the Phase 0 exit is met, start Phase 1 from the local draft branch `phase1-draft` if it exists (not pushed, needs review), after re-checking the base image facts in D-001.

## Open questions for Joel

1. Is "SulbOS" the name you want? (It can be changed later in one place.)
2. Do you have hourly Upwork contracts right now that use the Upwork time tracker? This decides whether Windows stays on a dual boot.
3. Please run `tools/windows-apps.ps1` and share `windows-apps.csv` privately.
4. How much memory (RAM) and what SSD size does your Dell have, if you know? (Phase 0 finds out anyway.)
5. Is Windows encrypted with BitLocker? If yes, save the recovery key before Phase 3.
6. Do you agree with Brave being built into SulbOS, and with letting Brave-only security updates reach you as soon as all tests pass?
7. How do you want the project files: a zip from Claude now, or a public GitHub repository under your account? (Phase 1 needs the repository, the GitHub CLI signed in, and a signing key stored in GitHub Actions secrets.)
8. Which video editor and design tools do you use on Windows?
9. Macify made Left Alt work like the Mac Command key. Do you want that on SulbOS too? (The spec keeps normal PC shortcuts unless you ask.)
10. In iPad mode, should the Dock show only the apps you pin (like Macify), or pinned plus recent apps (like an iPad)?
