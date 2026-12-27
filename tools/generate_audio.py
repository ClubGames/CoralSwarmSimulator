#!/usr/bin/env python3
"""Генератор звука Coral Swarm Simulator.

Синтезирует все звуковые эффекты и подводный эмбиент-луп в WAV-файлы
(22050 Гц, 16 бит, моно) без внешних ассетов: колокольчики с гармониками,
отфильтрованный шум волн, мягкие пады и пузырьки.

Использование:
    python3 tools/generate_audio.py           # пересоздать audio/*.wav
    python3 tools/generate_audio.py --check   # только проверить файлы
"""

import math
import os
import random
import struct
import sys
import wave

RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
FILES = ["ambience", "pop", "coin", "buy", "error", "click", "levelup", "quest", "splash", "sparkle"]


def write_wav(name: str, samples: list[float]) -> str:
    path = os.path.join(OUT_DIR, name)
    peak = max(0.0001, max(abs(s) for s in samples))
    gain = 0.92 / peak
    frames = b"".join(struct.pack("<h", int(max(-32767, min(32767, s * gain * 32767)))) for s in samples)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames)
    return path


def tone(dur: float, f0: float, f1: float, gain: float, kind: str = "sine", decay: float = 3.0) -> list[float]:
    n = int(RATE * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = f0 * (f1 / f0) ** (i / max(n - 1, 1)) if f0 > 0 else f1
        phase += 2.0 * math.pi * f / RATE
        env = math.exp(-decay * t / max(dur, 0.01))
        attack = min(1.0, t / 0.005)
        if kind == "bell":
            v = (math.sin(phase)
                 + 0.45 * math.sin(phase * 2.76) * math.exp(-2.0 * t / dur)
                 + 0.22 * math.sin(phase * 5.4) * math.exp(-4.0 * t / dur))
            v *= 0.6
        elif kind == "tri":
            v = (2.0 / math.pi) * math.asin(math.sin(phase))
        else:
            v = math.sin(phase) + 0.18 * math.sin(phase * 2.0) * math.exp(-1.5 * t / dur)
        out.append(v * env * attack * gain)
    return out


def noise(dur: float, gain: float, lp: float, rng: random.Random, attack: float = 0.01, decay_pow: float = 1.0) -> list[float]:
    n = int(RATE * dur)
    out = []
    state = 0.0
    for i in range(n):
        state += lp * (rng.uniform(-1.0, 1.0) - state)
        t = i / RATE
        env = min(1.0, t / max(attack, 0.001)) * (1.0 - t / dur) ** decay_pow
        out.append(state * env * gain)
    return out


def mix(*tracks: list[float]) -> list[float]:
    n = max(len(t) for t in tracks) if tracks else 0
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def place(base: list[float], snippet: list[float], at: float) -> None:
    start = int(at * RATE)
    for i, v in enumerate(snippet):
        if 0 <= start + i < len(base):
            base[start + i] += v


def lowpass(samples: list[float], alpha: float, passes: int = 1) -> list[float]:
    out = list(samples)
    for _ in range(passes):
        state = 0.0
        res = []
        for v in out:
            state += alpha * (v - state)
            res.append(state)
        out = res
    return out


def make_ambience(rng: random.Random) -> list[float]:
    loop_dur = 24.0
    fade = 3.0
    total = loop_dur + fade
    n = int(RATE * total)
    # Два слоя отфильтрованного шума — «волны».
    wave_data = [0.0] * n
    for layer_lp, layer_gain, lfo_hz, lfo_depth in [(0.045, 0.5, 0.07, 0.45), (0.16, 0.22, 0.13, 0.35)]:
        state = 0.0
        for i in range(n):
            t = i / RATE
            state += layer_lp * (rng.uniform(-1.0, 1.0) - state)
            lfo = 1.0 - lfo_depth * (0.5 + 0.5 * math.sin(2.0 * math.pi * lfo_hz * t + layer_lp * 40.0))
            wave_data[i] += state * layer_gain * lfo
    # Пады: аккорды Amaj7 - F#m7 - Dmaj7 - E7, каждый по 6 секунд с кроссфейдом.
    chords = [
        [110.0, 164.81, 207.65, 277.18],
        [92.5, 138.59, 164.81, 220.0],
        [73.42, 110.0, 146.83, 185.0],
        [82.41, 123.47, 164.81, 207.65],
    ]
    chord_dur = loop_dur / len(chords)
    pad = [0.0] * n
    for ci, chord in enumerate(chords):
        start = int(ci * chord_dur * RATE)
        seg_len = int(chord_dur * RATE * 1.35)
        for f in chord:
            for i in range(seg_len):
                idx = start + i
                if idx >= n:
                    break
                t = i / RATE
                env_t = min(1.0, t / 1.8) * min(1.0, max(0.0, (chord_dur * 1.35 - t)) / 1.8)
                v = math.sin(2.0 * math.pi * f * (i / RATE)) + 0.3 * math.sin(2.0 * math.pi * f * 2.0 * (i / RATE))
                pad[idx] += v * env_t * 0.055
    pad = lowpass(pad, 0.25, passes=2)
    out = mix(wave_data, pad)
    # Редкие пузырьки.
    for _ in range(14):
        at = rng.uniform(0.5, loop_dur - 1.0)
        f0 = rng.uniform(500.0, 900.0)
        place(out, tone(0.12, f0, f0 * 1.8, 0.05, "sine", decay=6.0), at)
    # Бесшовный луп: последние `fade` секунд смешиваем с началом.
    keep = int(loop_dur * RATE)
    fade_n = int(fade * RATE)
    result = out[:keep]
    for i in range(fade_n):
        idx = keep - fade_n + i
        blend = i / fade_n
        tail = out[keep + i] if keep + i < len(out) else 0.0
        result[idx] = result[idx] * (1.0 - blend) + tail * blend
    return result


def make_sfx(rng: random.Random) -> dict[str, list[float]]:
    sfx: dict[str, list[float]] = {}
    sfx["pop"] = mix(
        tone(0.11, 720.0, 320.0, 0.5, "sine", decay=5.0),
        noise(0.03, 0.18, 0.6, rng),
    )
    sfx["sparkle"] = mix(
        tone(0.3, 1568.0, 1480.0, 0.35, "bell", decay=4.0),
        tone(0.35, 2093.0, 1980.0, 0.25, "bell", decay=4.5),
    )
    coin = [0.0] * int(RATE * 0.45)
    place(coin, tone(0.22, 987.77, 987.77, 0.4, "bell", decay=4.0), 0.0)
    place(coin, tone(0.3, 1318.5, 1318.5, 0.4, "bell", decay=4.0), 0.09)
    sfx["coin"] = coin
    buy = [0.0] * int(RATE * 0.7)
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        place(buy, tone(0.4, f, f, 0.32, "bell", decay=3.0), i * 0.07)
    sfx["buy"] = buy
    sfx["error"] = mix(
        tone(0.22, 196.0, 146.83, 0.4, "sine", decay=3.0),
        tone(0.18, 98.0, 73.42, 0.25, "tri", decay=3.0),
    )
    sfx["click"] = mix(
        tone(0.05, 1250.0, 1100.0, 0.18, "sine", decay=8.0),
        noise(0.025, 0.12, 0.5, rng),
    )
    levelup = [0.0] * int(RATE * 1.1)
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0]):
        place(levelup, tone(0.5, f, f, 0.3, "bell", decay=2.5), i * 0.09)
    place(levelup, tone(0.9, 261.63, 261.63, 0.12, "tri", decay=1.2), 0.1)
    sfx["levelup"] = levelup
    quest = [0.0] * int(RATE * 0.8)
    for i, f in enumerate([659.25, 783.99, 987.77, 1174.66, 1568.0]):
        place(quest, tone(0.35, f, f * 0.995, 0.3, "tri", decay=3.0), i * 0.08)
    sfx["quest"] = quest
    splash_noise = noise(0.4, 0.7, 0.12, rng, attack=0.02, decay_pow=0.7)
    splash_noise = lowpass(splash_noise, 0.35, passes=2)
    sfx["splash"] = mix(splash_noise, tone(0.18, 420.0, 160.0, 0.15, "sine", decay=4.0))
    return sfx


def check() -> int:
    ok = True
    for name in FILES:
        path = os.path.join(OUT_DIR, name + ".wav")
        exists = os.path.isfile(path)
        info = ""
        if exists:
            with wave.open(path, "rb") as w:
                info = f"{w.getnframes() / w.getframerate():.2f}с, {w.getframerate()} Гц"
        print(("OK   " if exists else "FAIL ") + f"audio/{name}.wav {info}")
        ok = ok and exists
    return 0 if ok else 1


def main() -> int:
    if "--check" in sys.argv:
        return check()
    os.makedirs(OUT_DIR, exist_ok=True)
    rng = random.Random(20261226)
    write_wav("ambience.wav", make_ambience(rng))
    print("audio/ambience.wav готов")
    for name, samples in make_sfx(rng).items():
        write_wav(name + ".wav", samples)
        print(f"audio/{name}.wav готов")
    return 0


if __name__ == "__main__":
    sys.exit(main())
