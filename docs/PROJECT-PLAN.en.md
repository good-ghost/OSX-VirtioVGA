# VirtioVGA Project Plan

English | [한국어](PROJECT-PLAN.md)

| Item      | Content                                           |
| --------- | ------------------------------------------------- |
| Baseline document | [REQUIREMENT.md](REQUIREMENT.en.md) v1.5 (2026-11-30) |
| Written   | 2026-11-23                                        |

## 1. Overview

Build a 2D framebuffer kext that drives the QEMU `virtio-vga` (`1af4:1050`) device in an OSX-KVM guest (macOS 15.8.3, x86_64). Currently the generic `IONDRVFramebuffer` uses a single 1280×800 mode and reports VRAM as "3 MB". This driver solves resolution selection (up to 2560×1600, including HiDPI) and the VRAM display (128 MiB).

Metal acceleration, the Sequoia wallpaper, and transparency effects are out of scope (REQUIREMENT §2.5.2, Q-12). Venus/Vulkan proceeds in P7 and P8 as an optional feature (REQUIREMENT v1.5 §5.9, [design](VENUS-DESIGN.en.md)).

## 2. Schedule

No deadline or overall duration constraint was given. Only man-day estimates for a single developer are listed. Kernel debugging makes up a large share of the work, so the actual effort may be longer.

| Phase | Name                 | WIs   | Man-day | Cumulative | Milestone                                  |
| ----- | -------------------- | ----- | ------- | ----- | ------------------------------------------ |
| P0    | Development environment | 8  | 8.0     | 8.0   |                                            |
| P1    | virtio transport layer | 7   | 10.0    | 18.0  |                                            |
| P2    | 2D single-mode output | 10   | 12.5    | 30.5  | **M1**: the driver outputs the screen through virtio-gpu |
| P3    | Modes and VRAM       | 9     | 11.5    | 42.0  | **M2**: resolution selection + VRAM display (core goal) |
| P4    | Cursor, power, optimization | 5 | 7.0  | 49.0  |                                            |
| P5    | Stabilization and documentation | 10 | 9.5 | 58.5 | **M3**: stable version (passes AC-01~09) |
| P6    | Extensions (optional, Could) | 2 | 4.5 | 63.0  |                                            |
| P7    | Venus kernel transport (optional) | 10 | 19.0 | 82.0 | **M4**: kernel transport complete (AC-10 to 12) |
| P8    | Guest Vulkan (optional) | 4  | 13.0    | 95.0  | **M5**: guest Vulkan (AC-13)               |
| P9    | 0.9.4: 2D improvements and macOS 13, 14, 26 (from OSX-VirtioMETAL) | 5 | 5.0 | 100.0 | **0.9.4** release (with binaries) |
| Total |                      | 70    | 100.0   |       |                                            |

## 3. Working rules

- When a WI is finished: build and unit tests pass → mark `[X]` in the checklist and status table → commit. Detailed rules are in [CLAUDE.md (Korean)](../CLAUDE.md).
- Every step that installs the kext in the VM and boots it requires user confirmation each time. Before installing, check the rollback path (WI-0.003).
- WI IDs are not changed or reused. Inserted work uses a derived ID such as `WI-2.004b`.

## 4. Work Items by Phase

### P0. Development environment

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-0.001  | Decide build system and build an empty kext         | 1.5     |
| [X]    | WI-0.002  | Confirm minimal kext loading via OpenCore injection | 1       |
| [X]    | WI-0.003  | Rollback procedure and disabling boot-arg           | 1       |
| [X]    | WI-0.004  | KDK/QEMU gdbstub debugging and panic log collection procedure | 1.5 |
| [X]    | WI-0.005  | Logging macros and log levels                       | 0.5     |
| [X]    | WI-0.006  | User-space unit test harness                        | 1       |
| [X]    | WI-0.007  | Comparison mode for the environment collection script | 0.5   |
| [X]    | WI-0.008  | virtio / virtio-gpu constant and struct headers     | 1       |

- WI-0.001
  - [X] Recorded the result of checking whether Xcode 26.3 has a kext template
  - [X] A single run of `scripts/build.sh` produces `build/VirtioVGA.kext` (exit code 0)
  - [X] `OSBundleLibraries` in `Info.plist` has the IOGraphicsFamily and IOPCIFamily dependencies
  - [X] The `kmutil libraries -p build/VirtioVGA.kext` check finishes without errors
  - [X] The build command section of CLAUDE.md is filled in
- WI-0.002
  - [X] Documented the config.plist entry that injects, via OC `Kernel > Add`, a minimal kext that only logs without matching
  - [X] After reboot, this kext appears in `kmutil showloaded`
  - [X] One start log line is left in the boot log — confirmed through the IORegistry `VVLog` instead of the unified log (WI-0.005 decision)
  - [X] SIP state is the same as before the change (`csrutil status`)
- WI-0.003
  - [X] `docs/INSTALL.md` has the procedure to disable the OC entry (`Enabled=false`) and to restore a host snapshot
  - [X] With boot-arg `-vvideooff`, `probe()` returns `nullptr`
  - [X] Booted with the boot-arg and confirmed that `IONDRVFramebuffer` stays
- WI-0.004
  - [X] Recorded the result of installing the KDK for 24H241 (or the closest build) (exactly 24H241, UUID matches)
  - [X] Wrote in `docs/DEBUGGING.md` the procedure to attach lldb to the QEMU gdbstub and set breakpoints on kext symbols — connection, kext symbols, and memory reads confirmed; breakpoint hits to be confirmed in P1, when an execution path exists. Kernel symbols are not possible because lldb 19 crashes
  - [X] Wrote down the panic report location and collection commands (`scripts/panic-summary.py`, dSYM UUID archiving)
- WI-0.005
  - [X] Log macros exist for three levels: error/info/debug
  - [X] The level can be changed by a boot-arg or an Info.plist value, and the change was confirmed in the log
- WI-0.006
  - [X] In `tests/`, `scripts/test.sh` builds and runs kernel-independent code in user space
  - [X] One example test passes, and when made to fail on purpose the exit code is non-zero
- WI-0.007
  - [X] `collect-env.sh` also collects this driver's IORegistry properties
  - [X] There is a way (script or procedure) to compare two collection results
- WI-0.008
  - [X] The virtio common, PCI capability, split virtqueue, and virtio-gpu command/response structs are in headers
  - [X] Each constant has a comment with the specification section number
  - [X] Struct sizes are verified with `static_assert` and the unit tests pass

### P1. virtio transport layer

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-1.001  | Investigate coexistence with AppleVirtIOPCITransport | 1.5    |
| [X]    | WI-1.002  | PCI capability parsing and BAR mapping              | 1.5     |
| [X]    | WI-1.003  | Device initialization and feature negotiation       | 1       |
| [X]    | WI-1.004  | split virtqueue                                     | 2       |
| [X]    | WI-1.005  | MSI-X/INTx interrupts and polling mode              | 2       |
| [X]    | WI-1.006  | Device reset handling and transport class separation | 1      |
| [X]    | WI-1.007  | Transport layer integration check (GET_DISPLAY_INFO round trip) | 1 |

- WI-1.001
  - [X] Recorded the result of investigating whether the Apple transport driver touches the device status register (initialization/reset) (status=ACK only, queues/MSI-X/features not set)
  - [X] Chose one coexistence method (leave as is / adjust matching / claim first) with rationale — A (coexist). Pushing it out by score failed because of load timing (measured). Alternative C (split the kext) recorded
  - [X] Confirmed that the decision fits REQ-003 — booted with all three services attached at the same time, screen normal. Whether the state holds after our initialization is checked in WI-1.003
- WI-1.002
  - [X] Finds all vendor capabilities (`cfg_type` 1~5) and logs BAR, offset, and length (`VVVirtioCaps`, `VVLog`)
  - [X] Unit tests that reject a capability whose range exceeds the BAR size pass (`VirtioPciLayoutTests`, `PciCapWalkTests`)
  - [X] Recorded the values found on the real device in the measurement table (matches the WI-1.001 measurements and the 0.0.9 transport layer results)
