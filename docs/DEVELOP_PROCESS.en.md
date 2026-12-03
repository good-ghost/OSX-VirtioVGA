# Development log and handover

English | [한국어](DEVELOP_PROCESS.md)

| Item | Content |
| ---- | ------- |
| As of | 2026-12-03, commit `da7d3ac` (`main` = `feature/venus-metal` = tag `v0.9.3`) |
| Period covered | 2026-11-30 to 2026-12-03 (Venus/Vulkan added, 0.9.2 and 0.9.3 releases, Metal review) |
| Purpose | Even if the working session of this period is gone, another session can read only this document and continue |

A new session first reads §1 (current state) and §2 (working rules), then §4 (device tests), §6 (build and tests) and §9 (open work) as needed. Detailed measurements and decisions are in [PROJECT-PLAN.en.md](PROJECT-PLAN.en.md) (WI checklists, T items) and [VENUS-DESIGN.en.md](VENUS-DESIGN.en.md); this document points to them.

## 1. Current state

### 1.1 Repository

| Item | State |
| ---- | ----- |
| Remote | GitHub `good-ghost/OSX-VirtioVGA` (public) |
| Branches | `main` and `feature/venus-metal` are both `da7d3ac` and match the remote. No other local branches or worktrees |
| Public releases | `v0.9.3` (latest, 2026-12-03), `v0.9.2`, `v0.9.1`, `v0.9.0` |
| Uncommitted files | `docs/METAL-REVIEW.md`, `docs/METAL-REVIEW.en.md`, this document and its Korean version |
| kext versions | Main kext `VirtioVGA.kext` 0.9.3, helper kext `VirtioVGANdrvBlocker.kext` 0.9.3 |

### 1.2 Features and milestones

| Milestone | State | Basis |
| --------- | ----- | ----- |
| M1 to M3 (2D driver, AC-01 to 09) | Done (earlier period) | PROJECT-PLAN P0 to P5 |
| M4 kernel transport (AC-10 to 12, P7) | **Done** | WI-7.001 to 7.008 |
| M5 guest Vulkan (AC-13, P8) | **Done** | WI-8.001 to 8.004 |
| P6 multiple monitors (WI-6.002) | On hold (earlier decision) | |
| Metal | Not developed. The direction and the Q-12 update remain | [METAL-REVIEW.en.md](METAL-REVIEW.en.md) |

In 0.9.3 guest Vulkan (Venus) is **experimental and off by default** (it needs the boot-arg `vvideo_3d=1` and the host `venus=on` option). The pkg has only the kernel driver; the Mesa driver is built from `mesa/` in the repository ([VULKAN.en.md](VULKAN.en.md)).

### 1.3 Version numbers (easy to confuse)

