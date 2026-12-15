# VirtioVGA 프로젝트 계획

[English](PROJECT-PLAN.en.md) | 한국어

| 항목      | 내용                                              |
| --------- | ------------------------------------------------- |
| 기준 문서 | [REQUIREMENT.md](REQUIREMENT.md) v1.5 (2026-11-30) |
| 작성일    | 2026-11-23                                        |

## 1. 개요

OSX-KVM 게스트(macOS 15.8.3, x86_64)에서 QEMU `virtio-vga`(`1af4:1050`)를 구동하는 2D 프레임버퍼 kext를 만듭니다. 현재는 범용 `IONDRVFramebuffer`가 1280×800 한 모드만 쓰고 VRAM을 "3 MB"로 보고합니다. 이 드라이버로 해상도 선택(최대 2560×1600, HiDPI 포함)과 VRAM 표시(128 MiB)를 해결합니다.

Metal 가속, Sequoia 배경, 투명 효과는 범위 밖입니다 (REQUIREMENT §2.5.2, Q-12). Venus/Vulkan은 선택 기능으로 P7·P8에서 진행합니다 (REQUIREMENT v1.5 §5.9, [설계](VENUS-DESIGN.md)).

## 2. 일정

마감이나 전체 기간 제약은 주어지지 않았습니다. 1인 개발 기준 Man-day 추정치만 적습니다. 커널 디버깅 비중이 커서 실제 소요는 늘어날 수 있습니다.

| Phase | 이름                 | WI 수 | Man-day | 누계  | 마일스톤                                   |
| ----- | -------------------- | ----- | ------- | ----- | ------------------------------------------ |
| P0    | 개발 환경            | 8     | 8.0     | 8.0   |                                            |
| P1    | virtio 전송 계층     | 7     | 10.0    | 18.0  |                                            |
| P2    | 2D 단일 모드 출력    | 10    | 12.5    | 30.5  | **M1**: 드라이버가 virtio-gpu로 화면을 출력 |
| P3    | 모드와 VRAM          | 9     | 11.5    | 42.0  | **M2**: 해상도 선택 + VRAM 표시 (핵심 목표) |
| P4    | 커서·전원·최적화     | 5     | 7.0     | 49.0  |                                            |
| P5    | 안정화와 문서        | 10    | 9.5     | 58.5  | **M3**: 안정 버전 (AC-01~09 통과)          |
| P6    | 확장 (선택, Could)   | 2     | 4.5     | 63.0  |                                            |
| P7    | Venus 커널 전송 (선택) | 10  | 19.0    | 82.0  | **M4**: 커널 전송 완료 (AC-10~12)          |
| P8    | 게스트 Vulkan (선택) | 4     | 13.0    | 95.0  | **M5**: 게스트 Vulkan (AC-13)              |
| P9    | 0.9.4: 2D 개선과 macOS 13·14·26 (OSX-VirtioMETAL에서) | 5 | 5.0 | 100.0 | **0.9.4** 릴리스(바이너리 포함) |
| 합계  |                      | 70    | 100.0   |       |                                            |

## 3. 진행 규칙

- WI 하나를 끝내면: 빌드·단위 테스트 통과 → 체크리스트와 상태 표에 `[X]` 표시 → 커밋. 자세한 규칙은 [CLAUDE.md](../CLAUDE.md).
- kext를 VM에 설치·부팅하는 단계는 매번 사용자 확인을 받습니다. 설치 전 롤백 경로(WI-0.003)를 확인합니다.
- WI ID는 바꾸거나 재사용하지 않습니다. 끼워 넣는 작업은 `WI-2.004b`처럼 파생 ID를 씁니다.

## 4. Phase별 Work Item

### P0. 개발 환경

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-0.001  | 빌드 체계 결정과 빈 kext 빌드                       | 1.5     |
| [X]    | WI-0.002  | OpenCore 주입으로 최소 kext 로드 확인               | 1       |
| [X]    | WI-0.003  | 롤백 절차와 비활성화 boot-arg                       | 1       |
| [X]    | WI-0.004  | KDK·QEMU gdbstub 디버깅과 패닉 로그 수집 절차       | 1.5     |
| [X]    | WI-0.005  | 로깅 매크로와 로그 수준                             | 0.5     |
| [X]    | WI-0.006  | 사용자 공간 단위 테스트 하네스                      | 1       |
| [X]    | WI-0.007  | 환경 수집 스크립트 비교 모드                        | 0.5     |
| [X]    | WI-0.008  | virtio / virtio-gpu 상수·구조체 헤더                | 1       |

- WI-0.001
  - [X] Xcode 26.3에 kext 템플릿이 있는지 확인한 결과를 기록했습니다
  - [X] `scripts/build.sh` 한 번으로 `build/VirtioVGA.kext`가 만들어집니다 (종료 코드 0)
  - [X] `Info.plist`의 `OSBundleLibraries`에 IOGraphicsFamily·IOPCIFamily 의존성이 있습니다
  - [X] `kmutil libraries -p build/VirtioVGA.kext` 검사가 오류 없이 끝납니다
  - [X] CLAUDE.md의 빌드 명령 절이 채워졌습니다
- WI-0.002
  - [X] 매칭 없이 로그만 남기는 최소 kext를 OC `Kernel > Add`로 주입하는 config.plist 항목을 문서화했습니다
  - [X] 재부팅 후 `kmutil showloaded`에 이 kext가 보입니다
  - [X] 부팅 로그에 시작 로그 한 줄이 남습니다 — 통합 로그 대신 IORegistry `VVLog`로 확인 (WI-0.005 결정)
  - [X] SIP 상태가 변경 전과 같습니다 (`csrutil status`)
- WI-0.003
  - [X] `docs/INSTALL.md`에 OC 항목 비활성화(`Enabled=false`)와 호스트 스냅샷 복원 절차가 있습니다
  - [X] boot-arg `-vvideooff`가 있으면 `probe()`가 `nullptr`를 돌려줍니다
  - [X] boot-arg를 넣고 부팅해 `IONDRVFramebuffer`가 유지되는 것을 확인했습니다
- WI-0.004
  - [X] 24H241용 KDK(또는 가장 가까운 빌드) 설치 결과를 기록했습니다 (정확히 24H241, UUID 일치)
  - [X] QEMU gdbstub에 lldb로 붙어 kext 심볼에 중단점을 거는 절차를 `docs/DEBUGGING.md`에 적었습니다 — 연결·kext 심볼·메모리 읽기 확인, 중단점 적중은 실행 경로가 생기는 P1에서 확인. 커널 심볼은 lldb 19 충돌로 불가
  - [X] 패닉 보고서 위치와 수집 명령을 적었습니다 (`scripts/panic-summary.py`, dSYM UUID 보관)
- WI-0.005
  - [X] 오류/정보/디버그 세 수준의 로그 매크로가 있습니다
  - [X] boot-arg 또는 Info.plist 값으로 수준을 바꿀 수 있고, 바뀐 것을 로그로 확인했습니다
- WI-0.006
  - [X] `tests/`에서 `scripts/test.sh`로 커널 비의존 코드를 사용자 공간에서 빌드·실행합니다
  - [X] 예시 테스트 1개가 통과하고, 일부러 실패시키면 종료 코드가 0이 아닙니다
- WI-0.007
  - [X] `collect-env.sh`가 이 드라이버의 IORegistry 속성을 함께 수집합니다
  - [X] 두 수집 결과를 비교하는 방법(스크립트 또는 절차)이 있습니다
- WI-0.008
  - [X] virtio 공통·PCI capability·split virtqueue·virtio-gpu 명령/응답 구조체가 헤더에 있습니다
  - [X] 각 상수에 사양 절 번호 주석이 있습니다
  - [X] 구조체 크기를 `static_assert`로 검증하고 단위 테스트가 통과합니다

### P1. virtio 전송 계층

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-1.001  | AppleVirtIOPCITransport 공존 조사                   | 1.5     |
| [X]    | WI-1.002  | PCI capability 파싱과 BAR 매핑                      | 1.5     |
| [X]    | WI-1.003  | 장치 초기화와 feature 협상                          | 1       |
| [X]    | WI-1.004  | split virtqueue                                     | 2       |
| [X]    | WI-1.005  | MSI-X·INTx 인터럽트와 폴링 모드                     | 2       |
| [X]    | WI-1.006  | 장치 reset 처리와 전송 클래스 분리                  | 1       |
| [X]    | WI-1.007  | 전송 계층 통합 확인 (GET_DISPLAY_INFO 왕복)         | 1       |

- WI-1.001
  - [X] Apple 전송 드라이버가 장치 상태 레지스터를 건드리는지(초기화·reset 여부) 조사한 결과를 남겼습니다 (status=ACK만, 큐·MSI-X·feature 미설정)
  - [X] 공존 방법(그대로 둠 / 매칭 조정 / 우선 점유) 중 하나를 근거와 함께 정했습니다 — A(공존). 점수로 밀어내기는 로드 시점 때문에 실패(실측). 대안 C(kext 분리) 기록
  - [X] 결정이 REQ-003에 맞는지 확인했습니다 — 세 서비스 동시 부착 상태로 부팅·화면 정상. 우리 초기화 후 상태 유지는 WI-1.003에서 확인
