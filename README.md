# VirtioVGA

[English](README.en.md) | 한국어

OSX-KVM(QEMU/KVM)에서 실행되는 macOS 게스트용 **virtio-gpu 2D 프레임버퍼 드라이버(kext)**입니다.

드라이버가 없으면 게스트는 펌웨어(OVMF GOP)가 넘겨준 부트 프레임버퍼(`IONDRVFramebuffer`)로 화면을 그립니다. 이때 해상도가 하나로 고정되고 VRAM은 "3 MB"로 표시됩니다. VirtioVGA는 virtio-gpu 명령으로 화면을 구성하는 `IOFramebuffer`를 제공합니다.

## 기능

- 해상도 10종(1024×768 ~ 2560×1600), 장치 선호 해상도, HiDPI, 재부팅 후 모드 복원
- 호스트 QEMU 창 크기에 맞춘 해상도 자동 전환(에이전트 "VirtioVGA Dynamic Resize", 0.9.3까지 `vvresize`)
- 시스템 설정의 VirtioVGA 패널: 패널·드라이버·보조 kext 버전, 인터럽트 방식, 에이전트 상태, 라이선스(0.9.4)
- 부팅 화면 개선: 첫 화면을 검게 열고 로그인 창 전까지 부트 로고를 유지(0.9.4)
- VRAM 128 MB 보고, GPU 이름 "Virtio GPU", EDID로 모니터 식별("QEMU Monitor")
- 하드웨어 커서(virtio cursorq), boot-arg로 소프트웨어 커서 전환
- 디스플레이 잠자기: 전송을 멈추고 화면을 끈 뒤, 깨우면 복원
- 장치 오류 때 자동 복구, 초기화에 실패하면 기존 화면(IONDRV)으로 복귀
- 읽기 전용 상태 조회 도구 `vvstat`

Metal(GPU 가속)은 범위 밖입니다. 투명 효과와 Metal로 그리는 배경(Sequoia 등)은 동작하지 않습니다. 다중 모니터는 지원하지 않습니다(WI-6.002 보류).

## 대상 환경

- macOS x86_64: 13.7.8 `22H730`, 14.8.9 `23J631`, 15.8.3 `24H241`, 15.8.4 `24H326`, 26.7.3 `25G342`, 26.7.4 `25G429`(0.9.4부터, 0.9.3까지는 15.x만). 13·14는 MSI-X를 쓸 수 없어 폴링으로 동작합니다.
- OpenCore 1.0.6·1.0.8. Lilu 1.7.2·VirtualSMC 1.3.8·WhateverGreen 1.7.1과 함께 쓸 수 있음을 확인했습니다. OpenCore가 `VirtualSMC`를 넣으면 QEMU의 `-device isa-applesmc`는 빼 주세요(둘을 함께 쓰면 종료·재시작이 가끔 멈춤).
- QEMU 10.0.13 `-device virtio-vga`(또는 `virtio-vga-gl`), GTK 디스플레이
- SIP `csr-active-config` 0x201(Kext Signing만 해제)
- 호스트 VM 구성 예시: 명령줄 실행용 [docs/OSX-KVM/mac.sh](docs/OSX-KVM/mac.sh), virt-manager(libvirt)용 [docs/OSX-KVM/macOS-libvirt-Sequoia.xml](docs/OSX-KVM/macOS-libvirt-Sequoia.xml). 쓰는 방법은 [docs/NEW-VM-INSTALL.md §1.1](docs/NEW-VM-INSTALL.md)에 있습니다.

## 설치

- **새 VM**: GitHub Releases의 `VirtioVGA-0.9.4.pkg`로 설치합니다. 순서는 [docs/NEW-VM-INSTALL.md](docs/NEW-VM-INSTALL.md)를 따라 주세요. 패키지를 설치하고 `opencore-setup.sh`를 한 번 실행한 뒤 재부팅하면 됩니다. SIP가 아직 켜진 새 VM에서는 `opencore-setup.sh` → 재부팅 → `opencore-setup.sh` → 재부팅 순서로 두 번 실행합니다.
- **소스에서 빌드해 설치·교체**(개발용), 설정값, 롤백: [docs/INSTALL.md](docs/INSTALL.md)
- **문제가 생겼을 때**: [docs/DEBUGGING.md](docs/DEBUGGING.md)

## 빌드

```bash
scripts/build.sh
```

```bash
scripts/test.sh
```

```bash
packaging/build-pkg.sh
```

`build/VirtioVGA.kext`, `build/VirtioVGANdrvBlocker.kext`, `build/pkg/VirtioVGA-<버전>.pkg`가 만들어집니다. Xcode(명령줄 도구, macOS SDK)가 필요합니다. 패키지는 서명하지 않습니다.

