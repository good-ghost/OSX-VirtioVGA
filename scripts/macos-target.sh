# 지원하는 가장 낮은 macOS(배포 대상)와 커널. 빌드 스크립트가 모두 이 파일을 읽는다(WI-9.001).
# sh·bash·zsh에서 `. scripts/macos-target.sh`로 읽는다. 값을 바꾸면 아래 두 곳도 맞춰야 하며, 빌드가 검사한다.
#   kext/Info.plist·kext-helper/Info.plist의 OSBundleLibraries com.apple.kpi.* 버전(커널 주 버전, scripts/build.sh)
#   packaging/opencore-setup.sh의 MIN_KERNEL(pkg 없이 저장소에서도 그대로 실행되므로 값을 직접 둠, packaging/build-pkg.sh)
VV_MACOS_MIN=13.0      # macOS 13 Ventura(13.7.8 22H730)부터. 0.9.4에서 13·14·15·26 지원(OSX-VirtioMETAL REQ-128에서 가져옴)
VV_KERNEL_MIN=22.0.0   # Darwin 22 = macOS 13
