# Hardware report

Created by `tools/hw-audit.sh` version 1.0.0 (quick mode) on 2026-12-19 04:02 UTC, then completed by Claude Code with Joel's hands-on tests in the same session (rows 10 to 30). Rows 6 to 8 were rewritten by hand because of a script text bug (K-17).

Machine: Dell Inc. Latitude 3390 2-in-1, BIOS 1.35.1.

Tested from a live USB session. Nothing on the internal disk was changed.

This report holds no serial numbers, MAC addresses, Wi-Fi names, IP addresses or personal files.

## Summary

PASS: 26. FAIL: 1. WORKAROUND: 0. UNKNOWN: 3.

Status meanings: PASS works. FAIL does not work. WORKAROUND works only with a fix or a different method. UNKNOWN not tested or not sure.

| # | Item | Status | Details |
|---|---|---|---|
| 1 | Software versions (Fedora, kernel, Plasma, KWin, Mesa) | PASS | Fedora Linux 45 (KDE Plasma Desktop Edition); kernel 7.2.11-300.fc45.x86_64; Plasma 6.8.1; KWin 6.8.1; Mesa 26.2.3; wayland session, desktop KDE. |
| 2 | Model, BIOS version and firmware mode | PASS | Dell Inc. Latitude 3390 2-in-1 (SKU 0878); BIOS 1.35.1 dated 02/12/2025; chassis: Convertible; firmware mode: UEFI. |
| 3 | Secure Boot | PASS | SecureBoot disabled. Fedora works with Secure Boot on, so there is nothing to change. |
| 4 | Processor | PASS | Intel(R) Core(TM) i5-8250U CPU @ 1.60GHz; 4 cores, 8 threads. Virtualization: supported by the processor, enabled (/dev/kvm present). |
| 5 | Memory (RAM) and slots | PASS | 7.6 GB usable (8 GB installed, as Windows reports). Slot details were not read: sudo asks for a password in this live session. Recommended upgrade: 16 GB (2 x 8 GB DDR4 SO-DIMM), the biggest smoothness gain on this PC. |
| 6 | Graphics chip and driver | PASS | Intel UHD Graphics 620 (Kaby Lake-R GT2, 8086:5917), driver i915. Renderer: Mesa Intel UHD Graphics 620 (KBL GT2); OpenGL ES 3.2, Mesa 26.2.3. KWin compositing: OpenGL ES. |
| 7 | Internal SSD visible (storage mode) | PASS | SATA controller in AHCI mode (8086:9d03), driver ahci. Internal: sda, TEAM T2535T240G, 223.6 GB SATA SSD, visible. Nothing to change in the BIOS. (The automatic text said RAID mode; that was a script bug, see K-17. The raw lspci data shows AHCI.) |
| 8 | Wi-Fi | PASS | Qualcomm Atheros QCA6174 802.11ac (168c:003e), driver ath10k_pci. Connected, full internet. Radio not blocked. |
| 9 | Bluetooth | PASS | Adapter hci0, Qualcomm Atheros (0cf3:e007), powered. A 10 second scan found 7 devices nearby (names not recorded). Pairing a device was not tested (Joel skipped it). |
| 10 | Speakers | PASS | Joel heard a 6 second test beep and a test sound from the speakers (ALC3253 codec, Speaker output). A first, very short voice clip was not heard: probably the sound chip waking from power saving and cutting the start. Recheck on the installed system (K-18). |
| 11 | Headphones | UNKNOWN | Not tested: no wired headphones at hand. The headphone jack is detected ("HDA Intel PCH Headphone Mic"). |
| 12 | Microphone | PASS | Joel recorded 5 seconds and heard his voice back clearly. Built-in Audio Analog Stereo input. |
| 13 | Webcam | PASS | Joel saw a live, moving picture. Integrated_Webcam_HD (Realtek 0bda:5696). |
| 14 | Touchscreen | PASS | Joel opened and closed the menu with a finger; touch landed in the right place. ELAN Touchscreen (04f3:2494). |
| 15 | Pen | PASS | Joel does not use a pen with this laptop, and Linux sees no pen device. Nothing to support. |
| 16 | Touchpad and gestures | PASS | Joel confirmed pointer, tap to click, and the four finger swipe up and down to the Overview. DELL0878:00 06CB:7E7E Touchpad (Synaptics). |
| 17 | Screen brightness keys | PASS | Brightness keys moved intel_backlight down to 1 and back up to 7500 (of 7500). Steps looked large, likely key repeat. Brightness can go almost to black; SulbOS should set a sensible minimum (K-18). |
| 18 | Volume and media keys | PASS | Volume keys changed the volume (logged 18 to 99 percent and back to 50). Joel was not sure whether the on-screen volume indicator appeared; recheck on the installed system. |
| 19 | Keyboard backlight | PASS | Keyboard light key cycled dell::kbd_backlight through levels 0, 1 and 2. |
| 20 | Tablet-mode switch (hardware signal when flipped) | PASS | Switch device: Intel Virtual Switches (intel-vbtn), present from boot; chassis Convertible. Flipping changed KWin tablet mode to true after 10 seconds and back to false when Joel folded it back, which requires the hardware signal. Raw libinput events were not recorded (sudo needs a password). |
| 21 | Plasma tablet mode follows the flip | PASS | KWin tablet mode followed the flip both ways (false, true, false). |
| 22 | Accelerometer (rotation sensor) | PASS | iio-sensor-proxy reported all four positions: normal, left-up, bottom-up, right-up. Intel Sensor Hub driver (intel_ish_ipc). |
| 23 | Screen rotation in tablet mode | PASS | Screen turned for all four positions (KWin rotation none, 90, 180, 270), and Joel confirmed the text was upright each time. |
| 24 | Keyboard and touchpad ignored in tablet mode | FAIL | In tablet mode the built-in keyboard still typed letters. Touchpad not separately confirmed. Plan: SulbOS turns the built-in keyboard (and touchpad) off when tablet mode starts and on when it ends, through KWin's per-device Enabled setting (K-19). Phase 4 or 5. |
| 25 | On-screen keyboard | PASS | In tablet mode, tapping the search box in the menu brought up the on-screen keyboard (plasma-keyboard). |
| 26 | Battery (health and charge limit support) | PASS | BAT0: Full, 100 percent charged; health 105 percent of design; cycles 0; charge limit control: yes (current end limit 90 percent). Charge modes: Trickle Fast Standard [Adaptive] Custom. |
| 27 | Fingerprint reader | PASS | Linux sees no fingerprint reader (no USB fingerprint device, fprintd: no devices). Joel was not sure. Nothing to support. |
| 28 | External display | UNKNOWN | Not tested: no external screen at hand. HDMI/DP audio outputs are detected. |
| 29 | Sleep and wake | UNKNOWN | Sleep modes offered: s2idle [deep] (deep is used). Test after the report is saved. |
| 30 | Kernel and system errors | PASS | Reviewed by Claude: SGX/TDX not supported (normal for this processor), USB stick slow at first contact (then fine), Dell WMI firmware note (harmless), GPT notes on the Fedora USB stick (normal), and a Fedora 45 Plasma ordering cycle with kde-baloo (packaging slip, watch on SulbOS). No error after the hardware tests. |

