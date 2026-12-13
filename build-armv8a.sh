#!/usr/bin/env bash
# 构建 dsh-go 与 FlClash 的 arm64-v8a（armv8a）安装包。
# 用法: bash build-armv8a.sh [dsh-go|flclash|all]
# 依赖的机器级准备（只需一次）见文件末尾注释。
set -euo pipefail

W=$(CDPATH= cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SDK_WIN='C:/Users/AnemoVenti26/AppData/Local/Android/Sdk'
NDK="$SDK_WIN/ndk/28.2.13676358/toolchains/llvm/prebuilt/windows-x86_64"

export PATH="$W/../sdk/flutter/bin:/d/sdk/flutter/bin:/d/sdk/shims:/d/sdk/go/bin:$PATH"
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"
export PUB_HOSTED_URL="https://pub.flutter-io.cn"
export ANDROID_HOME="$SDK_WIN" ANDROID_SDK_ROOT="$SDK_WIN"
export JAVA_HOME="/c/Program Files/Microsoft/jdk-21.0.12.1"
export GOPROXY="https://goproxy.cn,direct"
export RUSTUP_DIST_SERVER="https://rsproxy.cn" RUSTUP_UPDATE_ROOT="https://rsproxy.cn/rsup"
export http_proxy="http://127.0.0.1:7890" https_proxy="http://127.0.0.1:7890"

build_dsh_go() {
  echo "== dsh-go =="
  # arm64 运行时包（Ubuntu rootfs + Node + proot）只能在 x86_64 Linux 上组装
  if [ ! -f "$W/dsh-go/runtime/out/arm64-v8a/assets/runtime/manifest.json" ]; then
    echo "-> runtime/out 缺失，在 WSL archlinux 里构建（约 15 分钟）"
    ( cd "$W/dsh-go" && wsl.exe -d archlinux -e bash -lc \
        "cd /mnt/d/dsh-Go-next/dsh-go && bash runtime/.build-runtime-local.sh arm64-v8a" )
  fi
  ( cd "$W/dsh-go" && bash tooling/build-apk.sh -f arm64 --no-companion )
}

build_flclash() {
  echo "== FlClash =="
  ( cd "$W/FlClash-main" && flutter pub get >/dev/null && \
    flutter build apk --release --target-platform android-arm64 )
  echo "APK: $W/FlClash-main/build/app/outputs/flutter-apk/app-release.apk"
}

case "${1:-all}" in
  dsh-go) build_dsh_go ;;
  flclash) build_flclash ;;
  all) build_dsh_go; build_flclash ;;
  *) echo "用法: $0 [dsh-go|flclash|all]" >&2; exit 2 ;;
esac

# 机器级一次性准备（已在本次完成，重建新机器时照做）：
# 1. Flutter 3.50.3 解压到 D:\sdk\flutter；Go 1.27.5 解压到 D:\sdk\go；
#    D:\sdk\shims\python3 指向 Windows 的 python（Git Bash 里没有 python3）。
# 2. FlClash 的 submodule：core/Clash.Meta(branch FlClash)、plugins/prism_ui(提交 ace24eed)。
# 3. NDK 28.2 不含 libclang.dll：把 PyPI libclang wheel 里的 libclang.dll 放到
#    <ndk>/toolchains/llvm/prebuilt/windows-x86_64/lib/。
# 4. clang 18 的 resource dir 是相对当前工作目录解析的，rquickjs-sys 的 build.rs
#    又要求它，所以在 cargo registry 的 rquickjs-sys-0.12.2 包里放一份
#    lib/clang/18/include（从 NDK 的 lib/clang/19/include 复制）。
# 5. ~/.gradle/gradle.properties: kotlin.incremental=false（Windows 上增量缓存关不上）。
# 6. 两个工程的 android/local.properties 写 flutter.sdk 与 sdk.dir，gradlew 从
#    Flutter 缓存 artifacts/gradle_wrapper 复制。
