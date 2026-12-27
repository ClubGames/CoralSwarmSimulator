#!/usr/bin/env python3
"""Статическая проверка проекта Coral Swarm Simulator без запуска Godot.

Проверяет: наличие файлов проекта, пути preload/autoload, пресеты экспорта,
игрушечный баланс (цены/мощности/зоны/квесты монотонны и согласованы),
а также отсутствие пробельных отступов в GDScript (Godot требует табы).

Запуск:  python3 tools/check_project.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FAILURES: list[str] = []


def check(cond: bool, msg: str) -> None:
    print(("OK  " if cond else "FAIL") + f"  {msg}")
    if not cond:
        FAILURES.append(msg)


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> int:
    # --- Файлы проекта ---
    for rel in [
        "project.godot",
        "export_presets.cfg",
        "icon.svg",
        "scenes/main.tscn",
        "scripts/main.gd",
        "scripts/data.gd",
        "scripts/game_state.gd",
        "scripts/hud.gd",
        "scripts/shop_ui.gd",
    ]:
        check((ROOT / rel).is_file(), f"существует {rel}")

    project = read("project.godot")
    check('run/main_scene="res://scenes/main.tscn"' in project, "главная сцена прописана")
    check("textures/vram_compression/import_etc2_astc=true" in project, "ETC2/ASTC включён (нужен для Android в Godot 4.3)")
    for auto in ("GameState", "Sound"):
        m = re.search(rf'^{auto}="\*?(res://[^"]+)"', project, re.M)
        check(bool(m) and (ROOT / m.group(1).removeprefix("res://")).is_file(),
              f"автолоад {auto} существует")

    # --- preload-пути в скриптах ---
    all_scripts = sorted((ROOT / "scripts").glob("*.gd")) + sorted((ROOT / "scripts3d").glob("*.gd"))
    for script in all_scripts:
        text = script.read_text(encoding="utf-8")
        for m in re.finditer(r'preload\("(res://[^"]+)"\)', text):
            target = ROOT / m.group(1).removeprefix("res://")
            check(target.is_file(), f"{script.name}: {m.group(1)} существует")
        # Отступы только табами.
        bad = [i + 1 for i, line in enumerate(text.splitlines())
               if line.startswith(" ") and line.strip()]
        check(not bad, f"{script.name}: отступы табами (строки: {bad[:5]})")

    # --- Пресеты экспорта ---
    presets = read("export_presets.cfg")
    check('name="Windows Desktop"' in presets, "пресет Windows Desktop")
    check('name="Android"' in presets, "пресет Android")
    check("com.clubgames.coralswarmsimulator" in presets, "Android package id")
    for icon in re.findall(r'launcher_icons/main_\d+x\d+="res://([^"]+)"', presets):
        check((ROOT / icon).is_file(), f"иконка Android {icon}")

    # --- Баланс из data.gd (грубая проверка монотонности) ---
    data = read("scripts/data.gd")
    for section in ("TOOLS", "BACKPACKS", "FINS"):
        block = data.split(f"const {section} = [", 1)[1].split("]", 1)[0]
        prices = [int(x) for x in re.findall(r'"price":\s*(\d+)', block)]
        check(all(b > a for a, b in zip(prices, prices[1:]) if a > 0),
              f"цены в {section} возрастают: {prices}")
    check(len(re.findall(r'"name":\s*"Сачок|Ковшик|Половник|Коралловый пылесос|Жемчужный|Гидро|Трезубец|Посох', data)) >= 8,
          "8 инструментов в каталоге")
    req_levels = [int(x) for x in re.findall(r'"req_level":\s*(\d+)', data)]
    check(req_levels == sorted(req_levels) and len(req_levels) == 5,
          f"5 зон с возрастающими уровнями: {req_levels}")
    for kind in ("collect_any", "collect_type", "convert", "tool_tier", "backpack_tier", "buy_helper"):
        check(data.count(f'"{kind}"') >= 1, f"квесты вида {kind} есть")
    for npc in ("turtle", "octopus", "crab", "angler", "shrimp"):
        check(f'"{npc}":' in data, f"цепочка квестов NPC {npc}")
    for ptype in ("sunny", "kelp", "coral", "shadow", "magma"):
        check(data.count(f'"{ptype}"') >= 2, f"тип планктона {ptype} используется в зонах и квестах")

    # --- Workflow ---
    wf = ROOT / ".github/workflows/build.yml"
    if wf.is_file():
        text = wf.read_text(encoding="utf-8")
        check("--export-release" in text and "Windows Desktop" in text, "CI собирает Windows")
        check("--export-debug" in text and "Android" in text, "CI собирает Android")
        check("setup-java" in text and "sdkmanager" in text, "CI ставит Java 17 и Android SDK (sdkmanager)")

    print()
    if FAILURES:
        print(f"ПРОВАЛЕНО проверок: {len(FAILURES)}")
        return 1
    print("Все проверки пройдены.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
