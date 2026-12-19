# Decisions

Every significant choice, the options considered, and why. Newest facts first inside each entry. Sources and access dates are in `docs/RESEARCH_NOTES.md` (R-numbers below).

Status words: Agreed (Joel agreed), Spec (decided in `docs/SPEC.md`), Proposed (waiting for Joel), Provisional (to be confirmed by a test in a later phase).

---

## D-001 Base: Fedora Atomic with bootc, from Universal Blue `kinoite-main`

* Status: Agreed by Joel, 18 Dec 2026. Spec section 3.
* Decision: Build SulbOS as a bootc container image from `github.com/ublue-os/image-template`, `FROM ghcr.io/ublue-os/kinoite-main:45`, pinned by digest and updated by Renovate.
* Joel's choice, as recorded in the coordinating session: he was told the trade-off before choosing. Fedora's image-based system gives the safest updates (the whole OS is built and tested before it reaches the PC, safe against power cuts, one-click rollback, newest KDE). The official Claude desktop app (with Cowork on local files) supports only Ubuntu and Debian on Linux, so on Fedora he uses claude.ai in Brave plus Claude Code in the terminal. Kubuntu 26.04 LTS would keep the desktop app but has package-based updates with snapshot rollback, more custom work and an older KDE. Joel accepted the Fedora image-based base.
* Alternatives considered:
  * Kubuntu 26.04 LTS: keeps the Claude desktop app; weaker update safety. Rejected by Joel.
  * Aurora (Universal Blue's finished KDE image): more tools and branding that would fight ours. Kept as a fallback base.
  * Building directly on `quay.io/fedora-remix-atomic-desktops-preview/kde:45`: more work (kernel, codecs, Flathub setup). Kept as a fallback.
  * Bazzite: gaming focus, not a fit.
* Reasons: whole-OS image updates built and tested in CI, atomic and safe against power cuts, previous version always bootable, signed images, free hosting.
* Verified on 18 Dec 2026 (R-3):
  * `kinoite-main` tags: `latest` and `45` are Fedora 45, plus dated tags `45-YYYYMMDD` and `latest-YYYYMMDD`. `gts` and `44` are Fedora 44.
  * Since 15 Dec 2026 `kinoite-main` is built on `quay.io/fedora-remix-atomic-desktops-preview/kde` (Fedora Remix preview images, generic logos, no Firefox). Before that it used `quay.io/fedora-ostree-desktops/kinoite`.
  * Universal Blue says it is trimming intermediate images that its own products do not use. `base-main` was retired on 14 Dec 2026.
  * The image ships with Plasma Login Manager, Universal Blue's signed kernel, negativo17 codecs and Mesa, Flathub, and automatic update timers (which SulbOS must turn off, see D-007).
* Refinement: pin the Fedora major tag (`45`) plus digest, not `latest`, so a new Fedora release arrives as a deliberate, tested SulbOS release and never through a nightly rebuild.
* Risk accepted, with mitigation: the base is now one step from a "preview" registry and could be retired. The Containerfile keeps the base in one build argument. If `kinoite-main` stops updating, switch to Aurora's base or rebuild the same steps on the Fedora Remix image (Universal Blue's build scripts are Apache-2.0). Watch the notices at the top of `github.com/ublue-os/main`.
* Revisit: at the start of Phase 1, and whenever Universal Blue posts a notice.

## D-002 Desktop: KDE Plasma 6.8 or newer on Wayland

* Status: Spec section 3.
* Decision: Plasma provides the plumbing (network, Bluetooth, audio, power, displays, lock screen, on-screen keyboard, tablet mode, rotation, compositor). SulbOS is a design and behavior layer on top.
* Verified (R-2): Plasma 6.8 was released on 14 Oct 2026 and has no X11 session. Fedora 45 KDE ships 6.8. X11 apps still run through XWayland.

## D-003 Update server: GitHub, GitHub Actions and GHCR, all public

* Status: Spec section 3.
* Decision: public repo and public image (free Actions minutes and package hosting). Nothing secret or personal in the repo or image. Cosign signing key only in Actions secrets.
* Consequence for Phase 0: hardware and app reports must be sanitized before they are committed (D-016).

## D-004 Apps: Flathub first, few baked-in system apps, developer CLIs in user space

* Status: Spec section 3.

## D-005 Claude on SulbOS: claude.ai web app plus Claude Code CLI

* Status: Spec section 3. Agreed by Joel as part of D-001.
* Verified (R-9):
  * The Claude desktop app on Linux is a beta for Debian-based systems only (Ubuntu 22.04+, Debian 12+). Anthropic's page says Fedora and RHEL are not supported yet.
  * Cowork works on claude.ai in a browser on Pro, Max and Ultra plans (beta on Team). New Cowork sessions run in the cloud. Local file access, local connectors and computer use need the desktop app.
  * Claude Code CLI: native installer `curl -fsSL https://claude.ai/install.sh | bash`, installs to `~/.local/bin/claude` and `~/.local/share/claude`, updates itself in the background. A signed dnf repository also exists (does not auto-update).
* Plan: claude.ai as a Brave web app with a themed icon. Claude Code with the native installer in Joel's home folder (it self-updates and does not touch the image). Optional Phase 7 experiment: the Ubuntu desktop app inside an Ubuntu Distrobox, unsupported, kept only if reliable.

## D-006 NVIDIA variant: build from `kinoite-main` plus Universal Blue akmods

