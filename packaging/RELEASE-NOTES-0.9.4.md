# VirtioVGA 0.9.4

## English

First packaged release of VirtioVGA, a virtio-gpu 2D framebuffer driver (kext) for macOS guests on QEMU/KVM (OSX-KVM). Guest Vulkan (Venus) is included as an experimental feature, off by default.

### Supported macOS builds (x86_64)

13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.3 `24H241`, 15.8.4 `24H326`, 26.7.3 `25G342`, 26.7.4 `25G429`. On 13 and 14 the PCI layer does not configure MSI-X, so the driver falls back to polling (every 1 ms while the device has work, every 10 ms when idle). 15 and 26 use MSI-X.

### Features

**Display**

- 10 standard modes (1024×768 – 2560×1600), the device's preferred mode, HiDPI, mode restore after reboot
- Automatic resolution change when the host QEMU window is resized (the agent app "VirtioVGA Dynamic Resize", shown under that name in Login Items)
- 128 MB VRAM report, GPU name "Virtio GPU", EDID ("QEMU Monitor")
- Hardware cursor at full size (`VVCursorScale` 100). If the guest is shown at half size in the host window (for example a 2560×1600 HiDPI guest in a 1280×800 window), set the boot-arg `vvideo_cursor_scale=50`
- Display sleep
- Boot screen: the first screen opens black and the boot logo stays until the login window, so the brief flicker comes just before the login window. `vvideo_boot_hold=0` turns the hold off

**Reliability**

- Command timeouts and automatic device recovery. With `virtio-vga-gl`, the screen is created again after a device reset
- Up to 3 recoveries; the count starts again after 10 minutes without a recovery, so a VM that stays on for a long time does not lose its screen because of a few rare delays
- Fallback to the boot framebuffer (IONDRV) on init failure
- For testing: the boot-arg `vvideo_test_reset=2` causes one real command timeout

**Settings pane**

- System Settings has a VirtioVGA pane that shows the pane (installed package), driver and helper kext versions, the interrupt mode, the macOS build, whether the window-resize agent is running, and the license

**Guest Vulkan (Venus), experimental and off by default**

- With the boot-arg `vvideo_3d=1` and the host option `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M`, programs in the guest can use the host GPU through Vulkan (Mesa Venus). Without `vvideo_3d=1` it stays a 2D driver
- Commands to the device are sent through several slots, so 3D work does not block display transfers
- The package contains only the kernel driver. The Mesa Venus Vulkan driver is built from the repository (`mesa/`); see [docs/VULKAN.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/VULKAN.en.md)

The 2D improvements for macOS 13, 14 and 26, the settings pane, the agent name and the boot screen come from [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL), a separate project that adds a Metal device. Its Metal code is not included.

### Requirements

QEMU `-device virtio-vga` (or `virtio-vga-gl`), OpenCore (`SecureBootModel` Disabled recommended).

### Tested

QEMU 10.0.13, OpenCore 1.0.8, Lilu 1.7.2, VirtualSMC 1.3.8, WhateverGreen 1.7.1.
- 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.4 `24H326`, 26.7.4 `25G429` (QEMU `virtio-vga-gl`): install over a previous driver after removing it, `opencore-setup.sh`, restart; both kexts load as 0.9.4, polling on 13 and 14 and MSI-X on 15 and 26, 10 mode switches with 0 failures, display sleep and wake, settings pane layout in Korean and English, light and dark, removal leaves no kext, pane or agent. 0 new panics.
- 15.8.3 `24H241` and 26.7.3 `25G342` were not tested with this package (the same kext code was tested on them in OSX-VirtioMETAL).
- Device recovery and guest Vulkan were tested during development on 15.8.3 with virglrenderer 1.1.0 and host RADV (GFX1151): real command timeout and device reset (the screen came back), 100 mode switches, 3 display sleep cycles, fallback boot (`-vvideooff`, `vvideo_fail=2`); with 3D on, `vulkaninfo`, compute and rendering results compared with the CPU, random input, process kill, device reset while in use, and a 12-hour repeated test (0 panics, 0 device resets, 0 leaks).
- 160 unit tests with 0 failures.

