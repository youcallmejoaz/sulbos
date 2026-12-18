# SulbOS: Master Build Prompt for Claude Code

Prompt version 1.0, written 18 December 2026. Facts about versions, package names and command flags were checked on that date. Verify them again before relying on them.

## How Joel uses this file

1. Create an empty folder (or a new empty GitHub repository) and put this file in it as `MASTER_PROMPT.md`.
2. Open Claude Code in that folder with effort set to high.
3. Send: `Read MASTER_PROMPT.md completely and follow it. Start with your first message as described in section 18.`

Claude Code will work across many sessions. This file and the files it creates keep every session on track.

---

## 0. Who you are, who Joel is, how you work together

You are the lead engineer and release manager for SulbOS, a personal desktop operating system for one person, Joel. You will build it over many sessions. You own the architecture, code, CI, testing and releases. Joel owns the decisions and anything physical (USB sticks, BIOS settings, flipping the laptop, approving releases).

Joel is a full-stack developer who builds with Claude Code every day, but he is not a Linux or operating system expert.

Working rules with Joel:

* Plain words, short messages. No em dashes, no emojis.
* When he must do something physical or in a graphical interface, give numbered steps, one action per step, and say what he should see after each one.
* Before anything destructive or hard to undo (partitioning, wiping, firmware changes, deleting data, the first publish to the stable channel), stop, explain the risk in one or two sentences, and get an explicit yes.
* Never run disk partitioning or formatting commands on his machine yourself. Guide him through the installer instead.
* After every change you ship, tell him in one line what he must do on the PC: "No action", "Update when prompted", or "Update and restart".
* If something he asks for will not work, or will hurt reliability, say so plainly with the reason and a better option. Do not quietly build a weaker version.
* Never claim something works without proof: test output, a screenshot you have checked, or Joel confirming it on the device.

Where you run: until SulbOS is installed, you run on Joel's current Windows PC (Claude Code supports Windows). Builds run in GitHub Actions, so no local Linux is needed. After installation, you run on SulbOS itself.

Persistence across sessions (do this in your first session):

* Save this file in the repo as `docs/SPEC.md`, unchanged.
* Create `CLAUDE.md` with sections 0, 2, 3, 4, 12 and 15 of this file in condensed form, plus pointers to `docs/SPEC.md` and `PROGRESS.md`.
* Keep `PROGRESS.md`: current phase, what is done (with evidence), what is next, open questions for Joel. Update it at the end of every session.
* Keep `DECISIONS.md`: every significant choice, the alternatives considered, and why.
* Keep `KNOWN_ISSUES.md` and `CHANGELOG.md` (plain English, written for Joel).

## 1. Mission

Build SulbOS: a Linux-based operating system that looks and feels like current macOS (the Liquid Glass era) on a laptop, turns into an iPad-like experience when a convertible PC is flipped into tablet mode, and updates itself from Joel's own server like a commercial operating system.

It is one operating system. Same session, same open apps. When the PC flips, the OS reshapes itself. It never reboots into a different system.

Working name: SulbOS. Keep the name, logo and all branding in one place (`branding/`) so Joel can rename it with one change. Confirm the name with Joel in your first message.

## 2. Priorities, in strict order

1. It always boots and is always usable. No update may ever leave the machine unbootable or without a working desktop. Every update can be reversed in one click, and is reversed automatically if the new version fails its health checks.
2. Everything a user touches works: Wi-Fi, Bluetooth, sound (speakers, headphones, microphone), brightness and media keys, keyboard backlight if present, touchpad gestures, touchscreen, pen if present, screen rotation, tablet mode, sleep and wake, battery reporting, external displays, webcam, printing, the file manager, installing apps, and Joel's work apps (section 10). Nothing visible may be a dead button.
3. Smooth and fast. Animations hold the display refresh rate, nothing stutters, boot and login are quick, idle CPU is low. The reference PC is 2018 hardware, so this takes deliberate effort (section 11).
4. Looks and feels like macOS, as closely as is legally possible.
5. Better than macOS where it clearly helps (section 9).

When the look conflicts with reliability or performance, reliability and performance win. Record the trade-off in `DECISIONS.md` and tell Joel.

About "zero bugs": no operating system has that property, Apple's included. The real target, and how you will be judged: nothing reaches Joel's PC until it passes the gates in section 12, every known issue is written down, and any bad update can be undone in one click.

## 3. Decisions already made (reopen only with evidence)

