# 개발 진행 기록과 인수인계

[English](DEVELOP_PROCESS.en.md) | 한국어

| 항목 | 내용 |
| ---- | ---- |
| 기준 시점 | 2026-12-03, 커밋 `da7d3ac`(`main` = `feature/venus-metal` = 태그 `v0.9.3`) |
| 다루는 기간 | 2026-11-30 ~ 2026-12-03 (Venus/Vulkan 추가, 0.9.2·0.9.3 릴리스, Metal 검토) |
| 목적 | 이 기간의 작업 세션이 없어져도 다른 세션이 이 문서만 읽고 이어서 진행할 수 있게 합니다 |

새 세션은 먼저 §1(현재 상태)과 §2(작업 규칙)를 읽고, 하려는 일에 맞춰 §4(실기 시험), §6(빌드·시험), §9(남은 일)를 봅니다. 상세한 실측값과 결정은 [PROJECT-PLAN.md](PROJECT-PLAN.md)(WI 체크리스트, T-항목)와 [VENUS-DESIGN.md](VENUS-DESIGN.md)에 있으며, 이 문서는 그 위치를 안내합니다.

## 1. 현재 상태

### 1.1 저장소

| 항목 | 상태 |
| ---- | ---- |
| 원격 | GitHub `good-ghost/OSX-VirtioVGA` (공개) |
| 브랜치 | `main`, `feature/venus-metal` 둘 다 `da7d3ac`이고 원격과 같습니다. 다른 로컬 브랜치·worktree는 없습니다 |
| 공개 릴리스 | `v0.9.3`(최신, 2026-12-03), `v0.9.2`, `v0.9.1`, `v0.9.0` |
| 커밋하지 않은 파일 | `docs/METAL-REVIEW.md`, `docs/METAL-REVIEW.en.md`, 이 문서와 영어판 |
| kext 버전 | 본 kext `VirtioVGA.kext` 0.9.3, 보조 kext `VirtioVGANdrvBlocker.kext` 0.9.3 |

### 1.2 기능과 마일스톤

| 마일스톤 | 상태 | 근거 |
| -------- | ---- | ---- |
| M1~M3 (2D 드라이버, AC-01~09) | 완료(이전 기간) | PROJECT-PLAN P0~P5 |
| M4 커널 전송 (AC-10~12, P7) | **완료** | WI-7.001~7.008 |
| M5 게스트 Vulkan (AC-13, P8) | **완료** | WI-8.001~8.004 |
| P6 다중 모니터 (WI-6.002) | 보류(이전 결정) | |
| Metal | 개발하지 않음. 방향 확정과 Q-12 갱신은 남음 | [METAL-REVIEW.md](METAL-REVIEW.md) |

0.9.3에서 게스트 Vulkan(Venus)은 **시험 단계이며 기본으로 꺼져 있습니다**(boot-arg `vvideo_3d=1`과 호스트 `venus=on` 옵션이 있어야 켜짐). pkg에는 커널 드라이버만 있고 Mesa 드라이버는 저장소의 `mesa/`에서 빌드합니다([VULKAN.md](VULKAN.md)).

### 1.3 버전 번호의 흐름 (헷갈리기 쉬움)

- `main`: 0.9.1 → **0.9.2**(T-07·T-13 수정을 옮김, 릴리스) → 0.9.3
- `feature/venus-metal`: 개발판 **0.9.2~0.9.14**(WI-7.002의 0.9.2는 `main`의 0.9.2와 다른 내용) → `main`을 병합하며 **0.9.3**으로 정함(사용자 지시)
- 개발판 0.9.4~0.9.14는 숫자가 0.9.3보다 크므로, 그 개발판이 설치된 VM에 0.9.3 pkg를 설치하면 덮어쓰지 않을 수 있습니다. 시험에 쓴 overlay는 모두 버렸습니다.
- 다음 버전은 0.9.4부터 쓰면 됩니다(개발판 번호와 겹치지만 배포되지 않았음).

## 2. 작업 규칙 (이 기간에 사용자와 정한 것)

[CLAUDE.md](../CLAUDE.md)와 전역 규칙에 더해 다음을 지켰습니다.