- WI-1.003
  - [X] Proceeds in the order reset → ACKNOWLEDGE → DRIVER → feature → FEATURES_OK re-check → DRIVER_OK — confirmed on the real machine up to FEATURES_OK (status 0x0B). DRIVER_OK is written after queue setup (WI-1.004), per §3.1.1
  - [X] Fails if `VIRTIO_F_VERSION_1` is absent — confirmed by unit test (the real device offers VERSION_1, so this cannot be tested on the real machine)
  - [X] Does not negotiate 3D/blob features (`VIRGL`, `RESOURCE_BLOB`, `CONTEXT_INIT`) — deny list with static_assert, unit tests
  - [X] Leaves the features offered by the device and the negotiated features in the log and IORegistry (`VVDeviceFeatures`, `VVDriverFeatures`)
- WI-1.004
  - [X] Allocates the descriptor table and the avail/used rings in DMA-capable memory and sets their addresses on the device (`VVDmaBuffer` physically contiguous single segment, `setupQueue`, both queues enabled=1)
  - [X] Ring logic unit tests including index wrap-around pass (`SplitRingTests`, 70000 round trips)
  - [X] Sets the queue size to at most the value reported by the device (`chooseQueueSize`, device max 1024 → controlq 64, cursorq 16)
- WI-1.005
  - [X] Assigns 3 MSI-X vectors (config, controlq, cursorq) and receives interrupts — macOS gives this device only 1 MSI-X source, so implemented with vector 0 shared. The completion of the first WI-1.007 command was received by MSI-X interrupt (interrupts=1, completions=1)
  - [X] With the debug option that disables MSI-X, works with INTx + ISR — **cannot be tested on this device**: there is no legacy interrupt source (only IOPCIMessagedInterruptController). The code exists, and with `vvideo_irq=1` it falls back to Poll
  - [X] With the polling-mode debug option, works without interrupts — GET_DISPLAY_INFO round trip succeeded with `vvideo_irq=2` (interrupts=0, completions=1)
- WI-1.006
  - [X] On detecting `DEVICE_NEEDS_RESET`, takes the reset and re-initialization path (forced test in polling mode) — the same recovery path was confirmed on the real machine with the external reset simulation (Lost) of boot-arg `vvideo_test_reset=1`. The NEEDS_RESET bit check is covered by unit tests (there is no way to trigger this bit in QEMU)
  - [X] The transport layer is in classes separate from the GPU code (`VirtioPciTransport`, `VirtioQueue`, `VVDmaBuffer` / GPU is `VirtioGpuDevice`)
- WI-1.007
  - [X] A `GET_DISPLAY_INFO` request and response complete one round trip and 1280×800 for scanout 0 is logged (both MSI-X and Poll)
  - [X] Booting with the kext loaded, the screen is still normal through `IONDRVFramebuffer` (no matching yet) — QEMU keeps VGA output even after receiving commands

### P2. 2D single-mode output

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-2.001  | GPU command layer (serialization, timeout, response check) | 1.5 |
| [X]    | WI-2.002  | Display info query                                  | 0.5     |
| [X]    | WI-2.003  | Framebuffer memory pool and backing                 | 1.5     |
| [X]    | WI-2.004  | 2D resource lifecycle and pixel format              | 1.5     |
| [X]    | WI-2.005  | IOFramebuffer subclass (fixed mode)                 | 2.5     |
| [X]    | WI-2.006  | Boot framebuffer replacement (matching, probe score) | 1.5    |
| [X]    | WI-2.007  | Periodic flush timer                                | 1       |
| [X]    | WI-2.008  | Failure paths and resource release                  | 1       |
| [X]    | WI-2.009  | Boot screen handover                                | 1       |
| [X]    | WI-2.010  | virtio-vga-gl compatibility test                    | 0.5     |

- WI-2.001
  - [X] Command submission is serialized one at a time (IOCommandGate + 1 command in flight; calls from the work loop thread are rejected)
  - [X] The response wait timeout is defined as a constant, and on timeout an error is returned (`kCommandTimeoutMs`=1000, recovery after kIOReturnTimeout. The real device always responds, so a timeout could not be triggered on the real machine)
  - [X] On `RESP_ERR_*`, logs the command name and arguments (real machine: `RESOURCE_UNREF arg=0xfffffff0 -> ERR_INVALID_RESOURCE_ID`)
- WI-2.002
  - [X] Reads per-scanout enabled state and preferred size and checks the `num_scanouts` upper bound (16) (if the preferred size is 0, disabled, or above 2560×1600, falls back to 1280×800, `VVPreferredMode`)
- WI-2.003
  - [X] Allocates the mode size from a memory pool capped at 128 MiB (`VVFramebuffer` 1280×800 4,096,000 bytes)
  - [X] Determined by measurement, and recorded, the memory form usable for `getApertureRange()` (whether physically contiguous) (T-01) — physically contiguous allocation; 16 MiB also succeeds right after boot; no IOMMU translation
  - [X] Builds and sends the `ATTACH_BACKING` entry list — list builder (`vv/MemEntries.hpp`); sent successfully in the WI-2.004 test pattern (1 entry, 4,096,000 bytes)
- WI-2.004
  - [X] create → attach → set_scanout → transfer → flush → detach → unref runs without errors (real machine: 10 commands succeeded, 0 timeouts)
  - [X] The color pattern (red, green, blue, white) appears correctly (AC-04, screenshot) — the user confirmed red, green, blue, white from the left in the QEMU window. A host capture was not obtained
- WI-2.005
  - [X] Implements the required `IOFramebuffer` methods and reports a single 1280×800 mode
  - [X] `setGammaTable` returns success; reports that the hardware cursor is not supported
  - [X] WindowServer draws the desktop with this framebuffer (2026-11-24, kext 0.0.23 + NdrvBlocker 0.0.1)
- WI-2.006
  - [X] In `ioreg`, this driver is attached and `IONDRVFramebuffer` is absent (AC-01)
  - [X] Recorded the chosen probe score and rationale (score 30000. However, the actual replacement is done not by the score but by AAPL,iokit-ignore-ndrv from the helper kext)
- WI-2.007
  - [X] transfer + flush runs at a default 60 Hz; the interval can be changed by configuration (0.0.24: boot-arg `vvideo_flush_ms`, `VVFlushIntervalMs=16`, flush-errors 0)
  - [X] Window movement and typing are reflected on screen (~~recording~~) — judged by the user's visual check and captures. **Recording canceled (user decision 2026-11-25)**. Guest `screencapture -V` gives a capture error
- WI-2.008
  - [X] Even when failure is injected at each initialization step via a debug option, boot continues and `IONDRVFramebuffer` remains (AC-06) — 0.0.25: `vvideo_fail=1` (transport layer), `2` (device initialization), `3` (framebuffer) all return to IONDRV, no re-blocking, no panic
  - [X] With boot-arg `-vvideooff`, boots to the existing screen (AC-05) — 0.0.25: helper kext `skipped:-vvideooff`, 0 services of the main kext, IONDRV
- WI-2.009
  - [X] Confirmed by recording that when the driver takes over the screen, the Apple logo and progress bar do not break, or break at most once — 2026-11-24 user visual check "no black interruption" ("검게 끊기지 않음") (virtio-vga-gl boot, no recording). Boot screen copy is `copied` on virtio-vga, `skipped` on gl because of a size mismatch
- WI-2.010
  - [X] Tested whether 2D output works with `-device virtio-vga-gl` + `-display gtk,gl=on` and recorded the result (2026-11-24, kext 0.0.25: VIRGL offered but not negotiated, 1600×1000 output, 0 flush errors)

