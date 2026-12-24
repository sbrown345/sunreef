"""Makes every sound in resources/audio as a 16 kHz mono WAV: python3 tools/sound.py"""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "resources" / "audio"
RATE = 16000


def noise(seconds, smooth, seed):
    """Low-passed noise. smooth is 0 for hiss and nearer 1 for a rumble."""
    rng, y, out = random.Random(seed), 0.0, []
    for _ in range(int(seconds * RATE)):
        y = smooth * y + (1 - smooth) * rng.uniform(-1, 1)
        out.append(y)
    peak = max(map(abs, out))
    return [v / peak for v in out]


def tone(seconds, start, end, decay):
    phase, out, n = 0.0, [], int(seconds * RATE)
    for i in range(n):
        phase += 2 * math.pi * (start + (end - start) * i / n) / RATE
        out.append(math.sin(phase) * math.exp(-i / RATE / decay))
    return out


def fall(x, decay):
    return [v * math.exp(-i / RATE / decay) for i, v in enumerate(x)]


def mix(length, *parts):
    out = [0.0] * int(length * RATE)
    for at, gain, x in parts:
        start = int(at * RATE)
        for i, v in enumerate(x[: len(out) - start]):
            out[start + i] += gain * v
    return out


def write(name, x, level):
    ramp = int(0.004 * RATE)
    peak = max(map(abs, x)) or 1
    pcm = [int(32767 * level * v / peak * min(1, i / 16, (len(x) - i) / ramp)) for i, v in enumerate(x)]
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))


crumbs = [(0.05 + 0.035 * i, 0.5 - 0.09 * i, fall(noise(0.03, 0.5, 20 + i), 0.008)) for i in range(5)]
write("step", mix(0.11, (0, 1, fall(noise(0.1, 0.72, 1), 0.022)), (0.04, 0.5, fall(noise(0.06, 0.5, 2), 0.012))), 0.3)
write("mine", mix(0.28, (0, 1, fall(noise(0.12, 0.6, 3), 0.03)), (0, 0.7, tone(0.12, 260, 120, 0.04)), *crumbs), 0.6)
write("build", mix(0.18, (0, 1, tone(0.16, 330, 210, 0.035)), (0, 0.5, fall(noise(0.05, 0.4, 4), 0.007)), (0.05, 0.35, tone(0.1, 495, 440, 0.03))), 0.6)
write("thud", mix(0.16, (0, 1, tone(0.15, 190, 110, 0.045)), (0, 0.3, fall(noise(0.05, 0.85, 5), 0.015))), 0.55)
write("pat", mix(0.36, (0, 1, tone(0.14, 784, 800, 0.06)), (0.09, 1, tone(0.26, 1175, 1190, 0.09))), 0.45)
write("silence", [0.0] * int(0.2 * RATE), 0)