- **언어:** 대화와 문서는 한국어 존댓말. `docs/*.md`는 영어판 `*.en.md`를 함께 고칩니다. 식별자·커밋 타입은 영어.
- **커밋:** 사용자가 요청할 때만. WI 하나에 커밋 하나, 형식 `<type>(WI-p.nnn): <요약>`. 메시지 끝에 `Co-Authored-By` 줄.
- **푸시:** 이 VM에서는 SSH 키 암호를 입력할 수 없어 `git push`가 `Permission denied (publickey)`로 실패합니다. **사용자가 터미널에서 직접 푸시**하고, 그 뒤 `git ls-remote https://github.com/good-ghost/OSX-VirtioVGA.git`로 확인했습니다.
- **sudo:** 필요한 명령은 사용자가 직접 실행합니다. 세션에서 sudo 암호를 받거나 쓰지 않습니다. 대화나 터미널에 암호처럼 보이는 문자열이 나온 적이 있으나 **어디에도 다시 적지 않습니다.**
- **kext 설치·EFI 변경:** 매번 사용자 확인. **원본 VM에는 하지 않고 qcow2 overlay에서만** 했습니다(§4).
- **개인 정보:** 사용자 이름·홈 경로·이메일·호스트 이름을 저장소에 넣지 않습니다. 커밋 전 추가한 줄에서 사용자 이름, `/Users/`, `/home/`을 grep으로 찾아 없는지 확인했습니다. pkg는 `build-pkg.sh`가 홈 경로가 남으면 실패하게 했습니다(0.9.2부터).
- **출처 원칙:** Venera·NullMoth 코드는 쓰지 않습니다(NFR-017, 라이선스 PolyForm Noncommercial). 설계 전에 Venera의 README·NOTICE·헤더 2개를 읽었다는 사실은 VENUS-DESIGN §9에 기록돼 있습니다. QEMU·XNU·virglrenderer 소스는 동작 확인에만 쓰고 저장소에 복사하지 않습니다. Mesa(MIT)는 패치로만 둡니다.
- **질문과 구현 구분:** "검토", "질문"에는 문서와 선택지만 제시하고 코드를 바꾸지 않습니다.
- **기록:** 실측 결과와 결정은 PROJECT-PLAN의 WI 체크리스트 항목에, 새로 발견한 문제는 T-항목으로 적었습니다. 사용자 결정은 "사용자 결정"으로 표시했습니다.

## 3. 환경

### 3.1 호스트

| 항목 | 값 |
| ---- | -- |
| OS | Debian 13, 커널 7.1.x |
| CPU·GPU | AMD Strix Halo, 내장 GPU RDNA 3.5(GFX1151), 호스트 Vulkan 드라이버 RADV |
| QEMU | 10.0.13, virglrenderer 1.1.0(Venus 켬) |
| VM 폴더 | `~/OSX-KVM` (OSX-KVM 저장소) |
| 원본 VM | `mac.sh`, 디스크 `macOS.img`(qcow2, OpenCore가 디스크 안 EFI에 있음), 변수 `OVMF_VARS-1920x1080.fd` |
| 시험 VM | `mac-venus.sh` = `mac.sh`에서 디스크를 `macOS-venus.qcow2`, 변수를 `OVMF_VARS-venus.fd`로 바꾸고 `-device virtio-vga-gl,venus=on,blob=on,hostmem=256M`을 쓴 것 |

- 호스트의 `mac.sh`는 저장소의 [OSX-KVM/mac.sh](OSX-KVM/mac.sh)와 다릅니다(네트워크가 `-netdev bridge,br=virbr0`, `qemu-bridge-helper`에 setuid 설정).
- 호스트 GPU 작업 시간 제한: `amdgpu.lockup_timeout` 기본값에서 약 2초(T-15).
- `dmesg -T`의 시각은 실제보다 약 1시간 46분 늦게 찍혔습니다(T-15 분석 때 확인).

### 3.2 게스트 (이 세션이 돈 원본 VM)

| 항목 | 값 |
| ---- | -- |
| macOS | 15.8.3 `24H241`, x86_64, SIP `0x201` |
| 저장소 | `~/Projects/Virtio-Video` |
| Mesa 작업 폴더 | `~/Projects/mesa-venus` (저장소 밖, §6.2) |
| 설치된 드라이버 | 0.9.2(pkg). 보조 kext는 OpenCore에 있는 0.9.0 |
| 결과 주고받기 | 사용자가 overlay의 결과 파일을 호스트로 옮긴 뒤 원본 VM의 `~/Documents`에 넣어 줌 |