## Plans for FAIL and UNKNOWN

* 24 FAIL, keyboard active in tablet mode: SulbOS component that disables the built-in keyboard and touchpad while KWin reports tablet mode (K-19).
* 11 Headphones, 28 External display: test when Joel has headphones or a screen and cable; also part of TEST_CHECKLIST.md on the installed system.
* 29 Sleep and wake: tested after this report was saved (see below if done).

## Raw details

All raw files are in the `sulbos-hw-audit` folder next to this report.

<details><summary>Versions</summary>

```text
OS: Fedora Linux 45 (KDE Plasma Desktop Edition)
Kernel: 7.2.11-300.fc45.x86_64
Plasma: 6.8.1
KWin: 6.8.1
Mesa: 26.2.3
wayland session, desktop KDE
Live session: 1
```

</details>

<details><summary>Model and firmware</summary>

```text
Vendor: Dell Inc.
Product: Latitude 3390 2-in-1
SKU: 0878
BIOS: 1.35.1 (02/12/2025)
Chassis type: 31 (Convertible)
Firmware mode: UEFI
```

</details>

<details><summary>PCI devices (lspci -nnk)</summary>

```text
00:00.0 Host bridge [0600]: Intel Corporation Xeon E3-1200 v6/7th Gen Core Processor Host Bridge/DRAM Registers [8086:5914] (rev 08)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: skl_uncore
00:02.0 VGA compatible controller [0300]: Intel Corporation Kaby Lake-R GT2 [UHD Graphics 620] [8086:5917] (rev 07)
	DeviceName:  Onboard IGD
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: i915
	Kernel modules: i915
00:04.0 Signal processing controller [1180]: Intel Corporation Xeon E3-1200 v5/E3-1500 v5/6th Gen Core Processor Thermal Subsystem [8086:1903] (rev 08)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: proc_thermal
	Kernel modules: processor_thermal_device_pci_legacy
00:13.0 Non-VGA unclassified device [0000]: Intel Corporation Sunrise Point-LP Integrated Sensor Hub [8086:9d35] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: intel_ish_ipc
	Kernel modules: intel_ish_ipc
00:14.0 USB controller [0c03]: Intel Corporation Sunrise Point-LP USB 3.0 xHCI Controller [8086:9d2f] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: xhci_hcd
	Kernel modules: xhci_pci
00:14.2 Signal processing controller [1180]: Intel Corporation Sunrise Point-LP Thermal subsystem [8086:9d31] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: intel_pch_thermal
	Kernel modules: intel_pch_thermal
00:15.0 Signal processing controller [1180]: Intel Corporation Sunrise Point-LP Serial IO I2C Controller #0 [8086:9d60] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: intel-lpss
	Kernel modules: intel_lpss_pci
00:16.0 Communication controller [0780]: Intel Corporation Sunrise Point-LP CSME HECI #1 [8086:9d3a] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: mei_me
	Kernel modules: mei_me
00:17.0 SATA controller [0106]: Intel Corporation Sunrise Point-LP SATA Controller [AHCI mode] [8086:9d03] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: ahci
	Kernel modules: ahci
00:1c.0 PCI bridge [0604]: Intel Corporation Sunrise Point-LP PCI Express Root Port #6 [8086:9d15] (rev f1)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: pcieport
	Kernel modules: shpchp
00:1f.0 ISA bridge [0601]: Intel Corporation Sunrise Point LPC/eSPI Controller [8086:9d4e] (rev 21)
	Subsystem: Dell Device [1028:0878]
00:1f.2 Memory controller [0580]: Intel Corporation Sunrise Point-LP PMC [8086:9d21] (rev 21)
	Subsystem: Dell Device [1028:0878]
00:1f.3 Audio device [0403]: Intel Corporation Sunrise Point-LP HD Audio [8086:9d71] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: snd_hda_intel
	Kernel modules: snd_soc_avs, snd_sof_pci_intel_skl, snd_hda_intel
00:1f.4 SMBus [0c05]: Intel Corporation Sunrise Point-LP SMBus [8086:9d23] (rev 21)
	Subsystem: Dell Device [1028:0878]
	Kernel driver in use: i801_smbus
	Kernel modules: i2c_i801
01:00.0 Network controller [0280]: Qualcomm Atheros QCA6174 802.11ac Wireless Network Adapter [168c:003e] (rev 32)
	Subsystem: Dell Device [1028:0310]
	Kernel driver in use: ath10k_pci
	Kernel modules: ath10k_pci
```

