#!/usr/bin/env bash
# 校验 APK 的包名与签名证书指纹，必须和上一代 release 一致，否则装不上去。
# 本地和 CI 用同一份，避免“两边合格的产物不一样”。
#
#   tooling/verify-apk.sh <apk> [期望包名] [期望证书 SHA-256]
#
# 默认值取自 v1.0.0-beta1（SimpleDSH-1.0.0-beta1-arm64.apk）：
#   包名 com.anemoventi26.simpledsh，证书 AB:40:C0:80:4A:03:…:33:FC
set -euo pipefail

apk=${1:?用法: tooling/verify-apk.sh <apk> [包名] [证书 sha256]}
want_pkg=${2:-com.anemoventi26.simpledsh}
want_fp=${3:-ab40c0804a03be20b40a2150a316a888dd583df4a89602bc9d6d890ab78633fc}

sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
[ -n "$sdk" ] || {
  echo "verify-apk: 先 source tooling/env.sh（ANDROID_HOME 未设置）" >&2
  exit 1
}
[ -f "$apk" ] || {
  echo "verify-apk: 找不到 $apk" >&2
  exit 1
}
build_tools=$(ls -d "$sdk"/build-tools/* 2>/dev/null | sort -V | tail -1)
[ -n "$build_tools" ] || {
  echo "verify-apk: $sdk 下没有 build-tools" >&2
  exit 1
}

pkg=$("$build_tools/aapt2" dump badging "$apk" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")
fp=$("$build_tools/apksigner" verify --print-certs "$apk" \
  | sed -n 's/.*SHA-256 digest: //p' | head -1 | tr -d ': ' | tr 'A-Z' 'a-z')

echo "apk:      $apk ($(du -h "$apk" | cut -f1))"
echo "package:  $pkg"
echo "expected: $want_pkg"
echo "cert:     $fp"
echo "expected: $want_fp"

if [ "$pkg" != "$want_pkg" ]; then
  echo "verify-apk: 包名不匹配（$pkg ≠ $want_pkg）" >&2
  exit 1
fi
if [ "$fp" != "$want_fp" ]; then
  echo "verify-apk: 签名证书不匹配（$fp ≠ $want_fp）" >&2
  exit 1
fi
echo "OK: 包名与签名都和上一代 release 一致"
