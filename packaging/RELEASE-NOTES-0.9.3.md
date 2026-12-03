# VirtioVGA 0.9.3

## English

### Changes

- **Guest Vulkan (Venus), experimental and off by default.** With the boot-arg `vvideo_3d=1` and the host option `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M`, programs in the guest can use the host GPU through Vulkan (Mesa Venus). Without `vvideo_3d=1` the driver behaves as in 0.9.2.
- The package contains only the kernel driver. The Mesa Venus Vulkan driver is built from the repository (`mesa/`); see [docs/VULKAN.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/VULKAN.en.md).
- Commands to the device are sent through several slots, so 3D work does not block display transfers.
- For testing: `vvideo_test_reset=2` now leaves commands unnotified until recovery (a real command timeout).

### Tested

macOS 15.8.3, QEMU 10.0.13, virglrenderer 1.1.0, host RADV (GFX1151).
- 3D off: 100 mode switches, 3 display sleep cycles, timeouts and recoveries 0.
- 3D on: `vulkaninfo`, compute and rendering results compared with the CPU, random input, process kill, device reset while in use, recovery after a command timeout, and a 12-hour repeated test (0 panics, 0 device resets, 0 leaks).

### Known issues

- Host GPU work longer than the host limit (about 2 seconds with the default `amdgpu.lockup_timeout`) is ended by the host and still reported as successful; the next submission returns `VK_ERROR_DEVICE_LOST`. Display transfers pause while long GPU work runs.
- No window drawing (WSI), Metal or OpenGL. Freeing mapped Vulkan memory takes about 80 to 95 ms.
- After a device reset, the title bar and menu bar of the QEMU GTK window on the host may be drawn incorrectly. The guest screen is not affected.

### Install / upgrade

1. `shasum -a 256 -c VirtioVGA-0.9.3.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.3.pkg -target /`
3. Restart.

When upgrading from 0.9.0 to 0.9.2 you do not need to run `opencore-setup.sh` again (the helper kext did not change except for its version). Development builds 0.9.4 to 0.9.14 have higher version numbers; remove them first with `uninstall.sh` or by replacing `/Library/Extensions/VirtioVGA.kext` by hand. For a new VM, follow [docs/NEW-VM-INSTALL.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/NEW-VM-INSTALL.en.md). The package is not signed.

## 한국어

### 바뀐 점

- **게스트 Vulkan(Venus), 시험 단계이며 기본으로 꺼져 있습니다.** boot-arg `vvideo_3d=1`과 호스트 옵션 `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M`을 주면 게스트 프로그램이 Vulkan(Mesa Venus)으로 호스트 GPU를 씁니다. `vvideo_3d=1`이 없으면 0.9.2와 같게 동작합니다.
- 패키지에는 커널 드라이버만 들어 있습니다. Mesa Venus Vulkan 드라이버는 저장소(`mesa/`)에서 빌드합니다. [docs/VULKAN.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/VULKAN.md)를 따라 주세요.
- 장치 명령을 여러 슬롯으로 보내므로 3D 작업이 화면 전송을 막지 않습니다.
- 시험용: `vvideo_test_reset=2`는 복구될 때까지 명령을 장치에 알리지 않습니다(실제 명령 시간 초과).

### 시험

macOS 15.8.3, QEMU 10.0.13, virglrenderer 1.1.0, 호스트 RADV(GFX1151).
- 3D 끔: 모드 전환 100회, 디스플레이 잠자기 3회, timeouts·recoveries 0
- 3D 켬: `vulkaninfo`, compute·렌더링 결과를 CPU와 비교, 무작위 입력, 프로세스 강제 종료, 사용 중 장치 reset, 명령 시간 초과 뒤 복구, 12시간 반복 시험(패닉 0, 장치 reset 0, 누수 0)

### 알려진 문제

- 호스트 제한(기본 `amdgpu.lockup_timeout`에서 약 2초)을 넘는 GPU 작업은 호스트가 끝내고도 성공으로 보고합니다. 다음 제출에서 `VK_ERROR_DEVICE_LOST`가 돌아옵니다. 긴 GPU 작업 동안 화면 전송이 멈춥니다.
- 창에 그리기(WSI), Metal, OpenGL은 없습니다. 매핑한 Vulkan 메모리를 놓는 데 약 80~95 ms가 걸립니다.
- 장치 reset 뒤 호스트 QEMU GTK 창의 제목 표시줄과 메뉴 막대가 제대로 그려지지 않을 수 있습니다. 게스트 화면에는 영향이 없습니다.

### 설치·업그레이드

1. `shasum -a 256 -c VirtioVGA-0.9.3.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.3.pkg -target /`
3. 재부팅합니다.

0.9.0~0.9.2에서 올릴 때는 `opencore-setup.sh`를 다시 실행하지 않아도 됩니다(보조 kext는 버전 외에 바뀌지 않았습니다). 개발판 0.9.4~0.9.14는 버전 번호가 더 크므로 `uninstall.sh`로 지우거나 `/Library/Extensions/VirtioVGA.kext`를 손으로 바꾼 뒤 설치해 주세요. 새 VM은 [docs/NEW-VM-INSTALL.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/NEW-VM-INSTALL.md)를 따라 주세요. 패키지는 서명되지 않았습니다.