### P3. Modes and VRAM

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-3.001  | Mode table calculation                              | 1       |
| [X]    | WI-3.002  | Mode switching (setDisplayMode)                     | 2       |
| [X]    | WI-3.003  | EDID negotiation, validation, and provision         | 2       |
| [X]    | WI-3.004  | Merge preferred resolution and EDID modes           | 1       |
| [X]    | WI-3.005  | Display change event handling                       | 1       |
| [X]    | WI-3.006  | HiDPI modes                                         | 1.5     |
| [X]    | WI-3.007  | Restore selected mode                               | 1       |
| [X]    | WI-3.008  | VRAM reporting                                      | 1.5     |
| [X]    | WI-3.009  | Publish driver state in IORegistry                  | 0.5     |

- WI-3.001
  - [X] Unit tests pass that keep only the REQ-040 standard modes at or below 2560×1600 that fit in the pool (vv/ModeTable.hpp, 4 tests)
- WI-3.002
  - [X] Switching to each mode in System Settings > Displays actually changes the resolution (AC-03) — 0.0.26: 1280×800→1920×1080→2560×1600, confirmed by the user, system_profiler Resolution matches
  - [X] Releases the previous resource during the switch; no panic or hang (resource 1→2→3, 0 flush errors, no panic)
- WI-3.003
  - [X] EDID length and checksum validation unit tests pass (vv/Edid.hpp, 2 tests)
  - [X] Checked and recorded whether the display key in the wallpaper store changes to a value other than `FFFFFFFF-…` — 0.0.29: new key `2043E827-27F6-C3E9-C3EF-99363AC7F093` added, display name "QEMU Monitor", VendorID 18708 (0x4914), ProductID 4660 (0x1234)
- WI-3.004
  - [X] The preferred resolution is shown as the default mode; no duplicate modes (Default flag; if equal to a standard mode, the standard ID is used; unit tests)
- WI-3.005
  - [X] Checked whether `VIRTIO_GPU_EVENT_DISPLAY` arrives when the GTK window is resized, and if it does, updates the mode list — in the gl configuration, 2 events (`VVDisplayEvents=2`), display info and EDID re-queried, mode list rebuilt once. No events with plain virtio-vga + GTK (WI-1.005). Immediate reflection in IOGraphics and automatic switching are WI-6.001
- WI-3.006
  - [X] At 2560×1600, the 1280×800 HiDPI mode appears in System Settings and can be selected — macOS provides it itself from the mode list. system_profiler "UI Looks like 1280 x 800"
- WI-3.007
  - [X] After changing the mode and rebooting, it starts in the same mode — 2560×1600 HiDPI restored as is after reboots with 0.0.27 and 0.0.28
- WI-3.008
  - [X] `IOFBMemorySize` is 128 MiB (0.0.28: 134217728)
  - [X] The VRAM display in `system_profiler` is 128 MB and this driver appears in "Kernel Extension Info" (AC-02) — VRAM 128 MB confirmed. REQ-062 was changed in v1.4 to "'No Kext Loaded' disappears and the GPU name is shown" ("'No Kext Loaded'가 사라지고 GPU 이름이 표시된다") and is met in 0.0.51: no "No Kext Loaded", title and "Chipset Model: Virtio GPU" (PCI `model` property, 2026-11-25)
  - [X] Recorded the result of investigating the property used for the VRAM display — IOGraphics sets IOFBMemorySize from the getVRAMRange length and system_profiler uses that value. Overwriting the number is ignored
- WI-3.009
  - [X] Negotiated features, number of scanouts, current mode, queue statistics, and error counts are visible in IORegistry — VVDeviceFeatures/VVDriverFeatures, VVDisplayInfo, VVCurrentMode, VVControlQueue/VVEventCounters, VVScanout

### P4. Cursor, power, optimization

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-4.001  | Hardware cursor (cursorq)                           | 2       |
| [X]    | WI-4.002  | Display sleep/wake and lock screen                  | 1.5     |
| [X]    | WI-4.003  | Minimal handling of power state requests            | 0.5     |
| [X]    | WI-4.004  | Change-detection flush                              | 2       |
| [X]    | WI-4.005  | Measure optional virtqueue features                 | 1       |

- WI-4.001
  - [X] Cursor shape and position are updated through cursorq; confirmed by recording situations where the shape changes (text input, resizing) — 0.0.40: arrow, I-beam, window edge, and link hand shapes, size (50%) and click position confirmed by the user. `VVCursor images=9 moves=330 drops=0`. No recording (guest recording not possible, same constraint as WI-2.007)
  - [X] With the option that disables the hardware cursor, works with the software cursor — boot-args `keepsyms=1 -vvideoswcursor`: `get(crsr)=0`, `VVCursor images=0 moves=0`, 0 cursorq entries, the guest cursor is drawn on screen and changes shape (confirmed by the user), no panic
- WI-4.002
  - [X] No corruption, black screen, or panic over 10 repetitions of display sleep → wake → lock screen → login (AC-09) — 0.0.36, `scripts/display-sleep-cycles.sh`: 10/10 ok, no panic, screenshot after login 2560×1600. No recording (guest `screencapture -V` not possible, same constraint as WI-2.007)
  - [X] The flush timer stops during sleep (log, statistics) — `VVDisplayPower sleeps=11 wakes=11`, `VVScanout blanks=11 flush-errors=0`, "Display output is not active." in the host window during sleep
- WI-4.003
  - [X] Responds to system sleep requests without panic (restore functionality is out of scope, REQ-054 W) — `pmset sleepnow` twice (0.0.36, 0.0.37), no panic up to sleep in both. **Wake not tested**: a VM in S3 does not wake on key input and there is no QEMU monitor (`system_wakeup`). Once it went to FullWake by itself, but the screen and driver state could not be checked because of a restart
- WI-4.004
  - [X] Confirmed by statistics that the transfer volume drops when the screen is static — 0.0.41, static screen for 30 seconds: 25,188 MiB → 0 MiB (`VVDirtyStats`)
  - [X] Measured and recorded CPU usage with change detection on and off — guest `kernel_task` 6.1% → 24.9%, host QEMU 4.2~4.9% with no difference → default off
- WI-4.005
  - [X] Measured with `INDIRECT_DESC` and `EVENT_IDX` on and off and chose defaults — **decided by analysis without an on/off comparison measurement (user approval 2026-11-25)**: both default off. Rationale: commands are sent one at a time and their completion is awaited, so there are no completions to batch notifications for (EVENT_IDX), and at most 2 slots of the 64-slot queue are used (INDIRECT_DESC). Measured 101.5 commands/s, 102 interrupts/s, 0 timeouts

### P5. Stabilization and documentation

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-5.001  | 24-hour continuous use test                         | 1.5     |
| [X]    | WI-5.002  | 100 mode switches and leak test                     | 1       |
| [X]    | WI-5.003  | Check unload/reload feasibility                     | 1       |
| [X]    | WI-5.004  | Performance measurement                             | 1       |
| [X]    | WI-5.005  | Security boundary review                            | 1       |
| [X]    | WI-5.006  | Compatibility check (Lilu/WhateverGreen, macOS 15.x) | 0.5    |
| [X]    | WI-5.007  | Before/after comparison record of wallpaper and transparency effects | 1 |
| [X]    | WI-5.008  | Status query CLI                                    | 1       |
| [X]    | WI-5.009  | Installation/operation documents and license        | 0.5     |
| [X]    | WI-5.010  | Final acceptance criteria check                     | 1       |

- WI-5.001
  - [X] 0 panics over 24 hours of general work and video playback (NFR-001), result recorded — **tested for a reduced 12 hours and accepted together with its limits (user decision 2026-11-25)**: 0.0.42, 0 new panics during 12:19 of uptime, flush-errors, timeouts, device-errors, and recoveries all 0, no change in object counts, 3 display sleep/wake cycles normal. Limits: the screen was on and in use for about 43 minutes and the rest was in display sleep; wired memory +about 299 MiB (cause not identified)
