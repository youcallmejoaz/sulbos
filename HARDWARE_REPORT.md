# Hardware report

Template, created 18 Dec 2026. Phase 0 replaces this file with the real results, written by `tools/hw-audit.sh` or by Claude Code in the live USB session, in this same format.

Machine: Dell Latitude 3390 2-in-1 (expected). Exact processor, memory and SSD are not known yet.

This report holds no serial numbers, MAC addresses, Wi-Fi names, IP addresses or personal files.

## Summary

PASS: 0. FAIL: 0. WORKAROUND: 0. UNKNOWN: 30.

Status meanings: PASS works. FAIL does not work. WORKAROUND works only with a fix or a different method. UNKNOWN not tested or not sure.

| # | Item | Status | Details |
|---|---|---|---|
| 1 | Software versions (Fedora, kernel, Plasma, KWin, Mesa) | UNKNOWN | Not run yet. |
| 2 | Model, BIOS version and firmware mode | UNKNOWN | Not run yet. |
| 3 | Secure Boot | UNKNOWN | Not run yet. |
| 4 | Processor | UNKNOWN | Not run yet. |
| 5 | Memory (RAM) and slots | UNKNOWN | Not run yet. |
| 6 | Graphics chip and driver | UNKNOWN | Not run yet. |
| 7 | Internal SSD visible (storage mode) | UNKNOWN | Not run yet. |
| 8 | Wi-Fi | UNKNOWN | Not run yet. |
| 9 | Bluetooth | UNKNOWN | Not run yet. |
| 10 | Speakers | UNKNOWN | Not run yet. |
| 11 | Headphones | UNKNOWN | Not run yet. |
| 12 | Microphone | UNKNOWN | Not run yet. |
| 13 | Webcam | UNKNOWN | Not run yet. |
| 14 | Touchscreen | UNKNOWN | Not run yet. |
| 15 | Pen | UNKNOWN | Not run yet. |
| 16 | Touchpad and gestures | UNKNOWN | Not run yet. |
| 17 | Screen brightness keys | UNKNOWN | Not run yet. |
| 18 | Volume and media keys | UNKNOWN | Not run yet. |
| 19 | Keyboard backlight | UNKNOWN | Not run yet. |
| 20 | Tablet-mode switch (hardware signal when flipped) | UNKNOWN | Not run yet. |
| 21 | Plasma tablet mode follows the flip | UNKNOWN | Not run yet. |
| 22 | Accelerometer (rotation sensor) | UNKNOWN | Not run yet. |
| 23 | Screen rotation in tablet mode | UNKNOWN | Not run yet. |
| 24 | Keyboard and touchpad ignored in tablet mode | UNKNOWN | Not run yet. |
| 25 | On-screen keyboard | UNKNOWN | Not run yet. |
| 26 | Battery (health and charge limit support) | UNKNOWN | Not run yet. |
| 27 | Fingerprint reader | UNKNOWN | Not run yet. |
| 28 | External display | UNKNOWN | Not run yet. |
| 29 | Sleep and wake | UNKNOWN | Not run yet. |
| 30 | Kernel and system errors | UNKNOWN | Not run yet. |

## Expected on this model (to prove, not to assume)

* Tablet-mode signal from the `intel-vbtn` driver ("Intel Virtual Switches"), which the kernel enables only when the firmware reports a Convertible chassis. On some machines the device appears only after the first flip.
* Accelerometer through `iio-sensor-proxy`. Plasma rotates the screen by itself only in tablet mode (its default).
* Storage mode: Dell's manual lists AHCI as the default, but many Latitudes shipped in RAID On mode. If the SSD is not visible, do not change the setting before Phase 3.
* Units vary: one reviewed unit had a SATA SSD, a Qualcomm QCA61x4 Wi-Fi and Bluetooth card, an infrared Windows Hello camera, a keyboard light, no fingerprint reader and no active pen support. Other units may have an Intel AC 7265 card.