- `main`: 0.9.1 → **0.9.2** (T-07 and T-13 fixes ported, released) → 0.9.3
- `feature/venus-metal`: development builds **0.9.2 to 0.9.14** (the 0.9.2 of WI-7.002 differs from `main`'s 0.9.2) → set to **0.9.3** when `main` was merged (user instruction)
- Development builds 0.9.4 to 0.9.14 have higher numbers than 0.9.3, so installing the 0.9.3 pkg on a VM with such a build may not overwrite it. All overlays used for testing were discarded.
- The next version can start at 0.9.4 (it overlaps development build numbers, which were never distributed).

## 2. Working rules (agreed with the user in this period)

In addition to [CLAUDE.md](../CLAUDE.md) and the global rules:

- **Language:** conversation and documents in Korean (polite form). `docs/*.md` change together with the English `*.en.md`. Identifiers and commit types in English.
- **Commits:** only when the user asks. One commit per WI, format `<type>(WI-p.nnn): <summary>`, ending with a `Co-Authored-By` line.
- **Push:** the SSH key passphrase cannot be entered from this VM, so `git push` fails with `Permission denied (publickey)`. **The user pushes from a terminal**, then the result is checked with `git ls-remote https://github.com/good-ghost/OSX-VirtioVGA.git`.
- **sudo:** the user runs commands that need it. The session never receives or uses the sudo password. A password-like string once appeared in the conversation or a terminal; **it is never written anywhere again.**
- **kext installs and EFI changes:** user confirmation every time, **only on a qcow2 overlay, never on the original VM** (§4).
- **Personal information:** no user name, home path, e-mail or host name goes into the repository. Before each commit, the added lines were searched with grep for the user name, `/Users/` and `/home/`. From 0.9.2, `build-pkg.sh` fails if a home path remains in the package.
- **Source principles:** no Venera or NullMoth code (NFR-017, PolyForm Noncommercial license). That Venera's README, NOTICE and two headers were read before the design is recorded in VENUS-DESIGN §9. QEMU, XNU and virglrenderer sources are used only to confirm behaviour and are not copied into the repository. Mesa (MIT) is kept only as patches.
- **Questions versus implementation:** for "review" or "question" requests only documents and options are given; no code changes.
- **Records:** measurements and decisions go into the WI checklist items of PROJECT-PLAN; newly found problems become T items. User decisions are marked as such.

## 3. Environment

### 3.1 Host

| Item | Value |
| ---- | ----- |
| OS | Debian 13, kernel 7.1.x |
| CPU and GPU | AMD Strix Halo, integrated GPU RDNA 3.5 (GFX1151), host Vulkan driver RADV |
| QEMU | 10.0.13, virglrenderer 1.1.0 (Venus on) |
| VM folder | `~/OSX-KVM` (the OSX-KVM repository) |
| Original VM | `mac.sh`, disk `macOS.img` (qcow2, OpenCore in the disk's EFI), variables `OVMF_VARS-1920x1080.fd` |
| Test VM | `mac-venus.sh` = `mac.sh` with disk `macOS-venus.qcow2`, variables `OVMF_VARS-venus.fd` and `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M` |

- The host's `mac.sh` differs from the repository's [OSX-KVM/mac.sh](OSX-KVM/mac.sh) (network `-netdev bridge,br=virbr0`, setuid on `qemu-bridge-helper`).
- Host GPU job limit: about 2 seconds with the default `amdgpu.lockup_timeout` (T-15).
- `dmesg -T` printed times about 1 hour 46 minutes later than the real time (found during the T-15 analysis).

### 3.2 Guest (the original VM this session ran in)

| Item | Value |
| ---- | ----- |
| macOS | 15.8.3 `24H241`, x86_64, SIP `0x201` |
| Repository | `~/Projects/Virtio-Video` |
| Mesa work folder | `~/Projects/mesa-venus` (outside the repository, §6.2) |
| Installed driver | 0.9.2 (pkg). The helper kext in OpenCore is 0.9.0 |
| Passing results | The user moves result files from the overlay to the host and puts them into `~/Documents` of the original VM |

- The original VM and an overlay are told apart by `VVDeviceFeatures`: **original `1104611901459`, overlay (Venus on) `1104611901467`.**
- `Kernel-*.panic` files in `/Library/Logs/DiagnosticReports` are an old panic (`initproc failed to start`) reported again at each boot. If the MD5 without the first line is `02c9beaeabc5a1135c60d678944e2542`, it is not a new panic (`sed 1d <file> | md5`).

## 4. Device test procedure (overlay)

A throw-away overlay protects the original disk (Q-17). **Once the original VM boots again, that overlay can no longer be used.**

1. Shut down the original VM → on the host in `~/OSX-KVM`:
   ```bash
   qemu-img create -f qcow2 -b macOS.img -F qcow2 macOS-venus.qcow2
   cp OVMF_VARS-1920x1080.fd OVMF_VARS-venus.fd
   ./mac-venus.sh 2> >(tee qemu-<name>.log >&2)
   ```
2. In the overlay, check that `ioreg -rw0 -c VirtioGpuDevice -l | grep VVDeviceFeatures` is `1104611901467` (stop otherwise).
3. Install the kext (run by the user; Code 28 is normal):
   ```bash
   cd ~/Projects/Virtio-Video && sudo rm -rf /Library/Extensions/VirtioVGA.kext && sudo ditto --norsrc --noextattr build/VirtioVGA.kext /Library/Extensions/VirtioVGA.kext && sudo chown -R root:wheel /Library/Extensions/VirtioVGA.kext
   sudo kmutil load -z -p /Library/Extensions/VirtioVGA.kext
   ```
4. Change boot-args (run by the user):
   ```bash
   sudo diskutil mount disk0s1 && sudo cp /Volumes/EFI/EFI/OC/config.plist /Volumes/EFI/EFI/OC/config.plist.bak
   sudo /usr/libexec/PlistBuddy -c "Set :NVRAM:Add:7C436110-AB2A-4BBB-A880-FE41995C9F82:boot-args keepsyms=1 vvideo_3d=1" /Volumes/EFI/EFI/OC/config.plist && plutil -lint /Volumes/EFI/EFI/OC/config.plist
   ```
5. Restart → run the test script → move the result file (`~/Documents/<name>.txt`) to the host → boot the original VM → put it into the original's `~/Documents`.

boot-args used: `keepsyms=1` (3D off), `vvideo_3d=1` (3D on), `vvideo_test_reset=1|2` (after 30 seconds, simulated external reset / command timeout), `-vvideooff` (driver off, AC-05), `vvideo_fail=2` (injected init failure, AC-06).

One-off test scripts are in `build/` (ignored by git): `ac10.sh`, `t093.sh` (0.9.3 regression and 3D), `t802.sh`, `t803.sh`, `t803b.sh`, `t804.sh` (performance, 12 hours, device loss), `t914.sh` (command timeout). They can be reused or adapted.

## 5. Log (in order)

| Date | Work | Result (details) |
| ---- | ---- | ---------------- |
| 11-30 | Requirements v1.5 (Venus as an option, Q-14 to 17 all A), VENUS-DESIGN, WI-7.001 boot with host options | 0.9.1 works on the device with the Venus options |
| 11-30 | WI-7.002 command slots, WI-7.003 shared memory window, WI-7.004 3D negotiation and capset | 0.9.2 to 0.9.4. 640×480 mode problem (T-06) and mode count problem (T-08) found (unrelated to 3D) |
| 12-01 | WI-7.004b T-07 fix, WI-7.005 contexts, submission, fences | 0.9.5 to 0.9.6. Average fence latency about 6 ms |
| 12-01 | WI-7.006 blobs, WI-7.006b write-combine mapping | 0.9.7 to 0.9.10. T-11 (XNU cannot map device memory cached), T-12 (freeing about 80 ms) |
| 12-01 | WI-7.007 user client and access limits, WI-7.008 fuzz, kill and reset tests | 0.9.11 to 0.9.13. **T-13 found**: a wrong comparison of the `commandSleep` result meant timeout detection never worked up to 0.9.1 |
| 12-01 | T-07 and T-13 fixes ported to `main` as 0.9.2, overlay test, **0.9.2 release** | Real timeout and recovery confirmed with `vvideo_test_reset=2` |
| 12-01 | Found the build path (with the user name) inside the pkg | From 0.9.2, `strip -S` and a home path check. Still in the public 0.9.0 and 0.9.1 pkgs (§9) |
| 12-01 | AC-10 (regression with 3D off), WI-7.008 retest of `kill -9` while waiting, 0.9.14 `vvctl reset 3` | **M4 done** |
| 12-02 | WI-8.001 study of the Mesa 26.2.8 macOS build | Builds and loads with 3 changes (V-10) |
| 12-02 | WI-8.002 Mesa backend `vn_renderer_vvideo.c` | Buffer, fence and timeline tests passed on the RADV Venus device. 5641 unit test checks |
| 12-02 | WI-8.003 `vulkaninfo`, compute and rendering through the loader | **AC-13 passed.** Long-job problem **T-15** found; the long-job item moved to WI-8.004 (user approval) |
| 12-02 to 03 | WI-8.004 performance, 12-hour repeated test (user decision: 12 instead of 24 hours), device-loss experiment, [VULKAN.en.md](VULKAN.en.md) | **M5 done.** T-15 kept as a known limitation (user decision) |
| 12-03 | Merged `main` into `feature/venus-metal` as 0.9.3, overlay test (2D regression, 3D, timeout), **0.9.3 release** | §1.3 |
| 12-03 | Removed the worktree `Virtio-Video-0.9.2` and the branch `fix/command-timeout` | dSYMs and the 0.9.2 pkg moved into `build/` |
| 12-03 | Metal review, Venera test (separate Tahoe VM) | Abort and black screen in accelerated mode. Decided not to use Venera or the Tahoe VM (METAL-REVIEW §6.4) |

## 6. Build and tests

### 6.1 kext and tools

| Command | Content |
| ------- | ------- |
| `scripts/build.sh [debug\|release]` | Builds both kexts. Keeps dSYMs in `build/dsym-archive/<UUID>.dSYM` (do not delete) |
| `scripts/test.sh` | 151 kernel-independent unit tests (ASan, UBSan) |
| `packaging/build-pkg.sh` | Release build and unit tests, then `build/pkg/VirtioVGA-<version>.pkg` and `.sha256` |
| `scripts/vvstat.sh [--log N]` | Status (the `render` and `render stats` lines are for 3D) |
| `scripts/vvctl.sh dirty\|render-test\|blob-test\|reset 1\|2\|3` | Test properties for root. `reset 3` leaves commands unnotified until recovery (a real timeout) |
| `scripts/vvrender.sh info\|basic\|bounds\|speed\|limits\|fork\|fuzz\|kill\|survive\|garbage\|timeout\|dead\|hold` | Tests of the Venus user-space interface (described at the top of `tools/vvrender.c`) |
| `scripts/mode-switch-test.sh`, `scripts/display-sleep-cycles.sh 3`, `build/ac03`, `scripts/color-bands.swift` | 2D regression (NFR-002, AC-09, AC-03, AC-04) |

### 6.2 Mesa (guest Vulkan)

Work folder `~/Projects/mesa-venus` (outside the repository, about 2 GB). The scripts download nothing and only check hashes. To recreate it, put these files in the same places:

| Location | Content | Check |
| -------- | ------- | ----- |
| `dl/mesa-26.2.8.tar.xz` | archive.mesa3d.org | SHA256 `58878dba…cecbcf` (`mesa/build.sh`) |
| `tools/python` | python-build-standalone 3.12.16 (20261201, x86_64 macOS) | SHA256 `67787e70…b1607` |
| `tools/venv` | venv of that Python: meson 1.12.1, ninja 1.13.2, Mako 1.4.3, PyYAML 6.0.4, packaging 26.4, MarkupSafe 3.0.4, cmake 4.5.1 | pip `--require-hashes` (`dl/req-hash.txt`, `dl/req-cmake.txt`) |
| `dl/*-vulkan-sdk-1.4.363.0.tar.gz` | KhronosGroup Vulkan-Headers, Vulkan-Loader, Vulkan-Tools, glslang | SHA256 pinned in `mesa/build-tools.sh` |

| Command | Result |
| ------- | ------ |
| `mesa/build.sh release\|debug` | Applies the patch and builds → `mesa-venus/out/<config>/libvulkan_virtio.dylib`, `virtio_icd.json`. Fails if non-weak unresolved symbols remain |
| `mesa/test.sh address\|thread` | Backend unit tests with a simulated kernel (5641 checks) |
| `mesa/build-tools.sh` | Loader, `vulkaninfo`, glslang → `mesa-venus/vk/` |
| `mesa/tests/build-tests.sh` | `mesa-venus/out/vk_check`, `vn_smoke` |
| `VK_DRIVER_FILES=…/virtio_icd.json DYLD_LIBRARY_PATH=…/vk/lib …/vk/bin/vulkaninfo --summary` | On the original VM (no device), "Failed to detect any valid GPUs" is expected |

## 7. Key technical facts (so they need not be investigated again)

- **QEMU 10.0.13:** Venus shared memory is a HOST3D blob (blob id 0, MAPPABLE). Per-context fences (`INFO_RING_IDX`) are checked every 10 ms. `UNMAP_BLOB` stops command processing for about 77 to 95 ms (T-12). Mapping the same blob number again after a device reset or reboot aborts QEMU, so numbers are time-seeded (V-11). The virgl path gives no error for TRANSFER or FLUSH to a missing resource (T-07).
- **virglrenderer 1.1.0:** submitting on a ring with no queue bound ends that context's worker, and about 1 second later its pending fences are reported **as successful**; the CPU ring (0) then no longer answers. The backend asks the CPU ring after a fence that took over 300 ms to decide device loss (VENUS-DESIGN §4.6, §6.2).
- **Host GPU limit (T-15):** work longer than about 2 seconds is ended by the host amdgpu (`ring gfx_0.0.0 timeout`) and still reported as successful; the next submission returns `VK_ERROR_DEVICE_LOST`.
- **XNU x86:** non-RAM physical memory is always mapped uncached, so blobs are mapped write-combine (T-11). Write ordering uses `mfence`, and an `lfence` follows reads of completion values (Mesa patch). Locked instructions on WC memory take a bus lock.
- **`IOCommandGate::commandSleep`** returns `THREAD_AWAKENED` and `THREAD_TIMED_OUT`, not IOReturn (T-13).
- **Mesa 26.2.8 on macOS:** no `SOCK_CLOEXEC`, `SYS_gettid` means something else, weak entry points need `-Wl,-undefined,dynamic_lookup` and `-Wl,-dead_strip`. The code that forces HOST_CACHED is turned off.
- **Metal:** macOS finds the Metal bundle through `MetalPluginName` of an `IOAccelerator`. x86 macOS 15 has `AppleParavirtGPU.kext` (PCI `106b:eeee`), but QEMU `apple-gfx` builds only on macOS hosts. Venera implements Metal the other way but is not used because of its license (METAL-REVIEW).

## 8. Release procedure (as done for 0.9.2 and 0.9.3)

1. Update versions in `kext/Info.plist` and `kext-helper/Info.plist`, `packaging/RELEASE-NOTES-<version>.md` (Korean and English), and the pkg name in README and NEW-VM-INSTALL.
2. `packaging/build-pkg.sh` → expand with `pkgutil --expand-full` and check the versions and that no personal path remains. If possible, test installing the pkg on an overlay.
3. Commit → `git tag -a v<version> -m "VirtioVGA <version>"` → the user runs `git push origin main feature/venus-metal v<version>`.
4. The user creates the GitHub release (body = release notes, attachments = pkg and sha256, marked Latest). Afterwards the API is used to check that the tag, attachment hashes and body match the local ones.
5. A copy of each published pkg is kept in `build/releases/<version>/`.

## 9. Open work and undecided items

| Item | State or decision needed |
| ---- | ------------------------ |
| Metal direction and Q-12 | METAL-REVIEW recommends "no Metal in software (F); GPU passthrough if really needed (A)". Update REQUIREMENT Q-12 after the user decides |
| Committing METAL-REVIEW and this document | Not committed |
| Public 0.9.0 and 0.9.1 pkg attachments | Expose the build path (with the user name); confirmed for 0.9.1 by the public file's hash. Deleting attachments cannot be undone, so the user does it or instructs it |
| T-06, T-08 | 640×480 dynamic mode, number of 1x modes and failed restore of the original mode (`error 1000`). Unrelated to 3D, cause not investigated |
| T-09, T-14 | EGL errors and broken window decoration of the host QEMU GTK window after a device reset. Host side, not fixed |
| T-10 | Report that automatic window resizing does not work after a reset. Not confirmed |
| T-15 | Known limitation (VULKAN.en.md §1.1) |
| NFR-016 | Passed with 12 hours this time (user decision). No 24-hour test was run |
| V-06, V-07, V-09 | Only the test method is documented (display kept, 2D regression, sleep together with 3D) |
| Tahoe | This project's driver has not been tested on Tahoe |
| WSI (drawing to windows) | Not in guest Vulkan |
| Files to clean up | On the original VM `~/Documents/tahoe/` (Tahoe and Venera test scripts); on the host the Tahoe files in `~/OSX-KVM` (`macOS-tahoe.qcow2`, `OpenCore-tahoe.qcow2`, `OVMF_VARS-tahoe.fd`, `BaseSystem-tahoe.img`); `build/t*.sh` |

## 10. Checks at the start of the next session

```bash
cd ~/Projects/Virtio-Video && git status -sb && git log --oneline -3 && git ls-remote https://github.com/good-ghost/OSX-VirtioVGA.git refs/heads/main
```
```bash
scripts/test.sh && scripts/build.sh release && mesa/test.sh address
```

- Check which VM you are in with `ioreg -rw0 -c VirtioGpuDevice -l | grep VVDeviceFeatures`.
- Claude's automatic memory (`memory/` of this work folder under `~/.claude/projects/`) has the items "Metal and Venus development on a separate branch" and "VirtioVGA VM shutdown stall (cause unknown) and kmutil Code 28". Venus is now merged into `main`, but "merge into main only when instructed" from the first item still applies to new work.