- WI-5.002
  - [X] 0 panics or hangs over 100 mode switches, no increase in memory usage (NFR-002) — 0.0.41, `scripts/mode-switch-test.sh`: 17 modes (including HiDPI), all 100 ok, original mode restored, 0 panics, 0 flush-errors, 0 timeouts. Driver object counts the same before and after (VVDmaBuffer 6, VirtioQueue 2), wired memory 487,130 → 486,970 pages
- WI-5.003
  - [X] Checked whether `kmutil unload` of the OC-injected kext works with SIP on — the target changed to the auxiliary KC (SIP 0x201). `kmutil unload` while the screen is in use: **the VM froze in a panic state** (forced power-off, no report). NdrvBlocker is in the Boot KC, so it cannot be unloaded in the first place
  - [X] If it works, all resources are released on unload and reload succeeds; if not, that fact and an alternative were left as an NFR-003 change proposal — NFR-003 changed to "replace by rebooting" (REQUIREMENT v1.3, user approval)
- WI-5.004
  - [X] Measured the CPU usage increase at 1920×1080 (goal: at most 10% of one core, NFR-004) — `kernel_task` 4.6% (1920×1080), 3.8% (1280×800) vs IONDRV 1280×800 1.2~3.4% → increase of 0.4~3.4 percentage points, within the goal. IONDRV is fixed at 1280×800, so a 1920×1080-to-1920×1080 comparison is not possible
  - [X] Compared mouse and window drag latency against IONDRV by recording (NFR-005) — user visual comparison instead of recording: "same or better" ("같거나 더 낫다"). Guest recording not possible (same constraint as WI-2.007)
- WI-5.005
  - [X] Reviewed, as a list, the locations of range checks for every value given by the host (NFR-006) — all 16 locations have checks, none missing
  - [X] Confirmed that there is no user client (NFR-007) — no subclass, `newUserClient`, or `IOUserClientClass`. The only configuration entry point is `setProperties`, which accepts root only
- WI-5.006
  - [X] Confirmed no conflicts with Lilu and WhateverGreen loaded, and that WhateverGreen does not touch this device — all of P2~P4 (mode switching, sleep, cursor) carried out with Lilu 1.6.8 and WEG 1.6.7 loaded. Lilu's device classification excludes vendor 0x1af4 (checked in source); no traces of GFX0 rename, slot, or model. No macOS 15.x update (what is offered is 26.7.3, out of scope Q-05)
- WI-5.007
  - [X] Captured, measured, and recorded the five AC-07 items before and after — 0.0.42: ① photos normal ② Sequoia still not drawn (white fallback) ③ **solid 16 px border gone, same as the original color** ④ menu bar and Dock opaque ⑤ Metal 0. ②④⑤ are out of scope (Q-12)
- WI-5.008
  - [X] The CLI in `tools/` reads and prints the IORegistry state (no user client) — `tools/vvstat.c` (built and run with `scripts/vvstat.sh`): kext version (KextManager), framebuffer attachment, 12 key states, `--log N`, `--all`. Read-only, no root needed. Exit code 0 = driver-ok. The `VVEventCounters` truncation found while running it was fixed in 0.0.42
- WI-5.009
  - [X] `docs/INSTALL.md` and `docs/DEBUGGING.md` are up to date — INSTALL: auxiliary KC installation as the main procedure, one-time OpenCore setup, 12 boot-args, Info.plist defaults, disabling, recovery, and known constraints organized. DEBUGGING: `vvstat` interpretation table, list of panics during development. README updated
  - [X] Added an MIT `LICENSE` file with the copyright holder name chosen by the user — `Copyright (c) 2026 good-ghost`
- WI-5.010
  - [X] Re-checked all of AC-01~AC-09 and left a results table — re-checked AC-01, 02, 03, 04, 05, 06, 08 (NFR-002), and 09 on 0.0.42; AC-07 and AC-08 (NFR-001) use the 0.0.42 records. All pass (AC-08 accepted together with the NFR-001 limits) (`docs/ACCEPTANCE.md`)
  - [-] ~~Left a demo recording~~ — **canceled (user decision 2026-11-25)**. Guest recording not possible

### P6. Extensions (optional)

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-6.001  | Automatic resolution switching to fit the window size | 1.5   |
| [ ]    | WI-6.002  | Multiple scanouts (multiple monitors) — **on hold** | 3       |

- WI-6.001
  - [X] When the GTK window size changes, it switches automatically to a mode of that size, depending on the setting — 0.0.48 + agent `vvresize` (LaunchAgent): window size event → dynamic mode ID 100 → connection change notification → WindowServer switches to ID 100 (one flicker). User visual check (resolution matches, screen normal). No recording (guest recording not possible)
  - [X] There is a setting to turn off automatic switching — Info.plist `VVAutoResize` (default 1); in a boot with boot-arg `vvideo_autoresize=0`, confirmed that resizing the window keeps the list, 0 connection changes, and the resolution unchanged
- WI-6.002
  - [ ] With `max_outputs=2`, two monitors appear in System Settings and each produces output
  - On hold (2026-11-25, user decision): in the trial implementation (0.0.49), a second output enabled at boot was drawn, but WindowServer did not open an output enabled at runtime, and with two outputs there were keyboard failure, a hang on restart, and the screen turning off when the tab was detached. Reverted to 0.0.48; the trial code was not kept (deleted in the 2026-11-25 cleanup)

### P7. Venus kernel transport (optional)

The design is [VENUS-DESIGN.en.md](VENUS-DESIGN.en.md). Development was done on the `feature/venus-metal` branch (kext 0.9.4 to 0.9.14) and merged into `main` as 0.9.3 on 2026-12-03 (user decision). The merged 0.9.3 was checked on an overlay the same day: with 3D off, negotiated 4294967298, AC-02 and 03, 100/100 mode switches, sleep 3/3, timeouts and recoveries 0. With 3D on and `vvideo_test_reset=2`, 1 recovery after a command timeout (`command-timeout`), then `vulkaninfo`, compute, rendering, `vn_smoke`, `vvrender basic`, `fuzz` and `kill` with 0 failures and 0 resources left. No new panics. If WI-7.001 does not boot, the later WIs are not done.

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-7.001  | Turn on only the host options and check 0.9.1 boot and 2D (V-01, V-02) | 0.5 |
| [X]    | WI-7.002  | Command slot conversion (no 3D) and 2D regression tests | 3 |
| [X]    | WI-7.003  | Shared memory capability, window allocator | 1.5 |
| [X]    | WI-7.004  | Feature negotiation, capset query | 1 |
| [X]    | WI-7.004b | Recreate the scanout resource after a device reset (T-07) | 0.5 |
| [X]    | WI-7.005  | Contexts, submission, fence timelines | 3 |
| [X]    | WI-7.006  | Blob creation, mapping, release and lifetime management | 3 |
| [X]    | WI-7.006b | Blob access speed and unmap delay (T-11, T-12) | 1 |
| [X]    | WI-7.007  | User client, access limits, input validation | 2.5 |
| [X]    | WI-7.008  | Test tools; kill, random input and reset tests | 3 |

- WI-7.001
  - [X] 0.9.1 boots with the new host options (`venus=on,blob=on,hostmem=256M`) and the screen is shown — confirmed on an overlay disk, 2026-11-30. `driver-ok`, 1600×900, RESOURCE_BLOB added to the device features (1104611901467), negotiated value unchanged (4294967298)
  - [X] Recorded the address and length of the hostmem BAR and the location of the MSI-X BAR (V-01, V-02) — hostmem `0x90000000`, 256 MiB (below 4 GiB). The 4 KiB BAR (MSI-X) moved from the end of the list to right after BAR0. Larger windows not tested
  - [X] Interrupts, screen transfer, resolution switching and reboot are the same as before — interrupts (MSI-X, 12320) and screen transfer (5766) confirmed with 0 errors, timeouts and recoveries. Resolution switching and reboot inside the overlay confirmed by the user (normal)
  - [X] If it fails, confirmed that reverting only the host options boots the existing configuration — the original booted normally after the test (no RESOURCE_BLOB, 0 errors)