- WI-1.002
  - [X] vendor capability(`cfg_type` 1~5)를 모두 찾아 BAR·오프셋·길이를 로그로 남깁니다 (`VVVirtioCaps`, `VVLog`)
  - [X] 범위가 BAR 크기를 넘는 capability를 거절하는 단위 테스트가 통과합니다 (`VirtioPciLayoutTests`, `PciCapWalkTests`)
  - [X] 실제 장치에서 찾은 값을 실측표에 기록했습니다 (WI-1.001 실측과 0.0.9 전송 계층 결과 일치)
- WI-1.003
  - [X] reset → ACKNOWLEDGE → DRIVER → feature → FEATURES_OK 재확인 → DRIVER_OK 순서로 진행합니다 — FEATURES_OK(status 0x0B)까지 실기 확인. DRIVER_OK는 §3.1.1대로 큐 설정 뒤(WI-1.004)에 씁니다
  - [X] `VIRTIO_F_VERSION_1`이 없으면 실패합니다 — 단위 테스트로 확인 (실제 장치는 VERSION_1을 제공하므로 실기로는 시험 불가)
  - [X] 3D/blob feature(`VIRGL`, `RESOURCE_BLOB`, `CONTEXT_INIT`)를 협상하지 않습니다 — 금지 목록과 static_assert, 단위 테스트
  - [X] 장치가 제공한 feature와 협상한 feature를 로그와 IORegistry에 남깁니다 (`VVDeviceFeatures`, `VVDriverFeatures`)
- WI-1.004
  - [X] 디스크립터 테이블·avail·used 링을 DMA 가능한 메모리로 할당하고 주소를 장치에 설정합니다 (`VVDmaBuffer` 물리 연속 1세그먼트, `setupQueue`, 두 큐 enabled=1)
  - [X] 인덱스 wrap-around를 포함한 링 로직 단위 테스트가 통과합니다 (`SplitRingTests`, 70000회 왕복)
  - [X] 큐 크기를 장치가 알려 준 값 이하로 정합니다 (`chooseQueueSize`, 장치 최대 1024 → controlq 64, cursorq 16)
- WI-1.005
  - [X] MSI-X 벡터 3개(config, controlq, cursorq)를 배정하고 인터럽트를 받습니다 — macOS가 이 장치에 MSI-X 소스를 1개만 주어 벡터 0 공유로 구현. WI-1.007 첫 명령의 완료를 MSI-X 인터럽트로 받음(interrupts=1, completions=1)
  - [X] MSI-X를 끄는 디버그 옵션에서 INTx + ISR로 동작합니다 — **이 장치에서는 시험 불가**: 레거시 인터럽트 소스가 없습니다(IOPCIMessagedInterruptController만). 코드는 있고, `vvideo_irq=1`이면 Poll로 내려갑니다
  - [X] 폴링 모드 디버그 옵션에서 인터럽트 없이 동작합니다 — `vvideo_irq=2`에서 GET_DISPLAY_INFO 왕복 성공(interrupts=0, completions=1)
- WI-1.006
  - [X] `DEVICE_NEEDS_RESET`을 감지하면 reset 후 재초기화 경로를 탑니다 (폴링 모드에서 강제로 시험) — 같은 복구 경로를 boot-arg `vvideo_test_reset=1`의 외부 reset 흉내(Lost)로 실기 확인. NEEDS_RESET 비트 판정은 단위 테스트 (QEMU에서 이 비트를 일으킬 방법이 없습니다)
  - [X] 전송 계층이 GPU 코드와 분리된 클래스로 있습니다 (`VirtioPciTransport`, `VirtioQueue`, `VVDmaBuffer` / GPU는 `VirtioGpuDevice`)
- WI-1.007
  - [X] `GET_DISPLAY_INFO` 요청과 응답이 한 번 왕복하고 scanout 0의 1280×800이 로그에 남습니다 (MSI-X, Poll 두 방식)
  - [X] kext를 실은 채 부팅해도 화면은 여전히 `IONDRVFramebuffer`로 정상입니다 (매칭은 아직 하지 않음) — 명령을 받은 뒤에도 QEMU는 VGA 출력 유지

### P2. 2D 단일 모드 출력

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-2.001  | GPU 명령 계층 (직렬화·타임아웃·응답 검사)           | 1.5     |
| [X]    | WI-2.002  | display info 조회                                   | 0.5     |
| [X]    | WI-2.003  | 프레임버퍼 메모리 풀과 backing                      | 1.5     |
| [X]    | WI-2.004  | 2D resource 생명주기와 픽셀 형식                    | 1.5     |
| [X]    | WI-2.005  | IOFramebuffer 하위 클래스 (고정 모드)               | 2.5     |
| [X]    | WI-2.006  | 부트 프레임버퍼 대체 (매칭·probe score)             | 1.5     |
| [X]    | WI-2.007  | 주기 flush 타이머                                   | 1       |
| [X]    | WI-2.008  | 실패 경로와 자원 해제                               | 1       |
| [X]    | WI-2.009  | 부트 화면 이어받기                                  | 1       |
| [X]    | WI-2.010  | virtio-vga-gl 호환 시험                             | 0.5     |

- WI-2.001
  - [X] 명령 제출이 한 번에 하나씩 직렬화됩니다 (IOCommandGate + 진행 중 명령 1개, 워크루프 스레드 호출은 거절)
  - [X] 응답 대기 타임아웃이 상수로 정의되어 있고, 타임아웃 시 오류를 돌려줍니다 (`kCommandTimeoutMs`=1000, kIOReturnTimeout 후 복구. 실제 장치는 항상 응답해 시간 초과는 실기로 일으키지 못함)
  - [X] `RESP_ERR_*`이면 명령 이름·인자를 로그로 남깁니다 (실기: `RESOURCE_UNREF arg=0xfffffff0 -> ERR_INVALID_RESOURCE_ID`)
- WI-2.002
  - [X] scanout별 활성 여부와 선호 크기를 읽고 `num_scanouts` 상한(16)을 검사합니다 (선호 크기가 0·꺼짐·2560×1600 초과면 1280×800 대체, `VVPreferredMode`)
- WI-2.003
  - [X] 128 MiB 상한의 메모리 풀에서 모드 크기만큼 할당합니다 (`VVFramebuffer` 1280×800 4,096,000바이트)
  - [X] `getApertureRange()`에 쓸 수 있는 메모리 형태(물리 연속 여부)를 실측으로 정하고 기록했습니다 (T-01) — 물리 연속 할당, 16 MiB도 부팅 직후 성공, IOMMU 변환 없음
  - [X] `ATTACH_BACKING` 항목 목록을 만들어 보냅니다 — 목록 생성(`vv/MemEntries.hpp`), WI-2.004 시험 패턴에서 전송 성공(항목 1개, 4,096,000바이트)
- WI-2.004
  - [X] create → attach → set_scanout → transfer → flush → detach → unref가 오류 없이 돕니다 (실기: 명령 10개 성공, 시간 초과 0)
  - [X] 색상 패턴(빨강·초록·파랑·흰색)이 바르게 보입니다 (AC-04, 스크린샷) — 사용자가 QEMU 창에서 왼쪽부터 빨강·초록·파랑·흰색으로 확인. 호스트 캡처는 받지 못함
- WI-2.005
  - [X] `IOFramebuffer` 필수 메서드를 구현하고 1280×800 한 모드를 보고합니다
  - [X] `setGammaTable`이 성공을 돌려줍니다, 하드웨어 커서 미지원을 보고합니다
  - [X] WindowServer가 이 프레임버퍼로 데스크톱을 그립니다 (2026-11-24, kext 0.0.23 + NdrvBlocker 0.0.1)
- WI-2.006
  - [X] `ioreg`에서 이 드라이버가 붙고 `IONDRVFramebuffer`는 없습니다 (AC-01)
  - [X] 선택한 probe score와 근거를 기록했습니다 (점수 30000. 단 실제 대체는 점수가 아니라 보조 kext의 AAPL,iokit-ignore-ndrv로 이뤄짐)
- WI-2.007
  - [X] 기본 60 Hz로 transfer + flush가 돕니다, 주기는 설정으로 바뀝니다 (0.0.24: boot-arg `vvideo_flush_ms`, `VVFlushIntervalMs=16`, flush-errors 0)
  - [X] 창 이동·타이핑이 화면에 반영됩니다 (~~녹화~~) — 사용자 육안 확인과 캡처로 판정. **녹화는 취소(사용자 결정 2026-11-25)**. 게스트 `screencapture -V`는 capture error
- WI-2.008
  - [X] 디버그 옵션으로 초기화 각 단계 실패를 주입해도 부팅이 계속되고 `IONDRVFramebuffer`가 남습니다 (AC-06) — 0.0.25: `vvideo_fail=1`(전송 계층)·`2`(장치 초기화)·`3`(프레임버퍼) 모두 IONDRV 복귀, 재차단 없음, 패닉 없음
  - [X] boot-arg `-vvideooff`로 기존 화면으로 부팅됩니다 (AC-05) — 0.0.25: 보조 kext `skipped:-vvideooff`, 본 kext 서비스 0개, IONDRV