- 원본 VM과 overlay는 `VVDeviceFeatures` 값으로 구별합니다. **원본 `1104611901459`, overlay(Venus 켬) `1104611901467`.**
- `/Library/Logs/DiagnosticReports`의 `Kernel-*.panic`은 부팅 때마다 예전 패닉(`initproc failed to start`)이 다시 보고되는 것입니다. 첫 줄을 뺀 MD5가 `02c9beaeabc5a1135c60d678944e2542`이면 새 패닉이 아닙니다(`sed 1d <파일> | md5`).

## 4. 실기 시험 절차 (overlay)

원본 디스크를 보호하려고 매번 버리는 overlay를 썼습니다(Q-17). **원본 VM을 다시 켜면 그 overlay는 쓸 수 없습니다.**

1. 원본 VM 종료 → 호스트 `~/OSX-KVM`에서:
   ```bash
   qemu-img create -f qcow2 -b macOS.img -F qcow2 macOS-venus.qcow2
   cp OVMF_VARS-1920x1080.fd OVMF_VARS-venus.fd
   ./mac-venus.sh 2> >(tee qemu-<이름>.log >&2)
   ```
2. overlay에서 `ioreg -rw0 -c VirtioGpuDevice -l | grep VVDeviceFeatures`가 `1104611901467`인지 확인(아니면 멈춤).
3. kext 설치(사용자 실행, Code 28은 정상):
   ```bash
   cd ~/Projects/Virtio-Video && sudo rm -rf /Library/Extensions/VirtioVGA.kext && sudo ditto --norsrc --noextattr build/VirtioVGA.kext /Library/Extensions/VirtioVGA.kext && sudo chown -R root:wheel /Library/Extensions/VirtioVGA.kext
   sudo kmutil load -z -p /Library/Extensions/VirtioVGA.kext
   ```
4. boot-args 변경(사용자 실행):
   ```bash
   sudo diskutil mount disk0s1 && sudo cp /Volumes/EFI/EFI/OC/config.plist /Volumes/EFI/EFI/OC/config.plist.bak
   sudo /usr/libexec/PlistBuddy -c "Set :NVRAM:Add:7C436110-AB2A-4BBB-A880-FE41995C9F82:boot-args keepsyms=1 vvideo_3d=1" /Volumes/EFI/EFI/OC/config.plist && plutil -lint /Volumes/EFI/EFI/OC/config.plist
   ```
5. 재부팅 → 시험 스크립트 실행 → 결과 파일(`~/Documents/<이름>.txt`)을 호스트로 옮김 → 원본 VM 부팅 → 원본 `~/Documents`에 넣음.

쓴 boot-args: `keepsyms=1`(3D 끔), `vvideo_3d=1`(3D 켬), `vvideo_test_reset=1|2`(30초 뒤 외부 reset 흉내 / 명령 시간 초과), `-vvideooff`(드라이버 끔, AC-05), `vvideo_fail=2`(초기화 실패 주입, AC-06).

일회용 시험 스크립트는 `build/`(git 무시)에 있습니다: `ac10.sh`, `t093.sh`(0.9.3 회귀·3D), `t802.sh`, `t803.sh`, `t803b.sh`, `t804.sh`(성능·12시간·장치 손실), `t914.sh`(명령 시간 초과). 다음 시험에 그대로 쓰거나 고쳐 쓸 수 있습니다.

## 5. 진행 기록 (시간 순)