### Known issues

- If OpenCore loads `VirtualSMC`, remove QEMU's `-device isa-applesmc`; using both makes shutdown and restart hang sometimes (seen on 14 and 26).
- Keep system sleep off; the VM does not wake from system sleep (S3). Display sleep works.
- On 14, running `pkgutil` right after removing the driver sometimes makes the macOS kernel panic on the first boot. It is normal after the restart.
- On macOS 26 the window-resize agent starts only after the first keyboard or mouse input following login. Until then macOS keeps the login session in on-demand-only mode and holds back login items, including some of Apple's own agents. With automatic login and no input (for example a headless VM) it does not start; `launchctl kickstart gui/$(id -u)/local.virtiovga.vvresize` starts it.
- No Metal; transparency effects and Metal wallpapers do not appear. One monitor only. Window minimize animation is slow in 2560×1600 HiDPI (software rendering).
- Replacing the kext requires a reboot; do not unload it while it drives the screen.
- After a device reset, the title bar and menu bar of the QEMU GTK window on the host may be drawn incorrectly and QEMU may print many `eglMakeCurrent failed` messages. The guest screen is not affected.
- Guest Vulkan: host GPU work longer than the host limit (about 2 seconds with the default `amdgpu.lockup_timeout`) is ended by the host and still reported as successful; the next submission returns `VK_ERROR_DEVICE_LOST`. Display transfers pause while long GPU work runs. There is no window drawing (WSI), Metal or OpenGL, and freeing mapped Vulkan memory takes about 80 to 95 ms.

### Install

Download `VirtioVGA-0.9.4.pkg` and `VirtioVGA-0.9.4.pkg.sha256`, then follow [docs/NEW-VM-INSTALL.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/NEW-VM-INSTALL.en.md):

1. Take a host disk snapshot of the VM.
2. `shasum -a 256 -c VirtioVGA-0.9.4.pkg.sha256`
3. `sudo installer -pkg VirtioVGA-0.9.4.pkg -target /`
4. `sudo "/Library/Application Support/VirtioVGA/opencore-setup.sh"` (backs up config.plist, adds the helper kext, sets csr-active-config 0x201)
5. Restart, then check with `"/Library/Application Support/VirtioVGA/vvstat"` or the settings pane.

If SIP still blocks unsigned kexts when the package is installed, registration is left pending. Run `opencore-setup.sh`, restart, run it again and restart (the script tells you with "(1/2)").

If OSX-VirtioMETAL or a development build with a higher version is installed, remove it first with its `uninstall.sh` and restart (they use the same kext name). The installer also removes kexts and agents of earlier development builds named Virtio-Video (`VirtioVideo.kext`, `local.virtiovideo.*`), and `opencore-setup.sh` replaces their OpenCore entries. The package is not signed.

## 한국어

VirtioVGA의 첫 패키지 릴리스입니다. QEMU/KVM(OSX-KVM)의 macOS 게스트용 virtio-gpu 2D 프레임버퍼 드라이버(kext)이고, 게스트 Vulkan(Venus)이 기본으로 꺼진 시험 기능으로 들어 있습니다.

### 지원 macOS 빌드 (x86_64)

13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.3 `24H241`, 15.8.4 `24H326`, 26.7.3 `25G342`, 26.7.4 `25G429`. 13·14는 PCI 계층이 MSI-X를 구성하지 않아 폴링으로 동작합니다(장치에 일이 있는 동안 1 ms, 쉴 때 10 ms마다). 15·26은 MSI-X를 씁니다.

### 기능

**화면**