- WI-2.009
  - [X] 드라이버가 화면을 넘겨받을 때 Apple 로고·진행 막대가 끊기지 않거나, 끊김이 1회 이내임을 녹화로 확인했습니다 — 2026-11-24 사용자 육안 확인 "검게 끊기지 않음"(virtio-vga-gl 부팅, 녹화 없음). 부트 화면 복사는 virtio-vga에서 `copied`, gl에서는 크기 불일치로 `skipped`
- WI-2.010
  - [X] `-device virtio-vga-gl` + `-display gtk,gl=on`에서 2D 출력이 되는지 시험하고 결과를 기록했습니다 (2026-11-24, kext 0.0.25: VIRGL 제공·미협상, 1600×1000 출력, flush 오류 0)

### P3. 모드와 VRAM

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-3.001  | 모드 테이블 계산                                    | 1       |
| [X]    | WI-3.002  | 모드 전환 (setDisplayMode)                          | 2       |
| [X]    | WI-3.003  | EDID 협상·검증·제공                                 | 2       |
| [X]    | WI-3.004  | 선호 해상도·EDID 모드 병합                          | 1       |
| [X]    | WI-3.005  | 디스플레이 변경 이벤트 처리                         | 1       |
| [X]    | WI-3.006  | HiDPI 모드                                          | 1.5     |
| [X]    | WI-3.007  | 선택 모드 복원                                      | 1       |
| [X]    | WI-3.008  | VRAM 보고                                           | 1.5     |
| [X]    | WI-3.009  | 드라이버 상태 IORegistry 공개                       | 0.5     |

- WI-3.001
  - [X] REQ-040 표준 모드 중 2560×1600 이하이고 풀에 들어가는 모드만 남기는 단위 테스트가 통과합니다 (vv/ModeTable.hpp, 테스트 4개)
- WI-3.002
  - [X] 시스템 설정 > 디스플레이에서 각 모드로 바꾸면 실제 해상도가 바뀝니다 (AC-03) — 0.0.26: 1280×800→1920×1080→2560×1600, 사용자 확인, system_profiler Resolution 일치
  - [X] 전환 중 이전 resource를 해제합니다, 패닉·정지가 없습니다 (resource 1→2→3, flush 오류 0, 패닉 없음)
- WI-3.003
  - [X] EDID 길이·체크섬 검증 단위 테스트가 통과합니다 (vv/Edid.hpp, 테스트 2개)
  - [X] 배경 저장소의 디스플레이 키가 `FFFFFFFF-…`가 아닌 값으로 바뀌는지 확인하고 기록했습니다 — 0.0.29: 새 키 `2043E827-27F6-C3E9-C3EF-99363AC7F093` 추가, 디스플레이 이름 "QEMU Monitor", VendorID 18708(0x4914)·ProductID 4660(0x1234)
- WI-3.004
  - [X] 선호 해상도가 기본 모드로 표시됩니다, 중복 모드가 없습니다 (Default 플래그, 표준과 같으면 표준 ID 사용, 단위 테스트)
- WI-3.005
  - [X] GTK 창 크기 변경 시 `VIRTIO_GPU_EVENT_DISPLAY`가 오는지 확인하고, 오면 모드 목록을 갱신합니다 — gl 구성에서 이벤트 2회(`VVDisplayEvents=2`), display info·EDID 재조회, 모드 목록 재구성 1회. 일반 virtio-vga+GTK에서는 이벤트 없음(WI-1.005). IOGraphics 즉시 반영·자동 전환은 WI-6.001
- WI-3.006
  - [X] 2560×1600에서 1280×800 HiDPI 모드가 시스템 설정에 보이고 선택됩니다 — macOS가 모드 목록에서 스스로 제공. system_profiler "UI Looks like 1280 x 800"
- WI-3.007
  - [X] 모드를 바꾸고 재부팅하면 같은 모드로 시작합니다 — 2560×1600 HiDPI가 0.0.27·0.0.28 재부팅 뒤 그대로 복원
- WI-3.008
  - [X] `IOFBMemorySize`가 128 MiB입니다 (0.0.28: 134217728)
  - [X] `system_profiler`의 VRAM 표시가 128 MB이고 "Kernel Extension Info"에 이 드라이버가 나옵니다 (AC-02) — VRAM 128 MB 확인. REQ-062는 v1.4에서 "'No Kext Loaded'가 사라지고 GPU 이름이 표시된다"로 바뀌었고 0.0.51에서 충족: "No Kext Loaded" 없음, 제목·"Chipset Model: Virtio GPU" (PCI `model` 속성, 2026-11-25)
  - [X] VRAM 표시에 쓰이는 속성을 조사한 결과를 기록했습니다 — IOGraphics가 getVRAMRange 길이로 IOFBMemorySize를 정하고 system_profiler가 그 값을 씁니다. 숫자 덮어쓰기는 무시됨
- WI-3.009
  - [X] 협상 feature, scanout 수, 현재 모드, 큐 통계, 오류 수가 IORegistry에 보입니다 — VVDeviceFeatures·VVDriverFeatures, VVDisplayInfo, VVCurrentMode, VVControlQueue·VVEventCounters, VVScanout

### P4. 커서·전원·최적화

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-4.001  | 하드웨어 커서 (cursorq)                             | 2       |
| [X]    | WI-4.002  | 디스플레이 잠자기·깨우기와 잠금 화면                | 1.5     |
| [X]    | WI-4.003  | 전원 상태 요청 최소 처리                            | 0.5     |
| [X]    | WI-4.004  | 변경 감지 flush                                     | 2       |
| [X]    | WI-4.005  | virtqueue 선택 feature 측정                         | 1       |

- WI-4.001
  - [X] 커서 모양·위치가 cursorq로 갱신됩니다, 모양이 바뀌는 상황(텍스트 입력, 크기 조절)을 녹화로 확인했습니다 — 0.0.40: 화살표·I·창 가장자리·링크 손 모양, 크기(50%)·클릭 위치를 사용자가 확인. `VVCursor images=9 moves=330 drops=0`. 녹화는 없음(게스트 녹화 불가, WI-2.007과 같은 제약)
  - [X] 하드웨어 커서를 끄는 옵션에서 소프트웨어 커서로 동작합니다 — boot-args `keepsyms=1 -vvideoswcursor`: `get(crsr)=0`, `VVCursor images=0 moves=0`, cursorq 0건, 게스트 커서가 화면에 그려져 모양이 바뀜(사용자 확인), 패닉 없음
- WI-4.002
  - [X] 디스플레이 잠자기 → 깨우기 → 잠금 화면 → 로그인 10회 반복에서 깨짐·검은 화면·패닉이 없습니다 (AC-09) — 0.0.36, `scripts/display-sleep-cycles.sh`: 10/10 ok, 패닉 없음, 로그인 뒤 스크린샷 2560×1600. 녹화는 없음(게스트 `screencapture -V` 불가, WI-2.007과 같은 제약)
  - [X] 잠자기 동안 flush 타이머가 멈춥니다 (로그·통계) — `VVDisplayPower sleeps=11 wakes=11`, `VVScanout blanks=11 flush-errors=0`, 잠자기 동안 호스트 창에 "Display output is not active." 
- WI-4.003
  - [X] 시스템 잠자기 요청에 패닉 없이 응답합니다 (복원 기능은 범위 밖, REQ-054 W) — `pmset sleepnow` 2회(0.0.36, 0.0.37) 모두 잠들기까지 패닉 없음. **깨어나기는 미시험**: 키 입력으로 S3의 VM이 깨어나지 않고 QEMU 모니터(`system_wakeup`)가 없음. 1회는 스스로 FullWake까지 갔으나 화면·드라이버 상태는 재시작으로 확인 못 함
- WI-4.004
  - [X] 화면이 멈춰 있을 때 전송량이 줄어든 것을 통계로 확인했습니다 — 0.0.41 정지 화면 30초: 25,188 MiB → 0 MiB (`VVDirtyStats`)
  - [X] 변경 감지를 켠 상태와 끈 상태의 CPU 사용률을 측정해 기록했습니다 — 게스트 `kernel_task` 6.1% → 24.9%, 호스트 QEMU 4.2~4.9% 차이 없음 → 기본값 꺼짐
- WI-4.005
  - [X] `INDIRECT_DESC`, `EVENT_IDX`를 켰을 때와 껐을 때를 측정하고 기본값을 정했습니다 — **켬·끔 비교 측정 없이 분석으로 결정(사용자 승인 2026-11-25)**: 기본값 둘 다 끔. 근거: 명령을 한 번에 하나씩 보내고 완료를 기다리는 구조라 묶어 알릴 완료가 없고(EVENT_IDX), 64칸 큐에서 최대 2칸만 씀(INDIRECT_DESC). 실측 명령 101.5건/s, 인터럽트 102건/s, 시간 초과 0

