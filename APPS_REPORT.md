# Apps report

Created 18 Dec 2026; Windows list mapped 19 Dec 2026 from Joel's `windows-apps.csv` (101 entries, kept private, not committed). Every work app Joel needs, matched to a SulbOS plan. Personal apps with no bearing on his work are left out of this public file.

How it gets filled in:

1. Joel runs `tools/windows-apps.ps1` on Windows. It saves `windows-apps.csv` on his Desktop. He shares that file with Claude privately. The raw list is never committed (the repo is public).
2. Claude adds every work-relevant app from that list to the table below.
3. Each row is checked in Phase 0 where possible (most web apps can be tried in the live USB session's browser), or in a later phase as noted.

Status words: PASS, FAIL, WORKAROUND, UNKNOWN, plus "To verify in Phase 0" until checked.

## Known requirements (spec section 10)

| # | Need | SulbOS plan | How it is installed | Status | Notes |
|---|---|---|---|---|---|
| 1 | Brave, the main browser | Official Brave RPM built into the image (provisional, `DECISIONS.md` D-010). Flathub build as fallback. | In the image | To verify in Phase 0 | Check: Intel video decoding, extensions, password manager, installing sites as apps, update speed. Full test in Phase 1 (VM) and Phase 3 (real PC). |
| 2 | Brave Sync (bookmarks, passwords, extensions from Windows) | Join the same Sync chain from SulbOS Brave | Built into Brave | To verify in Phase 0 | Before Phase 3, make sure Sync is set up on Windows and the sync code is saved. |
| 3 | Claude (chat, Projects, Cowork) | claude.ai as a Brave web app with its own window, dock icon and themed icon. Cowork on the web runs in the cloud. | Brave web app | To verify in Phase 0 | Cowork with local files needs the desktop app, which has no Fedora version (`KNOWN_ISSUES.md` K-03). |
| 4 | Claude Code (terminal) | Anthropic's native installer in Joel's home folder; it updates itself | `curl -fsSL https://claude.ai/install.sh \| bash` | To verify in Phase 0 | Installing it in the live USB session is itself the Phase 0 test. |
| 5 | Claude desktop app | Not available for Fedora. Optional Phase 7 experiment: Anthropic's Ubuntu build in an Ubuntu Distrobox, unsupported, kept only if reliable. | Distrobox (optional) | To verify in Phase 0 | Phase 0 only confirms the web app and Claude Code cover daily work. |
| 6 | Upwork website and messages | Brave web app | Brave web app | To verify in Phase 0 | |
| 7 | Upwork time tracker (hourly contracts) | Recommended: keep Windows on a dual boot for tracked work. Option: separate X11 work session. Option: fixed price or manual time (no Hourly Protection). | Windows (dual boot) | To verify in Phase 0 | Upwork says its Linux tracker cannot take screenshots on Wayland. Decision needed from Joel (`DECISIONS.md` D-009). Never use tricks that fool the tracker. |
| 8 | Google Workspace (Gmail, Drive, Docs, Sheets, Calendar) | Brave web apps with themed icons | Brave web apps | To verify in Phase 0 | |
| 9 | Google Meet video calls | Meet in Brave; screen sharing through the desktop portal | Brave | To verify in Phase 0 | Test camera, microphone and screen sharing. |
| 10 | WhatsApp | web.whatsapp.com as a Brave web app | Brave web app | To verify in Phase 0 | Check which call features WhatsApp Web offers. Phone notifications can also come through KDE Connect (Android). |
| 11 | LinkedIn | Brave web app | Brave web app | To verify in Phase 0 | |
| 12 | Developer tools: git, GitHub CLI, Node LTS | git from the image; GitHub CLI and Node LTS (through a version manager) in user space with Homebrew or a Distrobox | User space | To verify in Phase 0 | Nothing developer-only goes into the OS image. |
| 13 | Code editor (if wanted) | An editor from Flathub, or one inside a Distrobox for full tool access | Flathub or Distrobox | To verify in Phase 0 | Which editor does Joel use on Windows? |
| 14 | Terminal | Konsole, restyled and named Terminal | In the image | To verify in Phase 0 | |
| 15 | Office files (.docx, .xlsx) | LibreOffice from Flathub; Google Docs and Sheets in Brave | Flathub | To verify in Phase 0 | |
| 16 | Screen recording for YouTube build videos | Spectacle for quick clips; OBS Studio from Flathub for full recordings; Do Not Disturb turns on while recording | In the image and Flathub | To verify in Phase 0 | |
| 17 | Zoom (if needed) | Zoom from Flathub | Flathub | To verify in Phase 0 | |
| 18 | Video player | A video player from Flathub | Flathub | To verify in Phase 0 | |
| 19 | Image viewer | Gwenview, presented as Preview | In the image | To verify in Phase 0 | |
| 20 | PDFs | Okular | In the image | To verify in Phase 0 | |

## Other apps likely in Joel's work (confirm from the Windows list)

These are not in the spec list, but fit the kind of work Joel does. Each one is checked against `windows-apps.csv`.

| # | Need | SulbOS plan | Status | Notes |
|---|---|---|---|---|
| 21 | Video editing (YouTube videos, AI video work) | Depends on the editor he uses. Web editors work in Brave. Kdenlive is on Flathub. | To verify in Phase 0 | Some Windows video editors have no Linux version. Name the editor first. |
| 22 | Design and graphics tools (for example Canva, Figma) | Web apps in Brave | To verify in Phase 0 | |
| 23 | AI image and video generation tools | Web apps in Brave | To verify in Phase 0 | Check upload and download of large files. |
| 24 | Web app builders, hosting and payment dashboards used for client work | Web apps in Brave | To verify in Phase 0 | |
| 25 | Freelance platforms besides Upwork (for example Fiverr) | Web apps in Brave | To verify in Phase 0 | |
| 26 | Phone link (Android, iPhone) | KDE Connect, presented like Continuity. Full features with Android, fewer with iPhone. | To verify in Phase 0 | |
| 27 | Printer (if any) | Plasma printing (CUPS) | To verify in Phase 0 | Printer model needed. |
| 28 | Cloud storage sync on Windows (for example OneDrive or Google Drive for desktop) | Depends on the service | To verify in Phase 0 | Needs the Windows list. |
| 29 | Macify (Joel's own Windows app) | Stays on the Windows side if Windows is kept on a dual boot | Not needed on SulbOS | Its behaviors are mapped in `docs/FEATURE_PARITY.md`. |

## Apps from the Windows list

Mapped 19 Dec 2026. "Windows side" means the app stays on the Windows half of the dual boot (D-009). Status words as above; "To check" means it is checked on the installed Dell (Phase 3) or in a VM first.

### Work-critical

| Windows app | Used for | SulbOS plan | Status |
|---|---|---|---|
| Brave | Main browser | Built into the image (D-010), with Brave Sync from Windows | PASS in CI VM; Dell in Phase 3 |
| Upwork desktop app | Messages and the hourly time tracker | Messages: Upwork in Brave. Tracked hourly work: Windows side (D-009) | WORKAROUND (dual boot) |
| Claude (Store app) | Chat, Projects, Cowork | claude.ai as a Brave web app, plus Claude Code in the terminal (D-001) | WORKAROUND (no Fedora desktop app, K-03) |
| Git, GitHub CLI, Node.js | Development | Homebrew in the home folder (git is in the image) | To check |
| Microsoft Office Professional Plus 2024 | Word, Excel, PowerPoint files | LibreOffice (Flathub) and Office on the web in Brave; the full Office stays on the Windows side | WORKAROUND |
| Outlook, Microsoft Teams | Mail and calls | Outlook and Teams on the web as Brave web apps | To check (camera, microphone, screen sharing) |
| OneDrive | File sync | OneDrive on the web in Brave first; a sync client is a Phase 7 question | WORKAROUND |
| WhatsApp | Messages | WhatsApp Web as a Brave web app | To check (calls) |
| CapCut | Video editing | CapCut's web editor in Brave; Kdenlive (Flathub) for local editing; the desktop CapCut stays on the Windows side | WORKAROUND, ask Joel which features he relies on |
| Clipchamp | Video editing | Clipchamp on the web in Brave | To check |
| KlingAI, Gemini, Copilot, Grok | AI video and chat tools | Their websites as Brave web apps | To check (large uploads and downloads) |
| Fathom | Meeting notes | Fathom's web app; its desktop recorder has no Linux version | WORKAROUND, ask Joel how he uses it |
| Iriun Webcam | Phone as a webcam | Iriun's Linux version, or the phone link (Phase 7) | To check |
| Spotify, YouTube Music | Music while working | Spotify from Flathub; YouTube Music as a Brave web app | To check |
| FreeShow | Church presentations | FreeShow's own Linux build | To check |
| Microsoft Power Automate Desktop | Desktop automation | Windows only; Joel builds automations with Claude Code instead | Windows side |

### Built into SulbOS (Mac-style equivalents)

| Windows app | SulbOS equivalent |
|---|---|
| QuickLook | Quick Look built into Files (spec 9, Phase 7) |
| Photos, Paint, Snipping Tool | Preview (Gwenview), Screenshot (Spectacle) |
| Notepad, Sticky Notes, To Do | Text Editor; Notes and Reminders (Phase 7) |
| Calculator, Camera, Sound Recorder, Alarms | KDE equivalents restyled (Phase 7) |
| Windows Terminal | Terminal (Konsole) |
| Phone Link, Samsung phone apps (Flow, Continuity, Second Screen, Notes) | SulbOS phone link for Android and iPhone (Phase 7). Samsung Notes has no Linux version |
| FxSound | Easy Effects from Flathub (sound enhancer) |
| HWiNFO, Core Temp | System Monitor, and About This PC diagnostics |
| Windows Security and third-party antivirus | Not needed in the same way: image-based system, signed updates, Flathub sandboxing |
| Fedora Media Writer | Flathub |

Drivers, codecs, runtimes, Store helpers, games and personal media apps in the list need nothing from SulbOS (codecs are in the image; streaming sites play in Brave).

### Questions for Joel before Phase 3

1. CapCut: which features do you need that the web editor may lack?
2. Fathom: do you use its desktop recorder, or the bot that joins meetings?
