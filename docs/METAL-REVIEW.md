# Metal 가능성 검토

[English](METAL-REVIEW.en.md) | 한국어

| 항목 | 내용 |
| ---- | ---- |
| 상태 | 2026-12-03: Venera와 Tahoe 시험 VM은 쓰지 않기로 결정(§6.4, 사용자 결정). Metal 전체 방향(F 또는 A)과 REQUIREMENT Q-12 갱신은 아직 확정하지 않음 |
| 근거 | REQUIREMENT Q-12, VENUS-DESIGN §1(C: Metal은 Venus 결과를 보고 따로 결정) |
| 범위 | 문서 검토만 했습니다. 코드는 바꾸지 않았습니다 |

## 1. 왜 Metal인가

게스트에는 Metal 장치가 없습니다(REQUIREMENT §2.5.2). 그래서 Sequoia 같은 확장형 배경, 투명·흐림 효과, Metal을 쓰는 앱이 동작하지 않거나 CPU로 대체됩니다. 0.9.3의 게스트 Vulkan은 **Vulkan을 직접 쓰는 프로그램만** 바꿉니다. WindowServer와 일반 앱은 Metal을 찾기 때문에 영향이 없습니다.

## 2. macOS가 Metal 장치를 찾는 방법 (확인한 사실)

이 게스트(macOS 15.8.3 `24H241`, x86_64)의 시스템 kext `Info.plist`에서 확인했습니다. 바이너리는 열어 보지 않았습니다.

- GPU kext가 `IOAccelerator` 서비스를 공개하면서 `MetalPluginName`과 `MetalPluginClassName` 속성으로 사용자 공간 Metal 드라이버 번들을 지정합니다.
- **x86 macOS에도 Apple의 준가상화 GPU 드라이버가 들어 있습니다.** `AppleParavirtGPU.kext`는 PCI 장치 `106b:eeee`에 붙고 Metal 번들 `AppleParavirtGPUMetal`(클래스 `AppleParavirtDevice`)을 지정합니다. 함께 `AppleParavirtGPUMetal.bundle`, `AppleParavirtIOSurface.kext` 등이 있습니다.
- AMD 드라이버(`AMDRadeonX6000.kext` 등)는 Navi 10·12·14·21·23 계열 PCI ID에만 붙습니다. 호스트의 GFX1151(RDNA 3.5 내장 GPU)은 목록에 없습니다.
- QEMU의 `apple-gfx-pci`(위 `106b:eeee` 장치를 흉내 냄)는 호스트의 `ParavirtualizedGraphics.framework`를 쓰는 Objective-C 코드라 **macOS 호스트에서만** 빌드됩니다(QEMU 10.0.2 `hw/display/meson.build`의 `pvg` 조건).

## 3. 선택지

| | 방법 | 결과 | 비용·위험 |
| - | ---- | ---- | --------- |
| A | **macOS가 지원하는 AMD GPU를 패스스루** (Navi 21·23 등, VFIO) | 진짜 Metal. WindowServer, 배경, 앱 모두 | 호스트에 그런 GPU와 PCIe 슬롯(또는 eGPU)이 필요합니다. 그 GPU는 게스트 전용이 됩니다. 이 프로젝트의 드라이버는 필요 없어집니다 |
| B | **Mac 호스트에서 QEMU `apple-gfx` 또는 Apple Virtualization** | Apple이 지원하는 준가상화 Metal | 호스트가 Mac이어야 합니다. 지금 구성(Linux 호스트)에는 해당하지 않습니다 |
| C | **Linux 호스트에 `106b:eeee` 장치를 직접 구현** (QEMU 장치 + Vulkan으로 실행) | 게스트에 기본 들어 있는 Apple 드라이버가 Metal 장치를 만듦 | 장치 프로토콜이 공개돼 있지 않아 Apple 드라이버를 역분석해야 합니다. Metal 셰이더(AIR/metallib)를 SPIR-V로 바꾸는 컴파일러도 필요합니다. 사람-년 단위로 보이며, macOS 사용권의 역분석 제한도 검토해야 합니다 |
| D | **자체 Metal 드라이버** (IOAccelerator kext + Metal 번들) | 가능하면 C와 같은 결과 | Metal.framework와 드라이버 번들 사이의 비공개 인터페이스를 역분석해야 합니다. 매 macOS 업데이트마다 깨질 수 있습니다. C보다 더 어렵다고 봅니다 |
| E | **앱 단위 Metal→Vulkan 변환 라이브러리** | 그 라이브러리를 쓰는 앱만 | WindowServer, 배경, 투명 효과는 그대로입니다. 쓸 만한 공개 구현을 알지 못합니다(확인하지 않음) |
| F | **Metal은 하지 않음** | 지금 상태 유지. 정적 이미지 배경으로 우회 | 비용 없음 |

C와 D의 규모는 추정입니다. 프로토콜과 인터페이스를 조사하지 않았기 때문입니다. 조사 자체가 역분석이므로, 진행하려면 범위와 법적 판단을 먼저 정해야 합니다(설계 §9의 출처 원칙).

