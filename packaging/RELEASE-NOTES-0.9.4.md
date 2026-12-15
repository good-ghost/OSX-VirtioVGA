# VirtioVGA 0.9.4

## English

### Changes

- **macOS 13, 14, 15 and 26.** Supported builds (x86_64): 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.3 `24H241`, 15.8.4 `24H326`, 26.7.3 `25G342`, 26.7.4 `25G429`. On 13 and 14 the PCI layer does not configure MSI-X, so the driver falls back to polling (every 1 ms while the device has work, every 10 ms when idle).
- **Settings pane.** System Settings now has a VirtioVGA pane that shows the pane (installed package), driver and helper kext versions, the interrupt mode, the macOS build, whether the window-resize agent is running, and the license.
- **Agent name.** The window-resize agent is now the app "VirtioVGA Dynamic Resize", so Login Items show that name instead of `vvresize`. The old `vvresize` executable is removed on install.
- **Boot screen.** The first screen opens black and the boot logo stays until the login window, so the red rectangle during boot is gone and the brief flicker moves to just before the login window. `vvideo_boot_hold=0` turns the hold off.
- **New VMs with SIP on.** If SIP still blocks unsigned kexts when the package is installed, registration is left pending. Run `opencore-setup.sh`, restart, run it again and restart (the script tells you with "(1/2)").
- These 2D improvements come from [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL), a separate project that adds a Metal device. Its Metal code is not included.

### Tested

QEMU 10.0.13, OpenCore 1.0.8, Lilu 1.7.2, VirtualSMC 1.3.8, WhateverGreen 1.7.1.
- 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.4 `24H326`, 26.7.4 `25G429` (QEMU `virtio-vga-gl`): install over a previous driver after removing it, `opencore-setup.sh`, restart; both kexts load as 0.9.4, polling on 13 and 14 and MSI-X on 15 and 26, 10 mode switches with 0 failures, display sleep and wake, settings pane layout in Korean and English, light and dark, removal leaves no kext, pane or agent. 0 new panics.
- 15.8.3 `24H241` and 26.7.3 `25G342` were not tested with this package (the same kext code was tested on them in OSX-VirtioMETAL 0.16.0).
- 160 unit tests with 0 failures.

### Known issues

- If OpenCore loads `VirtualSMC`, remove QEMU's `-device isa-applesmc`; using both makes shutdown and restart hang sometimes (seen on 14 and 26).
- Keep system sleep off; the VM does not wake from system sleep (S3). Display sleep works.
- On 14, running `pkgutil` right after removing the driver sometimes makes the macOS kernel panic on the first boot. It is normal after the restart.
- On macOS 26 the window-resize agent starts only after the first keyboard or mouse input following login. Until then macOS keeps the login session in on-demand-only mode and holds back login items, including some of Apple's own agents. With automatic login and no input (for example a headless VM) it does not start; `launchctl kickstart gui/$(id -u)/local.virtiovga.vvresize` starts it.
- No Metal; transparency effects and Metal wallpapers do not appear. One monitor only.

### Install / upgrade

1. `shasum -a 256 -c VirtioVGA-0.9.4.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.4.pkg -target /`
3. `sudo "/Library/Application Support/VirtioVGA/opencore-setup.sh"` (updates the helper kext to 0.9.4)
4. Restart.

From 0.9.3, run `opencore-setup.sh` once after installing so that the helper kext is also 0.9.4 (the settings pane warns if the versions differ). If OSX-VirtioMETAL or a development build with a higher version (0.9.5 or later, 0.10 or later) is installed, remove it first with its `uninstall.sh` and restart (they use the same kext name; 0.9.4 was tested this way). For a new VM, follow [docs/NEW-VM-INSTALL.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/NEW-VM-INSTALL.en.md). The package is not signed.

## 한국어

### 바뀐 점