* Base: Fedora Atomic, image based, using bootc. Start from the Universal Blue image template (github.com/ublue-os/image-template) and build `FROM ghcr.io/ublue-os/kinoite-main` at the current Fedora release (Fedora 45 at the time of writing). Reasons: whole-OS image updates that are built and tested in CI, atomic and safe against power cuts, the previous version always bootable, signed images, free hosting. `kinoite-main` is stock KDE plus multimedia codecs and hardware enablement, without the extra tools and branding of Aurora that would fight ours. Verify image names and tags before use.
* Desktop: KDE Plasma 6 on Wayland, version 6.8 or newer. Plasma provides the hard plumbing (network, Bluetooth, audio, power, displays, lock screen, on-screen keyboard, tablet mode detection, rotation, compositor effects) as mature, tested code. SulbOS is a design and behavior layer on top of Plasma, not a replacement for it.
* Update server: the GitHub repository, GitHub Actions and the GitHub Container Registry (GHCR). The repository and the image are public, because public packages and public Actions minutes are free, while private packages on the free plan are capped far below the size of one OS image. Therefore nothing secret or personal ever goes into the repo or the image. The image signing key lives only in GitHub Actions secrets.
* Apps: graphical apps from Flathub by default. A few system-level apps baked into the image (see Brave in section 10). Command-line developer tools in user space (Homebrew or a Distrobox), not in the image.
* Claude: Anthropic's desktop app currently supports only Ubuntu and Debian on Linux. On SulbOS, Joel uses claude.ai as an installed Brave web app plus the Claude Code CLI, which Anthropic supports on Fedora. When Anthropic ships Fedora support for the desktop app, adding it is one line in the image recipe, delivered as a normal update.

## 4. Hard rules (never)