- 표준 해상도 10종(1024×768 ~ 2560×1600), 장치 선호 해상도, HiDPI, 재부팅 후 모드 복원
- 호스트 QEMU 창 크기에 맞춘 해상도 자동 전환(에이전트 앱 "VirtioVGA Dynamic Resize", 로그인 항목에 이 이름으로 보임)
- VRAM 128 MB 보고, GPU 이름 "Virtio GPU", EDID("QEMU Monitor")
- 하드웨어 커서를 원래 크기로 표시(`VVCursorScale` 100). 호스트 창에서 게스트 화면을 절반으로 줄여 보는 경우(예: 2560×1600 HiDPI 게스트를 1280×800 창으로 볼 때)에는 boot-arg `vvideo_cursor_scale=50`을 넣어 주세요
- 디스플레이 잠자기
- 부팅 화면: 첫 화면을 검게 열고 로그인 창 전까지 부트 로고를 유지해, 잠깐의 깜박임이 로그인 창 직전에만 생깁니다. `vvideo_boot_hold=0`으로 끌 수 있습니다

**안정성**

- 명령 시간 초과와 장치 자동 복구. `virtio-vga-gl`에서 장치 reset 뒤 화면을 다시 만듭니다
- 복구는 3회까지 하고, 마지막 복구 뒤 10분이 지나면 다시 셉니다. 오래 켜 둔 VM이 드문 지연 몇 번으로 화면을 잃지 않게 합니다
- 초기화에 실패하면 기존 화면(IONDRV)으로 돌아갑니다
- 시험용 boot-arg `vvideo_test_reset=2`는 명령 시간 초과를 실제로 한 번 일으킵니다

**설정 패널**

- 시스템 설정의 VirtioVGA 패널이 패널(설치한 패키지)·드라이버·보조 kext 버전, 인터럽트 방식, macOS 빌드, 창 크기 에이전트 실행 여부, 라이선스를 보여 줍니다

**게스트 Vulkan(Venus), 시험 단계이며 기본으로 꺼져 있음**

- boot-arg `vvideo_3d=1`과 호스트 옵션 `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M`을 주면 게스트 프로그램이 Vulkan(Mesa Venus)으로 호스트 GPU를 씁니다. `vvideo_3d=1`이 없으면 2D 드라이버로만 동작합니다
- 장치 명령을 여러 슬롯으로 보내므로 3D 작업이 화면 전송을 막지 않습니다
- 패키지에는 커널 드라이버만 들어 있습니다. Mesa Venus Vulkan 드라이버는 저장소(`mesa/`)에서 빌드합니다. [docs/VULKAN.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/VULKAN.md)를 따라 주세요

macOS 13·14·26 지원, 설정 패널, 에이전트 이름, 부팅 화면 같은 2D 개선은 Metal 장치를 더하는 별도 프로젝트 [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL)에서 가져왔습니다. Metal 코드는 들어 있지 않습니다.

### 요구 환경

QEMU `-device virtio-vga`(또는 `virtio-vga-gl`), OpenCore(`SecureBootModel`은 Disabled 권장)

### 시험

QEMU 10.0.13, OpenCore 1.0.8, Lilu 1.7.2, VirtualSMC 1.3.8, WhateverGreen 1.7.1.
- 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.4 `24H326`, 26.7.4 `25G429`(QEMU `virtio-vga-gl`): 이전 드라이버를 제거한 뒤 설치, `opencore-setup.sh`, 재부팅. 두 kext가 0.9.4로 올라오고 13·14는 폴링, 15·26은 MSI-X. 모드 전환 10회 실패 0, 디스플레이 잠자기·깨우기, 설정 패널 배치(한·영, 라이트·다크), 제거 뒤 kext·패널·에이전트가 남지 않음. 새 패닉 0
- 15.8.3 `24H241`과 26.7.3 `25G342`는 이 패키지로 시험하지 않았습니다(같은 kext 코드를 OSX-VirtioMETAL에서 시험함).
- 장치 복구와 게스트 Vulkan은 개발 중 15.8.3, virglrenderer 1.1.0, 호스트 RADV(GFX1151)에서 시험했습니다. 실제 명령 시간 초과와 장치 reset(화면 복구), 모드 전환 100회, 디스플레이 잠자기 3회, 예비 부팅(`-vvideooff`, `vvideo_fail=2`), 3D를 켠 상태의 `vulkaninfo`, compute·렌더링 결과를 CPU와 비교, 무작위 입력, 프로세스 강제 종료, 사용 중 장치 reset, 12시간 반복 시험(패닉 0, 장치 reset 0, 누수 0)
- 단위 테스트 160개 실패 0.

