# Metal feasibility review

English | [한국어](METAL-REVIEW.md)

| Item | Content |
| ---- | ------- |
| Status | 2026-12-03: decided not to use Venera or the Tahoe test VM (§6.4, user decision). The overall Metal direction (F or A) and the update of REQUIREMENT Q-12 are not settled yet |
| Basis | REQUIREMENT Q-12, VENUS-DESIGN §1 (C: Metal is decided separately after the Venus results) |
| Scope | Documents only. No code was changed |

## 1. Why Metal

The guest has no Metal device (REQUIREMENT §2.5.2), so extension wallpapers such as Sequoia, transparency and blur effects, and apps that use Metal do not work or fall back to the CPU. Guest Vulkan in 0.9.3 changes **only programs that use Vulkan directly**. WindowServer and ordinary apps look for Metal, so they are not affected.

## 2. How macOS finds a Metal device (verified facts)

Checked in the `Info.plist` files of the system kexts on this guest (macOS 15.8.3 `24H241`, x86_64). No binaries were opened.

- A GPU kext publishes an `IOAccelerator` service and names the user-space Metal driver bundle with the `MetalPluginName` and `MetalPluginClassName` properties.
- **x86 macOS also contains Apple's paravirtualized GPU driver.** `AppleParavirtGPU.kext` attaches to the PCI device `106b:eeee` and names the Metal bundle `AppleParavirtGPUMetal` (class `AppleParavirtDevice`). `AppleParavirtGPUMetal.bundle`, `AppleParavirtIOSurface.kext` and others come with it.
- The AMD drivers (`AMDRadeonX6000.kext` and others) attach only to PCI IDs of the Navi 10, 12, 14, 21 and 23 families. The host's GFX1151 (RDNA 3.5 integrated GPU) is not in the list.
- QEMU's `apple-gfx-pci` (which emulates the `106b:eeee` device above) is Objective-C code using the host's `ParavirtualizedGraphics.framework`, so it builds **only on macOS hosts** (the `pvg` condition in `hw/display/meson.build` of QEMU 10.0.2).

## 3. Options

| | Method | Result | Cost and risk |
| - | ------ | ------ | ------------- |
| A | **Pass through an AMD GPU that macOS supports** (Navi 21, 23 and others, VFIO) | Real Metal for WindowServer, wallpapers and apps | The host needs such a GPU and a PCIe slot (or an eGPU). That GPU becomes dedicated to the guest. This project's driver is no longer needed |
| B | **QEMU `apple-gfx` or Apple Virtualization on a Mac host** | Paravirtualized Metal supported by Apple | The host must be a Mac. Not applicable to the current setup (Linux host) |
| C | **Implement the `106b:eeee` device on the Linux host** (QEMU device + execution with Vulkan) | The Apple driver already in the guest creates a Metal device | The device protocol is not public, so the Apple driver would have to be reverse engineered. A compiler from Metal shaders (AIR/metallib) to SPIR-V is also needed. It looks like person-years of work, and the reverse-engineering restrictions of the macOS license must be considered |
| D | **Our own Metal driver** (IOAccelerator kext + Metal bundle) | If possible, the same result as C | The private interface between Metal.framework and driver bundles would have to be reverse engineered, and it can break with every macOS update. Considered harder than C |
| E | **Per-app Metal-to-Vulkan translation library** | Only apps that use the library | WindowServer, wallpapers and transparency stay as they are. No usable public implementation is known (not checked) |
| F | **No Metal** | The current state. Static image wallpapers as a workaround | No cost |

The size of C and D is an estimate, because the protocol and interfaces were not examined. Examining them is itself reverse engineering, so the scope and the legal judgement have to be settled before any work (the source principles of design §9).

## 4. Recommendation

- **In software, F (no Metal) is recommended.** C and D, the only options this project could do, require reverse engineering private protocols and are very large. They also do not fit the principle so far (only public specifications and open source as the basis).
- **If Metal is really needed, A (GPU passthrough) is recommended.** It is the only way to get full Metal with the current Linux host. In that case the host hardware must be checked first (a free PCIe slot or an eGPU, IOMMU groups, a supported GPU).
- Either way, updating requirement Q-12 to "Metal confirmed out of scope for this project" (F) or "add passthrough guidance only" (A) is proposed.

## 5. Further review: Mac host and Venera (user question, 2026-12-03)

### 5.1 Using an old MacBook Pro as the host (option B)

- On a macOS host, QEMU `apple-gfx-pci` or UTM and Apple Virtualization give the guest a Metal device using the `AppleParavirtGPU` driver already in guest macOS. **Almost nothing has to be developed.** Running macOS VMs on Apple hardware is a use the macOS license allows.
- To check: the MacBook Pro model (Intel or not), the host macOS version, and Metal support of the host GPU. An Intel Mac host runs only x86 guests. The minimum host macOS version QEMU's `apple-gfx` needs was not checked.
- This path does not use this project's drivers (VirtioVGA, Venus). Performance is bound by the old Mac's GPU.
- Observing the `106b:eeee` protocol on a Mac host and reimplementing it on Linux (option C) is conceivable, but it is reverse engineering Apple software, so the problems of §3 remain.

### 5.2 Using Venera for the Metal analysis

Only Venera's README and NOTICE were read again (no source).