## 4. 권장

- **소프트웨어로는 F(하지 않음)를 권합니다.** 이 프로젝트가 할 수 있는 C·D는 비공개 프로토콜 역분석이 전제이고 규모가 매우 큽니다. 지금까지의 원칙(공개 사양과 오픈 소스만 근거로 함)과도 맞지 않습니다.
- **Metal이 꼭 필요하면 A(GPU 패스스루)를 권합니다.** 유일하게 지금의 Linux 호스트에서 완전한 Metal을 얻는 방법입니다. 이 경우 호스트 하드웨어 확인이 먼저입니다(남는 PCIe 슬롯 또는 eGPU, IOMMU 그룹, 지원 GPU).
- 어느 쪽이든 요구사항 Q-12를 "Metal은 이 프로젝트 범위 밖으로 확정"(F) 또는 "패스스루 안내만 추가"(A)로 갱신하기를 제안합니다.

## 5. 추가 검토: Mac 호스트와 Venera (2026-12-03 사용자 질문)

### 5.1 오래된 MacBook Pro를 호스트로 쓰는 경우 (선택지 B)

- macOS 호스트에서는 QEMU `apple-gfx-pci` 또는 UTM·Apple Virtualization이 게스트 macOS에 들어 있는 `AppleParavirtGPU` 드라이버를 그대로 써서 Metal 장치를 줍니다. **새로 개발할 것이 거의 없습니다.** Apple 하드웨어에서 macOS VM을 돌리는 것은 macOS 사용권이 허용하는 사용입니다.
- 확인할 것: MacBook Pro 모델(Intel인지), 호스트 macOS 버전, 호스트 GPU의 Metal 지원. Intel Mac 호스트는 x86 게스트만 돌립니다. QEMU의 `apple-gfx`가 요구하는 최소 호스트 macOS 버전은 확인하지 않았습니다.
- 이 경로는 이 프로젝트의 드라이버(VirtioVGA, Venus)를 쓰지 않습니다. 성능은 오래된 Mac의 GPU에 묶입니다.
- Mac 호스트에서 `106b:eeee` 프로토콜을 관찰해 Linux에서 다시 구현하는 것(선택지 C)도 생각할 수 있지만, Apple 소프트웨어를 역분석하는 일이라 §3의 문제가 그대로 남습니다.

### 5.2 Venera를 Metal 분석에 쓰는 경우

Venera의 README와 NOTICE만 다시 읽었습니다(소스는 보지 않음).

- **Venera는 선택지 D를 실제로 구현했습니다.** `VirtioGPUAccel.kext`(IOAcceleratorFamily2 가속기)와 `VirtioGPUMetal.bundle`(Metal API를 Mesa Venus Vulkan 위에 구현, Metal 셰이더를 SPIR-V로 변환)로 WindowServer와 모든 앱이 호스트 GPU의 Metal을 씁니다. 요구 조건은 Linux 호스트의 QEMU 9.2 이상과 virglrenderer 1.0 이상이고, 시험한 게스트는 macOS Tahoe 26.7.3(x86_64), 시험한 호스트 GPU는 Intel입니다. AMD는 시험하지 않았다고 적혀 있습니다.
- **가장 어려운 부분은 NullMoth가 재구성한 IOAccelerator 헤더**이고 PolyForm Noncommercial입니다. Venera 자신의 코드도 그 때문에 PolyForm Noncommercial입니다. Metal→SPIR-V 변환기(metal2vulkan, NullMoth 래퍼 포함)는 LGPL-3.0 이상입니다.
- 따라서 **Venera 소스를 보고 이 저장소(MIT)에 Metal을 만드는 것은 권하지 않습니다.** 파생 코드가 MIT로 공개될 수 없고, NFR-017(Venera·NullMoth 코드를 쓰지 않음)과 설계 §9의 원칙에 어긋납니다. 하려면 요구사항과 이 저장소의 라이선스 방침부터 바꿔야 합니다.
- 대신 고를 수 있는 방법:
  - **V1. Venera를 그대로 쓰기(개인·비영리 용도).** 이 프로젝트의 드라이버 대신 설치합니다. 같은 장치를 쓰므로 둘을 함께 둘 수 없습니다. 현재 게스트(macOS 15.8.3)와 AMD 호스트는 Venera가 시험한 조합이 아닙니다.
  - **V2. Venera에 기여하기.** AMD 호스트나 macOS 15 시험 결과를 그 프로젝트에 보탭니다. 코드는 그 프로젝트의 라이선스를 따릅니다.
  - **V3. LGPL 변환기만 쓰고 IOAccelerator 부분은 공개 자료만으로 새로 만들기.** 가장 어려운 부분을 직접 풀어야 하므로 사실상 선택지 D와 같은 규모입니다.

## 6. Venera 사용 검토 (2026-12-03)

