#!/usr/bin/env bash
# 不依赖 Gradle 的最小构建脚本：只用 Android SDK build-tools + javac + d8 打出 APK。
# 适合 CI 或不想装 Gradle 的场景；用 Android Studio 构建请看 README 的方式 A。
#
# 用法：
#   ANDROID_SDK_ROOT=/path/to/android-sdk ./scripts/build_apk.sh
# 产物：build/attendance-stat-unsigned.apk 与 build/attendance-stat-debug.apk
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="attendance-stat"
PKG="com.doubao.daka"
VERSION_CODE="3"
VERSION_NAME="2.1"   # 与 app/build.gradle.kts 保持一致

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
  echo "错误：请先设置 ANDROID_SDK_ROOT（Android SDK 根目录）" >&2
  exit 1
fi

BT="$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1)"
PLATFORM_DIR="$(ls -d "$SDK"/platforms/android-* 2>/dev/null | sort -V | tail -1)"
ANDROID_JAR="$PLATFORM_DIR/android.jar"
if [ -z "$BT" ] || [ ! -f "$ANDROID_JAR" ]; then
  echo "错误：$SDK 下缺少 build-tools 或 platforms/android-*" >&2
  exit 1
fi

JAVAC="javac"
JAR="jar"
KEYTOOL="keytool"
if [ -n "${JAVA_HOME:-}" ]; then
  JAVAC="$JAVA_HOME/bin/javac"
  JAR="$JAVA_HOME/bin/jar"
  KEYTOOL="$JAVA_HOME/bin/keytool"
fi

SRC_MAIN="app/src/main"
OUT="build"
rm -rf "$OUT"
mkdir -p "$OUT/res" "$OUT/gen" "$OUT/classes" "$OUT/dex"

# 1) 清单：脚本构建需要 package 属性，源码里交给 Gradle namespace，这里动态注入
python3 - "$SRC_MAIN/AndroidManifest.xml" "$OUT/AndroidManifest.xml" "$PKG" "$VERSION_CODE" "$VERSION_NAME" <<'PY'
import sys
src, dst, pkg, code, name = sys.argv[1:6]
s = open(src, encoding="utf-8").read()
# 源码清单里 package / 版本号交给 Gradle，脚本构建时在这里补上
s = s.replace(
    "<manifest ",
    '<manifest package="%s" android:versionCode="%s" android:versionName="%s" '
    % (pkg, code, name),
    1,
)
open(dst, "w", encoding="utf-8").write(s)
PY

# 2) 资源
"$BT/aapt2" compile --dir "$SRC_MAIN/res" -o "$OUT/res/resources.zip"
"$BT/aapt2" link \
  -o "$OUT/base.apk" \
  -I "$ANDROID_JAR" \
  --manifest "$OUT/AndroidManifest.xml" \
  -R "$OUT/res/resources.zip" \
  --java "$OUT/gen" \
  -A "$SRC_MAIN/assets" \
  --auto-add-overlay

# 3) Java -> class -> dex
find "$SRC_MAIN/java" -name '*.java' > "$OUT/sources.txt"
find "$OUT/gen" -name '*.java' >> "$OUT/sources.txt"
"$JAVAC" -source 8 -target 8 -encoding UTF-8 -classpath "$ANDROID_JAR" \
  -d "$OUT/classes" @"$OUT/sources.txt"
"$BT/d8" --lib "$ANDROID_JAR" --min-api 21 --release --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class')

# 4) 打包
python3 - "$OUT/base.apk" "$OUT/unsigned.apk" "$OUT/dex/classes.dex" <<'PY'
import shutil, sys, zipfile
base, dst, dex = sys.argv[1], sys.argv[2], sys.argv[3]
shutil.copyfile(base, dst)
with zipfile.ZipFile(dst, "a", zipfile.ZIP_DEFLATED) as z:
    z.write(dex, "classes.dex")
PY
"$BT/zipalign" -f 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
mv "$OUT/aligned.apk" "$OUT/$APP_NAME-unsigned.apk"

# 5) 用调试证书签名（仅本地安装测试；发布请换成自己的正式证书）
DEBUG_KEYSTORE="${HOME}/.android/debug.keystore"
if [ ! -f "$DEBUG_KEYSTORE" ]; then
  mkdir -p "$(dirname "$DEBUG_KEYSTORE")"
  "$KEYTOOL" -genkeypair -v -keystore "$DEBUG_KEYSTORE" -alias androiddebugkey \
    -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi
"$BT/apksigner" sign \
  --ks "$DEBUG_KEYSTORE" --ks-pass pass:android --key-pass pass:android \
  --out "$OUT/$APP_NAME-debug.apk" "$OUT/$APP_NAME-unsigned.apk"
"$BT/apksigner" verify "$OUT/$APP_NAME-debug.apk" >/dev/null

echo "构建完成："
echo "  未签名：$OUT/$APP_NAME-unsigned.apk"
echo "  调试签名：$OUT/$APP_NAME-debug.apk"