- **Venera has actually implemented option D.** With `VirtioGPUAccel.kext` (an IOAcceleratorFamily2 accelerator) and `VirtioGPUMetal.bundle` (the Metal API over Mesa's Venus Vulkan, with Metal shaders translated to SPIR-V), WindowServer and every app use Metal on the host GPU. It needs QEMU 9.2 or later and virglrenderer 1.0 or later on a Linux host; the tested guest is macOS Tahoe 26.7.3 (x86_64) and the tested host GPU is Intel. AMD is stated as untested.
- **The hardest part is NullMoth's reconstructed IOAccelerator headers**, which are PolyForm Noncommercial; Venera's own code is under PolyForm Noncommercial for that reason. The Metal-to-SPIR-V translator (metal2vulkan with NullMoth's wrapper) is LGPL-3.0-or-later.
- Therefore **building Metal into this repository (MIT) by reading Venera's source is not recommended.** Derived code could not be published as MIT, and it goes against NFR-017 (no Venera or NullMoth code) and the principles of design §9. Doing it would first require changing the requirements and this repository's licensing policy.
- Alternatives:
  - **V1. Use Venera as it is (personal, noncommercial use).** Install it instead of this project's drivers. Both use the same device, so they cannot be installed together. The current guest (macOS 15.8.3) and an AMD host are not a combination Venera has tested.
  - **V2. Contribute to Venera.** Add AMD host or macOS 15 test results to that project. Code follows that project's license.
  - **V3. Use only the LGPL translator and build the IOAccelerator part from public material.** The hardest part would have to be solved here, so it is effectively the size of option D.

## 6. Review of using Venera (2026-12-03)

Only Venera's user documents (README, `docs/INSTALL.md`, `vm/README.md`) and its release list were read. No source was read. Nothing is brought into this repository's code.

### 6.1 Requirements and our environment

| Item | Venera needs | Our environment | Judgement |
| ---- | ------------ | --------------- | --------- |
| QEMU and virglrenderer | QEMU 9.2 or later, virglrenderer 1.0 or later (Venus) | QEMU 10.0.13, virglrenderer 1.1.0 | Matches |
| Host GPU | Vulkan 1.3 with dma-buf export (ANV tested, RADV untested) | RADV GFX1151 | Untested combination |
| Host CPU | Intel tested, AMD "experimental, untested" | AMD Strix Halo | Untested combination |
| QEMU options | `hostmem=2G`, guest memory shared through memfd, `host-phys-bits-limit=40`, an OpenGL display (`gtk,gl=on` and others) | `hostmem=256M`, no memfd | Must change |
| Guest macOS | **Tahoe 26** (tested 26.7.3). On other builds the Metal desktop turns itself off and the software desktop is used | **Sequoia 15.8.3** | **A new Tahoe VM is needed** |
| Security settings | SIP `0x203` (including file system protections off), AMFI off (`amfi_get_out_of_my_way=1`) | SIP `0x201` | Lowered only in a test VM |
| Driver | Venera's own virtio-gpu kext | VirtioVGA | **Same device, cannot be used together** |

### 6.2 Judgement

- **It cannot be used on the current VM (Sequoia).** Venera is built around Tahoe internals.
- Testing it needs a **separate new macOS Tahoe VM**. It shares no disk with the original VM.
- An AMD host (RADV) is a combination Venera has not tested. Whether it works can only be found by testing.
- It lowers security a lot (any kext or library can load), so it is used only in a test VM that holds nothing important.
- License (PolyForm Noncommercial): personal and noncommercial use only.

### 6.3 Test plan (proposal)

1. Host: with OSX-KVM, fetch the macOS Tahoe recovery image and create a VM with a new disk (`macOS-tahoe.qcow2`) and a new OVMF variables file. The original VM and its OpenCore disk are not touched.
2. QEMU options: `virtio-vga-gl,venus=on,blob=on,hostmem=2G`, `memory-backend-memfd` (shared), `host-phys-bits-limit=40`, `gtk,gl=on`
3. After installing Tahoe, install Venera's release package in the guest (`Install-Venera-0.1.20.pkg`, 6.8 MB, 2026-11-22). The package writes the SIP and AMFI settings into OpenCore.
4. Check: whether `MTLCopyAllDevices()` lists a device, whether WindowServer composites with Metal (transparency, extension wallpapers), and a simple Metal app
5. Record the results in this document. Venera problems are reported as issues of that project.

Host work (1 and 2) and the guest install (3) are confirmed with the user each time, and downloads are approved first.

### 6.4 Test result and decision (2026-12-03)

- Venera 0.1.20 was installed (`--set-security --no-agent --no-app`) on a guest macOS Tahoe (a new VM) with a host AMD Strix Halo (RADV GFX1151), QEMU 10.0.13 and virglrenderer 1.1.0.
- Accelerated mode (`vgpuaccel=4`): on the first boot the screen turned black at about 30% of the Apple logo progress and QEMU ended with an abort. On the next boot it stopped at a black screen without an abort. It boots in software mode (`vgpuaccel=2`).
- QEMU and guest logs were not collected, so the cause was not confirmed. It is assumed to be a problem with the AMD host combination that Venera has not tested.
- **Decision: Venera is not used (user decision).** As before, Metal is not developed in this repository. The Tahoe test VM is not used either (user decision). This project's driver has not been tested on Tahoe.