</details>

<details><summary>USB devices (lsusb)</summary>

```text
Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 001 Device 002: ID abcd:1234 LogiLink UDisk flash drive
Bus 001 Device 003: ID 0bda:5696 Realtek Semiconductor Corp. Integrated_Webcam_HD
Bus 001 Device 004: ID 0cf3:e007 Qualcomm Atheros Communications 
Bus 001 Device 005: ID 04f3:2494 Elan Microelectronics Corp. Touchscreen
Bus 002 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
```

</details>

<details><summary>Disks (lsblk)</summary>

```text
NAME   TYPE TRAN RM HOTPLUG   SIZE FSTYPE  MODEL
sda    disk sata  0       0 223.6G         TEAM T2535T240G
├─sda1 part       0       0   100M vfat    
├─sda2 part       0       0    16M         
├─sda3 part       0       0 222.6G ntfs    
└─sda4 part       0       0   911M ntfs    
sdb    disk usb   1       1  14.6G iso9660 UDisk
├─sdb1 part       1       1   3.3G iso9660 
└─sdb2 part       1       1    30M vfat    
zram0  disk       0       0   7.6G swap    
```

</details>

<details><summary>Input devices by type</summary>

```text
switch|Lid Switch
other|Power Button
other|ELAN Touchscreen UNKNOWN
other|ELAN Touchscreen UNKNOWN
other|Intel Virtual Buttons
switch|Intel Virtual Switches
other|Intel HID events
other|PC Speaker
other|Dell WMI hotkeys
switch|HDA Intel PCH Headphone Mic
switch|HDA Intel PCH HDMI/DP,pcm=3
switch|HDA Intel PCH HDMI/DP,pcm=7
other|Sleep Button
switch|HDA Intel PCH HDMI/DP,pcm=8
other|Power Button
keyboard|AT Translated Set 2 keyboard
touchpad|SynPS/2 Synaptics TouchPad
mouse|DELL0878:00 06CB:7E7E Mouse
touchpad|DELL0878:00 06CB:7E7E Touchpad
other|Video Bus
touchscreen|ELAN Touchscreen
```