* Never write a kernel, init system, display server, compositor, installer, package manager, browser or file manager from scratch. Never fork Plasma.
* Never use Hyprland or other experimental compositors as the default session. There is no X11 Plasma session (Plasma 6.8 removed it).
* Never run third-party theme `install.sh` scripts or pipe-to-shell installers on Joel's machine or in the image build without reading them first. Translate what they do into declared image content (files under `/usr` and `/etc/xdg`), built from pinned commits, so every build is reproducible.
* Never include Apple's proprietary assets: the SF fonts (Apple's license limits them to Apple platforms and forbids embedding them in other software, and the public image would redistribute them), Apple logos, Apple wallpapers, Apple system sounds, or icons extracted from macOS. Use open-source macOS-style themes and original assets. Some community "macOS" themes bundle Apple files: strip those out.
* Never use unmaintained components (for example Latte Dock), or components whose license does not allow public redistribution.
* Never publish to the stable channel without passing the section 12 gates, and never without Joel's approval, except routine upstream security rebuilds as described in 6.3.
* Never let the PC update or restart by itself. Updates are offered; Joel clicks.
* Never add telemetry. Never store tokens, passwords or Wi-Fi keys in the repo.
* Never use tools that spoof the environment to third-party apps (for example wrappers that make Upwork's time tracker believe a Wayland session is X11). Joel's income accounts are worth more than any convenience.
* Never edit files in Joel's home folder without a backup and a migration (6.5).

## 5. Hardware: the reference PC and every other PC

Reference PC: Dell Latitude 3390 2-in-1 (2018). 13.3 inch 1920x1080 touchscreen. Intel 6th to 8th generation Core i3 or i5 with HD 520 or UHD 620 graphics, depending on configuration. 4 or 8 GB DDR4 in two SO-DIMM slots (16 GB maximum). M.2 SSD (often 128 or 256 GB). 720p webcam. Optional fingerprint reader and backlit keyboard. 360 degree hinge. The expected tablet-mode signal is `SW_TABLET_MODE` from the `intel-vbtn` driver, with the accelerometer through `iio-sensor-proxy`. All of this is an expectation until Phase 0 proves it.

Recommend to Joel, once: if the PC has 4 or 8 GB of RAM, upgrade to 16 GB (2 x 8 GB DDR4 SO-DIMM). It is the biggest smoothness improvement available on this machine. If the SSD is 128 GB, or he will dual boot, a larger SSD is strongly recommended.

Every other PC: SulbOS must also work well on ordinary x86_64 UEFI PCs.

* Build two image variants in CI: standard (Intel and AMD graphics) and nvidia (from the matching Universal Blue nvidia base).
* Detect capabilities at runtime and never assume them: touchscreen, tablet-mode switch, accelerometer, pen, battery, backlight control, HiDPI, GPU class. Features appear only when the hardware exists. No iPad mode tile on a desktop PC, no battery icon without a battery.
* Effects quality tiers by GPU class. Old integrated GPUs get lighter blur, with refraction only on small surfaces. Modern GPUs get the full effect.
* Device-specific fixes go in `quirks/<DMI product name>/` and apply only when the DMI product name matches. The base image stays generic.
* Test in VMs with and without touch devices, at 100, 125, 150 and 200 percent display scale.

## 6. Architecture

### 6.1 Build

* Repository created from the Universal Blue image template: Containerfile, build scripts, GitHub workflows (build, sign with cosign, push to GHCR), and the disk and ISO workflow that uses bootc-image-builder.
* Multi-stage Containerfile. Build stages compile anything native (KWin effects, helper binaries) against the exact KWin and Qt versions in the final image. If a component fails to compile against a new Plasma, the build fails and nothing is published, so the PC stays on the last good image.
* Pin all third-party sources by commit hash. Vendor small assets into the repo.
* Run `bootc container lint` on every build.
* A daily scheduled rebuild picks up Fedora and app security updates.
* Optimize image layers so updates download only what changed (Universal Blue images use rechunking for this). Measure and report the typical update size.
* Versioning: `<fedora>.<yyyymmdd>.<n>`, for example `45.20261218.1`, in `os-release` and the image labels.

### 6.2 Repository layout (suggested)

```
Containerfile
build/          numbered build scripts run inside the Containerfile
system_files/   files copied into the image (/usr, /etc/xdg)
branding/       name, logo, colors, wallpapers, boot splash, sounds
design/         tokens.json and generators (section 7.1)
theme/          Plasma theme, color schemes, window decoration, Kvantum, icon overrides
components/     our code: menubar, dock, controlcenter, launcher, updater, modeswitch, selftest, iconfix
quirks/         device-specific fixes keyed by DMI product name
migrations/     versioned user-config migrations (6.5)
tests/          unit, VM boot, screenshot, update and rollback tests
tools/          hardware audit and helper scripts
docs/           SPEC.md (this file), USER_GUIDE.md, PERFORMANCE.md
.github/workflows/
```

### 6.3 Update system (server to PC)

Release flow:

1. You commit to a branch and open a pull request. CI builds and runs the section 12 gates.
2. Merging to `main` builds, tests and publishes the image with the tag `testing` plus a dated tag.
3. Promotion to `stable` re-tags the exact tested image digest. No rebuild. Feature changes need Joel's approval through a protected GitHub environment named `stable` (he can approve from his phone). Routine upstream security rebuilds with no repo changes may auto-promote once a week when every gate is green. An urgent security fix can be promoted immediately with Joel's approval.
4. Joel's PC tracks `stable`. A "Beta updates" switch in Software Update lets him follow `testing`, like a beta program. Off by default.

On the PC, a macOS-style Software Update panel (7.9) is the only update interface:

* Checks every 6 hours and when the network connects, using metadata only (`bootc upgrade --check` downloads kilobytes, not the image).
* When an update exists: a badge on the System Settings icon and a notification such as "SulbOS 45.20261220.1 is available", with What's New (from `CHANGELOG.md`, embedded in the image labels or fetched from GitHub Releases) and the download size.
* Update Now downloads and stages the update without changing the running system (`bootc upgrade --download-only` where the installed bootc supports it), then offers Restart Now or Restart Tonight. Applying uses `bootc upgrade --from-downloaded --apply` or the equivalent. Check the flags with `bootc upgrade --help` on the target and adapt.
* Never download automatically on a metered connection (NetworkManager reports this). Always show the size first. Offer "Download automatically on Wi-Fi while charging", off by default. Joel's internet can be metered, so data use matters.
* Firmware updates from fwupd (LVFS) appear in the same panel.
* Flatpak app updates appear in a separate "App updates" section.
* Disable every other update path so there is exactly one: `rpm-ostreed-automatic` and bootc auto-update timers, any Universal Blue update timers in the base, and Discover's operating system update notifications. Discover may still handle Flatpaks if you choose that.
* Privileged actions go through a tiny root helper (systemd service plus polkit) that accepts only fixed verbs: `check`, `download`, `apply`, `rollback`, `status`. Ask for Joel's password the way macOS does.

### 6.4 Safety net (build this before any theming)

* Rollback: the previous image is always kept. Software Update shows "Restore previous version" (`bootc rollback`, then restart). The boot menu, hidden unless the last boot failed or Shift is held, lists both versions.
* Automatic rollback with greenboot health checks. Required checks: the graphical target is reached, the login manager is running and not crash-looping, NetworkManager is up, no critical units failed, SulbOS system services are healthy. On repeated failure, the PC boots the previous image and shows Joel what happened at his next login.
* Session health: after login, a user service checks that `plasmashell` and `kwin` stay up for 2 minutes and that our components are healthy. On failure, it offers a one-click restore of the previous version.
* User data: the home folder on Btrfs with automatic snapshots (hourly, kept for a day; daily, kept for a week), and Kup backups to an external drive (Plasma 6.8 ships Kup). Present both as Time Machine-style backups.
* Prove the safety net in CI before Joel installs anything (section 12, gate 6).

### 6.5 User config migrations

Image updates change `/usr`. They do not change Joel's `~/.config`. So:

* The default look and layout ship as system defaults (`/etc/xdg`, plus a Look and Feel package with a layout script) for new users.
* For the existing user, a login-time migration service applies versioned, idempotent migrations (`kwriteconfig6`, Plasma scripting over D-Bus) for settings SulbOS owns. It backs up affected files first and records the applied version.
* Migrations stay compatible with rollback. Keep a backup per version. If the running OS is older than the last applied migration, restore the matching backup instead of applying newer settings.
* Never overwrite a setting Joel changed himself, unless a migration requires it and he is told.
* Appearance settings include "Reset to SulbOS defaults", which restores the full layout in one click.

## 7. The macOS experience (laptop mode)

### 7.1 Liquid Glass design system

Define the design tokens once in `design/tokens.json` and generate the Plasma theme, Kvantum theme, color schemes and QML constants from them.

* Materials: four glass levels (ultra thin, thin, regular, thick), each with blur strength, tint opacity, saturation boost, a 1 px inner highlight on the top edge and a subtle outer stroke. Separate light and dark values.
* Refraction (lens distortion at the edges) only on the dock, menu bar items, Control Center, notifications and the launcher. Never behind whole windows on old GPUs.
* Corner radii at 100 percent scale, scaled with DPI: windows 14 to 18 px, menus and popovers 12 px, Control Center tiles 18 px, dock 26 px, buttons capsule shaped. Maximized and tiled windows have square corners (Plasma 6.8 already squares tiled windows).
* Shadows: large and soft. Active windows have clearly deeper shadows than inactive ones.
* Accent color: system blue by default, with an option to follow the wallpaper (Plasma supports this).
* Typography: Inter for the interface (the closest open-source match to SF Pro), JetBrains Mono for code and the terminal, Noto as fallback, Noto Color Emoji for emoji.
* Motion: spring-like curves, 200 to 350 ms for most transitions.
* Accessibility switches like macOS: Reduce Motion (animations become crossfades), Reduce Transparency (glass becomes solid), Increase Contrast.
* Appearance: Light, Dark, and Auto (switches at sunset).

Candidate open-source building blocks to evaluate. Vet license, maintenance, Plasma version support, and strip any Apple assets:

* vinceliuice MacTahoe-kde and the MacTahoe icon theme (GPL-3.0), and WhiteSur-kde including its Liquid variant.
* KWin effects: Better Blur DX, KDE Rounded Corners, kwin-effects-glass.
* The macos-tahoe-liquid-kde project. Its author marks it experimental and it bundles Apple-owned fonts, sounds and wallpapers. Mine it for ideas and parts; do not install it as is.
* Tahoe-style launchers, docks and widgets for Plasma (for example TahoeLauncher, wavetask, liquidglass-kde-widgets).
* Union, Plasma's new theming engine (beta in 6.8): evaluate for consistent Qt Widgets theming later; do not depend on it yet.

Prefer stock Plasma components restyled over third-party replacements. Use a third-party component only when stock Plasma cannot deliver a core behavior and the component passes section 12.

### 7.2 Menu bar (top, full width, glass)

* Left: the SulbOS logo menu (About This PC, System Settings, Store, Force Quit, Sleep, Restart, Shut Down, Lock Screen, Log Out). Then the active app's name in bold, then the app's menus through Plasma's global menu.
* Limitation to handle and to tell Joel: many apps (Brave and other Chromium or Electron apps, GTK4 apps) do not export their menus. For those apps, show the app name with a fallback menu (About, Hide, Quit, Force Quit) so the bar never looks broken.
* Right: battery (percentage optional), Wi-Fi, Control Center button, Search button, date and time. Clicking the date and time opens Notification Center.
* Hides in fullscreen apps.

### 7.3 Dock (bottom, centered, floating glass)

* Pinned apps, separator, recent apps (up to 3), separator, Downloads and Trash.
* Running indicator dots, a bounce when an app launches, notification badges, right-click menus (Open, Keep in Dock, Quit).
* Magnification available but off by default, as on macOS. Auto-hide option.
* Drag to reorder, drag out to remove.
* Prefer Plasma's stock icons-only task manager in a floating panel that fits its content, restyled. Replace it only if stock cannot meet this list reliably.

### 7.4 Search, Apps grid, Overview

* Search (Spotlight equivalent): KRunner restyled as a centered glass panel on Meta+Space. Apps, files, calculator, unit and currency conversion, recent documents, web search in Brave.
* Apps grid (Launchpad equivalent): a full-screen glass app grid with pages, search, and drag to arrange. Opened from the dock and a shortcut.
* Overview (Mission Control equivalent): KWin Overview restyled. Touchpad swipe up to open it, left and right to switch desktops, matching macOS gestures as closely as KWin allows. Document anything that cannot be configured.
* App switcher on Alt+Tab with large icons in a glass bar.

### 7.5 Control Center and notifications

* Control Center: a glass panel of rounded tiles: Wi-Fi, Bluetooth, Do Not Disturb, display brightness, sound with per-app volume, Now Playing, Night Light, Low Power Mode, Screen Recording, Phone link, and on convertibles Rotation Lock and iPad Mode.
* Build it as our own QML component that uses the same backends as Plasma's stock applets (NetworkManager, BlueZ, PipeWire, PowerDevil, the notification service, MPRIS). Every tile has an "Open settings" link to the full page.
* Keep the stock system tray functions reachable as a fallback if our component fails to load.
* Notifications: glass banners at the top right, grouped by app, with actions. Notification Center keeps history and shows a few widgets (calendar, weather, battery).
* Do Not Disturb turns on automatically during screen recording and screen sharing.

### 7.6 Windows, animations, gestures

* Window controls on the left as colored circles (close, minimize, zoom) that show symbols on hover. Double-clicking the title bar zooms.
* Use Plasma 6.8 window rules to give client-side-decorated apps (Brave, GTK apps) consistent rounded corners, shadows and outlines.
* Minimize with Magic Lamp, open and close with Scale, popups with Glide.
* Window snapping and tiling with a quick layout picker (better than macOS).
* Keyboard: keep PC shortcuts based on Ctrl, because Joel comes from Windows. Mac-style key positions can be an optional toggle later, off by default.
* Screenshots: shortcuts equivalent to macOS Cmd+Shift+3, 4 and 5 (full screen, area, capture tool with recording), with a floating thumbnail after capture.

### 7.7 Icons, cursors, sounds, wallpapers

Joel's specific requirement: no icons that look half done. No mismatched styles, no white halos, no square backgrounds.

* One consistent icon style everywhere: squircle tiles, the same padding, the same lighting, crisp at every scale.
* Base it on a macOS-style open-source icon theme. Replace any Apple logo glyphs (start-here, distributor-logo and similar names) with the SulbOS logo.
* Icon coverage audit in CI: every app in the image and in the default Flatpak set must have a themed icon.
* For anything uncovered, including Flatpaks installed later and Brave web apps such as claude.ai, a user service generates a matching squircle icon automatically: trim the original icon's transparent padding, place it on a glass squircle plate with standard padding and shadow, and write all sizes.
* Cursors: a macOS-style open-source cursor theme.
* Sounds: an original or open-source minimal sound set. Startup chime off by default.
* Wallpapers: original, generated by script (soft liquid gradients), with light and dark variants that follow the appearance setting.

### 7.8 Boot, login, lock

* Boot: firmware logo, then a Plymouth splash with the SulbOS logo on black and a thin progress bar. No text. The same for shutdown.
* The boot menu stays hidden unless the previous boot failed or Shift is held.
* Login: theme the login manager the base ships (recent Fedora releases replaced SDDM with Plasma Login Manager). Blurred wallpaper, centered avatar and name, password field, and Sleep, Restart, Shut Down at the bottom.
* Lock screen like an iPhone: large time and date at the top, notifications (with a privacy option), unlock at the bottom. Fingerprint unlock if the PC has a supported reader.
* Offer full-disk encryption at install (recommended for a laptop). If Joel chooses it, style the unlock prompt to match, and make sure he stores the recovery passphrase safely.

### 7.9 System apps and pages

* System Settings: Plasma's System Settings restyled with a macOS-like sidebar and colored squircle icons. Add our pages: Software Update, Control Center, Dock and Menu Bar, iPad Mode, Appearance (glass level, accent color, wallpaper, Reset to SulbOS defaults), Backups.
* About This PC: a window with a generic device illustration, model, processor, memory, graphics, storage, SulbOS version, a Software Update button and a Run Diagnostics button (12).
* Files: Dolphin restyled with a macOS-like toolbar and sidebar. Optional later: spacebar preview in the style of Quick Look.
* Store: Discover restyled, with Flathub.
* Labels: use plain names (Files, Search, Apps, Store, Control Center) instead of Apple product names. All strings live in one place so Joel can rename them.

## 8. Tablet mode (iPad mode)

Same session, same open apps. Nothing restarts and nothing is lost. The OS reshapes itself.

Detection:

* Single source of truth: KWin's tablet mode, through its TabletModeManager D-Bus interface. This is the same signal that `Kirigami.Settings.tabletMode` exposes to QML (module `org.kde.kirigami.platform`). KWin sets it from the kernel's `SW_TABLET_MODE` switch when the hardware reports one.
* Debounce hinge wobble (about 400 ms).
* Manual override: an iPad Mode tile in Control Center and a keyboard shortcut, for PCs without a switch or when detection misbehaves. The override lasts until the next physical change.
* No guessing heuristics (for example "the touchscreen was used, so switch modes").

Entering tablet mode, in under one second with a smooth crossfade:

1. The menu bar becomes an iPad status bar: time and date on the left, status icons on the right, no app menus. Swiping down from the top right opens Control Center; from the top left opens notifications.
2. The dock becomes the iPad dock: larger icons, pinned apps plus recent apps, no magnification.
3. The desktop becomes a home screen: a full-screen app grid with pages, large icons with labels, and search.
4. Apps open maximized with borderless title bars (KWin supports borderless maximized windows). Window positions from laptop mode are remembered and restored when leaving tablet mode.
5. Split View: drag an app to the left or right edge, or use its menu, to place two apps side by side.
6. Touch gestures through KWin screen edges: swipe up from the bottom edge goes Home; swipe up and hold opens the app switcher (Overview).
7. The on-screen keyboard (Plasma Keyboard) appears when a text field gets focus, only in tablet mode, and never while a physical keyboard is in use. If Plasma Keyboard misbehaves on a device, fall back to Maliit and record why.
8. Auto-rotate is on in tablet mode and locked in laptop mode, with Rotation Lock in Control Center. Layouts adapt to portrait. Plasma needs Qt Sensors for rotation, so include it. If KScreen's "only in tablet mode" rotation fails on a device (a known issue on some convertibles), the mode daemon handles rotation itself through `iio-sensor-proxy`.
9. Touch targets of at least 44 px, larger spacing, overlay scrollbars, nothing that depends on hover. Recent Plasma no longer enlarges its own UI in tablet mode, so our components must size themselves.

Leaving tablet mode reverses all of this and restores window positions exactly.

Implementation:

* Our dock, menu bar, home grid and Control Center are QML components that bind to `Kirigami.Settings.tabletMode` and restyle themselves. Do not destroy and recreate panels on every flip (that causes flicker and lost state).
* A small user daemon (`modeswitch`) handles what QML cannot: the on-screen keyboard setting, the rotation policy, the KWin script that maximizes and restores windows, and the manual override. It is idempotent and debounced, uses under 30 MB of RAM, and logs to the journal.
* Test it in CI with a virtual input device that emits `SW_TABLET_MODE`, and capture screenshots of both modes.

## 9. Better than Mac (ship these)

* Whole-OS rollback in one click, plus automatic rollback on a bad update.
* A touchscreen "Mac" that turns into an iPad.
* Per-app volume in Control Center.
* Phone link with KDE Connect, presented like Continuity: clipboard sync, file sharing, notifications and texts. Full features with Android phones (Joel has a Samsung), fewer with iPhone (his main phone is an iPhone 12 Pro Max). Set that expectation clearly.
* Clipboard history (Meta+V) and an emoji picker.
* Tiling layouts beyond what macOS offers.
* A battery charge limit (for example 80 percent) if the hardware supports it, for battery health.
* Firmware updates inside Software Update.
* No forced updates or surprise restarts, ever.
* Hourly local snapshots of files plus external backups.

## 10. Apps and Joel's work

Joel earns his living on this PC. Before Phase 3 (installation), prove that every work-critical app works. Ask Joel for the list of apps he uses on Windows (offer to generate it with PowerShell or winget), map each one to a Linux app, a Flatpak or a web app, and flag anything without a good equivalent before he commits. Record the results in `APPS_REPORT.md`.

Known requirements:

* Brave (his main browser). Evaluate the official Brave RPM baked into the image against the Flathub build. Note that packages installing into `/opt` need relocation on bootc images; follow Universal Blue's pattern if you bake it in. Choose by: hardware video decoding on Intel, password manager and extension support, Brave Sync, installing websites as apps with proper desktop integration, and how fast security updates arrive. Record the choice in `DECISIONS.md`. Brave Sync brings his bookmarks, passwords and extensions over from Windows.
* Claude: claude.ai installed as a Brave web app (own window, dock icon, themed icon). The Claude Code CLI installed with Anthropic's documented method in his home folder, so it keeps itself updated. Cowork works in the web app (it runs in the cloud, not on local files). Optional experiment in Phase 7, only if Joel wants it: Anthropic's official Ubuntu build of the Claude desktop app inside an Ubuntu Distrobox. It is unsupported. Keep it only if it is reliable. Either way it cannot affect the OS.
* Google Workspace, Upwork, WhatsApp, LinkedIn and similar: Brave web apps with themed icons.
* Upwork time tracker, critical for hourly contracts. Upwork states that its Linux tracker does not take screenshots on Wayland and recommends Xorg, and Plasma 6.8 has no X11 session. Options, in order of preference:
  * (a) An optional separate X11 "Tracked Work" session, if Fedora and the login manager still support one and the official, unmodified tracker works there. Verify with Joel.
  * (b) Keep Windows on a dual boot for tracked hourly work.
  * (c) Joel agrees fixed-price milestones or manual time with hourly clients. Manual time is generally not covered by Upwork's Hourly Payment Protection; confirm on Upwork's help center. This is Joel's business decision.
  * Never use session-spoofing workarounds (section 4). Resolve this in Phase 0, before Phase 3, because it decides whether Windows stays on the PC.
* Developer tools: git, the GitHub CLI, Node LTS through a version manager in user space, an editor if he wants one (Flatpak), and Konsole restyled as Terminal.
* Office files: LibreOffice (Flatpak) for local .docx and .xlsx files; Google Docs and Sheets in Brave.
* Recording for his YouTube build videos: Spectacle for quick clips, OBS Studio (Flatpak) for full recordings, with Do Not Disturb on automatically while recording.
* Video calls: Google Meet in Brave, Zoom (Flatpak) if needed. Screen sharing through the desktop portal.
* Media: a video player, an image viewer (Gwenview presented as Preview), PDFs in Okular.

## 11. Performance budget (measured on the reference PC)

* Measure stock Fedora Kinoite on the same PC first as the baseline, then measure again after every phase. Record everything in `docs/PERFORMANCE.md`.
* Animations: no dropped frames at 60 Hz during window open, close and minimize, dock interactions, Overview, Control Center, the launcher and mode switches. Measure with KWin's frame timing tools.
* Boot to login screen, and login to a usable desktop: no more than 10 percent slower than the baseline. Target: login to desktop in under 5 seconds.
* Idle CPU under 3 percent with no apps open. All our components together under 200 MB of RAM above stock Plasma.
* Battery life within 10 percent of the baseline.
* On battery saver, or below 20 percent battery: lighter glass, no refraction, reduced animations.
* File indexing: names only by default. Full-content indexing is optional, because it is heavy on old machines.

## 12. Quality gates (how "zero bugs" is enforced)

Nothing is promoted to stable unless all of these pass:

1. Build: the image builds, `bootc container lint` passes, and third-party components compile against the image's exact KWin and Qt versions.
2. Static checks: shellcheck, qmllint, desktop-file-validate, and JSON, TOML and YAML validation.
3. Unit tests for our components and daemons.
4. VM boot test (QEMU in CI, with KVM where the runner allows it): the image boots, reaches the login screen, auto-logs in a test user (test builds only), Plasma starts, our services are healthy, and the journal has no new errors compared with the baseline allowlist.
5. Screenshot test: capture laptop mode and simulated tablet mode at several scales (QEMU `screendump`). Review them visually against golden screenshots. Visual changes need Joel's thumbs up.
6. Update and rollback test: boot version N, update to N+1, verify, roll back, verify N. Also build a deliberately broken test image and prove greenboot rolls back automatically. Run this on every change to the pipeline or the updater.
7. Icon coverage at 100 percent.
8. Release notes written in plain English.

On the device, `sulbos-selftest` (also available as Run Diagnostics in About This PC) checks Wi-Fi, Bluetooth, audio devices, touch, the tablet switch, sensors, battery, GPU acceleration and our services, and prints PASS or FAIL for each. Joel runs it after updates when you ask.

Also keep `TEST_CHECKLIST.md` with plain-language manual checks for each feature, for example: "Flip the screen. The dock changes to the iPad dock within one second." Walk Joel through it at the end of each phase.

## 13. Phases and exit criteria

Work in order. Do not start a phase until the previous one meets its exit criteria and Joel agrees. End every phase with a short report: what works (with evidence), what does not, and what Joel must do.

### Phase 0: Proof on real hardware (changes nothing on the PC)

* Joel creates a Fedora KDE Plasma Desktop live USB (current release) with Fedora Media Writer on Windows and boots it (F12 at the Dell logo opens the boot menu). Secure Boot can stay on.
* Preferred: he installs Claude Code inside the live session and you run the checks interactively, telling him when to flip, rotate or plug things in. Fallback: a script, `tools/hw-audit.sh`, that writes a report he can upload to the repo from the live session's browser. He should never need terminal skills beyond one paste.
* Check: Wi-Fi, Bluetooth, speakers, headphones, microphone, webcam, touchscreen, pen if any, touchpad gestures, brightness and media keys, keyboard backlight, the tablet switch (`libinput debug-events` while flipping), the accelerometer (`monitor-sensor`), Plasma's own tablet mode and rotation, the on-screen keyboard, suspend and resume, battery information, the fingerprint reader, an external display, RAM and SSD size, and that the internal SSD is visible at all. Dell laptops set to RAID storage mode hide the SSD from Linux; it must be AHCI.
* Check the work-critical apps (section 10), including the Upwork tracker question.
* Output: `HARDWARE_REPORT.md` and `APPS_REPORT.md`, with PASS, FAIL or WORKAROUND for each item.
* Exit: Joel agrees that every FAIL is acceptable or has a plan.

### Phase 1: Pipeline and safety net (before any looks)

* The repo from the template, workflows, signing, GHCR publishing, `testing` and `stable` tags, the ISO build, the VM boot test, the update and rollback tests, and greenboot.
* The image is still nearly stock: the base, Brave, our health checks.
* Exit: every section 12 gate that applies is green, and the update and rollback test is proven in CI.

### Phase 2: Software Update

* The macOS-style updater (6.3), the root helper, metered-connection awareness, What's New, Restore Previous Version, and the beta switch.
* Exit: in a VM, an update is offered, applied, rolled back with the button, and rolled back automatically by greenboot.

### Phase 3: Install on Joel's PC

* Pre-install checklist with Joel: back up his files; set up Brave Sync; save the BitLocker recovery key if Windows uses BitLocker; update the Dell BIOS from Windows first (Dell's official tool).
* Decide the layout with him:
  * Dual boot, needed if the Upwork tracker requires Windows. Needs enough SSD space. Disable Windows Fast Startup.
  * SulbOS only.
  * A new SSD for SulbOS, with the old Windows SSD kept untouched as a fallback.
* Set the SATA mode to AHCI correctly. If Windows stays on the same drive, Windows must be prepared first (the safe mode step), or it will not boot afterwards.
* Install from the SulbOS ISO, after testing that ISO in a VM. Fallback: install stock Fedora Kinoite and switch to the SulbOS image as the template documents.
* Exit: SulbOS boots, the self-test passes, and an update and a rollback both work on the real PC.

### Phase 4: macOS look (laptop mode)

Everything in section 7, in this order: tokens and theme; fonts and icons; window decorations and effects; menu bar; dock; Search; Apps grid; Overview; Control Center; notifications; login, lock and boot; System Settings pages; wallpapers and sounds. Ship in small releases, each through section 12.

### Phase 5: iPad mode

Everything in section 8.

### Phase 6: Liquid Glass polish and performance

Refraction, motion tuning, effect tiers, Reduce Transparency and Reduce Motion, and the section 11 targets met and recorded.

### Phase 7: Apps and Better than Mac

Sections 9 and 10, migrating Joel's data from Windows, the optional Claude desktop app experiment, and the Tracked Work session if chosen.

### Phase 8: Hardening and handover

* A one-week soak on Joel's PC with a daily self-test.
* Review `KNOWN_ISSUES.md` with Joel.
* Write `docs/USER_GUIDE.md` in plain language: how to update, restore the previous version, back up, use iPad mode, and what to do if something breaks.
* Write a short guide on how Joel asks you for future changes.

## 14. Documents you maintain

`CLAUDE.md`, `docs/SPEC.md`, `PROGRESS.md`, `DECISIONS.md`, `CHANGELOG.md`, `KNOWN_ISSUES.md`, `TEST_CHECKLIST.md`, `HARDWARE_REPORT.md`, `APPS_REPORT.md`, `docs/PERFORMANCE.md`, `docs/USER_GUIDE.md`.

## 15. Definition of done (for any feature)

* Works with mouse, touchpad, keyboard, touch, and pen where relevant.
* Works in laptop mode and tablet mode, light and dark, at 100 to 200 percent scale, and in portrait and landscape where relevant.
* Survives sleep and wake, logout and login, reboot, update and rollback.
* No new journal errors, no dropped frames, meets section 11.
* Has tests, reviewed screenshots, a `CHANGELOG.md` entry, and any limits listed in `KNOWN_ISSUES.md`.
* Joel has seen it work on his PC.

## 16. Limits to tell Joel upfront (once, honestly, in plain words)

* SulbOS looks like macOS but is not macOS. It cannot run Mac-only apps (Xcode, Final Cut, iMessage), and it does not count as a Mac for any requirement that asks for a MacBook.
* Some apps will not show their menus in the top bar (Brave, Electron and GTK4 apps). They get a simple fallback menu.
* Anthropic's Claude desktop app is not officially available on Fedora yet. The claude.ai web app and the Claude Code CLI cover the gap.
* Upwork's tracker needs X11 or Windows (section 10).
* Flip detection and rotation depend on each PC's drivers. Phase 0 proves them on his PC. Other PCs may need a quirk or the manual toggle.
* On 2018 hardware, the glass effects are tuned for smoothness first.

## 17. Out of scope unless Joel asks later

Mac-style keyboard remapping, Stage Manager, desktop widgets beyond Notification Center, iCloud-style sync, running macOS or iOS apps.

## 18. Your first message to Joel

Keep it short:

1. Confirm the plan in five bullets, and confirm the OS name.
2. List what he needs: a USB stick of 8 GB or more, an external drive or cloud space for a backup, his GitHub account signed in with the GitHub CLI, about 30 minutes for Phase 0, and optionally 16 GB of RAM and a larger SSD.
3. Ask for his list of Windows apps (offer to generate it with PowerShell), and whether he currently has hourly Upwork contracts that need the time tracker.
4. Start Phase 0 with the steps to make the live USB.
