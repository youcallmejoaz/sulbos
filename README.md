# SulbOS

SulbOS is a personal desktop operating system project. It aims to look and feel like current macOS on a laptop, turn into a tablet layout when a convertible PC is flipped, and update itself safely like a commercial operating system.

It is built on Fedora Atomic (image based, using bootc) with KDE Plasma 6 on Wayland. SulbOS is a design and behavior layer on top of Plasma. It is not a new kernel, desktop or compositor.

## Status

Phase 0 (hardware test) and Phase 1 (build pipeline and safety net). Nothing is ready to install yet. Every image is built and tested in CI before it is published to the `testing` tag; `stable` is set only by the owner.

## Principles

* It always boots. Every update can be undone in one click, and is undone automatically if it fails its health checks.
* Nothing updates or restarts by itself. Updates are offered, the owner decides.
* No telemetry. No secrets or personal data in this repository or in the image.
* No Apple fonts, logos, wallpapers, sounds or icons. Only open source macOS-style themes and original assets.

## Repository map

* `docs/SPEC.md`: the full specification.
* `docs/UPSTREAM_TEMPLATE_README.md`: the original Universal Blue template instructions, kept for Phase 1.
* `docs/PHASE0_GUIDE.md`: step by step guide for the hardware test.
* `tools/hw-audit.sh`: read-only hardware audit for a Fedora KDE live session.
* `tools/windows-apps.ps1`: read-only list of installed Windows apps.
* `PROGRESS.md`, `DECISIONS.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md`, `TEST_CHECKLIST.md`: project records.

## License

This repository started from the Universal Blue image template, which is under the Apache License 2.0 (see `LICENSE`). The owner can choose a different license for SulbOS's own files before the first release. Third-party components keep their own licenses.