| 날짜 | 작업 | 결과 (상세 위치) |
| ---- | ---- | ---------------- |
| 11-30 | 요구사항 v1.5(Venus 선택 기능, Q-14~17 모두 A), VENUS-DESIGN 작성, WI-7.001 호스트 옵션 부팅 | 0.9.1이 Venus 옵션 장치에서 정상 동작 |
| 11-30 | WI-7.002 명령 슬롯, WI-7.003 공유 메모리 창, WI-7.004 3D 협상·capset | 0.9.2~0.9.4. 640×480 모드 문제(T-06), 모드 수 문제(T-08) 발견(3D와 무관) |
| 12-01 | WI-7.004b T-07 수정, WI-7.005 컨텍스트·제출·fence | 0.9.5~0.9.6. fence 지연 평균 약 6 ms |
| 12-01 | WI-7.006 blob, WI-7.006b write-combine 매핑 | 0.9.7~0.9.10. T-11(XNU는 장치 메모리를 캐시 매핑 불가), T-12(해제 약 80 ms) |
| 12-01 | WI-7.007 user client·접근 제한, WI-7.008 fuzz·kill·reset 시험 | 0.9.11~0.9.13. **T-13 발견**: `commandSleep` 반환값 비교 오류로 0.9.1까지 시간 초과 감지가 동작하지 않았음 |
| 12-01 | `main`에 T-07·T-13 수정을 0.9.2로 옮김, overlay 실기, **0.9.2 릴리스** | `vvideo_test_reset=2`로 실제 시간 초과·복구 확인 |
| 12-01 | pkg에 빌드 경로(사용자 이름 포함)가 들어간 것을 발견 | 0.9.2부터 `strip -S`와 홈 경로 검사. 0.9.0·0.9.1 공개 pkg에는 남아 있음(§9) |
| 12-01 | AC-10(3D 끔 회귀), WI-7.008 대기 중 `kill -9` 재시험, 0.9.14 `vvctl reset 3` | **M4 완료** |
| 12-02 | WI-8.001 Mesa 26.2.8 macOS 빌드 조사 | 3곳 수정으로 빌드·로드(V-10) |
| 12-02 | WI-8.002 Mesa 백엔드 `vn_renderer_vvideo.c` | RADV Venus 장치로 버퍼·fence·timeline 시험 통과. 단위 시험 5641개 |
| 12-02 | WI-8.003 로더 경유 `vulkaninfo`·compute·렌더링 | **AC-13 통과.** 2초 넘는 작업 문제 **T-15** 발견, 긴 작업 항목은 WI-8.004로 이동(사용자 승인) |
| 12-02~03 | WI-8.004 성능 측정, 12시간 반복 시험(사용자 결정: 24시간 대신 12시간), 장치 손실 실험, [VULKAN.md](VULKAN.md) | **M5 완료.** T-15는 알려진 한계로 둠(사용자 결정) |
| 12-03 | `main`을 `feature/venus-metal`에 병합해 0.9.3으로 정함, overlay 실기(2D 회귀·3D·시간 초과), **0.9.3 릴리스** | §1.3 |
| 12-03 | worktree `Virtio-Video-0.9.2`와 브랜치 `fix/command-timeout` 정리 | dSYM과 0.9.2 pkg는 `build/`로 옮김 |
| 12-03 | Metal 검토, Venera 시험(별도 Tahoe VM) | 가속 모드에서 abort·검은 화면. Venera·Tahoe VM 쓰지 않기로 결정(METAL-REVIEW §6.4) |

## 6. 빌드와 시험

### 6.1 kext와 도구

| 명령 | 내용 |
| ---- | ---- |
| `scripts/build.sh [debug\|release]` | kext 2개 빌드. dSYM을 `build/dsym-archive/<UUID>.dSYM`에 보관(지우지 않음) |
| `scripts/test.sh` | 커널 비의존 단위 시험 151개(ASan·UBSan) |
| `packaging/build-pkg.sh` | release 빌드·단위 시험 후 `build/pkg/VirtioVGA-<버전>.pkg`와 `.sha256` |
| `scripts/vvstat.sh [--log N]` | 상태 조회(`render`, `render stats` 줄은 3D용) |
| `scripts/vvctl.sh dirty\|render-test\|blob-test\|reset 1\|2\|3` | root용 시험 속성. `reset 3`은 복구 때까지 명령을 알리지 않음(실제 시간 초과) |
| `scripts/vvrender.sh info\|basic\|bounds\|speed\|limits\|fork\|fuzz\|kill\|survive\|garbage\|timeout\|dead\|hold` | Venus 사용자 공간 인터페이스 시험(`tools/vvrender.c` 머리말에 설명) |
| `scripts/mode-switch-test.sh`, `scripts/display-sleep-cycles.sh 3`, `build/ac03`, `scripts/color-bands.swift` | 2D 회귀(NFR-002, AC-09, AC-03, AC-04) |

### 6.2 Mesa (게스트 Vulkan)

작업 폴더 `~/Projects/mesa-venus`(저장소 밖, 약 2 GB). 스크립트는 내려받지 않고 해시만 확인합니다. 새로 만들려면 아래 파일을 같은 위치에 받아 둡니다.