Venera의 사용자 문서(README, `docs/INSTALL.md`, `vm/README.md`)와 릴리스 목록만 읽었습니다. 소스는 보지 않았습니다. 이 저장소의 코드에는 아무것도 가져오지 않습니다.

### 6.1 요구 조건과 우리 환경

| 항목 | Venera 요구 | 우리 환경 | 판단 |
| ---- | ----------- | --------- | ---- |
| QEMU·virglrenderer | QEMU 9.2 이상, virglrenderer 1.0 이상(Venus) | QEMU 10.0.13, virglrenderer 1.1.0 | 맞음 |
| 호스트 GPU | Vulkan 1.3과 dma-buf 내보내기(ANV 시험, RADV 미시험) | RADV GFX1151 | 미시험 조합 |
| 호스트 CPU | Intel 시험, AMD는 "실험적, 미시험" | AMD Strix Halo | 미시험 조합 |
| QEMU 옵션 | `hostmem=2G`, 게스트 메모리 memfd 공유, `host-phys-bits-limit=40`, OpenGL 디스플레이(`gtk,gl=on` 등) | `hostmem=256M`, memfd 없음 | 바꿔야 함 |
| 게스트 macOS | **Tahoe 26**(시험 26.7.3). 다른 빌드에서는 Metal 데스크톱을 끄고 소프트웨어로 돌아감 | **Sequoia 15.8.3** | **새 Tahoe VM 필요** |
| 보안 설정 | SIP `0x203`(파일 시스템 보호 해제 포함), AMFI 해제(`amfi_get_out_of_my_way=1`) | SIP `0x201` | 시험 VM에서만 낮춤 |
| 드라이버 | Venera 자신의 virtio-gpu kext | VirtioVGA | **같은 장치라 함께 쓸 수 없음** |

### 6.2 판단

- **지금 VM(Sequoia)에는 쓸 수 없습니다.** Venera는 Tahoe의 내부 구조에 맞춰져 있습니다.
- 시험하려면 **별도의 macOS Tahoe VM**을 새로 만들어야 합니다. 원본 VM과 디스크를 섞지 않습니다.
- AMD 호스트(RADV)는 Venera가 시험하지 않은 조합입니다. 동작 여부를 알려면 직접 시험해야 합니다.
- 보안 설정을 크게 낮추므로(어떤 kext·라이브러리도 로드 가능) 중요한 자료가 없는 시험 VM에서만 씁니다.
- 라이선스(PolyForm Noncommercial): 개인·비영리 사용만 가능합니다.

### 6.3 시험 계획(제안)

1. 호스트: OSX-KVM으로 macOS Tahoe 복구 이미지를 받아 새 디스크(`macOS-tahoe.qcow2`)와 새 OVMF 변수 파일로 VM을 만듭니다. 원본 VM과 OpenCore 디스크는 건드리지 않습니다.
2. QEMU 옵션: `virtio-vga-gl,venus=on,blob=on,hostmem=2G`, `memory-backend-memfd`(공유), `host-phys-bits-limit=40`, `gtk,gl=on`
3. Tahoe 설치 뒤 게스트에서 Venera 릴리스 패키지(`Install-Venera-0.1.20.pkg`, 6.8 MB, 2026-11-22)를 설치합니다. 패키지가 SIP·AMFI 설정을 OpenCore에 씁니다.
4. 확인: `MTLCopyAllDevices()`에 장치가 나오는지, WindowServer가 Metal로 합성하는지(투명 효과, 확장형 배경), 간단한 Metal 앱
5. 결과를 이 문서에 기록합니다. Venera 문제는 그 프로젝트의 이슈로 알립니다.

호스트 작업(1~2)과 게스트 설치(3)는 매번 사용자 확인을 받고, 내려받기도 먼저 승인을 받습니다.

### 6.4 시험 결과와 결정 (2026-12-03)

- 호스트 AMD Strix Halo(RADV GFX1151), QEMU 10.0.13, virglrenderer 1.1.0, 게스트 macOS Tahoe(새 VM)에 Venera 0.1.20을 설치했습니다(`--set-security --no-agent --no-app`).
- 가속 모드(`vgpuaccel=4`): 첫 부팅은 Apple 로고 진행 약 30%에서 화면이 검게 바뀐 뒤 QEMU가 abort로 끝났습니다. 다시 부팅했을 때는 abort 없이 검은 화면에서 멈췄습니다. 소프트웨어 모드(`vgpuaccel=2`)로는 부팅됩니다.
- QEMU 로그와 게스트 로그는 받지 않아 원인은 확인하지 않았습니다. Venera가 시험하지 않은 AMD 호스트 조합의 문제로 추정합니다.
- **결정: Venera는 쓰지 않습니다(사용자 결정).** 지금까지처럼 이 저장소에서는 Metal을 개발하지 않습니다. Tahoe 시험 VM도 쓰지 않습니다(사용자 결정). 이 프로젝트 드라이버는 Tahoe에서 시험하지 않았습니다.