- WI-7.002
  - [X] Unit tests for the command slot pool, out-of-order responses and the 2D reservation pass — 14 in `CommandSlotsTests`, 100 in total pass (ASan, UBSan). kext 0.9.2
  - [X] Without 3D commands, 2D tests (100 mode switches, sleep, cursor) are the same as before — 2026-11-30 overlay (Venus options on), 0.9.2: all 82146 commands completed; 0 timeouts, errors, recoveries, device errors and flush errors; 0 panics; sleep 3/3; 2 window size switches; driver object counts unchanged. Mode switching 94/100; all 6 failures are 640×480, and 0.9.1 (original) fails the same single mode of 18 in the same way (existing problem, T-06). Device reset recovery not tested (WI-7.008). Screen and cursor confirmed visually by the user (normal)
- WI-7.003
  - [X] Unit tests for `cfg_type` 8 parsing and range checks pass — 8 tests (64-bit values, short capability, overflow, outside the BAR, alignment, same BAR as registers). kext 0.9.3 records the window it finds in `VVHostVisible`. The value on the real device is checked in the WI-7.004 installation test
  - [X] Unit tests for the window allocator (fragmentation, exhaustion, overflow) pass — 9 tests (including 20000 random steps with overlap checks), 117 in total pass. The allocator is connected to the kext in WI-7.006
- WI-7.004
  - [X] Negotiation unit tests for `vvideo_3d` off, on and missing features pass — 9 added (126 in total). The path that renegotiates 2D when the device rejects the 3D set cannot be triggered on the real device and was checked in code only. kext 0.9.4
  - [X] Read the Venus capset on the real device; the negotiated value with it off is the same as 0.9.1 — 2026-11-30 overlay, 0.9.4. Off: negotiated 4294967298, `render off`, 0 errors. On: negotiated 4294967323, capsets `1:v1/308 2:v2/1384 4:v0/160`, Venus `ready bytes=160 wire=1`, mode switching 100/100 (only restoring the original mode failed, T-08), 0 timeouts, errors and recoveries. Simulated reset: 1 recovery, 3D renegotiated, 1 driver error (T-07), many eglMakeCurrent errors on the host (T-09). hostmem window `bar=4 off=0x0 len=0x10000000 phys=0x90000000` (WI-7.003)
- WI-7.004b
  - [X] The lost resource is detected from the recovery count, and no commands are sent to the old number (checked in code, kext 0.9.5)
  - [X] In the simulated reset, the screen comes back without waiting for a window size event and the driver reports 0 errors — 2026-12-01, 0.9.6: the screen was normal before the window was resized with 3D both on and off (user visual check). 0 errors with 3D on. With 3D off, 1 error from a command aborted by the reset while in progress (the abort handling works as intended)
- WI-7.005
  - [X] No errors in 1000 context creations and destructions — 2026-12-01 overlay, 0.9.6: render-test 10 + 250 loops passed (1040 contexts, 4160 submissions), 4160 completed; 0 zombies, errors, timeouts and recoveries. Completion of 16 empty submissions took 6.1 ms on average and 12.5 ms at most (consistent with the 10 ms check interval). Queue 64 with 3D off, 256 with it on
  - [X] Fence timeline unit tests pass — 12 pass (138 in total), kext 0.9.6
  - [-] ~~There is no device reset during long work~~ — moved to WI-8.003 (user decision 2026-12-01, "move it and start" (옮기고 시작)). Long work needs the Vulkan driver
- WI-7.006
  - [X] After 1000 blob creations, mappings and releases, window usage returns to the starting value — 10 unit tests added (148 in total), kext 0.9.7. 2026-12-01 overlay: blob-test with 1, 10 and 1000 loops passed (2 blobs and 3 mappings per loop, 5 min 55 s for 1000), `blobs=0 mapped=0 stuck=0 window=0`, 0 timeouts, errors and recoveries. 1000 loops after restarting macOS with QEMU kept running also passed, with no QEMU abort (V-11)
  - [X] Writes and reads of mapped memory match (V-03) — 0 mismatches; the same content after mapping again at another place in the window. Speed is 29 ms per MiB written and 42 ms read, which looks like uncached access (T-11)
- WI-7.006b
  - [X] Measured the speed of each mapping method and determined whether the cause of T-11 is the guest or the host (`vvctl cache-test <step>`, kext 0.9.9) — **it is the guest (XNU).** x86 XNU always sets cache-disable in the page table for physical addresses that are not managed (`pmap_get_cache_attributes`, xnu-11417.140.69). Per 4-byte write: guest RAM 0.2 ns; cached, default, cache-inhibited and physical-address descriptor 97 to 100 ns; write-combine 0.35 ns. Reads are all about 14 ns (assumed to hit content left in the host cache; the DRAM read in blob-test is 161 ns), and the VRAM BAR 157 to 169 ns. The steps that read the page table directly were not run; this was judged from the source. In 0.9.8, doing all measurements at once rebooted the VM (2026-12-01; the panic record stayed only in the overlay, so the cause is undetermined), so each step now does one thing only
  - [X] Fixed the blob access speed, or recorded why it cannot be fixed and the effect — cached is mapped as write-combine (0.9.10). Measured on 0.9.11, 2026-12-01 (program, 1 MiB): memcpy write 76 µs, 4-byte writes 1.8 ms (including page faults of the first access), 4-byte reads 44 ms, memcpy read 4.1 ms, streaming load (`movntdqa`) read 190 µs. Writes are solved from the previous 29 ms. Reads are fast only in code that uses streaming loads
  - [X] Decided how to reduce the effect of the unmap delay (T-12) — the kext does not unmap by itself; the Mesa backend reuses shared memory and unmaps only when a blob is released (implemented in WI-8.002)
  - [X] Removed the test code (`VirtioGpuDeviceCacheTest.cpp`) (0.9.10). The cause of the 0.9.8 reboot was not found; it did not recur in steps 1 to 8 of 0.9.9
- WI-7.007
  - [X] Only root and the console user can open it — root and local checks of `clientHasPrivilege` (users with a logged-in console session, checked in the XNU source). 2026-12-01, 0.9.11: the console user can open it and `nobody` is refused with `0xe00002c1`. Opening as root was not checked separately
  - [X] Boundary value tests of all calls return errors with no panic — 2026-12-01, 0.9.11 `scripts/vvrender.sh`: basic 50 loops (725 checks), bounds 91, limits 22 (16 contexts, 1024 blobs, window share) and fork 7, all with 0 failures. A forked child does not inherit the mapping (SIGSEGV, V-04). After `kill -9` 3 times while mapping and submitting, everything was reclaimed (`contexts=0 zombies=0 blobs=0 window=0`). 0 timeouts, errors and recoveries; no QEMU errors