</details>

<details><summary>Tablet-mode signal</summary>

```text
Switch devices with SW_TABLET_MODE: Intel Virtual Switches
Chassis type: 31
intel_vbtn loaded: yes
intel_hid loaded: yes
Accelerometer ACPI ids: none
KWin tabletModeAvailable: true
KWin tabletMode: false
```

</details>

<details><summary>Accelerometer</summary>

```text
HasAccelerometer: true
IIO devices: gyro_3d dev_rotation geomagnetic_orientation relative_orientation accel_3d incli_3d gravity magn_3d 
Intel sensor hub driver: yes
```

</details>

<details><summary>Graphics as seen by KWin</summary>

```text
what OpenGL driver and which effects are running.
compositingMode: 1
Compositing
Compositing is active
Compositing Type: OpenGL ES
OpenGL renderer string: Mesa Intel(R) UHD Graphics 620 (KBL GT2)
OpenGL version string: OpenGL ES 3.2 Mesa 26.2.3
OpenGL platform interface: EGL
OpenGL shading language version string: OpenGL ES GLSL ES 3.20
Driver: Intel
GPU class: Kaby Lake
```

</details>

<details><summary>Sound devices (wpctl status)</summary>

```text
PipeWire 'pipewire-0' [1.6.9, liveuser@localhost-live, cookie:<hidden>]
 └─ Clients:
        33. uresourced                          [1.6.9, liveuser@localhost-live, pid:2478]
        34. WirePlumber                         [1.6.9, liveuser@localhost-live, pid:2495]
        43. WirePlumber [client]                [1.6.9, liveuser@localhost-live, pid:2495]
        69. kwin_wayland                        [1.6.9, liveuser@localhost-live, pid:2485]
        70. pipewire                            [1.6.9, liveuser@localhost-live, pid:2735]
        71. libcanberra                         [1.6.9, liveuser@localhost-live, pid:2491]
        72. xdg-desktop-portal-kde              [1.6.9, liveuser@localhost-live, pid:2992]
        73.                                     [1.6.9, liveuser@localhost-live, pid:2491]
        74. xdg-desktop-portal                  [1.6.9, liveuser@localhost-live, pid:2879]
        75.                                     [1.6.9, liveuser@localhost-live, pid:2625]
        77.                                     [1.6.9, liveuser@localhost-live, pid:2513]
        80. plasmashell                         [1.6.9, liveuser@localhost-live, pid:2513]
        81. libcanberra                         [1.6.9, liveuser@localhost-live, pid:2513]
        84. Firefox                             [1.6.9, liveuser@localhost-live, pid:3545]
        85. speech-dispatcher-dummy             [1.6.9, liveuser@localhost-live, pid:4934]
        92. wpctl                               [1.6.9, liveuser@localhost-live, pid:5931]

Audio
 ├─ Devices:
 │      44. Built-in Audio                      [alsa]
 │  
 ├─ Sinks:
 │  *   51. Built-in Audio Analog Stereo        [vol: 0.40]
 │  
 ├─ Sources:
 │  *   52. Built-in Audio Analog Stereo        [vol: 1.00]
 │  
 ├─ Filters:
 │  
 └─ Streams:
        87. speech-dispatcher-dummy                                     
             86. output_FR       > ALC3253 Analog:playback_FR	[init]
             89. output_FL       > ALC3253 Analog:playback_FL	[init]

Video
 ├─ Devices:
 │      53. Integrated_Webcam_HD                [v4l2]
 │      54. Integrated_Webcam_HD                [v4l2]
 │      55. Integrated_Webcam_HD                [v4l2]
 │      56. Integrated_Webcam_HD                [v4l2]
 │      57. Integrated_Webcam_HD: Integrate     [libcamera]
 │      58. Integrated_Webcam_HD: Integrate     [libcamera]
 │  
 ├─ Sinks:
 │  
 ├─ Sources:
 │  *   65. Integrated_Webcam_HD (V4L2)        
 │      67. Integrated_Webcam_HD (V4L2)        
 │  
 ├─ Filters:
 │  
 └─ Streams:

Settings
 └─ Default Configured Devices:
```

</details>

<details><summary>Cameras</summary>

```text
video0|Integrated_Webcam_HD: Integrate
video1|Integrated_Webcam_HD: Integrate
video2|Integrated_Webcam_HD: Integrate
video3|Integrated_Webcam_HD: Integrate
```