### P5. 안정화와 문서

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-5.001  | 24시간 연속 사용 시험                               | 1.5     |
| [X]    | WI-5.002  | 모드 전환 100회·누수 시험                           | 1       |
| [X]    | WI-5.003  | 언로드·재로드 가능성 확인                           | 1       |
| [X]    | WI-5.004  | 성능 측정                                           | 1       |
| [X]    | WI-5.005  | 보안 경계 점검                                      | 1       |
| [X]    | WI-5.006  | 호환성 점검 (Lilu/WhateverGreen, macOS 15.x)        | 0.5     |
| [X]    | WI-5.007  | 배경화면·투명 효과 전후 비교 기록                   | 1       |
| [X]    | WI-5.008  | 상태 조회 CLI                                       | 1       |
| [X]    | WI-5.009  | 설치·운영 문서와 라이선스                           | 0.5     |
| [X]    | WI-5.010  | 인수 기준 최종 점검                                 | 1       |

- WI-5.001
  - [X] 일반 작업·동영상 재생 24시간에서 패닉 0회 (NFR-001), 결과를 기록했습니다 — **12시간으로 줄여 시험하고 한계와 함께 인정(사용자 결정 2026-11-25)**: 0.0.42, 가동 12:19 동안 새 패닉 0, flush-errors·timeouts·device-errors·recoveries 0, 객체 수 변화 없음, 디스플레이 잠자기·깨우기 3회 정상. 한계: 화면이 켜져 쓰인 시간은 약 43분이고 나머지는 디스플레이 잠자기 상태, 고정 메모리 +약 299 MiB(원인 미확인)
- WI-5.002
  - [X] 모드 전환 100회에서 패닉·정지 0회, 메모리 사용량 증가가 없습니다 (NFR-002) — 0.0.41, `scripts/mode-switch-test.sh`: 17개 모드(HiDPI 포함) 100회 모두 ok, 원래 모드 복원, 패닉 0, flush-errors 0, 시간 초과 0. 드라이버 객체 수 전후 같음(VVDmaBuffer 6, VirtioQueue 2), 고정 메모리 487,130 → 486,970 페이지
- WI-5.003
  - [X] OC 주입 kext의 `kmutil unload`가 SIP 켠 상태에서 되는지 확인했습니다 — 대상이 보조 KC(SIP 0x201)로 바뀜. 화면 사용 중 `kmutil unload`: **VM이 패닉 상태로 멈춤**(강제 종료, 보고서 없음). NdrvBlocker는 Boot KC라 원래 언로드 불가
  - [X] 된다면 언로드 시 자원이 모두 해제되고 재로드가 성공합니다, 안 된다면 그 사실과 대안을 NFR-003 변경 제안으로 남겼습니다 — NFR-003을 "재부팅으로 교체"로 변경(REQUIREMENT v1.3, 사용자 승인)
- WI-5.004
  - [X] 1920×1080에서 CPU 사용률 증가분을 측정했습니다 (목표: 한 코어의 10% 이하, NFR-004) — `kernel_task` 4.6%(1920×1080), 3.8%(1280×800) vs IONDRV 1280×800 1.2~3.4% → 증가 0.4~3.4%p, 목표 안. IONDRV는 1280×800 고정이라 1920×1080끼리는 비교 불가
  - [X] 마우스·창 드래그 지연을 IONDRV와 녹화로 비교했습니다 (NFR-005) — 녹화 대신 사용자 육안 비교: "같거나 더 낫다". 게스트 녹화 불가(WI-2.007과 같은 제약)
- WI-5.005
  - [X] 호스트가 주는 모든 값의 범위 검사 위치를 목록으로 점검했습니다 (NFR-006) — 16곳 모두 검사 있음, 빠진 곳 없음
  - [X] user client가 없음을 확인했습니다 (NFR-007) — 하위 클래스·`newUserClient`·`IOUserClientClass` 없음. 설정 입구는 root만 받는 `setProperties` 하나
- WI-5.006
  - [X] Lilu·WhateverGreen이 로드된 상태에서 충돌이 없고, WhateverGreen이 이 장치를 건드리지 않음을 확인했습니다 — Lilu 1.6.8·WEG 1.6.7 로드 상태로 P2~P4 전체(모드 전환·잠자기·커서) 진행. Lilu 장치 분류가 vendor 0x1af4를 제외(소스 확인), GFX0 이름 변경·slot·model 흔적 없음. macOS 15.x 업데이트 없음(제공되는 것은 26.7.3, 범위 밖 Q-05)
- WI-5.007
  - [X] AC-07 다섯 항목을 전후로 캡처·측정해 기록했습니다 — 0.0.42: ① 사진 정상 ② Sequoia 여전히 안 그려짐(흰색 대체) ③ **단색 16 px 테두리 사라짐, 원본 색과 같음** ④ 메뉴 막대·Dock 불투명 ⑤ Metal 0. ②④⑤는 범위 밖(Q-12)
- WI-5.008
  - [X] `tools/`의 CLI가 IORegistry 상태를 읽어 출력합니다 (user client 없음) — `tools/vvstat.c`(`scripts/vvstat.sh`로 빌드·실행): kext 버전(KextManager), 프레임버퍼 연결, 주요 상태 12개, `--log N`, `--all`. 읽기 전용, root 불필요. 종료 코드 0 = driver-ok. 실행 중 발견한 `VVEventCounters` 잘림은 0.0.42에서 고침
- WI-5.009
  - [X] `docs/INSTALL.md`, `docs/DEBUGGING.md`가 최신입니다 — INSTALL: 보조 KC 설치를 본 절차로, OpenCore 일회 설정·boot-args 12개·Info.plist 기본값·끄기·복구·알려진 제약 정리. DEBUGGING: `vvstat` 해석표, 개발 중 패닉 목록. README 갱신
  - [X] MIT `LICENSE` 파일을 사용자가 정한 저작권자 이름으로 추가했습니다 — `Copyright (c) 2026 good-ghost`
- WI-5.010
  - [X] AC-01~AC-09를 모두 다시 확인하고 결과 표를 남겼습니다 — 0.0.42에서 AC-01·02·03·04·05·06·08(NFR-002)·09 재확인, AC-07·AC-08(NFR-001)은 0.0.42 기록 사용. 모두 통과(AC-08은 NFR-001 한계와 함께 인정) (`docs/ACCEPTANCE.md`)
  - [-] ~~시연 녹화를 남겼습니다~~ — **취소(사용자 결정 2026-11-25)**. 게스트 녹화 불가

### P6. 확장 (선택)

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-6.001  | 창 크기에 맞춘 자동 해상도 전환                     | 1.5     |
| [ ]    | WI-6.002  | 다중 scanout (여러 모니터) — **보류**                | 3       |

- WI-6.001
  - [X] GTK 창 크기를 바꾸면 설정에 따라 그 크기의 모드로 자동 전환됩니다 — 0.0.48 + 에이전트 `vvresize`(LaunchAgent): 창 크기 이벤트 → 동적 모드 ID 100 → 연결 변경 통지 → WindowServer가 ID 100으로 전환(깜박임 1회). 사용자 육안 확인(해상도 일치, 화면 정상). 녹화 없음(게스트 녹화 불가)
  - [X] 자동 전환을 끄는 설정이 있습니다 — Info.plist `VVAutoResize`(기본 1), boot-arg `vvideo_autoresize=0` 부팅에서 창 크기를 바꿔도 목록 유지·연결 변경 0회·해상도 그대로 확인
- WI-6.002
  - [ ] `max_outputs=2`에서 모니터 2개가 시스템 설정에 보이고 각각 출력됩니다
  - 보류 (2026-11-25, 사용자 결정): 시험 구현(0.0.49)에서 부팅 때 켜진 두 번째 출력은 그려졌으나, 실행 중 켜진 출력은 WindowServer가 열지 않았고 두 출력 상태에서 키보드 불능·재시작 멈춤·탭 분리 시 화면 꺼짐이 있었습니다. 0.0.48로 복귀, 시험 코드는 보관하지 않음(2026-11-25 정리 때 삭제)

### P7. Venus 커널 전송 (선택)

설계는 [VENUS-DESIGN.md](VENUS-DESIGN.md)를 따릅니다. 개발은 `feature/venus-metal` 브랜치에서 했고(kext 0.9.4~0.9.14), 2026-12-03 0.9.3으로 `main`에 병합했습니다(사용자 결정). 병합본 0.9.3 overlay 확인(같은 날): 3D 끔에서 협상 4294967298, AC-02·03, 모드 전환 100/100, 잠자기 3/3, timeouts·recoveries 0. 3D 켬과 `vvideo_test_reset=2`에서 명령 시간 초과 뒤 복구 1회(`command-timeout`), 이어 `vulkaninfo`·compute·렌더링·`vn_smoke`·`vvrender basic`·`fuzz`·`kill` 실패 0, 자원 0. 새 패닉 0. WI-7.001에서 부팅하지 못하면 이후 WI를 진행하지 않습니다.

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-7.001  | 호스트 옵션만 켜고 0.9.1 부팅·2D 확인(V-01, V-02) | 0.5 |
| [X]    | WI-7.002  | 명령 슬롯 전환(3D 없음)과 2D 회귀 시험 | 3 |
| [X]    | WI-7.003  | 공유 메모리 capability, 창 할당기 | 1.5 |
| [X]    | WI-7.004  | feature 협상, capset 조회 | 1 |
| [X]    | WI-7.004b | 장치 reset 뒤 scanout resource 다시 만들기 (T-07) | 0.5 |
| [X]    | WI-7.005  | 컨텍스트, 제출, fence timeline | 3 |
| [X]    | WI-7.006  | blob 생성·매핑·해제와 수명 관리 | 3 |
| [X]    | WI-7.006b | blob 접근 속도와 해제 지연 (T-11, T-12) | 1 |
| [X]    | WI-7.007  | user client, 접근 제한, 입력 검증 | 2.5 |
| [X]    | WI-7.008  | 시험 도구, 강제 종료·무작위 입력·reset 시험 | 3 |

