# Known issues and limits

Written for Joel, in plain words. Each item says what it means for you and what the plan is. Items K-01 to K-06 are the limits the spec says to tell you upfront. The rest come from the research done on 18 Dec 2026 (details in `docs/RESEARCH_NOTES.md`).

| ID | Limit | What it means for you | Plan | Status |
|---|---|---|---|---|
| K-01 | SulbOS looks like macOS but is not macOS. | It cannot run Mac-only apps (Xcode, Final Cut, iMessage). It does not count as a Mac for any job or tool that asks for a MacBook. | None possible. Use a real Mac where a Mac is required. | Permanent |
| K-02 | Some apps do not show their menus in the top bar. | Brave, Electron apps (for example Slack or VS Code style apps) and GTK4 apps keep their menus inside their own window. | The top bar shows the app name with a simple menu (About, Hide, Quit, Force Quit), so it never looks broken. | Permanent, by design |
| K-03 | Anthropic's Claude desktop app is not available for Fedora. | The desktop app on Linux is a beta for Ubuntu and Debian only. | Use claude.ai as an app in Brave (Chat and Cowork in the cloud) and Claude Code in the terminal. Optional later experiment: the Ubuntu desktop app in a container. | Until Anthropic adds Fedora |
| K-04 | Upwork's time tracker needs X11 or Windows. | Upwork says its Linux tracker cannot take screenshots on Wayland, and Plasma 6.8 has no X11 session. | Keep Windows on a dual boot for tracked hourly work (recommended). A separate X11 work session is possible but costly and untested (see `DECISIONS.md` D-009). Never use tricks that fool the tracker. | Decide in Phase 0 |
| K-05 | Flip detection and rotation depend on each PC's drivers. | Phase 0 proves them on your Dell. Other PCs may need a small fix or the manual iPad Mode button. | Phase 0 audit, device fixes in `quirks/`, manual toggle always available. | Phase 0 |
| K-06 | Glass effects are tuned for smoothness on 2018 hardware. | Your Dell gets lighter blur than a new PC, and refraction only on small surfaces. | Effect tiers by graphics chip (spec section 5 and 11). | By design |
| K-07 | The base image now sits on a "preview" Fedora image. | Since 15 Dec 2026, Universal Blue's `kinoite-main` is built on Fedora Remix preview images, and Universal Blue is trimming images it does not use itself. | Pin exact versions, watch Universal Blue's notices, keep a ready fallback base (Aurora or the Fedora Remix image directly). | Watch |
| K-08 | Brave updates may wait for an OS update. | If Brave is built into the OS image (the current plan), a Brave security fix reaches your PC with the next SulbOS update instead of on its own. | Proposed rule: promote Brave-only security rebuilds as soon as all tests pass. Needs your OK. | Phase 1 |
| K-09 | A downloaded update is dropped if the PC restarts before it is applied. | With bootc's "download only" mode, restarting without applying means downloading again, which costs data on a metered connection. | Software Update will apply a downloaded update at the next restart unless you cancel it, and will warn before you shut down. | Phase 2 design |
| K-10 | The login screen may allow only light customization. | Fedora now uses Plasma Login Manager, which was reported to drop custom login themes. | Design the SulbOS login look within what it allows (wallpaper, colors). Only switch login manager with strong evidence. | Phase 4 |
| K-11 | Plasma's new on-screen keyboard arrives with Plasma 6.9. | The redesigned keyboard (full layout, arrow keys) is planned for Plasma 6.9, expected 23 Feb 2027. Until then the 6.8 keyboard is used. | Test both in Phase 5. | Phase 5 |
| K-12 | Community macOS themes include Apple logos and look-alikes. | MacTahoe and WhiteSur splash screens use the Apple logo; MacTahoe's icons include an Apple logo and a Finder-like face; one wallpaper appears to copy Apple's. | Strip or replace all of them with original SulbOS art before anything ships. | Phase 4 |
| K-13 | The Windows Hello face camera (IR camera) is not used. | If your Dell has the infrared camera, Linux sees it, but SulbOS will not offer face unlock at first. | Possible later extra, only if reliable. | Later |
| K-14 | Your Dell takes only one internal drive at a time. | Dual boot means Windows and SulbOS share one SSD. A 128 or 256 GB SSD is tight for both. | A 512 GB or larger SSD is strongly recommended if you keep Windows. | Phase 3 |
| K-15 | Updates need a separate /boot partition when the system disk uses Btrfs. | Found in CI on 18 Dec 2026: with /boot inside a Btrfs root, a downloaded update was silently dropped at restart ("Remounting /boot read-write: Invalid argument"). You would have seen no error, just no update. | The Phase 3 install layout always has a separate /boot (ext4), like Fedora's installer makes. CI tests updates on exactly that layout. | Handled in CI, check again in Phase 3 |

## K-16 Phase 4 first pass: known gaps (branch only, not shipped)

* Window buttons show their symbol only on the button under the pointer. macOS shows all three together. Aurorae has no shared hover state; revisit with Aurorae v2 or our own decoration.
* Window bottom corners: the KDE Rounded Corners effect (D-011, v0.11.0) now rounds all four corners. Check in the VM that its shadow and the frame's shadow do not double up.
* Windows can be resized from a 1 pixel edge only, or with Alt plus right drag. To fix before shipping.
* Dock (D-032): no drag to reorder or drag out yet, no recent apps section, no badges, no magnification option.
* Lock screen (D-033): the layout matches the reference photo, but the wallpaper is still, not a moving video, and the password field still uses Plasma's own style. A video wallpaper option is still to do.
* Login screen (the one after a restart): it shows the SulbOS wallpaper, but its layout is compiled into Plasma Login Manager, so it cannot be moved like the lock screen without rebuilding that program. Kept stock for reliability; the lock screen is the one seen most.
* Frosted sidebars (D-034) reach Files and other Qt widget apps only; Settings keeps a solid sidebar for now.
* The SulbOS logo is a simple placeholder "S". Joel to decide on a final logo.
* The first-boot setup wizard (Fedora 45's Plasma Setup, which creates the user account after install) still says "Welcome to Plasma Desktop" and "Powered by Fedora Remix". Restyle it as SulbOS before Phase 4 ships.
* Folder and file-type icons still need a second look at 100 and 200 percent scale in the VM.
* Icon audit, 18 Dec 2026: all 1,382 MacTahoe app icons and its settings, category and device pictures were checked by eye on contact sheets. App icons and device pictures are dropped entirely (too many Apple copies); three settings tiles are dropped by name. Folder, file-type, action and status icons are kept. Apps other than the ones SulbOS draws itself show their own icons until the automatic squircle icon service (spec 7.7) is built.
