# Venus Requirement Change Proposal

English | [한국어](VENUS-REQUIREMENT-CHANGES.md)

| Item | Content |
| ---- | ------- |
| Status | **Approved (2026-11-30, user: "approve the recommended options" (권장안 승인)).** Applied to [REQUIREMENT.en.md](REQUIREMENT.en.md) v1.5 and [PROJECT-PLAN.en.md](PROJECT-PLAN.en.md). This document stays as the record at the time of approval |
| Created | 2026-11-30 |
| Design | [VENUS-DESIGN.en.md](VENUS-DESIGN.en.md) |

"Current" below is based on v1.4. Q-14 to 17 were all finalized with the recommended option (A).

## 1. Requirements to change

| ID | Current | Proposal |
| -- | ------- | -------- |
| §4.2 | Venus/Vulkan and Metal are out of scope | **Venus/Vulkan comes into scope as an optional feature.** Metal, OpenGL and `IOAccelerator` stay out of scope |
| Q-12 | A+B (2D first, Metal studied separately) | The decision stays. Following the study in B, Venus transport and guest Vulkan proceed; Metal is decided again after M5 |
| REQ-007 | `VIRGL` is not negotiated | Not negotiated by default. With `vvideo_3d=1`, REQ-080 applies |
| REQ-010 | Finds `cfg_type` 1 to 5 | Adds `cfg_type` 8 (shared memory, 64-bit). 2D initialization succeeds without it |
| REQ-024 | Command submission serialized, response time limit | 2D commands stay the same. Several 3D commands may be in flight, and fenced submissions have no time limit that resets the device |
| REQ-027 | 3D and blob features are not negotiated | The default stays. REQ-080 applies only with `vvideo_3d=1` |
| REQ-074 | No user client | `vvstat` stays the same. The Venus interface is separate, under REQ-085 |
| NFR-007 | No user client; if one is made, design validation with it | One is created only with `vvideo_3d=1`. Validation and access limits follow NFR-014 |
| HST-001 | `virtio-vga-gl` is for compatibility tests | Also used as the Venus test device (HST-007) |

SIP (`0x201`), target macOS (Q-05), license (Q-10) and installation method (Q-01) **do not change.**

## 2. New requirements

| ID | Requirement | Priority |
| -- | ----------- | -------- |
| REQ-080 | 3D features are negotiated only when `vvideo_3d=1` and VIRGL, RESOURCE_BLOB, CONTEXT_INIT and hostmem are all present. If any is missing, the driver works in 2D | M |
| REQ-081 | Capsets are read, and the 3D interface is published only when there is a Venus capset | M |
| REQ-082 | Context creation and destruction and command submission are implemented. Queue resources are reserved so that 3D does not block the 2D screen transfer | M |
| REQ-083 | Creation, mapping and release of HOST3D blobs are implemented. User mappings are removed before host mappings | M |
| REQ-084 | Fence timelines and waits per context and ring are implemented | M |
| REQ-085 | A user-space interface is provided and its version can be queried | M |
| REQ-086 | Contexts, resources and mappings are all reclaimed on process exit and device reset. The 2D screen is restored | M |
| REQ-087 | Mesa Venus is built on macOS and runs `vulkaninfo` and offscreen rendering | S |
| REQ-088 | Status properties are published (negotiated or not, context and blob counts, window usage, submission, completion and error counts) | S |
| NFR-014 | All input and device responses are validated, with limits on counts, sizes and memory. Only root or the console user can use it. Resources of other contexts cannot be accessed | M |
| NFR-015 | With `vvideo_3d` off, feature negotiation and 2D behavior are the same as 0.9.1 | M |
| NFR-016 | 0 panics, 0 device resets and 0 resource leaks in a 24-hour repeated test | M |
| NFR-017 | Venera and NullMoth code is not used. Materials consulted are recorded in the documents | M |
| HST-007 | Venus tests need `virtio-vga-gl,venus=on,blob=on,hostmem=<size>` and the virgl render server. Tests use a copied or overlay disk | M |

## 3. New acceptance criteria

| ID | Criterion | Related |
| -- | --------- | ------- |
| AC-10 | With 3D off, the applicable items of AC-01 to 09 still pass | NFR-015 |
| AC-11 | After creating and destroying contexts and blobs 1000 times, resources return to their starting values | REQ-082, 083 |
| AC-12 | No panic and the screen is kept in kill, bad input and device reset tests | REQ-086, NFR-014 |
| AC-13 | `vulkaninfo` in the macOS guest reports a RADV Venus device, and compute and rendering results match the reference | REQ-087 |

## 4. New risks

| ID | Risk | Impact | Response |
| -- | ---- | ------ | -------- |
| R-10 | OVMF or macOS does not boot with the hostmem BAR | High | Copied disk, start with a small window, revert only the host option |
| R-11 | The user client and command forwarding enlarge the kernel and host attack surface | High | Off by default, access limits, input validation, random input tests |
| R-12 | Changing the command layer breaks the stabilized 2D path | High | Separate branch; test the slot conversion alone before 3D |
| R-13 | Low performance from the 10 ms fence check | Medium | The user decides on a QEMU version change after measurement |
| R-14 | A kernel-stage cause of shutdown hangs may remain | Medium | Repeated shutdown test, serial log |
| R-15 | License dispute because Venera headers were read | Medium | Record sources, do not read the source, check before distribution |

## 5. Proposed phases and Work Items

Man-days are rough estimates.

| ID | Content | Man-day |
| -- | ------- | ------- |
| WI-7.001 | Turn on only the host options and check 0.9.1 boot and 2D (V-01, V-02) | 0.5 |
| WI-7.002 | Command slot conversion (no 3D) and 2D regression tests | 3 |
| WI-7.003 | Shared memory capability, window allocator | 1.5 |
| WI-7.004 | Feature negotiation, capset query | 1 |
| WI-7.005 | Contexts, submission, fence timelines | 3 |
| WI-7.006 | Blob creation, mapping, release and lifetime management | 3 |
| WI-7.007 | User client, access limits, input validation | 2.5 |
| WI-7.008 | Test tools; kill, random input and reset tests | 3 |
| | **M4: kernel transport complete (AC-10 to 12)** | **17.5** |
| WI-8.001 | Study the Mesa Venus macOS build | 2 |
| WI-8.002 | Renderer backend and synchronization | 5 |
| WI-8.003 | `vulkaninfo`, compute and offscreen rendering tests | 3 |
| WI-8.004 | Performance and 24-hour tests, documents | 3 |
| | **M5: guest Vulkan (AC-13)** | **13** |

If WI-7.001 does not boot, the later work is not done. Metal is handled in a new proposal after seeing the M5 result.

## 6. Decisions (all finalized as A)

| ID | Question | Options | Recommended |
| -- | -------- | ------- | ----------- |
| Q-14 | Bring Venus/Vulkan into scope as an optional feature? | A) Approve §1 to 3 B) Kernel transport (M4) only C) Hold | A, stopping depending on the WI-7.001 result |
| Q-15 | Who may access it from user space? | A) root or the console user B) root only C) all users | A. Ordinary Vulkan programs work and the range is narrow |
| Q-16 | Where do the Mesa patches go? | A) A separate folder in this repository (MIT patches only) B) A separate repository | A |
| Q-17 | Test disk? | A) qcow2 overlay B) Full copy C) Original | A. It preserves the original and uses little space. The original VM must not be started while the overlay is in use, so choose B if the original stays in use |