- **macOS 13·14·15·26 지원.** 지원 빌드(x86_64): 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.3 `24H241`, 15.8.4 `24H326`, 26.7.3 `25G342`, 26.7.4 `25G429`. 13·14는 PCI 계층이 MSI-X를 구성하지 않아 폴링으로 동작합니다(장치에 일이 있는 동안 1 ms, 쉴 때 10 ms마다).
- **설정 패널.** 시스템 설정에 VirtioVGA 패널이 생겼습니다. 패널(설치한 패키지)·드라이버·보조 kext 버전, 인터럽트 방식, macOS 빌드, 창 크기 에이전트 실행 여부, 라이선스를 보여 줍니다.
- **에이전트 이름.** 창 크기 자동 전환 에이전트가 앱 "VirtioVGA Dynamic Resize"가 되어 로그인 항목에 `vvresize` 대신 이 이름으로 보입니다. 설치할 때 예전 `vvresize` 실행 파일을 지웁니다.
- **부팅 화면.** 첫 화면을 검게 열고 로그인 창 전까지 부트 로고를 유지해, 부팅 중 빨간 사각형이 없어지고 잠깐의 깜박임은 로그인 창 직전으로 옮겨졌습니다. `vvideo_boot_hold=0`으로 끌 수 있습니다.
- **SIP가 켜진 새 VM.** 패키지를 설치할 때 SIP가 서명 없는 kext를 막으면 등록을 "대기"로 둡니다. `opencore-setup.sh` → 재부팅 → `opencore-setup.sh` → 재부팅 순서로 진행합니다(스크립트가 "(1/2)"로 알려 줍니다).
- 이 2D 개선은 Metal 장치를 더하는 별도 프로젝트 [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL)에서 가져왔습니다. Metal 코드는 들어 있지 않습니다.

### 시험

QEMU 10.0.13, OpenCore 1.0.8, Lilu 1.7.2, VirtualSMC 1.3.8, WhateverGreen 1.7.1.
- 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.4 `24H326`, 26.7.4 `25G429`(QEMU `virtio-vga-gl`): 이전 드라이버를 제거한 뒤 설치, `opencore-setup.sh`, 재부팅. 두 kext가 0.9.4로 올라오고 13·14는 폴링, 15·26은 MSI-X. 모드 전환 10회 실패 0, 디스플레이 잠자기·깨우기, 설정 패널 배치(한·영, 라이트·다크), 제거 뒤 kext·패널·에이전트가 남지 않음. 새 패닉 0
- 15.8.3 `24H241`과 26.7.3 `25G342`는 이 패키지로 시험하지 않았습니다(같은 kext 코드를 OSX-VirtioMETAL 0.16.0에서 시험함).
- 단위 테스트 160개 실패 0.

### 알려진 문제

- OpenCore가 `VirtualSMC`를 넣으면 QEMU의 `-device isa-applesmc`는 빼 주세요. 둘을 함께 쓰면 종료·재시작이 가끔 멈춥니다(14·26에서 확인).
- 시스템 잠자기는 꺼 두세요. 시스템 잠자기(S3)에서 깨어나지 못합니다. 디스플레이 잠자기는 됩니다.
- 14에서 드라이버를 제거한 직후 첫 부팅에 `pkgutil`을 실행하면 macOS 커널이 패닉으로 재시작할 때가 있습니다. 재시작한 뒤에는 정상입니다.
- macOS 26에서는 창 크기 에이전트가 로그인 뒤 첫 키보드·마우스 입력이 있어야 시작합니다. 그때까지 macOS가 로그인 세션을 "요청이 있을 때만 실행" 모드로 두고 Apple의 일부 에이전트를 포함한 로그인 항목을 미루기 때문입니다. 자동 로그인 뒤 입력이 없으면(창 없이 돌리는 VM 등) 시작하지 않으며, `launchctl kickstart gui/$(id -u)/local.virtiovga.vvresize`로 시작할 수 있습니다.
- Metal은 없습니다. 투명 효과와 Metal 배경은 나오지 않습니다. 모니터는 하나만 지원합니다.

### 설치 / 업그레이드

1. `shasum -a 256 -c VirtioVGA-0.9.4.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.4.pkg -target /`
3. `sudo "/Library/Application Support/VirtioVGA/opencore-setup.sh"` (보조 kext를 0.9.4로 바꿈)
4. 재부팅

0.9.3에서 올릴 때도 설치 뒤 `opencore-setup.sh`를 한 번 실행해 보조 kext도 0.9.4로 맞춰 주세요(버전이 다르면 설정 패널이 알려 줍니다). OSX-VirtioMETAL이나 버전이 더 높은 개발 빌드(0.9.5 이상, 0.10 이상)가 설치돼 있으면 먼저 그 `uninstall.sh`로 제거하고 재부팅해 주세요(같은 kext 이름을 씁니다. 0.9.4는 이 순서로 시험했습니다). 새 VM은 [docs/NEW-VM-INSTALL.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/v0.9.4/docs/NEW-VM-INSTALL.md)를 따라 주세요. 패키지는 서명하지 않았습니다.