| 위치 | 내용 | 검증 |
| ---- | ---- | ---- |
| `dl/mesa-26.2.8.tar.xz` | archive.mesa3d.org | SHA256 `58878dba…cecbcf`(`mesa/build.sh`) |
| `tools/python` | python-build-standalone 3.12.16 (20261201, x86_64 macOS) | SHA256 `67787e70…b1607` |
| `tools/venv` | 위 Python의 venv: meson 1.12.1, ninja 1.13.2, Mako 1.4.3, PyYAML 6.0.4, packaging 26.4, MarkupSafe 3.0.4, cmake 4.5.1 | pip `--require-hashes` (`dl/req-hash.txt`, `dl/req-cmake.txt`) |
| `dl/*-vulkan-sdk-1.4.363.0.tar.gz` | KhronosGroup Vulkan-Headers, Vulkan-Loader, Vulkan-Tools, glslang | SHA256은 `mesa/build-tools.sh`에 고정 |

| 명령 | 결과 |
| ---- | ---- |
| `mesa/build.sh release\|debug` | 패치를 적용해 빌드 → `mesa-venus/out/<설정>/libvulkan_virtio.dylib`, `virtio_icd.json`. 약하지 않은 미해결 심볼이 있으면 실패 |
| `mesa/test.sh address\|thread` | 커널 호출을 흉내 낸 백엔드 단위 시험(5641개 확인) |
| `mesa/build-tools.sh` | 로더·`vulkaninfo`·glslang → `mesa-venus/vk/` |
| `mesa/tests/build-tests.sh` | `mesa-venus/out/vk_check`, `vn_smoke` |
| `VK_DRIVER_FILES=…/virtio_icd.json DYLD_LIBRARY_PATH=…/vk/lib …/vk/bin/vulkaninfo --summary` | 원본 VM(장치 없음)에서는 "Failed to detect any valid GPUs"가 정상 |

## 7. 주요 기술 사실 (다시 조사하지 않도록)

- **QEMU 10.0.13:** Venus 공유 메모리는 HOST3D blob(blob id 0, MAPPABLE). 컨텍스트별 fence(`INFO_RING_IDX`)를 10 ms 주기로 확인. `UNMAP_BLOB`은 명령 처리를 약 77~95 ms 멈춤(T-12). 장치 reset·재부팅 뒤 같은 blob 번호를 다시 매핑하면 abort하므로 번호를 시각으로 정함(V-11). virgl 경로는 없는 resource로 보낸 TRANSFER·FLUSH에 오류를 주지 않음(T-07).
- **virglrenderer 1.1.0:** 큐가 묶이지 않은 ring에 제출하면 그 컨텍스트의 작업 프로세스가 끝나고 약 1초 뒤 남은 fence를 **성공으로** 알림. 이후 CPU ring(0)은 대답하지 않음. 백엔드는 300 ms 넘게 걸린 fence 뒤 CPU ring에 되물어 장치 손실을 판단(VENUS-DESIGN §4.6, §6.2).
- **호스트 GPU 제한(T-15):** 약 2초를 넘는 작업은 호스트 amdgpu가 끊고(`ring gfx_0.0.0 timeout`), 그 작업도 성공으로 보고됨. 다음 제출에서 `VK_ERROR_DEVICE_LOST`.
- **XNU x86:** RAM이 아닌 물리 메모리는 항상 캐시 없이 매핑하므로 blob은 write-combine으로 매핑(T-11). 쓰기 순서는 `mfence`, 완료 값 읽은 뒤 `lfence`(Mesa 패치). WC 메모리에 잠금 명령을 쓰면 버스 잠금이 걸림.
- **`IOCommandGate::commandSleep`** 은 IOReturn이 아니라 `THREAD_AWAKENED`·`THREAD_TIMED_OUT`을 돌려줌(T-13).
- **Mesa 26.2.8 macOS:** `SOCK_CLOEXEC` 없음, `SYS_gettid`는 다른 뜻, 약한 진입점 때문에 `-Wl,-undefined,dynamic_lookup`과 `-Wl,-dead_strip` 필요. HOST_CACHED를 강제로 붙이는 코드를 끔.
- **Metal:** macOS는 `IOAccelerator`의 `MetalPluginName`으로 Metal 번들을 찾음. x86 macOS 15에 `AppleParavirtGPU.kext`(PCI `106b:eeee`)가 있지만 QEMU `apple-gfx`는 macOS 호스트 전용. Venera는 이 방식을 구현했으나 라이선스 때문에 쓰지 않음(METAL-REVIEW).