* Status: Provisional (Phase 1).
* Change from spec section 5: the spec says to build the nvidia variant "from the matching Universal Blue nvidia base". That base no longer exists. `kinoite-nvidia` was retired on 7 Nov 2026 (R-3).
* Decision: for the nvidia variant, add `ghcr.io/ublue-os/akmods-nvidia-open:main-45` as a build stage and run its bundled `nvidia-install.sh`, then rebuild the initramfs, exactly as `ublue-os/image-template` documents. The base and akmods images must match the Fedora release and exact kernel. `akmods-nvidia-lts:main-45` exists for older cards that the open driver does not support.
* The reference PC is Intel only, so this variant is secondary and tested in CI only.

## D-007 Software Update engine and the single update path

* Status: Provisional (Phase 2), facts verified (R-4).
* Facts: Fedora 45 ships bootc 1.17.x. `bootc upgrade` supports `--check` (metadata only), `--download-only`, `--from-downloaded`, `--apply`, `--soft-reboot` and `--tag`. `bootc rollback` supports `--apply`.
* Important caveat: an update staged with `--download-only` is not applied at reboot, and if the PC restarts before it is applied, the downloaded image becomes eligible for garbage collection. On a metered connection that wastes data. Plan: after a download, "Restart Now" runs `bootc upgrade --from-downloaded --apply`, and "Restart Tonight" or "Install at next restart" runs `bootc upgrade --from-downloaded` (applies at the next shutdown). The panel must warn if the user shuts down with a downloaded, unapplied update.
* Single update path: `kinoite-main` enables `rpm-ostreed-automatic.timer`, `flatpak-system-update.timer` and the global `flatpak-user-update.timer`, and installs `ublue-os-update-services`. bootc also ships `bootc-fetch-apply-updates.timer`. SulbOS must disable or mask all of them and Discover's OS update notifications, so Software Update is the only path.
* Done in Phase 1 branch (18 Dec 2026): masked `rpm-ostreed-automatic`, `bootc-fetch-apply-updates`, `flatpak-system-update`, `uupd`, `ublue-update` and, for all users, `flatpak-user-update`. Also masked `dnf-makecache.timer` (no use on an image-based system, wastes metered data) and `rpm-ostree-countme.timer` (weekly anonymous count sent to Fedora; SulbOS has no telemetry). CI checks all of them.
* No rpm-ostree layering on Joel's PC: bootc 1.17.1 refuses to upgrade when the deployment has layered packages ("Deployment contains local rpm-ostree modifications; cannot upgrade via bootc").

## D-008 Automatic rollback: greenboot-rs, with no network-dependent required checks

* Status: Provisional (Phase 1), facts verified (R-5).
* Facts: Fedora 45 has greenboot 0.16.7 built from the greenboot-rs (Rust) source, which describes itself as designed for bootc systems. Required checks go in `/etc/greenboot/check/required.d`. After `GREENBOOT_MAX_BOOT_ATTEMPTS` failed boots it rolls back to the previous deployment.
* Decision: do not use network-dependent checks as required checks. The optional `greenboot-default-health-checks` package puts a DNS check for repository URLs in `required.d`. A laptop that starts without internet would then fail its health check and roll back a good update. SulbOS's required checks stay local (spec 6.4 list: graphical target, login manager up and not crash looping, NetworkManager running, no critical failed units, SulbOS services healthy).

## D-009 Upwork time tracker: plan for Windows dual boot, test the X11 option later

* Status: Agreed by Joel, 18 Dec 2026. He has hourly Upwork contracts that use the time tracker, so Phase 3 plans a Windows dual boot (option b).
* Verified (R-1):
  * Upwork's Linux help article still says screenshots are not supported on Wayland and recommends Xorg.
  * Plasma 6.8 has no X11 session. Fedora 45 still ships the X.Org server (`xorg-x11-server` 21.1.25 had a Fedora 45 security update in Oct 2026).
  * KDE says Plasma Login Manager can still log in to X11 sessions of other desktops.
  * Manual time is not covered by Upwork's Hourly Protection, and the client must enable it.
