#!/usr/bin/env python3
"""Скачивает Godot 4.3-stable и экспортные шаблоны с GitHub
и (опционально) пишет настройки редактора для Android-экспорта.

Использование:
    python tools/setup_godot.py
        -> печатает путь к бинарнику Godot (последняя строка вывода)

    python tools/setup_godot.py --sdk-path "$ANDROID_SDK_ROOT" \
        --keystore "$HOME/.android/debug.keystore"
        -> дополнительно записывает ~/.config/godot/editor_settings-4.3.tres

Переменная окружения GODOT_VERSION меняет версию (по умолчанию 4.3-stable).
"""

import argparse
import os
import platform
import shutil
import sys
import tarfile
import tempfile
import urllib.request
import zipfile


def log(msg: str) -> None:
    print(msg, file=sys.stderr, flush=True)

VERSION = os.environ.get("GODOT_VERSION", "4.3-stable")
# Godot ищет шаблоны в папке "<короткая версия>.stable" (4.3.stable),
# а настройки редактора — в файле "editor_settings-4.3.tres".
SHORT_VERSION = VERSION.split("-")[0]
BASE_URL = "https://github.com/godotengine/godot/releases/download/{v}"


def download(url: str, dest: str) -> None:
    log(f"Скачиваю {url}")
    req = urllib.request.Request(url, headers={"User-Agent": "coral-swarm-ci"})
    with urllib.request.urlopen(req) as resp, open(dest, "wb") as f:
        shutil.copyfileobj(resp, f, length=1024 * 1024)
    log(f"  -> {dest} ({os.path.getsize(dest) // (1024 * 1024)} МБ)")


def templates_dir() -> str:
    system = platform.system()
    if system == "Windows":
        base = os.environ.get("APPDATA", os.path.expanduser("~"))
        path = os.path.join(base, "Godot", "export_templates", f"{SHORT_VERSION}.stable")
    elif system == "Darwin":
        path = os.path.expanduser(
            f"~/Library/Application Support/Godot/export_templates/{SHORT_VERSION}.stable"
        )
    else:
        path = os.path.expanduser(
            f"~/.local/share/godot/export_templates/{SHORT_VERSION}.stable"
        )
    return path


def editor_settings_path() -> str:
    system = platform.system()
    if system == "Windows":
        base = os.environ.get("APPDATA", os.path.expanduser("~"))
        return os.path.join(base, "Godot", f"editor_settings-{SHORT_VERSION}.tres")
    if system == "Darwin":
        return os.path.expanduser(
            f"~/Library/Application Support/Godot/editor_settings-{SHORT_VERSION}.tres"
        )
    return os.path.expanduser(f"~/.config/godot/editor_settings-{SHORT_VERSION}.tres")


def install_godot(workdir: str) -> str:
    system = platform.system()
    arch = platform.machine().lower()
    if system == "Windows":
        fname = f"Godot_v{VERSION}_win64.exe.zip"
        binary_name = f"Godot_v{VERSION}_win64.exe"
    elif system == "Darwin":
        fname = f"Godot_v{VERSION}_macos.universal.zip"
        binary_name = "Godot.app/Contents/MacOS/Godot"
    elif "arm" in arch or "aarch" in arch:
        fname = f"Godot_v{VERSION}_linux.arm64.zip"
        binary_name = f"Godot_v{VERSION}_linux.arm64"
    else:
        fname = f"Godot_v{VERSION}_linux.x86_64.zip"
        binary_name = f"Godot_v{VERSION}_linux.x86_64"
    archive = os.path.join(workdir, fname)
    download(f"{BASE_URL.format(v=VERSION)}/{fname}", archive)
    with zipfile.ZipFile(archive) as zf:
        zf.extractall(workdir)
    binary = os.path.join(workdir, binary_name)
    if system != "Windows":
        os.chmod(binary, 0o755)
    log(f"Godot готов: {binary}")
    return binary


def install_templates(workdir: str) -> None:
    dest = templates_dir()
    marker = os.path.join(dest, "version.txt")
    if os.path.exists(marker):
        log(f"Шаблоны уже установлены: {dest}")
        return
    archive = os.path.join(workdir, f"Godot_v{VERSION}_export_templates.tpz")
    download(
        f"{BASE_URL.format(v=VERSION)}/Godot_v{VERSION}_export_templates.tpz", archive
    )
    staging = os.path.join(workdir, "tpz")
    os.makedirs(staging, exist_ok=True)
    with zipfile.ZipFile(archive) as zf:
        zf.extractall(staging)
    inner = os.path.join(staging, "templates")
    os.makedirs(dest, exist_ok=True)
    for name in os.listdir(inner):
        src = os.path.join(inner, name)
        dst = os.path.join(dest, name)
        if os.path.isdir(src):
            shutil.copytree(src, dst, dirs_exist_ok=True)
        else:
            shutil.copy2(src, dst)
    log(f"Шаблоны экспорта установлены в {dest}")


def write_editor_settings(sdk_path: str, keystore: str) -> None:
    java_home = os.environ.get("JAVA_HOME", "")
    lines = [
        '[gd_resource type="EditorSettings" format=3]',
        "",
        "[resource]",
    ]
    if sdk_path:
        lines.append(f'export/android/android_sdk_path = "{sdk_path}"')
    if java_home:
        lines.append(f'export/android/java_sdk_path = "{java_home}"')
    if keystore:
        lines.append(f'export/android/debug_keystore = "{keystore}"')
        lines.append('export/android/debug_keystore_user = "androiddebugkey"')
        lines.append('export/android/debug_keystore_password = "android"')
        lines.append(f'export/android/release_keystore = "{keystore}"')
        lines.append('export/android/release_keystore_user = "androiddebugkey"')
        lines.append('export/android/release_keystore_password = "android"')
    path = editor_settings_path()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    log(f"Настройки редактора записаны: {path}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sdk-path", default="")
    parser.add_argument("--keystore", default="")
    parser.add_argument("--workdir", default="")
    parser.add_argument("--skip-templates", action="store_true")
    args = parser.parse_args()

    workdir = args.workdir or tempfile.mkdtemp(prefix="godot_dl_")
    os.makedirs(workdir, exist_ok=True)
    binary = install_godot(workdir)
    if not args.skip_templates:
        install_templates(workdir)
    if args.sdk_path or args.keystore:
        write_editor_settings(args.sdk_path, args.keystore)
    # Единственная строка в stdout — путь к бинарнику (для захвата в CI),
    # весь прогресс пишется в stderr.
    print(binary, flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