## 문서

| 문서 | 내용 |
| ---- | ---- |
| [docs/NEW-VM-INSTALL.md](docs/NEW-VM-INSTALL.md) | 새 VM에 pkg로 설치하기 |
| [docs/INSTALL.md](docs/INSTALL.md) | 개발용 설치·교체, 설정, 롤백, 알려진 제약 |
| [docs/DEBUGGING.md](docs/DEBUGGING.md) | 상태 조회, 로그, 패닉 분석 |
| [docs/REQUIREMENT.md](docs/REQUIREMENT.md) | 요구사항 (v1.5) |
| [docs/PROJECT-PLAN.md](docs/PROJECT-PLAN.md) | 프로젝트 계획과 진행 상태 |
| [docs/VENUS-DESIGN.md](docs/VENUS-DESIGN.md) | Venus 전송 설계 (선택 기능, 구현 전) |
| [docs/ACCEPTANCE.md](docs/ACCEPTANCE.md) | 인수 기준 최종 점검 결과 |

`docs/` 바로 아래 문서에는 영어판(`*.en.md`)이 같은 폴더에 있습니다.

## 디렉터리

| 경로                | 용도                                                         |
| ------------------- | ------------------------------------------------------------ |
| `kext/`             | 본 드라이버 소스. `kext/include/vv/`는 커널에 의존하지 않는 로직(단위 테스트 대상) |
| `kext-helper/`      | IONDRV 차단 보조 kext (OpenCore 주입)                        |
| `tools/`            | 사용자 공간 도구 (`vvstat.c`, `vvresize.swift`)               |
| `packaging/`        | 설치 패키지 빌드, OpenCore 설정·제거 스크립트                 |
| `prefpane/`         | 시스템 설정의 VirtioVGA 패널 (0.9.4)                          |
| `scripts/`          | 빌드, 시험, 측정, 환경 수집, 패닉 요약                       |
| `tests/`            | 단위 테스트 (`scripts/test.sh`)                              |
| `mesa/`             | 게스트 Vulkan(Mesa Venus) 백엔드, 패치, 빌드·시험 스크립트 ([docs/VULKAN.md](docs/VULKAN.md)) |
| `docs/`             | 요구사항, 계획, 설치·디버깅 문서                             |
| `docs/OSX-KVM/`     | 호스트 VM 구성 예시 (`mac.sh`, `macOS-libvirt-Sequoia.xml`)   |

## 상태 (2026-12-15, 0.9.4)

- P0~P5 완료, 인수 기준 AC-01~09 통과(M3). P6의 창 크기 자동 전환(WI-6.001) 완료, 다중 모니터(WI-6.002) 보류
- 0.9.0에서 이름을 Virtio-Video(`VirtioVideo.kext`)에서 VirtioVGA(`VirtioVGA.kext`)로 바꾸고 설치 패키지를 추가했습니다.
- 0.9.2에서 명령 시간 초과 감지와 장치 복구를 고쳤습니다([릴리스 노트](packaging/RELEASE-NOTES-0.9.2.md)).
- 2026-12-03 소스(0.9.3, 아직 릴리스 전)에 게스트 Vulkan(Venus, 시험 단계, 기본 꺼짐)을 합쳤습니다. 커널 전송(M4)과 게스트 Vulkan(M5) 완료. 사용 방법은 [docs/VULKAN.md](docs/VULKAN.md)
- 0.9.4에서 OSX-VirtioMETAL의 2D 개선을 가져와 macOS 13·14·15·26을 지원하고, 에이전트 이름 변경과 설정 패널을 더했습니다([릴리스 노트](packaging/RELEASE-NOTES-0.9.4.md)).

## 관련 프로젝트

[OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL)은 VirtioVGA 0.9.3에서 갈라져 나와, QEMU `virtio-vga-gl`(Venus)로 호스트 GPU를 쓰는 **Metal 장치**를 더한 시험 프로젝트입니다. 2D 드라이버의 개선(부팅 화면, macOS 13·14·26 지원, 설정 패널 등)은 그쪽에서 먼저 만들어 VirtioVGA 0.9.4로 가져왔습니다. 두 프로젝트는 같은 kext 이름(`VirtioVGA.kext`)을 쓰므로 한 VM에는 하나만 설치합니다. Metal이 필요 없으면 VirtioVGA를, 허용한 앱의 Metal을 시험하려면 OSX-VirtioMETAL을 쓰세요.

## 라이선스

MIT — [LICENSE](LICENSE)