* Option (a), a separate "Tracked Work" X11 session, is technically possible but costly: it would be a plain non-Plasma desktop (for example Xfce on X11) baked into the image, so it would not look like SulbOS. Installing Upwork's own app is also awkward on an image-based system: layering its RPM breaks bootc updates (D-007), and baking it into the public image would redistribute Upwork's proprietary app. The remaining route (the official package inside a Distrobox, shown on the real X11 session) is unmodified and not spoofing, but it is untested by Upwork. His work depends on it, so it would need a careful trial.
* Option (b), keep Windows on a dual boot for tracked hourly work, is the realistic path now. Macify (Joel's own Windows app) can keep that side Mac-like.
* Option (c), fixed-price milestones or manual time, is Joel's business decision. Manual time has no Hourly Protection.
* Recommendation: plan the Phase 3 layout as a dual boot (b). Try (a) in Phase 7 only if Joel wants to drop Windows, and only after a safe trial.
* Never use session-spoofing tools.

## D-010 Brave: official RPM baked into the image

* Status: Agreed by Joel, 18 Dec 2026, including the rule that a Brave-only security rebuild may be promoted to stable as soon as all gates pass. Still to test in Phase 1 (VM) and Phase 3 (real PC).
* Done in Phase 1 branch: installed from Brave's repository at build time, moved from `/var/opt/brave.com` to `/usr/lib/brave.com`, linked back by `/usr/lib/tmpfiles.d/sulbos-brave.conf`, repository disabled in the image.
* Options: official Brave RPM baked into the image with the `/opt` relocation, or the Flathub build `com.brave.Browser`.
* Verified (R-8): Brave's Linux page recommends its official repositories. It says its Flatpak "is not yet working as well" as the native packages and "modifies Chromium sandboxing in ways which have not been vetted by the Brave or Chromium security teams". For Fedora Atomic, Brave documents `rpm-ostree install`, which SulbOS cannot use (D-007), so the RPM must be baked into the image. Universal Blue community images relocate `/opt` apps by installing, moving the folder to `/usr/lib/<name>`, and adding a tmpfiles.d link back to `/opt`. Universal Blue's Bluefin offers Brave only as a Flatpak in its app store.
* Leaning: baked RPM, for the native sandbox, the system's Intel video decoding drivers, and normal desktop integration of installed web apps (claude.ai, Upwork, Google Workspace, WhatsApp).
* Cost: Brave security updates then arrive with OS image updates. Proposed rule for Joel: a rebuild whose only change is a Brave security update may be promoted to stable as soon as all gates pass, instead of waiting for the weekly routine promotion. Joel must approve this rule.
* Test in Phase 1 (VM) and Phase 3 (real PC): hardware video decoding on Intel, password manager and extensions, Brave Sync, installing sites as apps, update delay.

## D-011 Theme building blocks: licenses and Apple assets found

* Status: Spec 7.1 list vetted, details verified (R-7). Final choices in Phase 4.
* MacTahoe-kde (vinceliuice): license is LGPL-3.0 (the spec says GPL-3.0; the repo's LICENSE file says LGPL-3.0). Last commit 16 Aug 2026, before Plasma 6.8, so 6.8 support must be tested. Its splash screen `logo.svg` is an Apple logo, and its "MacTahoe" wallpaper appears to reproduce Apple's macOS Tahoe wallpaper. Strip both.
* MacTahoe icon theme: GPL-3.0. `start-here.svg` is an Apple logo, and the file manager icon (used for Dolphin) closely copies Apple's Finder logo. Replace both with original designs, and audit other Apple app look-alikes before shipping.
* WhiteSur-kde: GPL-3.0. Has a WhiteSurLiquid variant (added July 2026). Its splash `logo.svg` is an Apple logo. Strip it.
* Better Blur DX: GPL-3.0, release 2.6.0 (13 Oct 2026) adds Plasma 6.8 support and refraction.
* KDE Rounded Corners: GPL-3.0, release 0.11.0 (18 Oct 2026), CI covers Fedora 45 with Plasma 6.8, active in Dec 2026.
* kwin-effects-glass: GPL-3.0, a fork of the Plasma blur effect with a Plasma 6.8 build fix (16 Oct 2026). It conflicts with the stock blur and other blur forks, so SulbOS picks either Glass or Better Blur DX, never both.
* All KWin effects are C++ plugins that must compile against the exact KWin in the image, in a build stage (spec 6.1). If one fails on a new Plasma, the build fails and nothing ships.

## D-012 Rotation: KWin reads iio-sensor-proxy directly

* Status: Verified (R-6). Affects Phase 5.
* KWin 6.7 and 6.8 read the accelerometer from iio-sensor-proxy over D-Bus (`net.hadess.SensorProxy`). Qt Sensors is not in KWin's build. The spec's "include Qt Sensors" note is outdated for KWin. Include `iio-sensor-proxy`; add `qt6-qtsensors` only if another component needs it.
* KWin's auto-rotate policy per output is Never, InTabletMode (the default) or Always. This matches the plan (rotate in tablet mode, locked in laptop mode).
* Tablet mode: KWin D-Bus interface `org.kde.KWin.TabletModeManager` on `/org/kde/KWin` (properties `tabletMode`, `tabletModeAvailable`). Manual override key: `kwinrc` group `Input`, key `TabletMode` = `auto`, `on` or `off`. A udev tag `kwin-ignore-tablet-mode` excludes devices from KWin's fallback detection.
* Kernel fact: `intel-vbtn` only reports `SW_TABLET_MODE` on machines whose DMI chassis type is Convertible (31) or Detachable (32), or on an allow list, and not on dual-accelerometer machines. On some machines the "Intel Virtual Switches" device appears only after the first flip.

## D-013 On-screen keyboard policy

* Status: Verified (R-6). Affects Phase 5.
* KWin 6.8 has a setting `kwinrc` group `Wayland`, key `VirtualKeyboardMode`: Never, NonMouseInput (default, shows the keyboard when the last input was touch or pen) or AnyInput.
* Plan: the mode daemon sets Never in laptop mode and NonMouseInput in tablet mode. This meets "only in tablet mode, never while a physical keyboard is in use".
* Plasma's redesigned on-screen keyboard (full-size layout and more) is planned for Plasma 6.9, expected 23 Feb 2027. Phase 5 should test it when it arrives.

## D-014 Login screen: Plasma Login Manager limits

* Status: Open (Phase 4).
* Fedora 44 and later ship Plasma Login Manager instead of SDDM, including Kinoite. Reporting at the time said it means giving up custom login themes. Spec 7.8 asks to theme "the login manager the base ships". Phase 4 must check what PLM allows (wallpaper, colors, layout) and design within it. Switching back to SDDM needs evidence that it is at least as reliable.

## D-015 Phase 0 method

* Status: Spec section 13, implemented 18 Dec 2026.
* Preferred: Joel boots the Fedora KDE Plasma Desktop 45 live USB, installs Claude Code in the live session, and Claude runs the checks with him. Fallback: `tools/hw-audit.sh` asks him the questions itself and writes `HARDWARE_REPORT.md`.
* Live media: `Fedora-KDE-Desktop-Live-45-1.4.x86_64.iso` (3.3 GiB), written with Fedora Media Writer 5.3.2, which can download it by itself (R-2).
* The audit script is read-only: it never writes to internal disks, never partitions, never changes firmware or BIOS settings. It writes only to RAM (live home folder) or to a USB stick Joel picks, and installs missing test tools with dnf only inside a live session (RAM).

## D-016 Reports stay public-safe

* Status: Decided 18 Dec 2026.
* The repo is public (D-003), so `HARDWARE_REPORT.md` holds no serial numbers, service tags, MAC addresses, Wi-Fi names, IP addresses, disk UUIDs or personal files. The raw Windows app list (`windows-apps.csv`) is not committed. Only the work-relevant mapping goes into `APPS_REPORT.md`.

## D-017 Disk layout facts for Phase 3 (preliminary)

* Status: Preliminary, decide in Phase 3 with Joel.
* The Latitude 3390 2-in-1 can use only one internal drive at a time (one M.2 2280 slot or a 2.5 inch adapter, not both, per Notebookcheck's review). So a dual boot must share one SSD, and "a new SSD with the old Windows SSD kept as a fallback" means swapping drives, not running both.
* Joel's SSD (18 Dec 2026, from Windows): 224 GB, 114 GB used, 108 GB free. A dual boot on it is possible but tight: about 60 to 70 GB for SulbOS would leave Windows with roughly 40 GB free.
* If dual booting (D-009), a 512 GB or larger SSD is strongly recommended. The 3390 supports M.2 SATA and M.2 PCIe NVMe SSDs (Dell manual).
* Storage mode: Dell's 3390 2-in-1 manual lists AHCI as the default "SATA Operation", but Dell also says many Latitude systems shipped from the factory in "RAID On" mode. Phase 0 checks what Linux actually sees. If the SSD is invisible, do not change the setting until Phase 3, because switching it without preparing Windows first stops Windows from starting.

## D-018 Name: SulbOS

* Status: Agreed by Joel, 18 Dec 2026. The image is now named `sulbos`.
* All names, logos and strings will live in `branding/` (created in Phase 1) so a rename is one change.

## D-019 Macify, Joel's earlier Windows project

* Status: Decided 18 Dec 2026.
* Macify's behaviors are treated as a list of things Joel already values, mapped into phases in `docs/FEATURE_PARITY.md`. No Macify code is reused (different platform). Macify uses SF Pro if it is installed; SulbOS will not ship or use SF Pro (spec section 4).
* If Windows stays on a dual boot (D-009), Macify can keep the Windows side Mac-like.

## D-020 Keyboard: keep PC shortcuts, no Left Alt as Command remap

* Status: Decided by Claude, 18 Dec 2026. Joel asked for whatever is best for the OS.
* Decision: Ctrl stays the shortcut key (Ctrl+C, V, X, Z and so on), as on Windows and in every Linux app. Left Alt is not remapped to act like Command. Alt+Space and Meta+Space both open the Spotlight-style search.
* Reasons: a system-wide Alt to Ctrl swap breaks Alt shortcuts that apps and Plasma rely on (Alt+Tab, Alt+F4, menu access keys, terminal shortcuts). A per-app Mac-style remapper on Wayland needs a background tool with raw keyboard access, which is fragile and against priority 1 (always usable). Joel keeps using Windows for tracked Upwork work (D-009), where Ctrl is the standard, so one set of shortcuts on both systems is easier on the hands. Spec 7.6 and 17 also keep PC shortcuts by default.
* Revisit: if Joel finds this hard in daily use, test an opt-in remap in Phase 7, off by default.

## D-021 iPad mode Dock: pinned apps only

* Status: Agreed by Joel, 18 Dec 2026.
* Decision: in iPad mode the Dock shows only the apps Joel pins, like Macify, and always fits the screen width. No recent apps section. Changes spec section 8, which listed pinned plus recent apps.

## D-022 Phases 1, 2 and 4 go ahead in VMs while Phase 0 waits for the Dell

* Status: Agreed by Joel, 18 Dec 2026 (he asked to keep building while his PC is off).
* Decision: build and prove Phase 1 (pipeline, safety net), Phase 2 (Software Update) and the VM-testable parts of later phases in CI virtual machines now. Phase 0 (the USB hardware test) still runs before Phase 3, ideally the same day as the install. Nothing is installed on the Dell before Phase 0 passes.
* Reason: Phase 0 changes nothing on the PC and catches install blockers (SSD hidden in RAID mode, Wi-Fi, touch, tablet switch, BitLocker) that a VM cannot show.

## D-023 Image signing: Sigstore keyless with the GitHub Actions identity

* Status: Decided by Claude, 18 Dec 2026, so that no signing key has to be made or stored.
* Decision: sign with `cosign sign` keyless (GitHub OIDC token, Fulcio certificate, Rekor log) instead of a private key in Actions secrets. CI verifies each signature with `cosign verify --certificate-identity` pinned to this repository's build workflow on `main` and the GitHub OIDC issuer.
* Known limit (checked 18 Dec 2026): containers/image, which bootc uses for `policy.json`, matches keyless identities only by `subjectEmail`. CI certificates carry the workflow identity as a URI, so `policy.json` cannot enforce these signatures yet (tracked upstream in containers/container-libs#388; a GitLab-based Fedora Atomic project hit the same wall). Plan: Software Update's root helper (Phase 2) runs the same `cosign verify` on the exact digest before it lets bootc apply an update, and refuses unsigned or wrongly signed images. Switch to `policy.json` enforcement once upstream supports URI identities.
* Fallback: a cosign key pair that Joel creates once on a computer, with the public key in the image and `policy.json` enforcing it.
* Trade-off: verification depends on Sigstore's public infrastructure and logs a public record per signature (fine, the repo and image are public, D-003).

## D-024 The everyday Mac feel: extra apps and conveniences (docs/SPEC_ADDITIONS.md)

* Status: Requested by Joel, 18 Dec 2026, before Phase 4. Picks inside it are candidates, settled in each phase.
* Decision: add Hot Corners, glass desktop widgets, Quick Look in Files (now required, was "optional later"), Quick Note, screenshot markup, and moving clipboard history and the emoji picker to Phase 4. Add built-in apps in Phase 7: Notes, Calendar, Contacts, Reminders, Clock, Weather, Calculator, Photos, Music, Voice Memos, with KDE's Kirigami apps preferred. `docs/SPEC.md` itself stays unchanged.
* Reason: Joel wants SulbOS to feel like a Mac in daily use, not only look like one.
* Joel's refinements (18 Dec 2026): real native apps for anything important, not web apps. Mail and Translate become native apps (Translate is a must). Maps is dropped. Keep to the apps a Mac ships by default, no extra third-party extras.
* Not planned: Maps, Siri, Stage Manager, FaceTime, Screen Time, Apple's media apps (no reliable equivalent, not wanted, or covered by Overview, tiling and web apps).

## D-025 Phone link: iPhone and Android equal, Apple-permitted routes only

* Status: Agreed by Joel, 18 Dec 2026.
* Decision: one Phone page and app for both. iPhone gets only what Apple allows: KDE Connect from the App Store, USB photo import, Personal Hotspot, Bluetooth audio, iCloud Calendar and Contacts over CalDAV and CardDAV with an app-specific password, iCloud web apps, and possibly notifications through Apple's published accessory protocol (ANCS) and calls through Bluetooth hands-free, if they prove reliable. Android gets full KDE Connect plus scrcpy mirroring. Full lists in `docs/SPEC_ADDITIONS.md` section C.
* Excluded on purpose: tools that imitate an Apple Watch or decode Apple's private protocols to get iMessage, AirDrop-style or Continuity features. Joel ruled out anything Apple has not agreed to.
* Facts checked 18 Dec 2026: KDE Connect for iOS supports clipboard, phone-to-PC files, remote touchpad and run commands, not notifications or SMS (iOS does not allow it). iCloud Reminders have had no CalDAV access since iOS 13 (DAVx5 documentation). Apple runs a pilot for a newer Apple Account sign-in for iCloud CalDAV and CardDAV; app-specific passwords still work. The best-known Linux ANCS client, ancs4linux, says its author no longer uses it.

## D-026 Standing quality bar for every visible part: "clean engineering"

* Status: Joel's standing rule, 18 Dec 2026. Applies to Phases 4 to 8 and to every later change he can see.
* Rule: the first thing Joel sees after switching on must read as macOS. Every screen must look finished and precise: consistent spacing, alignment, corner radii, typography and animation timing, with the Liquid Glass look (translucency, blur, smooth motion) from spec 7.1. Nothing half done or "almost there". The lock screen, login and user switching get extra care: they must match the macOS feel exactly or do better.
* How it is enforced: the design tokens in spec 7.1 are the single source for sizes, radii, colors and motion; screenshot tests (gate 5) at several scales and both modes; Joel's thumbs up on every visual change; an item that cannot reach this bar is held back and recorded in `KNOWN_ISSUES.md`, not shipped. Polish of what exists comes before adding more features.
* Limits that still hold: no Apple fonts, icons, logos, wallpapers or sounds (spec section 4), and reliability and performance on 2018 hardware still win over looks (spec section 2). When glass effects must be lighter to stay smooth on the Dell, the result must still look intentional and clean.

## D-027 Smoother than Windows: performance first, heavy effects are switchable

* Status: Joel's standing rule, 18 Dec 2026. Adds to spec section 11 (performance budget) and D-026.
* Rule: SulbOS must feel clearly smoother than Joel's current Windows on the same Dell (i5-8250U, 8 GB, UHD 620). Beauty never comes at the cost of lag. Any Mac effect that costs smoothness on the UHD 620 still ships, but behind an on/off switch in Settings (like macOS Reduce Transparency and Reduce Motion), and the default is whatever stays smooth on his Dell.
* Measured, not guessed. Before installing (Phase 3), record Windows on the Dell as a second baseline next to stock Fedora Kinoite (spec 11), with the same simple stopwatch checks Joel can repeat: power button to login screen, login to usable desktop, opening Brave, Files and Settings, and idle memory use. SulbOS must beat Windows on every one of these, keep 60 frames per second in the animations listed in spec 11, and meet the spec 11 limits. Results go in `docs/PERFORMANCE.md`.
* Toggles to provide (in Appearance and Accessibility): glass level and blur strength, refraction, transparency on or off, window and dock animations (full, reduced, off), wallpaper-tinted widgets, live blur behind the Dock and menu bar. Battery saver lowers them automatically (spec 11).

## D-028 Follow the newest macOS design only

* Status: Joel's standing rule, 18 Dec 2026.
* Rule: match current macOS (macOS 26 Tahoe, Liquid Glass): a fully transparent menu bar, a glass Dock, glass panels, controls and widgets, rounded modern shapes. Never copy older macOS looks. Joel specifically disliked the solid black top bar in his old Macify build.
* Notch: none, not even as an option (Joel, 18 Dec 2026). His Dell has no camera cutout, and a fake notch would only hide menu bar space.
* Joel's description of opening a MacBook (wallpaper turning soft and translucent, round user pictures moving smoothly when switching users) is a reference for the feel of the lock screen and login, not a fixed requirement. D-026 still sets the bar.

## D-029 Install route: Fedora's own Kinoite installer, then switch to SulbOS

* Status: Decided by Claude, 18 Dec 2026. To confirm at the start of Phase 3.
* Finding: building our own installer ISO with bootc-image-builder fails, because the base (`kinoite-main`, now on the Fedora Remix preview images, D-001) reports itself as "fedora-remix-45", which the image builder has no installer repositories for (CI run 50357142467).
* Decision: in Phase 3, install with Fedora's official Kinoite 45 installer from the same USB stick used for Phase 0. Its installer handles the dual boot next to Windows and makes a separate /boot with a Btrfs root, which updates need (K-15). Then one command switches the PC to `ghcr.io/youcallmejoaz/sulbos:stable`. This is the route Universal Blue documents for moving to a custom image.
* Check at Phase 3: that Fedora still publishes a Kinoite 45 installer, and that the switch works in CI from a stock Kinoite VM first.
* Checked 19 Dec 2026: Fedora publishes `Fedora-Kinoite-Installer-45-1.4.x86_64.iso` (3.4 GB). CI run 50450947139 (`install-path.yml`): stock Kinoite 45 on the real disk layout switched to `ghcr.io/youcallmejoaz/sulbos:testing` (3.7 GB download), booted SulbOS, passed the health check, kept the account, a home folder file and the computer name, and kept Kinoite as the rollback. The only failed service (mcelog) fails the same way on stock Kinoite in the VM.
* Later option: a branded SulbOS installer (for example with Universal Blue's Titanoboa) if Joel wants one. Not needed to install.

## D-030 Install at Phase 3 with the plain desktop; the Mac look arrives as an update

* Status: Joel's choice, 18 Dec 2026.
* Decision: install SulbOS on the Dell at Phase 3, as the spec orders, without waiting for the Mac look. The Phase 4 look and later phases reach the Dell through Software Update, with no reinstall.
* Reason: it proves the update system on the real laptop before anything visual depends on it, and Windows stays on the PC either way (D-009).
* Phase 3 still needs what the spec requires first: Phase 0 passed with Joel's agreement, Phase 2's exit (updates and both rollbacks proven in a VM), and his work-critical apps checked (spec section 10, `APPS_REPORT.md`).

## D-031 Phase 4 building blocks: generated from the design tokens, original artwork

* Status: Built on branch `phase4-prep` (18 Dec 2026), in test machines only (D-022). Not in the published image until after the plain install (D-030) and Joel's thumbs up on screenshots.
* Design tokens: `design/tokens.json` is the single source (spec 7.1). Generators in `design/gen/` write the colour schemes, the window frame, the app icons and the wallpaper. CI fails if the committed files differ from what the tokens produce.
* Window frame: KDE's stock Aurorae engine with our own SVG artwork (rounded top corners, soft gradient shadow, colored circle buttons on the left). Chosen over Klassy and other compiled decorations because Aurorae ships with KWin, so a Plasma update cannot break the build. Limits in `KNOWN_ISSUES.md` K-16.
* Icons: our own app icons for the apps Joel sees first (Files, Settings, Store, Software Update, Mail, Calendar, Calculator, Terminal, Text Editor, Screenshot, Photos, Documents, Trash, the SulbOS logo), on top of the MacTahoe icon theme at a pinned commit. A by-eye audit of all 1,382 MacTahoe app icons found dozens that copy Apple's own (Finder, System Settings, App Store, Photos, Preview, Mail, Music, Maps, Reminders, Wallet, Pages, Numbers, Keynote, Xcode, an Apple logo on a Mac and more), so its app icons and device pictures are not shipped at all; only its folder, file-type, action, status and settings icons are, minus three settings tiles that copy Apple marks (D-011, spec section 4).
* Fonts: Inter for the interface, JetBrains Mono for code, from Fedora's packages.
* Layout: our global theme `org.sulbos.desktop` sets a full-width menu bar on top and a floating Dock sized to its apps. System defaults are merged into Fedora's `/etc/xdg` files rather than replacing them.
* Wallpaper: original liquid gradients, light and dark, drawn by `design/gen/wallpaper.py`.

## D-032 Dock: our own small applet on Plasma's task model

* Status: Built on branch `phase4-prep`, 19 Dec 2026, after Joel's review of the first screenshots (he wants Mac-level polish on first open).
* Decision: the Dock uses `org.sulbos.dock`, a QML applet on Plasma's own task model (the model the stock task manager uses), instead of the stock icons-only task manager.
* Reason: spec 7.3 requires running-indicator dots. In Plasma 6.8.4 the stock task manager draws its indicator as part of each task's background frame, so it can only be a stretched bar; a centred dot is not possible with a style (checked in plasma-desktop v6.8.4 `applets/taskmanager`). Spec 7.3 allows a replacement when stock cannot meet the list.
* Kept from stock: launching, window activation, grouping, pinned launchers and their order (the task model does this). Ours: drawing, dots, launch bounce, right-click menu (Open or New Window, Keep in Dock or Remove from Dock, Quit).
* Still to do: drag to reorder and drag out to remove, recent apps section, notification badges, magnification option. Tracked in `KNOWN_ISSUES.md` K-16.

## D-033 Lock screen layout: one small patch to Plasma's own lock screen file, checked at build time

* Status: Built on branch `phase4-prep`, 19 Dec 2026, after Joel shared a photo of a current Mac lock screen as the bar.
* Decision: the lock screen keeps Plasma's own lock screen (kscreenlocker, its password handling and its user switcher). We change only the layout: the date sits above a large time near the top, and the round picture, name and password field sit low on the screen, like a phone. This is a 60 line patch (`build_files/patches/lockscreen-layout.patch`) applied to `LockScreenUi.qml` from the Plasma shell package at image build time.
* Reason: in Plasma 6.8 the lock screen layout lives in the shell package, not in a theme, so a theme cannot move the clock. Writing our own lock screen would mean handling passwords ourselves, which is a security risk with no benefit. The patch is applied with zero fuzz: if a Plasma update changes the file, the image build fails and nothing ships until the patch is redone, so a half-applied layout can never reach the PC.
* Not forking Plasma: one file's layout is overridden in the image; the code stays Plasma's.
* Update 19 Dec 2026 (CI screenshots): Plasma's lock screen brightens the frosted wallpaper for light colour schemes, which turned it almost white and hid the white clock. The patch now dims it slightly instead. Moving only the picture block (a transform) did not take effect in CI, so the patch now moves the whole block that holds the picture, password, Sleep and Switch User, which keeps every button on screen. The picture is smaller (4 grid units instead of 7), like macOS.

## D-034 Frosted app sidebars: the Darkly widget style

* Status: Built on branch `phase4-prep`, 19 Dec 2026, from Joel's reference photo (translucent Finder and Settings sidebars).
* Decision: SulbOS uses Darkly (github.com/Bali10050/Darkly, GPL-2.0-or-later, maintained, last change 13 Dec 2026) as the Qt widget style, built from a pinned commit against the image's exact Qt and KDE Frameworks. Settings: Files sidebar at 55 percent opacity and menus at 82 percent, both blurred by KWin, corner radius 10.
* Reason: Breeze, the stock style, draws every sidebar opaque. Darkly is a maintained fork of Breeze that adds translucent, blurred sidebars and menus, so app layouts and behaviour stay Breeze's. Its own window frame, colours and desktop style are not built or are removed; SulbOS keeps its own (D-031).
* Alternatives: Kvantum (themes every widget from SVG; heavier and its translucency is per theme, not per sidebar); writing our own style (too much code to keep working).
* Limits: only Qt widget apps (Files, Text Editor and most KDE apps) get the frosted sidebar. Settings and other Kirigami apps keep a solid sidebar for now. Transparency costs some graphics work, so the "Reduce transparency" switch (spec 9) will set these back to opaque; to check against the spec 11 frame budget in the VM.

## D-035 Desktop widgets: Plasma's calendar and our own small weather widget

* Status: Built on branch `phase4-prep`, 19 Dec 2026, from Joel's reference photo (calendar and weather on the desktop).
* Decision: a new user's desktop gets Plasma's own calendar widget and `org.sulbos.weather`, top left under the menu bar, both on the SulbOS glass style.
* Reason for our own weather widget: Plasma's weather widget opens empty until a weather provider and station are picked in its settings, which reads as broken on first open. Ours asks for a city right on the widget, then shows the temperature, the condition, and today's high and low, refreshing every 30 minutes. Right-click offers Change City and Celsius or Fahrenheit.
* Data: Open-Meteo (open-meteo.com), free, no account and no key. Only the chosen city's coordinates are sent, and only to get the forecast. No location detection, no other data, nothing stored outside the widget's own settings. This is a user feature, not telemetry.
* Limits: if Open-Meteo is unreachable the widget says so with a Try Again button. A fuller Weather app is Phase 7 work.

## D-036 Bringing the look to an existing account: versioned settings migrations

* Status: Built on branch `phase4-prep`, 19 Dec 2026.
* Problem: the Mac look reaches the Dell as an update after the plain install (D-030), and the account is made by Fedora's installer and first-boot wizard before SulbOS is on the PC (D-029). Image updates change `/usr` only. Plasma runs the SulbOS layout script only for brand new accounts, and the first-boot wizard applies Breeze to the account it makes. Without a migration, Joel would update and still see the stock taskbar.
* Decision: `sulbos-migrate` runs at each login, after the desktop starts (spec 6.5). Migrations are numbered files in `/usr/share/sulbos/migrations`. Before one runs, every file it may touch is copied to `~/.local/state/sulbos/backups/<number>/`. If it fails, the copies are put back. If the OS is rolled back to a version without that migration, the copies are put back and the record removed, so the settings match the OS again.
* Migration 0001 applies the SulbOS look and layout to an account that has another look or a layout without the SulbOS Dock, keeping light or dark. It replaces the desktop layout, which spec 6.5 allows only when a migration requires it and Joel is told: he gets one notification saying the old settings are saved.
* Branding with it: the system's display name is SulbOS (About This PC and the first-boot wizard read it); Fedora's ID stays so tools keep working. KDE's Welcome Center no longer opens by itself; SulbOS's What's New in Software Update replaces it.
* Tests: `tests/tools/test_sulbos_migrate.sh` (new account, account from stock Kinoite, second login, rollback, dark account, failure, wizard account, SulbOS account).

## D-037 Optional live wallpaper: our own small video wallpaper, off by default

* Status: Built on branch `phase4-prep`, 19 Dec 2026. Joel's reference Mac had a moving wallpaper; he asked that heavy effects be optional.
* Decision: `org.sulbos.live` is a Plasma wallpaper plugin (about 90 lines of QML on Qt Multimedia) that loops an original video of the SulbOS gradient slowly flowing, light or dark to match the colours. It is not the default: Joel picks it in Settings > Wallpaper, where it can be turned off again.
* Saving power: it plays only on mains power unless "Also play on battery" is ticked, and pauses while a maximized or full screen window covers it. If power status is unknown or the video cannot play, it shows the still SulbOS wallpaper. No sound, no network.
* The videos: drawn by `design/gen/livewallpaper.py` from the same colours as the still wallpaper, 1920 by 1080, 30 frames a second, a 20 second seamless loop, VP9 (decoded by the Dell's Intel graphics). Original artwork, no downloads.
* Why not "Smart Video Wallpaper Reborn" (maintained, GPL): it runs shell commands from QML on a timer and edits files in the home folder from its settings page, which conflicts with spec 6.5 and the reliability bar. Ours needs neither.
* Not yet: pausing while the screen is locked; checking the frame budget on the Dell (spec 11).

## D-038 Tablet mode turns the built-in keyboard and touchpad off (K-19)

* Status: Built on branch `phase4-prep`, 19 Dec 2026, after Phase 0 found the keys behind the folded screen still type.
* Decision: `sulbos-tablet-input`, a small Qt service in each session, watches KWin's tablet mode and switches the built-in keyboard and touchpad off through KWin's own per-device setting, and back on when the laptop is unfolded. The touchscreen, the on-screen keyboard, the power and volume buttons, and every USB or Bluetooth keyboard and mouse are never touched.
* Only a real fold counts: KWin must see the hardware tablet switch and the touch mode setting must be automatic. If Joel sets touch mode to "always on", the keyboard stays on.
* Safety: KWin remembers a disabled device across restarts, so the service writes down every device before it turns it off, and at each login it turns them back on before anything else. A crash in tablet mode can therefore never leave the laptop without a keyboard after a restart.
* Tests: the VM test forces tablet mode and checks that the virtual machine's built-in keyboard goes off and comes back on (test machines have no hardware switch, so they set a test-only marker file). Joel confirms on the Dell after install (`TEST_CHECKLIST.md`).

## D-039 The start menu shows at every start, with Windows on it

* Status: Built 19 Dec 2026 after the Dell started straight into Fedora Kinoite with no Windows choice (K-20). Dual boot is the plan (D-009), so Joel must be able to pick Windows without knowing about F12.
* Decision: `sulbos-boot-menu.service` runs once per boot and keeps a marked block in `/boot/grub2/custom.cfg`, the file GRUB reads for local additions on Fedora (both classic and bootupd static configs source it). The block shows the menu for 5 seconds and adds "Windows" (a chainload of Windows Boot Manager) when Windows is on an EFI partition and GRUB does not list it already. Anything else in the file is kept; nothing is written when the block is already right. It also clears Fedora's "menu_auto_hide" setting.
* Why not os-prober and grub2-mkconfig: image-based systems use a static GRUB config managed by bootupd; regenerating it fights the update system.
* Limit: SulbOS starts first by default after 5 seconds; picking Windows as the default is a later Settings option.

## D-040 Menu bar size, menu bar extras and the splash screen (Phase 4 look)

* Status: Built on branch `phase4-prep`, 19 Dec 2026, after one full review of the CI screenshots against macOS Tahoe.
* Menu bar size: Plasma 6.8.4 gives every new panel the theme's default frame first, and saves that frame's top plus bottom height as the panel's smallest size. Our default frame was the Dock (26 px corners), so the menu bar was stuck at 52 px whatever the layout asked. The Dock now uses the bottom edge frame (`south-`), and the default frame is a small square one, so the menu bar can be 28 px. Plasma's newer code (master, Dec 2026) no longer saves this minimum, so the fix stays correct after an upgrade.
* Menu bar extras: the tray shows Wi-Fi, battery, sound, Bluetooth and notifications, always, with no overflow arrow (`extraItems`, `showAllItems` in the tray applet's own settings). The rest is off until the SulbOS Control Center exists (K-16). Alternative kept back: hide them behind Plasma's arrow, which macOS does not have.
* Splash screen: macOS shows none after sign-in. `Engine=none` in `/etc/xdg/ksplashrc` alone did not stop it in the test machine, so the `plasma-ksplash` user service is masked as well.
* Shadow: Plasma gives the menu bar and the Dock the same shadow, and Tahoe's menu bar has none, so it is faint (7 percent).
* Lock screen fix: the small-picture `Binding` sat inside `MainBlock`, whose default property only takes visual items, so Plasma rejected the whole SulbOS lock screen and showed its plain built-in locker (seen in the CI preview, 19 Dec). The `Binding` now sits beside the `StackView`. The update test now fails if the journal says the lock screen QML did not load.
* Settings page icons: the SulbOS icon theme named its Settings icon `preferences-system` and `preferences-desktop` too. Icon lookup falls back by cutting the name at dashes, so every Settings page (`preferences-desktop-mouse`, `preferences-system-bluetooth` and so on) showed the same grey gear. Those two names are gone; the Settings app's launcher is pointed at `systemsettings` at build time instead.
* Quick Settings themes: Settings opens on Quick Settings, whose theme cards offered KDE's Breeze and Breeze Dark (picking one throws away the SulbOS look). SulbOS now has a dark global theme (`org.sulbos.desktop.dark`, no layout of its own) and `/etc/xdg/kdeglobals` names SulbOS and SulbOS Dark as the light and dark pair, with preview pictures of SulbOS itself.
* Lock screen, second pass against Joel's Mac photo (19 Dec): a smaller date and clock, a 3 grid unit picture, the picture and name ending at three quarters of the screen with the password field just below (a `Binding` on the user list's bottom margin), and the block ending at the screen's bottom so Sleep and Switch User show in full. With the on-screen keyboard up (tablet mode), the block moves up above it and the clock hides. The colour scheme's Complementary set (what Plasma uses over photos: lock and log out screens) is now dark in both schemes, as in KDE's Breeze, so the name and text over the wallpaper are white.
