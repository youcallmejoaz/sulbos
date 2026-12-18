# Feature parity with Macify

Macify is Joel's earlier Windows app that makes Windows 10 and 11 look and behave like macOS. Its behaviors are a list of things Joel already values. This file maps each one to SulbOS: already in the spec, a gap added to a later phase, not carried over, or a question for Joel. Source: Macify's README (read on 18 Dec 2026). No Macify code is reused; SulbOS builds on KDE Plasma instead.

Status words:

* In spec: `docs/SPEC.md` already covers it.
* Gap, add: not in the spec yet; added here for the phase named.
* Verify: needs a check that Plasma or KWin can do it reliably before promising it.
* Ask Joel: a choice for Joel.
* Not carried over: will not be built, with the reason.

If Windows stays on a dual boot for the Upwork tracker (see `DECISIONS.md` D-009), Macify can keep the Windows side Mac-like.

## Dock

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Magnification | Off by default, as on macOS (spec 7.3) | 4 | In spec |
| Running dots, Downloads and Trash | Spec 7.3 | 4 | In spec |
| Bounce on launch, lasting until the app's window appears | Spec has bounce on launch; add "until the window appears" | 4 | Gap, add |
| Right-click menu with the app's windows, Keep in Dock, Hide, Quit | Spec has Open, Keep in Dock, Quit; add the window list and Hide | 4 | Gap, add |
| Drag to reorder, drag up to remove | Spec 7.3 (drag out to remove) | 4 | In spec |
| Drop an app or shortcut on the Dock to add it | Add drop-to-add | 4 | Gap, add |
| "Smart" mode (default): hide when a window is maximized or covers the Dock, reveal at the bottom edge | Plasma panels have a "Dodge Windows" visibility mode; check that it also covers maximized windows and the bottom-edge reveal | 4 | Gap, add (Verify) |
| Always show and Auto-hide modes | Spec has auto-hide | 4 | In spec |
| Icons grow in when an app opens and shrink away when it quits | Add to Dock animations | 4, 6 | Gap, add |

## Menu bar

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Logo menu: About This PC, Sleep, Restart, Shut Down, Lock, Log Out | Spec 7.2 (also System Settings, Store, Force Quit) | 4 | In spec |
| Recent Items in the logo menu | Add Recent Items | 4 | Gap, add |
| Active app name with Hide and Quit | Spec 7.2 fallback menu (About, Hide, Quit, Force Quit) | 4 | In spec |
| Window menu | Add a Window menu (Minimize, Zoom, tile left or right, Bring All to Front) for apps without exported menus | 4 | Gap, add |
| Battery, Wi-Fi, Search, Control Center, clock | Spec 7.2 | 4 | In spec |

## Control Center, notifications, search

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Wi-Fi, Bluetooth, Focus, brightness, volume, Now Playing tiles | Spec 7.5 (Focus is Do Not Disturb) | 4 | In spec |
| Dark Mode tile | Add a Light or Dark tile | 4 | Gap, add |
| Screen Mirroring tile | Add a Displays tile (mirror or extend a connected screen). Wireless screen casting is not promised | 4 | Gap, add (Verify) |
| Notification Center from the clock: date, calendar, notifications | Spec 7.2 and 7.5 | 4 | In spec |
| Mac-style banners top right | Spec 7.5 | 4 | In spec |
| Spotlight on Alt+Space: apps, settings pages, files, calculator, web search | Spec uses Meta+Space. Keep Alt+Space working too, because Joel's hands know it from Macify (KRunner already uses Alt+Space by default) | 4 | Gap, add |