## 8. 릴리스 절차 (0.9.2·0.9.3에서 한 그대로)

1. `kext/Info.plist`·`kext-helper/Info.plist` 버전, `packaging/RELEASE-NOTES-<버전>.md`(한·영), README·NEW-VM-INSTALL의 pkg 이름을 고침.
2. `packaging/build-pkg.sh` → `pkgutil --expand-full`로 펼쳐 버전과 개인 경로가 없는지 확인. 가능하면 overlay에서 pkg 설치 시험.
3. 커밋 → `git tag -a v<버전> -m "VirtioVGA <버전>"` → 사용자가 `git push origin main feature/venus-metal v<버전>`.
4. 사용자가 GitHub 릴리스 작성(본문 = 릴리스 노트, 첨부 = pkg와 sha256, Latest로 표시). 게시 뒤 API로 태그·첨부 해시·본문이 로컬과 같은지 확인.
5. 공개한 pkg 사본은 `build/releases/<버전>/`에 둠.

## 9. 남은 일과 미결정 사항

| 항목 | 상태·필요한 결정 |
| ---- | ---------------- |
| Metal 방향과 Q-12 | METAL-REVIEW는 "소프트웨어로는 하지 않음(F), 꼭 필요하면 GPU 패스스루(A)"를 권함. 사용자 확정 뒤 REQUIREMENT Q-12 갱신 |
| METAL-REVIEW·이 문서 커밋 | 커밋하지 않음 |
| 0.9.0·0.9.1 공개 pkg 첨부 | 빌드 경로(사용자 이름 포함) 노출. 0.9.1은 공개본 해시로 확인됨. 첨부 삭제는 되돌릴 수 없으므로 사용자가 직접 하거나 지시 |
| T-06, T-08 | 640×480 동적 모드, 1배 모드 수·원래 모드 복원 실패(`error 1000`). 3D와 무관, 원인 미조사 |
| T-09, T-14 | 장치 reset 뒤 호스트 QEMU GTK의 EGL 오류와 창 장식 깨짐. 호스트 쪽이라 고치지 않음 |
| T-10 | reset 뒤 창 크기 자동 전환이 동작하지 않는다는 보고. 미확인 |
| T-15 | 알려진 한계(VULKAN.md §1.1) |
| NFR-016 | 이번에는 12시간으로 통과(사용자 결정). 24시간 시험은 하지 않음 |
| V-06, V-07, V-09 | 문서상 확인 방법만 있음(화면 유지, 2D 회귀, 잠자기와 3D 동시 동작) |
| Tahoe | 이 프로젝트 드라이버는 Tahoe에서 시험하지 않음 |
| WSI(창에 그리기) | 게스트 Vulkan에 없음 |
| 정리할 파일 | 원본 VM `~/Documents/tahoe/`(Tahoe·Venera 시험 스크립트), 호스트 `~/OSX-KVM`의 Tahoe 파일(`macOS-tahoe.qcow2`, `OpenCore-tahoe.qcow2`, `OVMF_VARS-tahoe.fd`, `BaseSystem-tahoe.img`), `build/t*.sh` |

## 10. 다음 세션 시작 점검

```bash
cd ~/Projects/Virtio-Video && git status -sb && git log --oneline -3 && git ls-remote https://github.com/good-ghost/OSX-VirtioVGA.git refs/heads/main
```
```bash
scripts/test.sh && scripts/build.sh release && mesa/test.sh address
```

- 어느 VM에서 도는지 `ioreg -rw0 -c VirtioGpuDevice -l | grep VVDeviceFeatures`로 확인합니다.
- Claude 자동 메모리(`~/.claude/projects/` 아래 이 작업 폴더의 `memory/`)에 "Metal·Venus 개발은 별도 브랜치에서"와 "VirtioVGA VM 종료 멈춤(원인 미확정)과 kmutil Code 28" 항목이 있습니다. 이제 Venus는 `main`에 병합됐으므로 앞 항목의 "main 병합은 지시가 있을 때만"은 새 작업에 계속 적용합니다.
