# Spec additions: the everyday Mac feel

Added 18 Dec 2026 at Joel's request, before Phase 4 starts. `docs/SPEC.md` stays unchanged (it is the master prompt). These additions extend it and are recorded in `DECISIONS.md` D-024 and D-025. Everything else in the spec still applies, including section 4 (hard rules), section 11 (performance) and section 15 (definition of done). Every app below must be restyled to the SulbOS look, get a themed squircle icon (7.7), and pass the section 12 gates before it ships.

Joel's words, in short: it must not only look like a Mac, it must feel like one in daily use. Widgets, notes, calendar, hot corners and the small handy tools all belong in it.

Rule for picking apps: prefer KDE's own Kirigami apps (they follow the system theme and fit Plasma), then well-maintained Flatpaks. Vet each candidate in its phase for license, maintenance and Plasma 6.8 support, and record the pick in `DECISIONS.md`. Candidates below are starting points, not final picks.

## A. Desktop conveniences (Phase 4, laptop mode)

| Mac feature | SulbOS plan |
|---|---|
| Hot Corners | KWin screen edges, with a "Hot Corners" page in System Settings shaped like the macOS one (four corners, a menu of actions: Overview, Apps grid, Show Desktop, Notification Center, Lock Screen, Start Screen Saver, Quick Note, Put Display to Sleep, none). Defaults like macOS: bottom right opens Quick Note, the others off. Modifier key option so corners do not fire by accident. Off in iPad mode, where edge swipes take over. |
| Desktop widgets | Plasma widgets restyled as glass cards that can sit on the desktop and in Notification Center: clock and world clock, calendar with today's events, weather, battery (laptop, phone, headphones), reminders, a sticky note, photos, system monitor. Edit mode like macOS: drag to place, sizes small, medium, large. Widgets fade behind windows when not in focus, as in macOS. |
| Quick Look | Press Space in Files to preview images, PDFs, videos, audio, text and Office files in a glass window, with arrow keys to move between files and an Open With button. Candidates: a community Dolphin Quick Look project, or our own small QML previewer built on Plasma's existing previewers. Promoted from "optional later" in the spec to required in Phase 4. |
| Quick Note | From the hot corner or a shortcut, opens a small Notes window on top, like macOS Quick Note. |
| Stacks on the desktop | Plasma's desktop folder view grouped by file type, as an option. |
| Text tools | System-wide spell check where Qt supports it, and a text replacement list (for example "omw" becomes "on my way") through the input method, if a reliable Wayland option exists. Otherwise record it in `KNOWN_ISSUES.md`. |
| Screenshots and screen recording | Already in spec 7.6. Add markup on the floating thumbnail (crop, draw, text), like macOS. |
| Clipboard history, emoji picker | Already in spec section 9. Move them to Phase 4 so they ship with the look. |

## B. Built-in apps (Phase 7, with the "Better than Mac" work)

| Mac app | SulbOS app (candidate) | Notes |
|---|---|---|
| Notes | Marknote (KDE) restyled as Notes | Folders, checklists, pictures, search, Quick Note. For notes shared with the phone, see section C. |
| Calendar | Merkuro Calendar (KDE) | Syncs with iCloud, Google and other CalDAV calendars. Feeds the calendar widget and Notification Center. |
| Contacts | Merkuro Contacts (KDE) | Syncs with iCloud and Google contacts. |
| Reminders | Merkuro tasks | Works with Google and other CalDAV task lists. iCloud Reminders cannot sync to any non-Apple app (see section C), so iPhone users get the iCloud Reminders web app instead. |
| Clock | KClock (KDE) | Alarms, timers, stopwatch, world clock. Alarms must wake the PC from sleep only if Joel turns that on. |
| Weather | KWeather (KDE) | Also feeds the weather widget. |
| Calculator | Kalk or KCalc (KDE) | Basic and scientific, like macOS. |
| Photos | A KDE photo library app (Koko or digiKam, decide in Phase 7) | Import from the phone over USB (section C). |
| Music | Elisa (KDE) | |
| Voice Memos | A maintained voice recorder (pick in Phase 7) | |
| Preview | Gwenview (images) and Okular (PDFs: annotate, fill forms, sign) | Already in spec section 10, presented as one "Preview" name where possible. |
| TextEdit | KWrite | |
| Activity Monitor | Plasma System Monitor | |
| Archive Utility | Ark | |
| Mail | A real (native) mail app: Merkuro Mail if it is mature by Phase 7, otherwise Thunderbird (Flatpak) restyled | Gmail and iCloud Mail accounts. Joel: nice to have. |
| Translate | A real (native) translate app: candidates Crow Translate (Qt) or Dialect, with offline language packs if a maintained option exists | Joel: must have. |
| Font Book, Image Capture | Plasma's font manager page; photo import from phones and cameras in Photos | Mac defaults that cost little. |
| Passwords | Brave's password manager and Brave Sync (Joel's current setup), plus KWallet for system secrets | |