- WI-7.008
  - [X] Passed AC-10, AC-11 and AC-12 — test tools: `scripts/vvrender.sh fuzz|kill|survive|garbage`, `scripts/vvctl.sh reset <1|2>` (kext 0.9.13). On 2026-12-01, fuzz on 0.9.12 found T-13, which was fixed. 0.9.13 overlay: 21000 fuzz calls (seeds 1 and 2, 4 threads), 60 `kill -9` and garbage, all with 0 failures. In 2 resets while in use (driver recovery, simulated external reset) only the context was lost and a new connection worked; mappings were removed before the reset and the screen recovered (one flicker on the external reset, 1 transfer aborted). After `system_reset` with memory mapped, basic 20 and blob-test 20 passed with no QEMU abort (V-11). All resources returned to 0. **AC-11 passed, AC-12 passed** (broken host window decoration is T-14). **AC-10 passed** (0.9.13 overlay, 3D off): negotiated 4294967298 (same as 0.9.1), no 3D service, AC-01 (`VirtioVideoFramebuffer`), AC-02 (VRAM 128 MB), AC-03 (captures match in 10 modes; the failed restore of the original mode is T-08), AC-04 (colour order, cursor and window resize confirmed by the user), AC-05 (`-vvideooff`, 1280×800), AC-06 (`vvideo_fail=2`, IONDRV kept), NFR-002 (100/100 mode switches, same object counts before and after), AC-09 (sleep 3/3), timeouts, errors, recoveries and flush-errors 0, no new panics. AC-07 (wallpaper) and NFR-001 of AC-08 (repeated boots) were not tested again
  - [X] A process waiting on an unfinished fence ends at once with `kill -9` (T-13) — the first test on 2026-12-01 cannot be used as evidence: when it was killed (after 2 seconds) the host had already released the fence (`submitted=2 completed=2`, about 1 second). `vvrender timeout` now kills only after confirming the process is waiting, and was run again the same day on a 0.9.13 overlay: timeout at 500 ms, `kill -9` ended in 389 ms, `failures=0`, after cleanup `contexts=0 zombies=0 blobs=0`, all 18 submissions completed

### P8. Guest Vulkan (optional)

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-8.001  | Study the Mesa Venus macOS build | 2 |
| [X]    | WI-8.002  | Renderer backend and synchronization | 5 |
| [X]    | WI-8.003  | `vulkaninfo`, compute and offscreen rendering tests | 3 |
| [X]    | WI-8.004  | Performance and 24-hour tests, documents | 3 |

- WI-8.001
  - [X] Pinned the Mesa version and recorded whether it builds and which tools are needed (V-10) — 2026-12-02 Mesa 26.2.8; a test copy with 3 places changed built and loaded in release and debug, and `vkCreateInstance` succeeded (not connected to the device). VENUS-DESIGN §6.1
- WI-8.002
  - [X] Creates a Vulkan instance and device with the macOS renderer backend — 2026-12-02: backend and Mesa patch written; unit tests with a simulated kernel passed 5641 checks (ASan and UBSan, and TSan, 4 times each). `vn_smoke` on a 0.9.14 overlay: 2 physical devices (`Virtio-GPU Venus (AMD Radeon Graphics (RADV GFX1151))` and host llvmpipe); for each device a 1 MiB buffer filled by the GPU was read back by the CPU (16 times), 50 fences and timeline semaphores (GPU and CPU signal, timeout), repeated 25 times with 0 failures. HOST_CACHED and external memory confirmed not reported. After 5 `kill -9` while running, resources were 0, timeouts and recoveries 0, no new panics. Destroying an instance takes about 300 ms (freeing shared memory, T-12)
- WI-8.003
  - [X] Passed AC-13 — 2026-12-02 on a 0.9.14 overlay through the Vulkan loader (`vulkan-sdk-1.4.363.0`): `vulkaninfo` reports `Virtio-GPU Venus (AMD Radeon Graphics (RADV GFX1151))` (Vulkan 1.3) and host llvmpipe. Compute of 1 million values × 8 matches the CPU calculation, and the pixels of a 256×256 triangle rendering match. timeouts and recoveries 0, no resources left
  - [X] The check of long GPU work was moved to WI-8.004 (user approval, 2026-12-02). What was found: no guest device reset, but work longer than 2 seconds was terminated on the host and reported to the guest as successful (T-15). Display transfers stopped for 1 to 2 seconds during long work
- WI-8.004
  - [X] There is no device reset during long GPU work, and the guest can tell that work ended by the host failed (moved from WI-8.003, T-15). Guidance on the host `amdgpu.lockup_timeout` is added to the documents — user decision on 2026-12-03: kept as a known limitation. There was no guest device reset (including the 12-hour test), and a terminated job shows up as `VK_ERROR_DEVICE_LOST` on the next submission (T-15). Symptoms and host settings are in [VULKAN.en.md](VULKAN.en.md) §1.1
  - [X] Recorded performance (including fence latency) — 2026-12-02 on a 0.9.14 overlay (`vk_check perf`): empty submission 4.1 µs, fence round trip average 3.22 ms, median 0.09 ms, p99 11.85 ms, max 12.03 ms (200 times), 4 MiB host-visible buffer create and map 1.1 ms, CPU write 4.40 ms, free 95.5 ms (T-12), compute of 1 million values 9.0 ms, instance create 7 ms and destroy 301 ms
  - [X] Passed NFR-016 — 12 hours from 2026-12-02 18:00 to 12-03 06:00: 1393 cycles, 0 failures, 0 unreclaimed resources, all 1,625,160 submissions completed, timeouts, recoveries, device-errors and flush-errors 0, no panics. Driver object counts (VirtioGpuDevice, Render, UserClient, Queue, VVDmaBuffer) were the same from start to end. System-wide wired memory grew once by about 105 MB around midnight and stayed flat afterwards (cause not found, no repeated growth). Conditions: by user decision on 2026-12-02 this test runs for 12 hours (starting around 6 p.m.). `build/t804.sh`: compute, rendering, `vn_smoke` and `vvrender basic` in cycles of a little over a minute, `kill -9` while running every 10 cycles, a check that resources return to 0 every cycle, and kernel object counts, wired memory and panics recorded every 10 minutes. Because of the host limit (T-15) no work longer than 2 seconds is included

### P9. 0.9.4: 2D improvements and macOS 13, 14, 26 (from OSX-VirtioMETAL)

Brings in the 2D improvements made by [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL), which branched off from VirtioVGA 0.9.3, and releases them as 0.9.4 (user instruction 2026-12-15, REQUIREMENT v1.6). Metal code (bundle, Metal service, compositing switch) is not brought in.

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-9.001  | Bring in 2D kext improvements, deployment target 13.0 | 1.5 |
| [X]    | WI-9.002  | Rename the window-resize agent ("VirtioVGA Dynamic Resize") | 0.5 |
| [X]    | WI-9.003  | System Settings pane (status and license) | 1 |
| [X]    | WI-9.004  | Support for macOS 13, 14, 15 and 26 and the new VM install flow | 1.5 |
| [X]    | WI-9.005  | Release 0.9.4 (with binaries) | 0.5 |

- WI-9.001
  - [X] The boot screen changes (black first scanout, deferred first SET_SCANOUT, ending the hold on a same-resolution mode set), polling fallback when MSI-X fails on 13 and 14 with 1 ms polling while there is work, and deployment target 13.0 are brought in, and build and unit tests pass (REQ-091, NFR-008) — 2026-12-15. The six 2D commits from OSX-VirtioMETAL applied without conflicts (the rest are Metal only and were left out). Build OK, 160 unit tests with 0 failures. Polling confirmed on 13 and 14
