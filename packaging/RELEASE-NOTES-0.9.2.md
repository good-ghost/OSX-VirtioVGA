# VirtioVGA 0.9.2

## English

### Changes

- Command timeouts and recovery now work. Up to 0.9.1 the driver did not notice that the device had stopped answering a command and kept waiting while using CPU.
- With `virtio-vga-gl`, the screen is created again after a device reset instead of freezing.
- The limit of 3 recoveries now starts again after 10 minutes without a recovery, so a VM that stays on for a long time does not lose its screen because of a few rare delays.
- For testing: boot-arg `vvideo_test_reset=2` causes one real command timeout.

### Tested

macOS 15.8.3, QEMU 10.0.13, `virtio-vga-gl`: real command timeout and simulated device reset (screen came back both times), 100 mode switches, 3 display sleep cycles, fallback boot (`-vvideooff`, `vvideo_fail=2`). Timeouts, errors and recoveries were 0 in normal use. Repeated boots and the wallpaper comparison were not tested again.

### Known issue

- After a device reset, the title bar and menu bar of the QEMU GTK window on the host may be drawn incorrectly and QEMU may print many `eglMakeCurrent failed` messages. The guest screen is not affected.

### Install / upgrade

1. `shasum -a 256 -c VirtioVGA-0.9.2.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.2.pkg -target /`
3. Restart.

When upgrading from 0.9.0 or 0.9.1 you do not need to run `opencore-setup.sh` again (the helper kext did not change except for its version). For a new VM, follow [docs/NEW-VM-INSTALL.en.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/NEW-VM-INSTALL.en.md). The package is not signed.

## 한국어

### 바뀐 점

- 명령 시간 초과와 복구가 동작합니다. 0.9.1까지는 장치가 명령에 응답하지 않아도 알지 못하고 CPU를 쓰며 계속 기다렸습니다.
- `virtio-vga-gl`에서 장치 reset 뒤 화면이 멈추지 않고 다시 만들어집니다.
- 마지막 복구 뒤 10분이 지나면 복구 한도 3회를 다시 셉니다. 오래 켜 둔 VM이 드문 지연 몇 번으로 화면을 잃지 않게 합니다.
- 시험용 boot-arg `vvideo_test_reset=2`는 명령 시간 초과를 실제로 한 번 일으킵니다.

### 시험

macOS 15.8.3, QEMU 10.0.13, `virtio-vga-gl`에서 실제 명령 시간 초과와 장치 reset 흉내(두 번 모두 화면 복구), 모드 전환 100회, 디스플레이 잠자기 3회, 예비 부팅(`-vvideooff`, `vvideo_fail=2`)을 확인했습니다. 평소 동작에서 timeouts·errors·recoveries는 0이었습니다. 부팅 반복과 배경화면 비교는 다시 시험하지 않았습니다.

### 알려진 문제

- 장치 reset 뒤 호스트 QEMU GTK 창의 제목 표시줄과 메뉴 막대가 제대로 그려지지 않고 `eglMakeCurrent failed`가 많이 출력될 수 있습니다. 게스트 화면에는 영향이 없습니다.

### 설치·업그레이드

1. `shasum -a 256 -c VirtioVGA-0.9.2.pkg.sha256`
2. `sudo installer -pkg VirtioVGA-0.9.2.pkg -target /`
3. 재부팅합니다.

0.9.0이나 0.9.1에서 올릴 때는 `opencore-setup.sh`를 다시 실행하지 않아도 됩니다(보조 kext는 버전 외에 바뀌지 않았습니다). 새 VM은 [docs/NEW-VM-INSTALL.md](https://github.com/good-ghost/OSX-VirtioVGA/blob/main/docs/NEW-VM-INSTALL.md)를 따라 주세요. 패키지는 서명되지 않았습니다.