- WI-7.001
  - [X] 새 호스트 옵션(`venus=on,blob=on,hostmem=256M`)과 0.9.1로 부팅하고 화면이 나옵니다 — 2026-11-30 overlay 디스크에서 확인. `driver-ok`, 1600×900, 장치 feature에 RESOURCE_BLOB 추가(1104611901467), 협상 값은 기존과 같음(4294967298)
  - [X] hostmem BAR의 주소·길이와 MSI-X BAR 위치를 기록했습니다 (V-01, V-02) — hostmem `0x90000000`, 256 MiB(4 GiB 아래). 4 KiB BAR(MSI-X)가 목록의 끝에서 BAR0 다음으로 이동. 더 큰 창은 시험하지 않음
  - [X] 인터럽트, 화면 전송, 해상도 전환, 재부팅이 기존과 같습니다 — 인터럽트(MSI-X, 12320회)와 화면 전송(5766회)은 오류·시간 초과·복구 0으로 확인. 해상도 전환과 overlay 안에서의 재부팅은 사용자 육안 확인(정상)
  - [X] 실패하면 호스트 옵션만 되돌려 기존 구성으로 부팅하는 것을 확인했습니다 — 시험 뒤 원본이 정상 부팅(RESOURCE_BLOB 없음, 오류 0)
- WI-7.002
  - [X] 명령 슬롯 풀, 응답 순서 바뀜, 2D 몫 예약의 단위 테스트가 통과합니다 — `CommandSlotsTests` 14개, 전체 100개 통과(ASan·UBSan). kext 0.9.2
  - [X] 3D 명령 없이 2D 시험(모드 전환 100회, 잠자기, 커서)이 기존과 같습니다 — 2026-11-30 overlay(Venus 옵션 켬), 0.9.2: 명령 82146건 모두 완료, timeouts·errors·recoveries·device-errors·flush-errors 0, 패닉 0, 잠자기 3/3, 창 크기 전환 2회, 드라이버 객체 수 전후 같음. 모드 전환 94/100, 실패 6회는 모두 640×480이며 0.9.1(원본)에서도 18개 중 같은 모드 하나만 같은 방식으로 실패(기존 문제, T-06). 장치 reset 복구는 시험하지 않음(WI-7.008). 화면·커서는 사용자 육안 확인(정상)
- WI-7.003
  - [X] `cfg_type` 8 파싱과 범위 검사의 단위 테스트가 통과합니다 — 8개(64비트 값, 짧은 capability, 넘침, BAR 밖, 정렬, 레지스터와 같은 BAR). kext 0.9.3이 찾은 창을 `VVHostVisible`에 기록. 실기 값은 WI-7.004 설치 시험에서 확인
  - [X] 창 할당기의 단위 테스트(단편화, 고갈, 넘침)가 통과합니다 — 9개(무작위 20000회 겹침 검사 포함), 전체 117개 통과. 할당기는 WI-7.006에서 kext에 연결
- WI-7.004
  - [X] `vvideo_3d` 꺼짐·켜짐·기능 부족의 협상 단위 테스트가 통과합니다 — 9개 추가(전체 126개). 장치가 3D 조합을 거절하면 2D로 다시 협상하는 경로는 실기로 일으킬 방법이 없어 코드로만 확인. kext 0.9.4
  - [X] 실기에서 Venus capset을 읽었고, 꺼짐 상태의 협상 값이 0.9.1과 같습니다 — 2026-11-30 overlay, 0.9.4. 꺼짐: 협상 4294967298, `render off`, 오류 0. 켬: 협상 4294967323, capset `1:v1/308 2:v2/1384 4:v0/160`, Venus `ready bytes=160 wire=1`, 모드 전환 100/100(원래 모드 복원만 실패, T-08), timeouts·errors·recoveries 0. reset 흉내: 복구 1회, 3D 재협상 성공, 드라이버 오류 1건(T-07), 호스트에 eglMakeCurrent 오류 다수(T-09). hostmem 창 `bar=4 off=0x0 len=0x10000000 phys=0x90000000`(WI-7.003)
- WI-7.004b
  - [X] 복구 횟수로 잃은 resource를 알아내고, 옛 번호에 명령을 보내지 않습니다 (코드 확인, kext 0.9.5)
  - [X] reset 흉내에서 창 크기 이벤트를 기다리지 않고 화면이 돌아오고 드라이버 오류가 0입니다 — 2026-12-01 0.9.6: 3D 켬·끔 모두 창 크기를 바꾸기 전에 화면 정상(사용자 육안 확인). 3D 켬은 오류 0. 3D 끔은 전송 중이던 명령이 reset으로 중단된 오류 1건(중단 처리의 정상 동작)
- WI-7.005
  - [X] 컨텍스트 생성·해제 1000회에서 오류가 없습니다 — 2026-12-01 overlay, 0.9.6: render-test 10회+250회(컨텍스트 1040개, 제출 4160건) 통과, 완료 4160, zombies·errors·timeouts·recoveries 0. 빈 제출 16건의 완료까지 평균 6.1 ms, 최대 12.5 ms(10 ms 확인 주기와 맞음). 3D 꺼짐에서 큐 64, 켬에서 큐 256
  - [X] fence timeline 단위 테스트가 통과합니다 — 12개 통과(전체 138개), kext 0.9.6
  - [-] ~~긴 작업 중 장치 reset이 없습니다~~ — WI-8.003으로 옮김(사용자 결정 2026-12-01 "옮기고 시작"). Vulkan 드라이버가 있어야 긴 작업을 만들 수 있음
- WI-7.006
  - [X] blob 생성·매핑·해제 1000회 뒤 창 사용량이 시작 값으로 돌아옵니다 — 단위 테스트 10개 추가(전체 148개), kext 0.9.7. 2026-12-01 overlay: blob-test 1·10·1000회 통과(회차마다 blob 2개, 매핑 3회, 1000회 5분 55초), `blobs=0 mapped=0 stuck=0 window=0`, timeouts·errors·recoveries 0. QEMU를 유지한 macOS 재시작 뒤 1000회도 통과, QEMU abort 없음(V-11)
  - [X] 매핑한 메모리의 쓰기·읽기가 일치합니다 (V-03) — mismatch 0, 창의 다른 위치에 다시 매핑해도 같은 내용. 속도는 1 MiB 쓰기 29 ms, 읽기 42 ms로 캐시 없는 접근으로 보임(T-11)
- WI-7.006b
  - [X] 매핑 방식별 속도를 재서 T-11의 원인이 게스트인지 호스트인지 밝혔습니다 (`vvctl cache-test <단계>`, kext 0.9.9) — **게스트(XNU)입니다.** x86 XNU는 관리 대상이 아닌 물리 주소의 페이지 표에 항상 캐시 금지를 켭니다(`pmap_get_cache_attributes`, xnu-11417.140.69). 4바이트당 쓰기: 게스트 RAM 0.2 ns, cached·기본·캐시 금지·물리 주소 설명자 97~100 ns, write-combine 0.35 ns. 읽기는 모두 약 14 ns(호스트 캐시에 남은 내용을 읽은 것으로 추정, blob-test의 DRAM 읽기는 161 ns)이고 VRAM BAR는 157~169 ns. 페이지 표를 직접 읽는 단계는 실행하지 않고 소스로 판정. 0.9.8에서 모든 측정을 한 번에 하다가 VM이 재부팅되어(2026-12-01, 패닉 기록은 overlay에만 남아 원인 미확정) 단계마다 한 가지만 하도록 바꿈
  - [X] blob 접근 속도를 고쳤거나, 고칠 수 없는 이유와 영향을 기록했습니다 — cached를 write-combine으로 매핑(0.9.10). 2026-12-01 0.9.11 실측(프로그램, 1 MiB): memcpy 쓰기 76 µs, 4바이트씩 쓰기 1.8 ms(첫 접근의 page fault 포함), 4바이트씩 읽기 44 ms, memcpy 읽기 4.1 ms, streaming load(`movntdqa`) 읽기 190 µs. 쓰기는 이전 29 ms에서 해결. 읽기는 streaming load를 쓰는 코드만 빠름
  - [X] 해제 지연(T-12)의 영향을 줄이는 방법을 정했습니다 — kext는 매핑을 스스로 해제하지 않고, Mesa 백엔드가 공유 메모리를 재사용하고 blob을 놓을 때만 해제합니다(WI-8.002에서 구현)
  - [X] 시험용 코드(`VirtioGpuDeviceCacheTest.cpp`)를 지웠습니다 (0.9.10). 0.9.8 재부팅의 원인은 찾지 못했고, 0.9.9의 1~8단계에서는 다시 나지 않음