- WI-9.002
  - [X] The agent is installed and runs as the app bundle "VirtioVGA Dynamic Resize", and the `vvresize` of 0.9.3 is removed (REQ-089) — 2026-12-15. Runs as the app bundle on 13, 14 and 15.8.4. On 26.7.4 it starts only after the first keyboard or mouse input after login: until then launchd keeps the GUI domain in on-demand-only mode and holds back RunAtLoad spawns (Apple's TextInputMenuAgent, AirPlayUIAgent and others too). It starts right after QEMU `sendkey` and `mouse_move`. On 13, 14 and 15 the mode ends soon without input
- WI-9.003
  - [X] The pane shows the pane, driver and helper kext versions, interrupt mode, macOS and agent status, the license window opens, and the layout is right in Korean and English, light and dark (REQ-090) — 2026-12-15. `tests/prefpane/render.m` checked margin 20 and value column position (Korean and English × light and dark). On 13 and 26 with the package installed, the pane shows pane, driver and helper kext 0.9.4, polling/MSI-X and agent status correctly
- WI-9.004
  - [X] On 13, 14, 15 (15.8.3, 15.8.4) and 26 (26.7.3, 26.7.4), after installing the pkg, OpenCore setup and a restart the driver loads, mode switches and display sleep work, and removal works (NFR-008) — 2026-12-15. On 13.7.8, 14.8.9, 15.8.4 and 26.7.4 under `-snapshot`: remove the previous driver → install the pkg → `opencore-setup.sh` → restart: both kexts 0.9.4, polling on 13 and 14 and MSI-X on 15 and 26, 10 mode switches with 0 failures, display sleep and wake, no kext, pane or agent left after removal, 0 new panics. 15.8.3 was left out of this test by user instruction (dev VM), and the 26.7.3 VM was merged into 26.7.4, so neither was tested with this package (the same kext code was tested in OSX-VirtioMETAL 0.16.0)
- WI-9.005
  - [X] The 0.9.4 pkg and sha256 are on the GitHub release, and `main` and `v0.9.4` exist — 2026-12-15. The pkg and sha256 rebuilt from the tag are attached to the release 'VirtioVGA 0.9.4' (user: "전부 진행"); notes are packaging/RELEASE-NOTES-0.9.4.md

## 5. Requirements traceability

Requirements marked `W` (excluded from this scope) have no WI.

| Requirement | Priority | WI                           |
| -------- | ---- | ------------------------------- |
| REQ-001  | M    | WI-2.005, WI-2.006              |
| REQ-002  | M    | WI-2.006                        |
| REQ-003  | M    | WI-1.001                        |
| REQ-004  | M    | WI-2.008                        |
| REQ-005  | M    | WI-2.008                        |
| REQ-006  | M    | WI-0.001                        |
| REQ-007  | S    | WI-2.010                        |
| REQ-010  | M    | WI-1.002                        |
| REQ-011  | M    | WI-1.003                        |
| REQ-012  | M    | WI-1.003                        |
| REQ-013  | M    | WI-1.004                        |
| REQ-014  | M    | WI-1.005                        |
| REQ-015  | S    | WI-1.005                        |
| REQ-016  | C    | WI-4.005                        |
| REQ-017  | S    | WI-1.006                        |
| REQ-018  | S    | WI-1.006                        |
| REQ-020  | M    | WI-1.007, WI-2.002              |
| REQ-021  | M    | WI-2.004                        |
| REQ-022  | M    | WI-2.004                        |
| REQ-023  | M    | WI-2.001                        |
| REQ-024  | M    | WI-2.001                        |
| REQ-025  | S    | WI-3.003                        |
| REQ-026  | S    | WI-3.005                        |
| REQ-027  | M    | WI-1.003                        |
| REQ-030  | M    | WI-2.003                        |
| REQ-031  | M    | WI-2.005                        |
| REQ-032  | M    | WI-2.007                        |
| REQ-033  | S    | WI-4.004                        |
| REQ-034  | M    | WI-3.002                        |
| REQ-035  | S    | WI-2.009                        |
| REQ-036  | M    | WI-2.003, WI-3.001              |
| REQ-040  | M    | WI-3.001                        |
| REQ-041  | S    | WI-3.004                        |
| REQ-042  | M    | WI-3.002                        |
| REQ-043  | C    | WI-6.001                        |
| REQ-044  | S    | WI-3.006                        |
| REQ-045  | S    | WI-3.007                        |
| REQ-046  | C    | WI-6.002                        |
| REQ-050  | S    | WI-4.001                        |
| REQ-051  | M    | WI-2.005, WI-4.001              |
| REQ-052  | M    | WI-2.005                        |
| REQ-053  | M    | WI-4.002                        |
| REQ-054  | W    | (excluded) minimal handling only in WI-4.003 |
| REQ-060  | M    | WI-3.008                        |
| REQ-061  | M    | WI-3.008                        |
| REQ-062  | S    | WI-3.008                        |
| REQ-063  | S    | WI-1.003, WI-3.009              |
| REQ-064  | M    | WI-0.005                        |
| REQ-070  | M    | WI-0.002, WI-5.009              |
| REQ-071  | M    | WI-0.003                        |
| REQ-072  | M    | WI-0.003, WI-2.008              |
| REQ-073  | W    | (excluded)                      |
| REQ-074  | C    | WI-5.008                        |
| REQ-075  | M    | WI-0.007                        |
| REQ-080  | M    | WI-7.004                        |
| REQ-081  | M    | WI-7.004                        |
| REQ-082  | M    | WI-7.002, WI-7.005              |
| REQ-083  | M    | WI-7.003, WI-7.006              |
| REQ-084  | M    | WI-7.005                        |
| REQ-085  | M    | WI-7.007                        |
| REQ-086  | M    | WI-7.006, WI-7.008              |
| REQ-087  | S    | WI-8.001, WI-8.002, WI-8.003    |
| REQ-088  | S    | WI-7.008                        |
| REQ-089  | S    | WI-9.002                        |
| REQ-090  | S    | WI-9.003                        |
| REQ-091  | S    | WI-9.001                        |
| NFR-001  |      | WI-4.003, WI-5.001              |
| NFR-002  |      | WI-5.002                        |
| NFR-003  |      | WI-5.003                        |
| NFR-004  |      | WI-4.004, WI-5.004              |
| NFR-005  |      | WI-5.004                        |
| NFR-006  |      | WI-1.002, WI-2.002, WI-3.003, WI-5.005 |
| NFR-007  |      | WI-5.005                        |
| NFR-008  |      | WI-5.006, WI-9.001, WI-9.004    |
| NFR-009  |      | WI-5.006                        |
| NFR-010  |      | WI-0.006                        |
| NFR-011  |      | WI-0.008                        |
| NFR-012  |      | WI-0.008, WI-5.009              |
| NFR-013  |      | WI-0.004                        |
| NFR-014  |      | WI-7.007                        |
| NFR-015  |      | WI-7.004, WI-7.008              |
| NFR-016  |      | WI-8.004                        |
| NFR-017  |      | WI-7.008, WI-8.004              |

## 6. Technical points found during planning

The requirements were not changed. After measuring in the relevant WI, a requirement change is proposed if needed.

| ID   | Content                                                                                                                                    | Checked in WI |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------ | -------- |
| T-01 | **Resolved (2026-11-24, WI-2.003)**: the framebuffer is allocated physically contiguous. 2560×1600 (16 MiB) contiguous allocation also succeeds right after boot; device address = CPU physical address (no IOMMU). It does not conflict with REQ-030 (need not be contiguous), so the requirement is not changed. Remaining risk: a large contiguous allocation may fail due to fragmentation during runtime mode switches → checked in WI-3.002. Original content: | `IOFramebuffer::getApertureRange()` returns an `IODeviceMemory` (physical address range). The framebuffer may need to be physically contiguous, which could conflict with REQ-030 ("need not be physically contiguous" / "물리 연속일 필요 없음") | WI-2.003 |
| T-02 | It had not been confirmed whether NFR-003 (reload after unload) holds together with the Q-01 decision to use only OC injection — **resolved (2026-11-25)**: confirmed that unloading is not possible while the screen is in use; NFR-003 changed to replace-by-reboot | WI-5.003 |
| T-03 | REQ-043 is listed under both P3 and P6 in REQUIREMENT §11. It was placed in P6 (WI-6.001) to match priority C                               | —        |
| T-04 | An OC-injected kext goes into the boot kernel collection while IOGraphicsFamily is in the system collection, so this driver loads after the system collection loads (WI-0.002 measurement). Need to check whether this affects boot framebuffer replacement and boot screen handover **Confirmed 2026-11-24 (kext 0.0.21): a kext that uses IOGraphicsFamily symbols is not loaded by OC injection. The IOFramebuffer subclass needs another load path, such as the auxiliary collection** | WI-2.006, WI-2.009 |
| T-05 | AppleVirtIOPCITransport claims the GPU device first. Our kext loads late (T-04), so it cannot push it out by score in the same category (WI-1.001 measurement). Proceed with the coexistence approach, and switch to splitting the kext if an external reset is observed after our initialization | WI-1.003, WI-1.006 |
| T-06 | When booting with a 640×480 window, that size is registered as a dynamic mode. After the window grows, the driver removes it from the list (0.9.1 log: `mode list rebuilt (10 modes)`) but WindowServer keeps it. Switching to it is ignored without an error (measured on 0.9.1 and 0.9.2, 2026-11-30). Other modes are not affected. Whether to fix it is not decided | — |
| T-07 | After device reset recovery the scanout resource number is kept. The cursor learns of the loss from the recovery count, but the scanout only from transfer errors. QEMU 10.0.13 `virtio-vga-gl` gives no error for TRANSFER and FLUSH on a missing resource (checked in the source), so it is not recreated by itself. In the 2026-11-30 test, the reset changed the window size, the mode was set again and a new resource was connected; UNREF of the old number left 1 error. The problem also exists in 0.9.1. Fixed in 0.9.5. On 2026-12-01 with 0.9.6 (3D on), a new resource was connected right after `scanout resource 4 lost by device reset` without a window size event, with 0 driver errors. In a reset with 3D off, 1 transfer in progress was aborted by the reset (`kIOReturnAborted`), leaving 1 error, and then a new resource was connected. In both cases the screen came back before the window was resized (user visual check) — **resolved** | WI-7.004b |
| T-08 | With 0.9.4 (3D on) booted with a 1280×800 window, macOS did not show 1x modes of 1440×900 and above, so there were 10 modes instead of 18, and restoring the original mode (1600×900 1x) failed with `error 1000`. 0.9.1 booted at 640×480 has the 1x modes. On 2026-12-01 with 0.9.6, booting at 1280×800 with 3D off gave the same 10 modes and the same restore failure, so it is **confirmed to be unrelated to 3D**. The cause was not investigated | — |
| T-09 | In the boot that simulated a device reset with 3D on, host QEMU (GTK) printed many `Gdk-WARNING: eglMakeCurrent failed` lines (the beginning was not kept, so the start time and count are unknown). On 2026-12-01 with 0.9.6 there were 77734 lines with 3D on and 46069 with it off, so they occur **regardless of 3D**. The first error came after boot and login (user report), assumed to match the simulated reset (30 seconds after start); a 0.9.7 boot without a reset (2026-12-01, including a macOS restart) had 0 lines, so they occur **only with a simulated device reset**. The screen was also normal in the 0.9.6 reset test. In the 2026-11-30 test the screen and cursor came back normally (user visual check) | WI-7.008 |
| T-10 | The user reports (2026-12-01) that in boots with a simulated reset (3D on and off), resizing the window makes it return to its original size. Not checked whether automatic resolution switching (WI-6.001) stops working after a reset, or whether a boot without a reset behaves the same | WI-7.008 |
| T-11 | Access to a mapped blob is slow: about 112 ns per 4-byte write and 161 ns per read (measured on 0.9.7). The device reported cached (1) and the driver mapped it with `kIOMapCopybackCache`, and the cause is that XNU does not cache device memory (WI-7.006b). Writes are fixed with write-combine (1 MiB from 29 ms to 76 µs). Reads take 4 to 44 ms per MiB with ordinary code and 190 µs with streaming loads, so programs that read mapped memory directly (readback) are slow | WI-7.006b, WI-8.002 |
| T-12 | One host unmap (`UNMAP_BLOB`) takes about 77 ms, during which QEMU does not process display commands either (measured on 0.9.7, V-06). Frequent unmapping can make the screen stutter. In the QEMU 10.0.13 source, completion of the unmap waits for an RCU callback, and with fewer than 30 callbacks it sleeps 10 ms up to 5 times, so 50 ms or more is the baseline (consistent with the measurement). Host code is not modified (§4.2), so only reducing the number of unmaps is possible. There was no visible screen stutter during the 0.9.11 tests (user visual check) | WI-7.006b |
| T-13 | `IOCommandGate::commandSleep` returns `THREAD_TIMED_OUT` and similar values, but they were compared with `kIOReturnTimeout` and `kIOReturnAborted`, so an expired deadline was not noticed and the thread spun using CPU. **In all earlier versions including 0.9.1, command timeouts and recovery (REQ-024) did not work, and `timeouts=0` in earlier tests is not evidence.** Found on 2026-12-01 when `vvrender fuzz` hung (a process waiting for a fence that never completes could not be ended even with `kill -9`). Fixed in 0.9.13: after a deadline the ring is checked directly and the wait is repeated once before recovery, and recoveries are counted anew after 10 minutes without a problem. In the 0.9.13 tests fuzz finished in 12 seconds and `timeouts` and `recoveries` were 0 in normal operation (meaningful values from here on), and the fence wait timeout was confirmed at exactly 500 ms with `vvrender timeout`. Device recovery after a command timeout was confirmed in 0.9.2 ported to `main` (`vvideo_test_reset=2`, timeouts=1, recoveries=1). The slot code of this branch was confirmed on a 0.9.14 overlay on 2026-12-01 with `vvctl reset 3` (controlq is not notified until recovery): with 3D on and off, timeouts=1 and recoveries=1 (`command-timeout`), the screen resource was created again and transfers continued at 62 per second. The program using 3D had its mapping revoked first and received Aborted (`survive` 0 failures); after recovery basic 20 passed and all resources were 0. It remains in the published 0.9.1 | WI-7.008 |
| T-14 | In set 3 on 0.9.13 (`system_reset` and restart with memory mapped), the title bar and menu bar of the host QEMU window were not drawn properly (user report, 2026-12-01). The same log has 111725 lines of `eglMakeCurrent failed`. The guest screen was normal. It looks like a drawing problem of the QEMU GTK window and is assumed to have the same cause as T-09. A restart without a device reset (0.9.7) had 0 EGL errors. In the 2 normal restarts with `hold` running, macOS also restarted normally and only the window decoration was broken (user report). In the 0.9.2 test (no 3D) it also broke after two reset tests and a restart with the same QEMU running (255105 EGL error lines). It is assumed to be unrelated to 3D and to remain until QEMU is started again. In the 0.9.2 pkg installation test, with QEMU freshly started and no reset test (100 mode switches, 1 display sleep), the window decoration was normal (confirmed by the user). Host code is not modified (§4.2) | — |
| T-15 | 2026-12-02 WI-8.003: a compute job aimed at 8 seconds finished **successfully** after 2.12 seconds, but 15 of the 17 checked values were wrong. The host kernel log has a `ring gfx_0.0.0 timeout` and a ring reset for the Venus worker (`virgl-1-gpu_ren`, `vkr-ring-1`). The host amdgpu ends work that exceeds its time limit (the default on this host, assumed to be about 2 seconds), and virglrenderer 1.1.0 reports that fence as successful too (checked in the source), so the guest cannot see the failure. In a retest (same day, `vk_check` with fixed timing) a 1.12-second job had correct results, and a job aimed at 4 seconds ended after 2.06 seconds with all 17 values wrong. The host log gained exactly 1 `ring gfx_0.0.0 timeout` at that time (`dmesg -T` prints times about 1 hour 46 minutes later than the real time). **The host GPU job limit was confirmed to be about 2 seconds.** Display transfers stopped for about as long as the long work (about 2 seconds for the 1.12-second job, and 62 transfers in about 3 to 4 seconds for the 2-second job), assumed to be because virgl uses the same GPU for display transfers. The user reported that the mouse and screen were normal. Experiment on 2026-12-03 (`vk_check lost`): the terminated job itself is still reported as successful, but on **the next submission of that context** the host RADV rejects it with `context is guilty of a hard recovery`, virglrenderer ends the context, and the backend's liveness check catches this and returns `VK_ERROR_DEVICE_LOST`. Other programs (new contexts) worked normally right away. **Kept as a known limitation (user decision, 2026-12-03).** Guidance on the host `amdgpu.lockup_timeout` is in [VULKAN.en.md](VULKAN.en.md) §1.1 | WI-8.004 |