## Mission Control, hot corners, gestures, shortcuts

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Mission Control with live thumbnails | KWin Overview (spec 7.4) | 4 | In spec |
| Ctrl+Up for Mission Control, Ctrl+Down for App Expose | Offer as optional shortcuts; Ctrl+Up and Ctrl+Down clash with some apps, so off by default | 4 | Ask Joel |
| Hot corners: Mission Control, Desktop, Spotlight, Notification or Control Center, Lock, screen saver, display sleep | Plasma screen edges support most of these; add a Hot Corners page | 4 | Gap, add (Verify) |
| 3 or 4 fingers up: Mission Control | Spec 7.4 | 4 | In spec |
| 3 or 4 fingers down: App Expose (front app's windows) | Add, using KWin's current-application windows view | 4 | Gap, add (Verify) |
| 3 or 4 fingers left or right: switch desktops | Spec 7.4 | 4 | In spec |
| 4-finger pinch opens Launchpad, spread shows the desktop | Add if KWin's touchpad gestures allow it; document if not | 4 | Gap, add (Verify) |
| Left Alt acts as Command (Alt+C, V, X, Z, Q, W, T) | Spec keeps Ctrl-based shortcuts and lists Mac-style remapping as out of scope unless Joel asks (spec 7.6 and 17). Macify had it, so ask | 7 | Decided: keep PC shortcuts (D-020) |

## Launchpad (Apps grid)

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Opens with the Windows key (or Ctrl+Esc) instead of Start | Meta key tap opens the Apps grid | 4 | Gap, add |
| Paged grid over the blurred wallpaper; type to search; arrows and Enter | Spec 7.4 | 4 | In spec |
| Pages follow two fingers on the touchpad; one wheel notch, arrow or Page keys, or the dots change page | Add these page controls | 4 | Gap, add |
| Click and hold until icons jiggle, then drag; hold at the edge to move to another page; Esc ends | Spec has drag to arrange; add jiggle mode and edge paging | 4 | Gap, add |
| Order is kept; new apps go at the end | Add | 4 | Gap, add |
| Right-click: Keep in Dock, Show in Files, Uninstall | Add (Uninstall through the Store for Flatpaks) | 4 | Gap, add |

## Look, wallpaper, icons, sounds

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Light, Dark or Auto by time of day | Spec 7.1 (Auto switches at sunset) | 4 | In spec |
| Uses SF Pro if installed | Apple's license does not allow SF fonts on non-Apple systems. SulbOS uses Inter | none | Not carried over |
| Wallpaper changes with the time of day from a folder | Add an optional time-of-day wallpaper (light and dark variants first) | 4 or 6 | Gap, add (Verify) |
| Cursor and sound packs from a folder | Spec ships one cursor theme and one sound set; other packs can be chosen in System Settings | 4 | In spec |
| Mac-style squircle icons; square icons clipped, free-form icons on a plate; drawn once and cached | Spec 7.7 (icon fixer service). Add a switch to turn it off | 4 | In spec, plus a switch |
| Quick Look: spacebar preview in the file manager | Spec 7.9 lists it as optional later | 7 | In spec (optional) |

## Reliability

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Restarts itself after a crash, stops after 3 crashes in 10 minutes and logs why | SulbOS components run as systemd user services with restart limits, and the session health check offers a fix (spec 6.4). Add a plain message after repeated crashes | 2, 4 | Gap, add |
| Re-applies its layout after Explorer restarts or the PC wakes | Plasma keeps its own layout; SulbOS components must survive sleep and wake (spec 15) | 4 | In spec |
| Protects the wallpaper if the desktop goes blank | Covered by Plasma; add to the self-test | 4 | Gap, add |
| Hides the Windows taskbar | Not needed on SulbOS | none | Not carried over |

## Tablet mode (iPad mode)

| Macify behavior | SulbOS | Phase | Status |
|---|---|---|---|
| Home screen is the Apps grid, finger-sized, portrait too | Spec 8 (home screen app grid) | 5 | In spec |
| Home screen uses the same order as Launchpad | Add: one shared order | 5 | Gap, add |
| Swipe sideways for pages, swipe down for Search | Add swipe down for Search | 5 | Gap, add |
| Touch and hold to jiggle; drag to rearrange; drop on the Dock to keep; tap Done | Add | 5 | Gap, add |
| Dock shows only the apps you put there; drag one up to remove it; always fits the screen width | Pinned apps only, Joel agreed 18 Dec 2026 (D-021) | 5 | Gap, add |
| App switcher: full-screen row of large live cards; swipe sideways; tap to open; flick a card up to close | Spec uses Overview on swipe up and hold. Add flick up to close | 5 | Gap, add (Verify) |
| Control Center and notifications drawn larger | Spec 8.9 (44 px touch targets) | 5 | In spec |
| Home bar over apps that turns dark over light apps and light over dark ones | Add a visible home bar indicator with adaptive color | 5 | Gap, add |
| Home bar gestures: swipe up and release goes home; swipe up and rest opens the switcher; short swipe and rest shows the Dock; swipe along the bar switches apps | Spec has the first two; add the short swipe and the swipe along the bar | 5 | Gap, add (Verify) |
| System touch gestures are mapped onto the Mac ones instead of fighting them | Configure KWin's own touch edges so they never fight SulbOS gestures | 5 | Gap, add |
| Apps open maximized | Spec 8.4 | 5 | In spec |
| Hot corners pause in tablet mode | Add | 5 | Gap, add |
| Follows the posture the OS reports; Settings option Always or Never if the device does not report it | Spec has a temporary manual override. Add a lasting setting: Automatic, Always or Never (KWin supports `TabletMode` auto, on, off) | 5 | Gap, add |