- WI-7.007
  - [X] root와 콘솔 사용자만 열 수 있습니다 — `clientHasPrivilege`의 root·local 검사(로그인한 콘솔 세션의 사용자, XNU 소스 확인). 2026-12-01 0.9.11: 콘솔 사용자는 열림, `nobody`는 `0xe00002c1`로 거절. root로 여는 것은 따로 확인하지 않음
  - [X] 모든 호출의 경계값 시험에서 오류를 돌려주고 패닉이 없습니다 — 2026-12-01 0.9.11 `scripts/vvrender.sh`: basic 50회(725개 확인), bounds 91개, limits 22개(컨텍스트 16, blob 1024, 창 몫), fork 7개 모두 실패 0. fork한 자식은 매핑을 물려받지 않음(SIGSEGV, V-04). 매핑·제출한 채 `kill -9` 3회 뒤 모두 회수(`contexts=0 zombies=0 blobs=0 window=0`). timeouts·errors·recoveries 0, QEMU 오류 없음
- WI-7.008
  - [X] AC-10, AC-11, AC-12를 통과했습니다 — 시험 도구: `scripts/vvrender.sh fuzz|kill|survive|garbage`, `scripts/vvctl.sh reset <1|2>` (kext 0.9.13). 2026-12-01 0.9.12의 fuzz에서 T-13을 발견해 수정. 0.9.13 overlay: fuzz 21000회(시드 1·2, 스레드 4개), `kill -9` 60회, garbage 모두 실패 0. 사용 중 reset 2회(드라이버 복구, 외부 reset 흉내)에서 컨텍스트만 잃고 다시 연결됨, 매핑은 reset 전에 해제, 화면 복구(외부 reset 때 한 번 깜박임, 전송 1건 중단). 매핑한 채 `system_reset` 뒤 basic 20회·blob-test 20회 통과, QEMU abort 없음(V-11). 자원은 모두 0으로 돌아옴. **AC-11 통과, AC-12 통과**(호스트 창 장식이 깨진 것은 T-14). **AC-10 통과**(0.9.13 overlay, 3D 끔): 협상 4294967298(0.9.1과 같음), 3D 서비스 없음, AC-01(`VirtioVideoFramebuffer`), AC-02(VRAM 128 MB), AC-03(10개 모드 캡처 일치, 원래 모드 복원 실패는 T-08), AC-04(색 순서, 커서, 창 크기 변경 사용자 확인), AC-05(`-vvideooff`, 1280×800), AC-06(`vvideo_fail=2`, IONDRV 유지), NFR-002(모드 전환 100/100, 객체 수 전후 같음), AC-09(잠자기 3/3), timeouts·errors·recoveries·flush-errors 0, 새 패닉 0. AC-07(배경화면)과 AC-08의 NFR-001(부팅 반복)은 다시 시험하지 않음
  - [X] 끝나지 않은 fence를 기다리는 프로세스가 `kill -9`로 바로 끝납니다(T-13) — 2026-12-01 첫 시험은 근거로 쓸 수 없음: 종료 시점(2초 뒤)에는 호스트가 fence를 이미 풀었음(`submitted=2 completed=2`, 약 1초). 대기 중임을 확인한 뒤 종료하도록 `vvrender timeout`을 고쳐 같은 날 0.9.13 overlay에서 다시 시험: 500 ms 시간 초과, `kill -9` 389 ms에 종료, `failures=0`, 정리 뒤 `contexts=0 zombies=0 blobs=0`, 제출 18건 모두 완료

### P8. 게스트 Vulkan (선택)

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-8.001  | Mesa Venus macOS 빌드 조사 | 2 |
| [X]    | WI-8.002  | 렌더러 백엔드와 동기화 | 5 |
| [X]    | WI-8.003  | `vulkaninfo`, compute, 오프스크린 렌더링 시험 | 3 |
| [X]    | WI-8.004  | 성능·24시간 시험, 문서 | 3 |

- WI-8.001
  - [X] Mesa 버전을 고정하고 빌드 가능 여부와 필요한 도구를 기록했습니다 (V-10) — 2026-12-02 Mesa 26.2.8, 시험용 복사본에서 3곳을 고쳐 release·debug 빌드와 로드, `vkCreateInstance` 확인(장치 연결 없음). VENUS-DESIGN §6.1
- WI-8.002
  - [X] macOS 렌더러 백엔드로 Vulkan 인스턴스와 장치를 만듭니다 — 2026-12-02 백엔드와 Mesa 패치 작성, 커널을 흉내 낸 단위 시험 5641개 확인 통과(ASan·UBSan, TSan 각 4회). 0.9.14 overlay `vn_smoke`: 물리 장치 2개(`Virtio-GPU Venus (AMD Radeon Graphics (RADV GFX1151))`, 호스트 llvmpipe), 장치마다 GPU가 채운 1 MiB 버퍼를 CPU로 읽어 확인(16회), fence 50회, timeline semaphore(GPU·CPU 신호, 시간 초과)를 25번 반복해 실패 0. HOST_CACHED·외부 메모리 미보고 확인. 실행 중 `kill -9` 5회 뒤 자원 0, timeouts·recoveries 0, 새 패닉 0. 인스턴스를 없애는 데 약 300 ms(공유 메모리 해제, T-12)
- WI-8.003
  - [X] AC-13을 통과했습니다 — 2026-12-02 0.9.14 overlay, Vulkan 로더(`vulkan-sdk-1.4.363.0`) 경유: `vulkaninfo`가 `Virtio-GPU Venus (AMD Radeon Graphics (RADV GFX1151))`(Vulkan 1.3)와 호스트 llvmpipe를 보고. compute 100만 개 × 8회가 CPU 계산과 일치, 256×256 삼각형 렌더링 픽셀 일치. timeouts·recoveries 0, 남은 자원 0
  - [X] 긴 GPU 작업 확인은 WI-8.004로 옮겼습니다(2026-12-02 사용자 승인). 확인한 내용: 게스트 장치 reset은 없었으나, 2초를 넘는 작업이 호스트에서 강제 종료되고 게스트에는 성공으로 보고됨(T-15). 긴 작업 동안 화면 전송이 1~2초 멈춤
- WI-8.004
  - [X] 긴 GPU 작업 중 장치 reset이 없고, 호스트가 끊은 작업을 게스트가 실패로 알 수 있습니다 (WI-8.003에서 옮김, T-15). 호스트 `amdgpu.lockup_timeout` 안내를 문서에 넣습니다 — 2026-12-03 사용자 결정: 알려진 한계로 둠. 게스트 장치 reset은 없었고(12시간 시험 포함), 끊긴 작업은 다음 제출에서 `VK_ERROR_DEVICE_LOST`로 드러남(T-15). 증상과 호스트 설정은 [VULKAN.md](VULKAN.md) §1.1
  - [X] 성능(fence 지연 포함)을 기록했습니다 — 2026-12-02 0.9.14 overlay(`vk_check perf`): 빈 제출 4.1 µs, fence 왕복 평균 3.22 ms·중앙값 0.09 ms·p99 11.85 ms·최대 12.03 ms(200회), 4 MiB host-visible 버퍼 생성·매핑 1.1 ms, CPU 쓰기 4.40 ms, 해제 95.5 ms(T-12), compute 100만 개 9.0 ms, 인스턴스 생성 7 ms·삭제 301 ms
  - [X] NFR-016을 통과했습니다 — 2026-12-02 18:00 ~ 12-03 06:00 12시간: 1393주기, 실패 0, 자원 미회수 0, 제출 1,625,160건 모두 완료, timeouts·recoveries·device-errors·flush-errors 0, 패닉 0. 드라이버 객체 수(VirtioGpuDevice·Render·UserClient·Queue·VVDmaBuffer)는 처음부터 끝까지 같았음. 시스템 전체의 고정 메모리는 자정 무렵 한 번 약 105 MB 늘고 이후 일정(원인 미확인, 반복 증가 없음). 조건: 2026-12-02 사용자 결정으로 이번 시험은 12시간(오후 6시 무렵 시작). `build/t804.sh`: 1분 남짓 주기로 compute·렌더링·`vn_smoke`·`vvrender basic`, 10주기마다 실행 중 `kill -9`, 주기마다 자원 0 확인, 10분마다 커널 객체 수·고정 메모리·패닉 기록. 호스트 제한(T-15) 때문에 2초를 넘는 작업은 넣지 않음

### P9. 0.9.4: 2D 개선과 macOS 13·14·26 (OSX-VirtioMETAL에서)

