#!/usr/bin/env bash
# Сборка Android-версии Coral Swarm Simulator (Godot 4.3, Gradle-сборка).
# Требования: JDK 17, Android SDK (platforms;android-34, build-tools;34.0.0),
# переменные ANDROID_SDK_ROOT (или ANDROID_HOME) и GODOT_BIN (или godot в PATH).
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-godot}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
  echo "Godot не найден. Скачайте Godot 4.3: https://godotengine.org/download" >&2
  echo "и установите шаблоны экспорта, либо запустите: python3 tools/setup_godot.py" >&2
  exit 1
fi

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
KS="$HOME/.android/debug.keystore"
if [ -z "$SDK" ]; then
  echo "Задайте ANDROID_SDK_ROOT (путь к Android SDK)." >&2
  exit 1
fi
if [ ! -f "$KS" ]; then
  mkdir -p "$HOME/.android"
  keytool -genkeypair -v -keystore "$KS" -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass android -keypass android \
    -dname "CN=Android Debug,O=ClubGames,C=US"
fi

python3 tools/setup_godot.py --skip-templates --sdk-path "$SDK" --keystore "$KS" >/dev/null || true

mkdir -p builds
"$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --headless --path . --export-debug "Android" "builds/CoralSwarmSimulator-Android.apk"
echo "Готово: builds/CoralSwarmSimulator-Android.apk"