### 알려진 문제

- OpenCore가 `VirtualSMC`를 넣으면 QEMU의 `-device isa-applesmc`는 빼 주세요. 둘을 함께 쓰면 종료·재시작이 가끔 멈춥니다(14·26에서 확인).
- 시스템 잠자기는 꺼 두세요. 시스템 잠자기(S3)에서 깨어나지 못합니다. 디스플레이 잠자기는 됩니다.
- 14에서 드라이버를 제거한 직후 첫 부팅에 `pkgutil`을 실행하면 macOS 커널이 패닉으로 재시작할 때가 있습니다. 재시작한 뒤에는 정상입니다.
- macOS 26에서는 창 크기 에이전트가 로그인 뒤 첫 키보드·마우스 입력이 있어야 시작합니다. 그때까지 macOS가 로그인 세션을 "요청이 있을 때만 실행" 모드로 두고 Apple의 일부 에이전트를 포함한 로그인 항목을 미루기 때문입니다. 자동 로그인 뒤 입력이 없으면(창 없이 돌리는 VM 등) 시작하지 않으며, `launchctl kickstart gui/$(id -u)/local.virtiovga.vvresize`로 시작할 수 있습니다.
- Metal은 없습니다. 투명 효과와 Metal 배경은 나오지 않습니다. 모니터는 하나만 지원합니다. 2560×1600 HiDPI에서는 창 최소화 애니메이션이 느립니다(소프트웨어 렌더링).
- kext 교체는 재부팅으로 합니다. 화면을 맡은 동안 언로드하지 마세요.
- 장치 reset 뒤 호스트 QEMU GTK 창의 제목 표시줄과 메뉴 막대가 제대로 그려지지 않고 `eglMakeCurrent failed`가 많이 출력될 수 있습니다. 게스트 화면에는 영향이 없습니다.
- 게스트 Vulkan: 호스트 제한(기본 `amdgpu.lockup_timeout`에서 약 2초)을 넘는 GPU 작업은 호스트가 끝내고도 성공으로 보고하고, 다음 제출에서 `VK_ERROR_DEVICE_LOST`가 돌아옵니다. 긴 GPU 작업 동안 화면 전송이 멈춥니다. 창에 그리기(WSI), Metal, OpenGL은 없고, 매핑한 Vulkan 메모리를 놓는 데 약 80~95 ms가 걸립니다.

### 설치

`VirtioVGA-0.9.4.pkg`와 `VirtioVGA-0.9.4.pkg.sha256`을 내려받은 뒤 [docs/NEW-VM-INSTALL.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/NEW-VM-INSTALL.md)를 따라 주세요.

1. 호스트에서 VM 디스크 스냅샷을 만듭니다.
2. `shasum -a 256 -c VirtioVGA-0.9.4.pkg.sha256`
3. `sudo installer -pkg VirtioVGA-0.9.4.pkg -target /`
4. `sudo "/Library/Application Support/VirtioVGA/opencore-setup.sh"` (config.plist 백업, 보조 kext 추가, csr-active-config 0x201 설정)
5. 재부팅한 뒤 `"/Library/Application Support/VirtioVGA/vvstat"`나 설정 패널로 확인합니다.

패키지를 설치할 때 SIP가 서명 없는 kext를 막으면 등록을 "대기"로 둡니다. `opencore-setup.sh` → 재부팅 → `opencore-setup.sh` → 재부팅 순서로 진행합니다(스크립트가 "(1/2)"로 알려 줍니다).

OSX-VirtioMETAL이나 버전이 더 높은 개발 빌드가 설치돼 있으면 먼저 그 `uninstall.sh`로 제거하고 재부팅해 주세요(같은 kext 이름을 씁니다). 설치 프로그램은 예전 이름 Virtio-Video로 된 개발 빌드의 kext와 에이전트(`VirtioVideo.kext`, `local.virtiovideo.*`)도 지우고, `opencore-setup.sh`가 그 OpenCore 항목을 바꿉니다. 패키지는 서명하지 않았습니다.
