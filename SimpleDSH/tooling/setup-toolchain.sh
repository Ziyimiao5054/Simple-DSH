#!/usr/bin/env bash
# Installs the Android build toolchain for dsh-app into $DEV_ROOT (user-level, no sudo):
# Temurin JDK 17, Flutter stable, Android SDK (cmdline-tools, platform, build-tools, NDK,
# emulator + x86_64 system image). Re-runnable: finished steps are skipped.
set -euo pipefail

DEV_ROOT="${DEV_ROOT:-$HOME/dev}"
[[ $DEV_ROOT == /* ]] || DEV_ROOT="$PWD/$DEV_ROOT"
# 版本只在 tooling/toolchain.env 里定义：CI 读同一份，避免两边漂移。
. "$(dirname "${BASH_SOURCE[0]}")/toolchain.env"

# NDK 以 runtime/tawcroot/source.json 为准：runtime/tawcroot/build.py 会逐字校验这个版本，
# 装错就编不出 libtawcroot.so（CI 曾经就在这里失败）。
TOOLING_DIR=$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)
NDK_VERSION=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["ndkVersion"])' \
  "$TOOLING_DIR/../runtime/tawcroot/source.json")
SYSTEM_IMAGE="${SYSTEM_IMAGE:-system-images;android-35;google_apis;x86_64}"

JDK_DIR="$DEV_ROOT/jdk-${JAVA_MAJOR}"
FLUTTER_DIR="$DEV_ROOT/flutter"
SDK_DIR="$DEV_ROOT/android-sdk"
DL="$DEV_ROOT/.downloads"
mkdir -p "$DEV_ROOT" "$DL"

log() { printf '[toolchain %s] %s\n' "$(date +%H:%M:%S)" "$*"; }

download_cached() (
  local destination="$1" url="$2" pending_download
  if [ -f "$destination" ]; then return; fi
  pending_download=$(mktemp "$destination.part.XXXXXX")
  trap 'rm -f -- "$pending_download"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  curl -fL --retry 3 -o "$pending_download" "$url"
  mv -T -- "$pending_download" "$destination"
)

install_jdk() {
  if [ -x "$JDK_DIR/bin/java" ] && [ ! -f "$JDK_DIR/.dsh-toolchain-incomplete" ]; then log "JDK present"; return; fi
  local base="https://mirrors.tuna.tsinghua.edu.cn/Adoptium/${JAVA_MAJOR}/jdk/x64/linux/"
  local name
  name=$(curl -fsSL "$base" | grep -oE "OpenJDK${JAVA_MAJOR}U-jdk_x64_linux_hotspot_[0-9._]+\\.tar\\.gz" | sort -uV | tail -1)
  [ -n "$name" ] || { log "could not find JDK tarball"; return 1; }
  log "JDK: $name"
  curl -fL --retry 3 -o "$DL/$name" "$base$name"
  mkdir -p "$JDK_DIR"
  touch "$JDK_DIR/.dsh-toolchain-incomplete"
  tar -xzf "$DL/$name" -C "$JDK_DIR" --strip-components=1
  "$JDK_DIR/bin/java" -version
  rm -f "$JDK_DIR/.dsh-toolchain-incomplete"
}

install_flutter() {
  local stamp="$FLUTTER_DIR/.dsh-flutter-version"
  # 只看“目录存在”会让改过 FLUTTER_VERSION 的机器一直用旧 SDK，所以按版本戳判断。
  if [ -x "$FLUTTER_DIR/bin/flutter" ] && [ ! -f "$FLUTTER_DIR/.dsh-toolchain-incomplete" ] \
     && [ "$(cat "$stamp" 2>/dev/null)" = "$FLUTTER_VERSION" ]; then
    log "Flutter $FLUTTER_VERSION present"; return
  fi
  if [ -e "$FLUTTER_DIR" ]; then
    log "replacing Flutter $(cat "$stamp" 2>/dev/null || echo unknown) -> $FLUTTER_VERSION"
    rm -rf "$FLUTTER_DIR"
  fi
  local name="flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
  local url="https://storage.flutter-io.cn/flutter_infra_release/releases/stable/linux/$name"
  log "Flutter: $name"
  download_cached "$DL/$name" "$url"
  echo "$FLUTTER_SHA256  $DL/$name" | sha256sum -c -
  mkdir -p "$FLUTTER_DIR"
  touch "$FLUTTER_DIR/.dsh-toolchain-incomplete"
  tar -xJf "$DL/$name" -C "$DEV_ROOT"
  printf '%s\n' "$FLUTTER_VERSION" > "$FLUTTER_DIR/.dsh-flutter-version"
  rm -f "$FLUTTER_DIR/.dsh-toolchain-incomplete"
}

install_cmdline_tools() {
  if [ -x "$SDK_DIR/cmdline-tools/latest/bin/sdkmanager" ]; then log "cmdline-tools present"; return; fi
  local name="commandlinetools-linux-${CMDLINE_TOOLS_BUILD}_latest.zip"
  log "cmdline-tools: $name"
  download_cached "$DL/$name" "https://dl.google.com/android/repository/$name"
  rm -rf "$DL/cmdline-tools" && mkdir -p "$SDK_DIR/cmdline-tools"
  (cd "$DL" && unzip -q -o "$name")
  rm -rf "$SDK_DIR/cmdline-tools/latest"
  mv "$DL/cmdline-tools" "$SDK_DIR/cmdline-tools/latest"
}

install_jdk & p1=$!
install_flutter & p2=$!
install_cmdline_tools & p3=$!
install_status=0
for installer_pid in "$p1" "$p2" "$p3"; do
  wait "$installer_pid" || install_status=$?
done
((install_status == 0)) || exit "$install_status"

export JAVA_HOME="$JDK_DIR"
export ANDROID_HOME="$SDK_DIR" ANDROID_SDK_ROOT="$SDK_DIR" ANDROID_NDK_HOME="$SDK_DIR/ndk/$NDK_VERSION"
export PATH="$JDK_DIR/bin:$FLUTTER_DIR/bin:$SDK_DIR/cmdline-tools/latest/bin:$SDK_DIR/platform-tools:$SDK_DIR/emulator:$PATH"
export PUB_HOSTED_URL="https://pub.flutter-io.cn" FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# compileSdk 跟随 Flutter。
GRADLE_EXT=$(find "$FLUTTER_DIR/packages/flutter_tools/gradle/src/main" -name 'FlutterExtension.*' -print -quit)
COMPILE_SDK=$(grep -oE 'compileSdkVersion[^0-9]*[0-9]+' "$GRADLE_EXT" | grep -oE '[0-9]+$' | head -1)
log "Flutter defaults: compileSdk=$COMPILE_SDK ndk=$NDK_VERSION"

# Building the app requires accepting the Android SDK licenses.
yes | sdkmanager --sdk_root="$SDK_DIR" --licenses >/dev/null || true
sdkmanager --sdk_root="$SDK_DIR" \
  "platform-tools" "platforms;android-${COMPILE_SDK:-36}" "build-tools;${COMPILE_SDK:-36}.0.0" \
  "ndk;${NDK_VERSION}" "cmake;3.22.1" "emulator" "$SYSTEM_IMAGE"

flutter config --no-analytics --android-sdk "$SDK_DIR" --jdk-dir "$JDK_DIR" >/dev/null
flutter precache --android
yes | flutter doctor --android-licenses >/dev/null || true
flutter doctor -v || true

cat > "$(dirname "$0")/env.sh" <<EOF
# Source this to get the dsh-app toolchain on PATH.
export JAVA_HOME="$JDK_DIR"
export ANDROID_HOME="$SDK_DIR"
export ANDROID_SDK_ROOT="$SDK_DIR"
export ANDROID_NDK_HOME="$SDK_DIR/ndk/$NDK_VERSION"
export PUB_HOSTED_URL="https://pub.flutter-io.cn"
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"
export PATH="$JDK_DIR/bin:$FLUTTER_DIR/bin:$SDK_DIR/cmdline-tools/latest/bin:$SDK_DIR/platform-tools:$SDK_DIR/emulator:\$PATH"
EOF
log "done; source tooling/env.sh"