VirtioVGA 0.9.3에서 갈라진 [OSX-VirtioMETAL](https://github.com/good-ghost/OSX-VirtioMETAL)이 만든 2D 개선을 가져와 0.9.4로 냅니다(2026-12-15 사용자 지시, REQUIREMENT v1.6). Metal 관련 코드(번들, Metal 서비스, 합성 스위치)는 가져오지 않습니다.

| Status | ID        | Description                                         | Man-day |
| ------ | --------- | --------------------------------------------------- | ------- |
| [X]    | WI-9.001  | 2D kext 개선 가져오기, 배포 대상 13.0 | 1.5 |
| [X]    | WI-9.002  | 창 크기 에이전트 이름 변경("VirtioVGA Dynamic Resize") | 0.5 |
| [X]    | WI-9.003  | 시스템 설정 패널(상태·라이선스) | 1 |
| [X]    | WI-9.004  | macOS 13·14·15·26 지원과 새 VM 설치 흐름 | 1.5 |
| [X]    | WI-9.005  | 릴리스 0.9.4(바이너리 포함) | 0.5 |

- WI-9.001
  - [X] 부팅 화면(검은 첫 scanout, 첫 SET_SCANOUT 미루기, 같은 해상도 모드 설정 때 유지 끝냄), 13·14의 MSI-X 실패 때 폴링 대체와 일이 있는 동안 1 ms 폴링, 배포 대상 13.0을 가져오고 빌드·단위 테스트가 통과합니다 (REQ-091, NFR-008) — 2026-12-15. OSX-VirtioMETAL의 2D 커밋 6건을 충돌 없이 적용(나머지는 Metal 전용이라 제외). 빌드 성공, 단위 테스트 160 실패 0. 13·14 폴링 확인
- WI-9.002
  - [X] 에이전트가 앱 번들 "VirtioVGA Dynamic Resize"로 설치되어 실행되고, 0.9.3의 `vvresize`는 지워집니다 (REQ-089) — 2026-12-15. 13·14·15.8.4에서 앱 번들로 실행 확인. 26.7.4에서는 로그인 뒤 첫 키보드·마우스 입력이 있어야 시작함: 그때까지 launchd가 GUI 영역을 on-demand-only mode로 두고 RunAtLoad 실행을 미룸(Apple의 TextInputMenuAgent·AirPlayUIAgent 등도 같음). QEMU `sendkey`·`mouse_move` 뒤 바로 실행됨. 13·14·15는 입력 없이도 곧 풀림
- WI-9.003
  - [X] 패널이 패널·드라이버·보조 kext 버전, 인터럽트 방식, macOS, 에이전트 상태를 보이고 라이선스 창이 열리며, 한·영과 라이트·다크에서 배치가 맞습니다 (REQ-090) — 2026-12-15. `tests/prefpane/render.m`으로 여백 20·값 열 위치 확인(한·영 × 라이트·다크). 설치한 13·26에서 패널·드라이버·보조 kext 0.9.4, 폴링/MSI-X, 에이전트 상태가 맞게 보임
- WI-9.004
  - [X] 13·14·15(15.8.3·15.8.4)·26(26.7.3·26.7.4)에서 pkg 설치, OpenCore 설정, 재부팅 뒤 드라이버가 올라오고 모드 전환·디스플레이 잠자기가 되며, 제거가 됩니다 (NFR-008) — 2026-12-15. 13.7.8·14.8.9·15.8.4·26.7.4에서 `-snapshot`으로 이전 드라이버 제거 → pkg 설치 → `opencore-setup.sh` → 재부팅: 두 kext 0.9.4, 13·14 폴링·15·26 MSI-X, 모드 전환 10회 실패 0, 디스플레이 잠자기·깨우기, 제거 뒤 kext·패널·에이전트 없음, 새 패닉 0. 15.8.3은 사용자 지시로 이번 시험에서 뺐고(개발 VM), 26.7.3 VM은 26.7.4로 병합되어 이 패키지로는 시험하지 않음(같은 kext 코드는 OSX-VirtioMETAL 0.16.0에서 시험됨)
- WI-9.005
  - [X] 0.9.4 pkg와 sha256을 GitHub 릴리스에 올리고 `main`·`v0.9.4`가 있습니다 — 2026-12-15. 태그에서 다시 빌드한 pkg·sha256을 릴리스 'VirtioVGA 0.9.4'에 첨부(사용자 "전부 진행"), 노트는 packaging/RELEASE-NOTES-0.9.4.md

## 5. 요구사항 추적

`W`(이번 범위 제외)인 요구사항은 WI가 없습니다.

| 요구사항 | 우선 | WI                              |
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
| REQ-054  | W    | (제외) 최소 처리만 WI-4.003     |
| REQ-060  | M    | WI-3.008                        |
| REQ-061  | M    | WI-3.008                        |
| REQ-062  | S    | WI-3.008                        |
| REQ-063  | S    | WI-1.003, WI-3.009              |
| REQ-064  | M    | WI-0.005                        |
| REQ-070  | M    | WI-0.002, WI-5.009              |
| REQ-071  | M    | WI-0.003                        |
| REQ-072  | M    | WI-0.003, WI-2.008              |
| REQ-073  | W    | (제외)                          |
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

## 6. 계획 단계에서 발견한 기술 확인 사항

요구사항을 바꾸지는 않았습니다. 해당 WI에서 실측한 뒤 필요하면 요구사항 변경을 제안합니다.

| ID   | 내용                                                                                                                                       | 확인 WI  |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------ | -------- |
| T-01 | **해결(2026-11-24, WI-2.003)**: 프레임버퍼를 물리 연속으로 할당합니다. 2560×1600(16 MiB)도 부팅 직후 연속 할당 성공, 장치 주소 = CPU 물리 주소(IOMMU 없음). REQ-030(연속 아니어도 됨)과 충돌하지 않으므로 요구사항은 바꾸지 않습니다. 남은 위험: 실행 중 모드 전환 때 단편화로 큰 연속 할당이 실패할 수 있음 → WI-3.002에서 확인. 원래 내용: | `IOFramebuffer::getApertureRange()`는 `IODeviceMemory`(물리 주소 범위)를 돌려줍니다. 프레임버퍼가 물리적으로 연속이어야 할 가능성이 있어 REQ-030("물리 연속일 필요 없음")과 충돌할 수 있습니다 | WI-2.003 |
| T-02 | NFR-003(언로드 후 재로드)은 OC 주입만 쓰기로 한 Q-01 결정과 함께 성립하는지 확인되지 않았습니다 — **해소(2026-11-25)**: 화면 사용 중 언로드 불가 확인, NFR-003을 재부팅 교체로 변경                                                   | WI-5.003 |
| T-03 | REQ-043은 REQUIREMENT §11에서 P3과 P6 양쪽에 적혀 있습니다. 우선순위 C에 맞춰 P6(WI-6.001)에 배치했습니다                                            | —        |
| T-04 | OC 주입 kext는 부트 kernel collection에 들어가고 IOGraphicsFamily는 시스템 collection에 있어, 이 드라이버는 시스템 collection 로드 후에 로드됩니다 (WI-0.002 실측). 부트 프레임버퍼 대체·부트 화면 이어받기에 영향이 있는지 확인 필요 **2026-11-24 확정 (kext 0.0.21): IOGraphicsFamily 심볼을 쓰는 kext는 OC 주입으로 로드되지 않습니다. IOFramebuffer 하위 클래스는 보조 collection 등 다른 로드 경로가 필요** | WI-2.006, WI-2.009 |
| T-05 | AppleVirtIOPCITransport가 GPU 장치를 먼저 차지합니다. 우리 kext는 늦게 로드되어(T-04) 같은 카테고리에서 점수로 밀어낼 수 없습니다(WI-1.001 실측). 공존 방식으로 진행하고, 우리 초기화 후 외부 reset이 관찰되면 kext 분리로 바꿉니다 | WI-1.003, WI-1.006 |
| T-06 | 640×480 창으로 부팅하면 그 크기가 동적 모드로 등록되고, 창이 커진 뒤 드라이버는 목록에서 지우지만(0.9.1 로그: `mode list rebuilt (10 modes)`) WindowServer에는 남습니다. 그 모드로 바꾸면 오류 없이 무시됩니다(0.9.1·0.9.2 실측 2026-11-30). 다른 모드에는 영향이 없습니다. 고칠지는 정하지 않음 | — |
| T-07 | 장치 reset 복구 뒤 scanout resource 번호를 그대로 씁니다. 커서는 복구 횟수로 잃은 것을 알지만 scanout은 전송 오류로만 압니다. `virtio-vga-gl`의 QEMU 10.0.13은 없는 resource에 대한 TRANSFER·FLUSH에 오류를 주지 않으므로(소스 확인) 스스로 다시 만들지 않습니다. 2026-11-30 시험에서는 reset으로 창 크기가 바뀌어 모드가 다시 설정되면서 새 resource가 연결됐고, 옛 번호의 UNREF가 오류 1건을 남겼습니다. 0.9.1에도 있는 문제입니다. 0.9.5에서 수정. 2026-12-01 0.9.6(3D 켬)에서 창 크기 이벤트 없이 `scanout resource 4 lost by device reset` 뒤 바로 새 resource를 연결했고 드라이버 오류 0. 3D를 끈 reset에서는 기다리던 전송 1건이 reset으로 중단되어(`kIOReturnAborted`) 오류 1건, 이어서 새 resource 연결. 두 경우 모두 창 크기를 바꾸기 전에 화면이 정상으로 돌아옴(사용자 육안 확인) — **해결** | WI-7.004b |
| T-08 | 1280×800 창으로 부팅한 0.9.4(3D 켬)에서 macOS가 1440×900 이상의 1배 모드를 보여 주지 않아 모드가 18개가 아니라 10개였고, 원래 모드(1600×900 1배) 복원이 `error 1000`으로 실패했습니다. 640×480으로 부팅한 0.9.1에는 1배 모드가 있습니다. 2026-12-01 0.9.6에서 3D를 꺼도 1280×800으로 부팅하면 같은 10개와 같은 복원 실패가 나와 **3D와 무관함을 확인**했습니다. 원인은 조사하지 않음 | — |
| T-09 | 3D를 켠 채 장치 reset을 흉내 낸 부팅에서 호스트 QEMU(GTK)가 `Gdk-WARNING: eglMakeCurrent failed`를 많이 남겼습니다(앞부분은 남지 않아 시작 시점과 횟수를 모름). 2026-12-01 0.9.6에서 3D 켬 77734줄, 3D 끔 46069줄로 **3D와 무관하게** 납니다. 첫 오류는 부팅과 로그인 뒤에 났습니다(사용자 보고). reset 흉내(시작 30초 뒤) 시점과 맞는 것으로 추정하며, reset이 없는 0.9.7 부팅(2026-12-01, macOS 재시작 포함)에서는 0줄이므로 **장치 reset 흉내 때만** 납니다. 0.9.6의 reset 시험에서도 화면은 정상이었습니다. 2026-11-30 시험에서는 화면과 커서가 정상으로 돌아왔습니다(사용자 육안 확인) | WI-7.008 |
| T-10 | reset을 흉내 낸 부팅(3D 켬·끔 모두)에서 창 크기를 바꾸면 창이 원래 크기로 돌아간다는 사용자 보고(2026-12-01). 자동 해상도 전환(WI-6.001)이 reset 뒤에 동작하지 않는 것인지, reset이 없는 부팅에서도 같은지 확인하지 않았습니다 | WI-7.008 |
| T-11 | 매핑한 blob의 접근이 4바이트당 쓰기 약 112 ns, 읽기 약 161 ns로 느립니다(0.9.7 실측). 장치는 cached(1)를 알렸고 드라이버는 `kIOMapCopybackCache`로 매핑했으므로, 원인은 XNU가 장치 메모리를 캐시하지 않는 것입니다(WI-7.006b). 쓰기는 write-combine으로 고쳤습니다(1 MiB 29 ms → 76 µs). 읽기는 일반 코드로 1 MiB 4~44 ms로 느리고 streaming load는 190 µs이므로, 매핑한 메모리를 직접 읽는 프로그램(readback)이 느립니다 | WI-7.006b, WI-8.002 |
| T-12 | 호스트 매핑 해제(`UNMAP_BLOB`)가 한 번에 약 77 ms 걸리고, 그동안 QEMU가 화면 명령도 처리하지 않습니다(0.9.7 실측, V-06). 자주 해제하면 화면이 끊길 수 있습니다. QEMU 10.0.13 소스에서 해제 완료는 RCU 콜백을 기다리는데, 콜백이 30개보다 적으면 10 ms씩 최대 5번 쉬므로 50 ms 이상이 기본으로 걸립니다(실측과 맞음). 호스트 코드는 고치지 않으므로(§4.2) 해제 횟수를 줄이는 방법만 쓸 수 있습니다. 0.9.11 시험 중 눈에 띄는 화면 끊김은 없었습니다(사용자 육안 확인) | WI-7.006b |
| T-13 | `IOCommandGate::commandSleep`은 `THREAD_TIMED_OUT` 등을 돌려주는데 `kIOReturnTimeout`·`kIOReturnAborted`와 비교해, 기한이 지나도 알지 못하고 CPU를 쓰며 돌았습니다. **0.9.1을 포함한 모든 이전 버전에서 명령 시간 초과와 복구(REQ-024)가 동작하지 않았고, 이전 시험의 `timeouts=0`은 근거가 되지 못합니다.** 2026-12-01 `vvrender fuzz`가 멈추며 발견(끝나지 않는 fence를 기다리는 프로세스가 `kill -9`로도 끝나지 않음). 0.9.13에서 수정: 기한이 지나면 링을 직접 확인하고 한 번 더 기다린 뒤 복구하며, 10분 동안 문제가 없으면 복구 횟수를 다시 셉니다. 0.9.13 시험에서 fuzz가 12초에 끝나고 평소 동작에서 `timeouts`·`recoveries`가 0이었으나(이때부터 의미 있는 값), fence 대기 시간 초과는 `vvrender timeout`에서 정확히 500 ms에 확인. 명령 시간 초과 뒤 장치 복구는 `main`에 옮긴 0.9.2에서 확인(`vvideo_test_reset=2`, timeouts=1·recoveries=1). 이 브랜치의 슬롯 방식 코드는 2026-12-01 0.9.14 overlay에서 `vvctl reset 3`(복구 때까지 controlq를 알리지 않음)으로 확인: 3D 켬·끔 모두 timeouts=1·recoveries=1(`command-timeout`), 화면 resource 재생성, 전송 초당 62회로 계속. 3D 사용 중이던 프로그램은 매핑이 먼저 해제되고 Aborted를 받았으며(`survive` 실패 0), 복구 뒤 basic 20회 통과, 자원 모두 0. 공개한 0.9.1에는 남아 있음 | WI-7.008 |
| T-14 | 0.9.13 묶음 3(매핑한 채 `system_reset`, 재시작)에서 호스트 QEMU 창의 제목 표시줄과 메뉴 막대가 제대로 그려지지 않았습니다(2026-12-01 사용자 보고). 같은 로그에 `eglMakeCurrent failed`가 111725줄 있습니다. 게스트 화면은 정상이었습니다. QEMU의 GTK 창 그리기 문제로 보이며 T-09와 같은 원인으로 추정합니다. 장치 reset이 없었던 재시작(0.9.7)에서는 EGL 오류가 0줄이었습니다. `hold` 상태의 일반 재시작 2회도 macOS는 정상으로 재시작했고 창 장식만 깨졌습니다(사용자 보고). 0.9.2(3D 없음) 시험에서도 같은 QEMU를 켠 채 reset 시험 두 번을 하고 재시작한 뒤 깨졌습니다(EGL 오류 255105줄). 3D와 무관하며 QEMU를 다시 켤 때까지 남는 것으로 추정합니다. QEMU를 새로 켜고 reset 시험을 하지 않은 0.9.2 pkg 설치 시험(모드 전환 100회, 잠자기 1회)에서는 창 장식이 정상이었습니다(사용자 확인). 호스트 코드는 고치지 않습니다(§4.2) | — |
| T-15 | 2026-12-02 WI-8.003: 목표 8초의 compute 작업이 2.12초 만에 **성공으로** 끝났지만 확인한 값 17개 중 15개가 틀렸습니다. 호스트 커널 로그에 Venus 작업 프로세스(`virgl-1-gpu_ren`, `vkr-ring-1`)의 `ring gfx_0.0.0 timeout`과 ring reset이 있습니다. 호스트 amdgpu가 시간 제한(이 호스트는 기본값, 약 2초로 추정)을 넘은 작업을 끝내고, virglrenderer 1.1.0은 그 fence도 성공으로 알리므로(소스 확인) 게스트는 실패를 알 수 없습니다. 재시험(같은 날, 시간 맞추기를 고친 `vk_check`)에서 1.12초 작업은 결과가 맞았고, 목표 4초 작업은 2.06초에 끝나며 17개 모두 틀렸습니다. 호스트 로그에는 그 시각에 `ring gfx_0.0.0 timeout`이 정확히 1건 늘었습니다(`dmesg -T` 시각은 실제보다 약 1시간 46분 늦게 찍힘). **호스트의 GPU 작업 제한은 약 2초로 확인했습니다.** 긴 작업 동안 화면 전송이 그 시간만큼 멈췄습니다(1.12초 작업 때 약 2초, 2초 작업 때 약 3~4초 동안 전송 62회). virgl이 화면 전송에도 같은 GPU를 쓰기 때문으로 봅니다. 사용자는 마우스와 화면이 정상이었다고 보고했습니다. 2026-12-03 실험(`vk_check lost`): 끊긴 작업 자체는 여전히 성공으로 보고되지만, **그 컨텍스트의 다음 제출**에서 호스트 RADV가 `context is guilty of a hard recovery`로 거절하고 virglrenderer가 컨텍스트를 끝내며, 백엔드의 생존 확인이 이를 잡아 `VK_ERROR_DEVICE_LOST`를 돌려줬습니다. 다른 프로그램(새 컨텍스트)은 바로 정상 동작. **알려진 한계로 둠(2026-12-03 사용자 결정).** 호스트 `amdgpu.lockup_timeout` 안내는 [VULKAN.md](VULKAN.md) §1.1 | WI-8.004 |