Joel's rules for this list (18 Dec 2026): real apps, not web apps, for anything that matters; keep to what a Mac ships by default, no extra third-party extras.

Not planned: Maps (Joel uses his phone), Siri, Stage Manager (Overview and tiling cover it), FaceTime (use Google Meet or WhatsApp in Brave), Screen Time, and Apple's media apps (TV, Podcasts, Books, News, Stocks, Home).

## C. Phone link: iPhone and Android, equal priority (Phase 7)

Joel's rules: iPhone and Android are equally important. For iPhone, use only routes Apple allows: Apple's own apps and websites, standard features Apple supports with other computers (USB photo import, Personal Hotspot, Bluetooth), Apple-published accessory protocols, and apps from the App Store. Nothing that needs a jailbreak, and no tools that reverse-engineer Apple's private protocols or pretend to be an Apple device. Those can break with any iOS update and are not something Apple has agreed to.

One "Phone" page in Control Center and one Phone app (KDE Connect, restyled) for both kinds of phone.

### iPhone: what SulbOS will do

1. KDE Connect from the App Store: share the clipboard, send files and photos from the iPhone to the PC, use the phone as a touchpad or presentation remote, run shortcuts on the PC. Limit: iOS pauses the app in the background, so the app must be open for transfers.
2. Photos and videos over a USB cable: the iPhone asks "Trust this computer?", then the PC imports photos like from a camera into Photos and Files. This is the standard way Apple lets any computer import photos.
3. Personal Hotspot: the PC uses the iPhone's internet over Wi-Fi, Bluetooth or USB.
4. AirPods and other Bluetooth headphones: work as normal Bluetooth audio, with battery level shown in Control Center where the headphones report it.
5. iCloud Calendar and Contacts: two-way sync into Calendar and Contacts, using an app-specific password from Joel's Apple Account settings (Apple's supported method for non-Apple apps). Apple runs a pilot of a newer sign-in method for this; switch to it if it becomes available.
6. iCloud Mail: through iCloud's standard mail settings or the web app.
7. iCloud Drive, Photos, Notes, Reminders and Find My: Apple's own web apps at icloud.com, installed as Brave web apps with themed icons.
8. iPhone notifications on the PC: possible only through Apple's published notification protocol for accessories (ANCS, the one smartwatches use over Bluetooth). The known Linux client is no longer maintained. Phase 7 checks for a maintained client or builds a small one from Apple's published spec. Not promised until it is reliable.
9. Phone calls through the PC's speakers and microphone, using the standard Bluetooth hands-free profile that car kits use. Test in Phase 7. Not promised.

### iPhone: what Apple does not allow on non-Apple computers

AirDrop, Handoff, automatic Universal Clipboard, iMessage and texting from the PC, iPhone Mirroring, Sidecar, Continuity Camera, unlocking with an Apple Watch, automatic AirPods switching between devices, iCloud Passwords (Keychain) on Linux, and iCloud Reminders in any non-Apple app (Apple closed that in iOS 13). KDE Connect also cannot show iPhone notifications or texts, because iOS does not let apps read them.

Deliberately left out: projects that copy these features by imitating an Apple Watch or decoding Apple's private protocols, for example iMessage-over-Bluetooth tools. They are not Apple-approved and can stop working, or misbehave, after any iOS update.

### Android: what SulbOS will do

1. KDE Connect (Google Play or F-Droid): notifications on the PC with reply, send and read texts from the PC, files both ways, automatic clipboard sync, media control, find my phone, battery, phone as touchpad or keyboard, share links.
2. Screen mirroring and control of the phone from the PC with scrcpy, which uses Android's own developer connection (USB debugging, turned on by Joel).
3. Photos over a USB cable and Personal Hotspot (USB tethering, Wi-Fi, Bluetooth).
4. Google Calendar and Contacts in Calendar and Contacts, through Plasma's online accounts. Verify in Phase 7; if unreliable, use the web apps.
5. Bluetooth headphones as normal Bluetooth audio.

Not included: Google's Quick Share, which has no official Linux app.

## D. Tests

Each item above follows spec section 15 (definition of done), gets lines in `TEST_CHECKLIST.md`, and is checked on Joel's own phone or phones in Phase 7. Anything that does not work reliably is removed or marked as a limit in `KNOWN_ISSUES.md`, never shipped half working.