</details>

<details><summary>Battery</summary>

```text
Battery: BAT0
Status: Full
Charge: 100%
Health: 105%
Cycles: 0
Technology: Li-ion
Model: DELL CYMGM68
Charge limit: yes (current end limit 90 percent)
Charge types: Trickle Fast Standard [Adaptive] Custom
```

</details>

<details><summary>Fingerprint</summary>

```text
USB candidates: none
fprintd: No devices available
```

</details>

<details><summary>Kernel warnings (last 40 lines)</summary>

```text
[    1.728404] fedora kernel: x86/cpu: SGX disabled or unsupported by BIOS.
[    1.728929] fedora kernel: MDS CPU bug present and SMT on, data leak possible. See https://www.kernel.org/doc/html/latest/admin-guide/hw-vuln/mds.html for more details.
[    1.728941] fedora kernel: MMIO Stale Data CPU bug present and SMT on, data leak possible. See https://www.kernel.org/doc/html/latest/admin-guide/hw-vuln/processor_mmio_stale_data.html for more details.
[    1.728951] fedora kernel: VMSCAPE: SMT on, STIBP is required for full protection. See https://www.kernel.org/doc/html/latest/admin-guide/hw-vuln/vmscape.html for more details.
[    1.729240] fedora kernel: virt/tdx: TDX not supported by the host platform
[    1.756322] fedora kernel: i8042: Warning: Keylock active
[    1.757640] fedora kernel: ENERGY_PERF_BIAS: Set to 'normal', was 'performance'
[    1.761160] fedora (gene[180]: '/usr/lib/systemd/system-generators/dracut-crypt-generator' failed with exit status 2.
[    2.851033] fedora kernel: wmi_bus wmi_bus-PNP0C14:00: [Firmware Bug]: WQBC data block query control method not found
[    5.842168] fedora kernel: usb 1-1: device descriptor read/64, error -110
[    8.666345] fedora kernel: sd 1:0:0:0: [sdb] No Caching mode page found
[    8.667272] fedora kernel: sd 1:0:0:0: [sdb] Assuming drive cache: write through
[    8.699060] fedora kernel: GPT:Primary header thinks Alt. header is not at the end of the disk.
[    8.699108] fedora kernel: GPT:6921099 != 30719999
[    8.699132] fedora kernel: GPT:Alternate GPT header not at the end of the disk.
[    8.699145] fedora kernel: GPT:6921099 != 30719999
[    8.699156] fedora kernel: GPT: Use GNU Parted to correct GPT errors.
[  155.084178] fedora systemd[1]: Unit /usr/lib/systemd/system/qemu-guest-agent.service is added as a dependency to a non-existent unit dev-virtio\x2dports-org.qemu.guest_agent.0.device.
[  157.747020] fedora kernel: Bluetooth: hci0: HCI Enhanced Setup Synchronous Connection command is advertised, but not supported.
```

</details>

<details><summary>System errors (first 60 lines)</summary>

```text
[    1.728404] fedora kernel: x86/cpu: SGX disabled or unsupported by BIOS.
[    1.729240] fedora kernel: virt/tdx: TDX not supported by the host platform
[    1.761160] fedora (gene[180]: '/usr/lib/systemd/system-generators/dracut-crypt-generator' failed with exit status 2.
[    5.842168] fedora kernel: usb 1-1: device descriptor read/64, error -110
[  139.157459] fedora stratis-setup-generator[933]: stratis.rootfs.pool_uuid kernel command line parameter not found; disabling generator
[  139.169749] fedora (gene[928]: '/usr/lib/systemd/system-generators/dracut-crypt-generator' failed with exit status 2.
[  153.746464] fedora stratis-setup-generator[1131]: stratis.rootfs.pool_uuid kernel command line parameter not found; disabling generator
[  153.746464] fedora stratis-clevis-setup-generator[1130]: stratis.rootfs.pool_uuid kernel command line parameter not found; disabling generator
[  161.035679] localhost-live alsactl[1553]: /usr/sbin/alsactl: load_state:1745: Cannot open /var/lib/alsa/asound.state for reading: No such file or directory
[  175.216532] localhost-live systemd[2407]: plasma-workspace.target: Found ordering cycle: kde-baloo.service/start after graphical-session.target/start after plasma-workspace.target/start - after kde-baloo.service
[  746.436422] localhost-live sudo[5661]: liveuser : a password is required ; PWD=/home/liveuser/Downloads/sulbos-main ; USER=root ; COMMAND=/usr/sbin/true
```

</details>

