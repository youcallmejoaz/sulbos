# Research notes for Phase 0

Verified on 18 December 2026 (all sources accessed that day, unless a note says a page was a stored copy from an earlier date). Where a repository was read directly, the commit is given so the check can be repeated. Each section ends with what the finding changes.

## R-1 Upwork time tracker on Linux

Findings:

* Upwork's Linux troubleshooting article still says: "Upwork screenshots are not supported on Wayland." It recommends "using the Xorg windowing system". No newer Wayland support was found. Source: [How to troubleshoot our desktop app (Linux)](https://support.upwork.com/hc/en-us/articles/211064108). The other desktop app articles list Linux as supported but give no Wayland details: [About the Desktop App](https://support.upwork.com/hc/en-us/articles/211064038-About-the-Desktop-App), [Troubleshoot Upwork Desktop App](https://support.upwork.com/hc/en-us/articles/17989601208723--Troubleshoot-Upwork-Desktop-App) (stored copies).
* Manual time: "Manual time isn't covered by Hourly Protection." The client must enable it on the contract, and it can only be added for open billing periods. Source: [Add manual time](https://support.upwork.com/hc/en-us/articles/211068488-Add-manual-time).
* Plasma 6.8 has no X11 session. KDE's David Edmundson: "In Plasma 6.8, there will be no X11 session in the login screen", XWayland stays, and Plasma Login Manager "will continue to be able to log you into X11 sessions of other desktop environments". Source: [EX-11: Prepping for Plasma's Last X11-Supported Release](https://planet.kde.org/david-edmundson-2026-06-02-ex-11-prepping-for-plasmas-last-x11-supported-release/) (2 June 2026).
* Fedora removed the opt-in Plasma X11 packages with the 6.8 update (`kwin-x11` and `plasma-workspace-x11` are obsoleted). Source: [Why the Obsoletes: kwin-x11 and plasma-workspace-x11 in 6.8?](https://discussion.fedoraproject.org/t/why-the-obsoletes-kwin-x11-and-plasma-workspace-x11-in-6-8/206847) (Nov and Dec 2026 posts).
* Fedora 45 still ships the X.Org server: `xorg-x11-server` 21.1.25-2.fc45 had a Fedora 45 security update on 31 Oct 2026. Source: [Fedora 45 xorg-x11-server advisory](https://linuxsecurity.com/advisories/fedora/fedora-45-xorg-x11-server).
* bootc refuses to upgrade a deployment with rpm-ostree layered packages (see R-4), so the Upwork RPM cannot simply be layered on SulbOS.

What this changes: option (a), a separate X11 "Tracked Work" session, is technically possible on Fedora 45 (X server present, login manager can start other desktops' X11 sessions), but it would be a non-Plasma desktop, the tracker install method is awkward on an image-based OS, and Upwork does not test it. Option (b), Windows dual boot, is the realistic path now. Recorded in `DECISIONS.md` D-009 and `KNOWN_ISSUES.md` K-04.

## R-2 Fedora 45, the KDE live ISO, Media Writer, Plasma 6.8

Findings:

* Fedora Linux 45 was released on 3 Nov 2026 with KDE Plasma 6.8 (the KDE edition shipped 6.8.2) and Linux 7.2. Sources: [Fedora Magazine: What's new in Fedora KDE Plasma Desktop 45](https://fedoramagazine.org/whats-new-in-fedora-kde-plasma-desktop-45/) (stored copy 17 Dec 2026), [Linuxiac: Fedora 45 officially released](https://linuxiac.com/fedora-45-officially-released/) (stored copy 18 Dec 2026).
* Download page: [fedoraproject.org/kde/download](https://fedoraproject.org/kde/download) lists `Fedora-KDE-Desktop-Live-45-1.4.x86_64.iso`, 3.3 GiB, URL `https://download.fedoraproject.org/pub/fedora/linux/releases/45/KDE/x86_64/iso/Fedora-KDE-Desktop-Live-45-1.4.x86_64.iso`, SHA256 `79703d9f3b21a4f7873f2874ec129d6511cb00a08532d8f9b36daacaa96e97a5`, and Fedora Media Writer 5.3.2 for Windows (stored copy 17 Dec 2026; the same file name appears on the translated download pages). The checksum file itself could not be fetched (the mirror refused automated access), so verify in Media Writer, which checks the image after writing.
* Fedora Media Writer 5.3.2 is the newest release tag (checked with `git ls-remote`). Its interface offers "Download automatically", "Select .iso file", "Official Editions", "Download & Write" and an erase confirmation (strings read from its 5.3.2 source, commit 9fdac18). Source: [FedoraQt/MediaWriter](https://github.com/FedoraQt/MediaWriter).
* Plasma 6.8 was released on 14 Oct 2026, on KDE's 30th anniversary. Sources: [Phoronix: KDE Plasma 6.8 Released](https://phoronix.com/news/KDE-Plasma-6.8-Released) (stored copy), [Linuxiac: KDE Plasma 6.8, here's what's coming](https://linuxiac.com/kde-plasma-6-8-heres-whats-coming/). Union is still a technology preview, and Kup became an official part of Plasma that distributions are encouraged to ship.
* The Fedora Atomic Desktops 45 notes say Kinoite shipped Plasma 6.7 at release, with 6.8 "expected to land right after the release". Source: [What's new for Fedora Atomic Desktops in Fedora Linux 45](https://fedoramagazine.org/whats-new-for-fedora-atomic-desktops-in-fedora-linux-45/) (3 Nov 2026, stored copy).

What this changes: the Phase 0 guide uses Media Writer's built-in download of KDE Plasma Desktop 45, and records the expected ISO name and size. The audit script records the exact Plasma version seen in the live session.

## R-3 Universal Blue base images and the image template

Read directly: `ublue-os/main` at commit 3e70677 (18 Dec 2026), `ublue-os/image-template` at 43906e4 (15 Dec 2026), `ublue-os/akmods` at 90628ef (17 Dec 2026).

Findings:

* Tags for `ghcr.io/ublue-os/kinoite-main` come from the `main` repo's Justfile: `latest` is Fedora 45, `gts` is Fedora 44, `beta` is 46 (beta builds are switched off). Builds are tagged `latest`, `latest-YYYYMMDD`, `45` and `45-YYYYMMDD`. The template README lists `ghcr.io/ublue-os/kinoite-main:latest` as a base image. Direct registry listing was not possible from this workspace (ghcr.io was blocked), so tag existence is taken from the build code and the template README.
* Notice of 14 Dec 2026 in [ublue-os/main](https://github.com/ublue-os/main): `base-main` retired; Silverblue and Kinoite now build on `quay.io/fedora-remix-atomic-desktops-preview` (images `gnome` and `kde`), with generic logos and without Firefox or Fedora backgrounds. The switch landed in commit f8ccb33 on 15 Dec 2026, replacing `quay.io/fedora-ostree-desktops/kinoite`. The README also says Universal Blue is trimming intermediate images that its own products do not use.
* Notice of 7 Nov 2026: `base-nvidia`, `silverblue-nvidia` and `kinoite-nvidia` are retired. The template README now shows how to add NVIDIA drivers with `ghcr.io/ublue-os/akmods-nvidia-open:main-<fedora>` and its `nvidia-install.sh`. The akmods repo builds `common`, `nvidia-open` and `nvidia-lts` for Fedora 45.
* `kinoite-main` contents (build scripts): a signed kernel from Universal Blue's akmods images (7.2.15-300.fc45 in the current build file), negativo17 codecs and Mesa, Flathub, Distrobox, `plasma-login-manager` required for Fedora 44 and later, and enabled update timers: `rpm-ostreed-automatic.timer`, `flatpak-system-update.timer` and the global `flatpak-user-update.timer`.
* Template layout: `Containerfile` (a `ctx` stage, then `FROM ghcr.io/ublue-os/bazzite:stable` as the example, then `build.sh`, then `bootc container lint`), `build_files/build.sh`, `system_files/`, `disk_config/` (`disk.toml`, `iso-gnome.toml`, `iso-kde.toml`), `image-template.env`, a `Justfile`, `.github/workflows/build.yml` (daily schedule, build, rechunk with chunkah, tag, push to GHCR, cosign sign) and `build-disk.yml` (bootc-image-builder, qcow2 and anaconda-iso). Rechunking with chunkah became the default on 12 Dec 2026. Note: `build-disk.yml` refers to `disk_config/iso.toml`, while the repo ships `iso-kde.toml`; a derived repo must rename or update it.
* The fallback remix registry project could not be read (forge.fedoraproject.org blocked automated access), so its support status is unknown beyond the word "preview".

What this changes: D-001 refined (pin `:45` plus digest), D-006 (new NVIDIA method), D-007 (timers to disable), `KNOWN_ISSUES.md` K-07.

## R-4 bootc in Fedora 45

Read directly: [bootc-dev/bootc](https://github.com/bootc-dev/bootc) tag v1.17.1 (commit d01e723a); latest tag v1.17.6.

Findings:

* Fedora 45 has bootc 1.17.1 (stable) with 1.17.5 in testing; Fedora 44 has 1.17.6. Source: [Fedora Packages: bootc](https://packages.fedoraproject.org/pkgs/bootc/bootc/index.html).
* `bootc upgrade` options in 1.17.1: `--check` ("This only downloads updated metadata, not the full image layers"), `--download-only`, `--from-downloaded`, `--apply`, `--soft-reboot=required|auto`, `--tag`, `--quiet`. `bootc rollback` has `--apply`. `--download-only` and `--from-downloaded` first appeared in v1.12.0 (Dec 2025 commits).
* Caveat from the source: with `--download-only` the image is "retained on disk for the lifetime of this system boot, but it will not be applied on reboot. If the system is rebooted without applying the update, the image will be eligible for garbage collection again."
* bootc refuses to upgrade when the deployment has local rpm-ostree changes: "Deployment contains local rpm-ostree modifications; cannot upgrade via bootc."
* The rollback man page warns that an automatic update agent (such as `bootc-fetch-apply-updates.timer`) can undo a rollback.

What this changes: D-007 (Phase 2 updater design, single update path, no layering), K-09.

## R-5 greenboot for bootc systems

Read directly: [fedora-iot/greenboot-rs](https://github.com/fedora-iot/greenboot-rs) at fa295fb (9 Dec 2026), tag v0.16.7.

Findings:

* Fedora 45 ships greenboot 0.16.7 built from the greenboot-rs source. Source: [Fedora Packages: greenboot-rs](https://packages.fedoraproject.org/pkgs/greenboot-rs/greenboot/index.html).
* The README calls it a "Rust implementation of greenboot designed for bootc based systems". Required checks live in `/etc/greenboot/check/required.d`, optional ones in `wanted.d`; `GREENBOOT_MAX_BOOT_ATTEMPTS` sets the attempts before rollback; success is marked through GRUB variables `boot_counter` and `boot_success`.
* The optional `greenboot-default-health-checks` package installs `01_repository_dns_check.sh` in `required.d` (DNS for repository URLs must work).

What this changes: D-008 (no network-dependent required checks, so an offline boot never rolls back a good update).

## R-6 KWin tablet mode, rotation and the on-screen keyboard; kernel tablet switch

Read directly: KWin branch `Plasma/6.8` (commit ea0e9c2, version 6.8.4) and `Plasma/6.7`, from the [KDE/kwin GitHub mirror](https://github.com/KDE/kwin). Linux kernel source at 93204ef (7.4-rc7, 17 Dec 2026), files `drivers/platform/x86/intel/vbtn.c`, `intel/hid.c`, `dual_accel_detect.h`, `dell/dell-laptop.c`.

Findings:

* Tablet mode: D-Bus interface `org.kde.KWin.TabletModeManager` on `/org/kde/KWin`, properties `tabletModeAvailable` and `tabletMode`. Config: `kwinrc`, group `Input`, key `TabletMode` (`auto`, `on`, `off`). Without a hardware switch, KWin uses tablet mode only when there is a touchscreen and no pointer device. Devices tagged `kwin-ignore-tablet-mode` in udev are ignored.
* Rotation: KWin 6.7 and 6.8 read the accelerometer from iio-sensor-proxy over D-Bus (`net.hadess.SensorProxy`, `ClaimAccelerometer`, `AccelerometerOrientation`). Qt Sensors does not appear in KWin's build files. Per-output policy `AutoRotationPolicy`: `Never`, `InTabletMode` (default), `Always`.
* On-screen keyboard: `kwinrc`, group `Wayland`, key `VirtualKeyboardMode`: `Never`, `NonMouseInput` (default: show when the last input was touch or pen), `AnyInput`. Same code in 6.8.4.
* Plasma's redesigned on-screen keyboard (full-size layout, gesture typing for Japanese, layouts independent of locale) is listed for Plasma 6.9, due 23 Feb 2027. Source: [Ubunlog, 17 Oct 2026](https://en.ubunlog.com/KDE-introduces-a-new-weather-widget-and-improvements-to-the-virtual-keyboard/). In 6.8, the "Show On-Screen Keyboard" button on the login and lock screens always opens the keyboard (Linuxiac, R-2).
* Kernel `intel-vbtn`: reports `SW_TABLET_MODE` only when the DMI chassis type is 31 (Convertible) or 32 (Detachable) or the model is on an allow list, never on dual-accelerometer machines (ACPI ids KIOX010A/KIOX020A, DUAL250E, BOSC0200 with two clients), and it registers the "Intel Virtual Switches" device late, after the first switch event, on some machines. `intel-hid` has a similar "Intel HID switches" device and an `enable_sw_tablet_mode` module option.
* `dell-laptop` exposes battery `charge_control_start_threshold`, `charge_control_end_threshold` and `charge_types` when the firmware supports custom charging.

What this changes: D-012, D-013 (Phase 5 plans), and the audit script's checks (switch devices, late registration, KWin D-Bus, sensor proxy, charge limit support).

## R-7 Theme and effect candidates (spec 7.1)

Read directly (commits in brackets): [MacTahoe-kde](https://github.com/vinceliuice/MacTahoe-kde) (cbf6a1f, 16 Aug 2026), [MacTahoe-icon-theme](https://github.com/vinceliuice/MacTahoe-icon-theme) (839848b, 10 Sep 2026), [WhiteSur-kde](https://github.com/vinceliuice/WhiteSur-kde) (cf4df59, 7 Aug 2026), [kwin-effects-better-blur-dx](https://github.com/xarblu/kwin-effects-better-blur-dx) (811bce8, v2.6.0, 13 Oct 2026), [KDE-Rounded-Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) (f6a0864, 15 Dec 2026; release v0.11.0 of 18 Oct 2026), [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) (a589608, 3 Dec 2026).

| Candidate | License (LICENSE file) | Plasma 6.8 status | Apple assets found |
|---|---|---|---|
| MacTahoe-kde | LGPL-3.0 (spec says GPL-3.0) | Last commit before 6.8; untested | Splash `logo.svg` is the Apple logo; the "MacTahoe" wallpaper appears to reproduce Apple's macOS Tahoe wallpaper |
| MacTahoe icon theme | GPL-3.0 | Icons are data; no version issue expected | `start-here.svg` is the Apple logo; `file-manager.svg` (used for Dolphin through links) closely copies Apple's Finder logo |
| WhiteSur-kde (with WhiteSurLiquid) | GPL-3.0 | Last commit before 6.8; untested | Splash `logo.svg` is the Apple logo |
| Better Blur DX | GPL-3.0 | 2.6.0 changelog: "Plasma 6.8 support" | None (code only) |
| KDE Rounded Corners | GPL-3.0 | CI includes Fedora 45 with Plasma 6.8; active | None (code only) |
| kwin-effects-glass | GPL-3.0 | Tag `20261016-6.8.0-support` fixes the 6.8 build | Only documentation screenshots in `docs/` (one shows the real macOS dock); they are not part of the built effect |

Notes: kwin-effects-glass "will conflict with the stock blur effect and any other forks of it", so choose Glass or Better Blur DX. Both effect repos say that on Fedora Kinoite the effect must be built in a container, which matches SulbOS's build stage approach. The logos were checked by rendering the SVG files.

What this changes: D-011, K-12.

## R-8 Brave on an image-based system

Findings:

* Brave's Linux page recommends its official repositories. It says the Flatpak "is not yet working as well" as the native packages and "modifies Chromium sandboxing in ways which have not been vetted by the Brave or Chromium security teams". For Fedora Atomic it documents `rpm-ostree install brave-browser` (client-side layering). Source: [Installing Brave on Linux](https://brave.com/linux/).
* Flathub lists `com.brave.Browser` with Brave Software as developer; the fetched page showed version 1.101.66 and no verification badge. Source: [Flathub: Brave](https://flathub.org/apps/details/com.brave.Browser).
* Universal Blue community pattern for `/opt` apps (bOS by bsherman, based on an earlier community Bluefin fork): install during the build, move `/var/opt/<app>` to `/usr/lib/<app>`, and add a tmpfiles.d rule `L /opt/<app> - - - - /usr/lib/<app>`. The template also documents making `/opt` immutable with `rm /opt && mkdir /opt`. Source: [bsherman/bos](https://github.com/bsherman/bos) `build_scripts/desktop-1password.sh`; image-template `Containerfile` comments.
* Bluefin offers Brave only as a Flatpak in its curated app store (`system_files/shared/etc/bazaar/curated.yaml`, commit 86422ce). Aurora's build files do not mention Brave.

What this changes: D-010 (provisional: bake the official RPM with relocation), K-08.

## R-9 Claude on Linux

Findings (Anthropic documentation):

* Claude desktop app on Linux is a beta for Debian-based systems (Ubuntu 22.04+, Debian 12+). "On distributions that aren't Debian-based, such as Fedora or Arch, run the CLI instead." Under "What's not in the Linux beta yet": "Fedora and RHEL: only Debian-based distributions are supported today." Cowork in the desktop app runs tasks in a local QEMU/KVM virtual machine. Source: [Claude Desktop on Linux (beta)](https://code.claude.com/docs/en/desktop-linux.md).
* Cowork is available on desktop, web, mobile and in the Chrome side panel; web and mobile on Pro, Max and Ultra (beta on Team, Enterprise when enabled). New Cowork sessions on Pro, Max and Ultra run in the cloud. Local files, local connectors and computer use need the desktop app. Source: [Use Claude Cowork on web, desktop, and mobile](https://support.claude.com/en/articles/15520349-use-claude-cowork-on-web-desktop-and-mobile).
* Claude Code: native install `curl -fsSL https://claude.ai/install.sh | bash`, installs `~/.local/bin/claude` linked into `~/.local/share/claude/versions/`, auto-updates in the background; needs 4 GB+ RAM; a paid Claude plan or Console account. Signed dnf repository also available (no auto-update). Sources: [Quickstart](https://code.claude.com/docs/en/quickstart.md), [Advanced setup](https://code.claude.com/docs/en/setup.md).

What this changes: D-005 confirmed; Phase 0 guide Part F uses the native installer and starts `~/.local/bin/claude` directly to avoid PATH issues.

## R-10 Dell Latitude 3390 2-in-1 hardware facts

Findings:

* Dell owner's manual: Intel 6th to 8th generation options (HD 510/520/610/620, UHD 620), two DDR4 SO-DIMM slots (up to 16 GB on 2 x 8 GB), M.2 2280 SATA or PCIe NVMe SSD (and HDD options), one M.2 2230 slot for Wi-Fi and Bluetooth, 13.3 inch FHD touch panel at 60 Hz, 720p camera, 42 Wh battery. BIOS "SATA Operation" options Disabled and AHCI, default AHCI. Secure Boot enabled by default. F12 opens the boot menu, F2 opens setup. The manual is inconsistent about the Wi-Fi card (Intel AC 7265 in one place, Qualcomm QCA61x4A in the specs). Source: [Latitude 13 3390 2-in-1 owner's manual](https://dl.dell.com/topicspdf/latitude-13-3390-2-in-1-laptop_owners-manual5_en-us.pdf) (stored copy 23 Nov 2026).
* Dell knowledge base: many Latitude systems shipped from the factory in "RAID On" mode; switching to AHCI needs a fresh Windows install or a prepared image, or Windows may not boot; the default varies by model. Source: [Dell Systems Shipped with Default RAID on Mode](https://www.dell.com/support/kbdoc/it-it/000183948/latitude-systems-shipped-with-default-raid-on-mode-from-the-factory?lang=en).
* Notebookcheck review of a 3390 2-in-1 (i5-8250U): 8 GB in two SO-DIMMs, SK hynix SC311 256 GB M.2 SATA SSD, Qualcomm Atheros QCA61x4 Wi-Fi and Bluetooth 4.1, HD webcam plus an infrared Windows Hello camera, no fingerprint reader, no active pen support, two-stage keyboard light, accelerometer and gyroscope, BOE 1080p panel with PWM at 208 Hz; a 2.5 inch drive adapter is included but "it is not possible to run two drives simultaneously". Source: [Notebookcheck review](https://www.notebookcheck.net/Dell-Latitude-3390-Core-i5-8250U-Full-HD-256-GB-SSD-Convertible-Review.423734.0.html) (published June 2019, stored copy 21 Nov 2026).
* Dell's rotation article for other 2-in-1s blames the Windows Intel Integrated Sensor Solution driver; it does not list the 3390. Source: [No Auto Rotation on XPS 13 9365 and Latitude 7389](https://www.dell.com/support/kbdoc/en-au/000145205/pasderotationautomatiquesurlessyst&).
* No Linux report specific to the 3390 2-in-1's tablet switch, sensors or suspend was found. Phase 0 must prove them.
* BitLocker recovery keys: Microsoft gives https://aka.ms/myrecoverykey. Source: [Find your BitLocker recovery key](https://support.microsoft.com/help/4530477).

What this changes: D-017, K-13, K-14, the audit script's RAID check and IR camera note, and the guide's BitLocker safety step.

## R-11 Login manager

* Fedora 44 replaced SDDM with Plasma Login Manager for all KDE variants including Kinoite; reporting said this means "giving up on custom login themes". Source: [It's FOSS, 7 Jan 2026](https://itsfoss.com/news/fedora-44-plasma-login-manager/). Confirmed in `kinoite-main`'s build check, which requires `plasma-login-manager` on Fedora 44 and later.

What this changes: D-014, K-10.

## R-12 Not verified, and why

* Live registry tags on ghcr.io and quay.io: the workspace could not reach those registries. Tags were derived from the build code instead.
* Fedora's checksum file and package file lists: download mirrors and Fedora's source site blocked automated access.
* The Fedora Remix preview project page (forge.fedoraproject.org): blocked automated access.
* iio-sensor-proxy source (gitlab.freedesktop.org): blocked. The audit script matches orientation values by the documented D-Bus values (`normal`, `bottom-up`, `left-up`, `right-up`) so exact wording does not matter.
* Exact package split of `libinput` tools on Fedora 45: not confirmed. The audit script tests for the command and offers `libinput-utils` only if it is missing.
* PowerShell syntax was checked with the tree-sitter PowerShell grammar 0.26.4, not with PowerShell itself (running a downloaded PowerShell binary was blocked in this workspace).
