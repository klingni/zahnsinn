#!/usr/bin/env python3
"""Erzeugt alle Geräusche des Spiels als WAV-Dateien unter audio/.

Alles synthetisch (Sinus, Rauschen, Hüllkurven) – keine fremden Aufnahmen,
keine Lizenzfragen. Schleifen-Geräusche bekommen einen `smpl`-Block mit
Schleifenpunkten; Godot erkennt sie beim Import („Detect From WAV“).

Aufruf: python3 tools/generate_sounds.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
TAU = 2.0 * math.pi

random.seed(42)


def samples(seconds):
    return int(seconds * RATE)


def sine(freq, t):
    return math.sin(TAU * freq * t)


def noise():
    return random.uniform(-1.0, 1.0)


def env_ad(t, attack, decay):
    """Kurzer Anschlag, exponentielles Ausklingen."""
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


class LowPass:
    def __init__(self, cutoff):
        rc = 1.0 / (TAU * cutoff)
        self.alpha = (1.0 / RATE) / (rc + 1.0 / RATE)
        self.value = 0.0

    def __call__(self, x):
        self.value += self.alpha * (x - self.value)
        return self.value


def write(name, data, loop=False, volume=0.8):
    peak = max(1e-9, max(abs(x) for x in data))
    scale = volume / peak
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x * scale)) * 32767)) for x in data)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames)
    if loop:
        _append_loop_chunk(path, len(data))
    print("geschrieben:", path)


def _append_loop_chunk(path, length):
    """`smpl`-Block mit einer Vorwärts-Schleife über die ganze Datei anhängen."""
    loop = struct.pack("<IIIIII", 0, 0, 0, length - 1, 0, 0)
    body = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0) + loop
    chunk = b"smpl" + struct.pack("<I", len(body)) + body
    with open(path, "r+b") as f:
        data = f.read()
        data = data + chunk
        data = data[:4] + struct.pack("<I", len(data) - 8) + data[8:]
        f.seek(0)
        f.write(data)
        f.truncate()


def seamless(data, fade_seconds=0.05):
    """Schleife ohne Knacken: Ende in den Anfang überblenden."""
    n = samples(fade_seconds)
    body = data[: len(data) - n]
    tail = data[len(data) - n:]
    for i in range(n):
        k = i / n
        body[i] = body[i] * k + tail[i] * (1.0 - k)
    return body


# --- Kurze Geräusche -------------------------------------------------------

def click():
    lp = LowPass(4000)
    return [lp(noise()) * env_ad(i / RATE, 0.001, 0.008) + 0.4 * sine(1800, i / RATE) * env_ad(i / RATE, 0.001, 0.01)
            for i in range(samples(0.06))]


def knock(freq):
    lp = LowPass(1200)
    return [(0.7 * sine(freq, i / RATE) + 0.6 * lp(noise())) * env_ad(i / RATE, 0.002, 0.03)
            for i in range(samples(0.18))]


def beeps(freqs, length=0.12, gap=0.08):
    out = []
    for f in freqs:
        out += [sine(f, i / RATE) * min(1.0, (length - i / RATE) * 60) for i in range(samples(length))]
        out += [0.0] * samples(gap)
    return out


def bell(freq, seconds=1.2):
    partials = [(1.0, 1.0), (2.76, 0.5), (5.4, 0.25), (8.9, 0.12)]
    return [sum(a * sine(freq * p, i / RATE) for p, a in partials) * env_ad(i / RATE, 0.003, seconds / 4)
            for i in range(samples(seconds))]


def phone_ring():
    out = []
    for _ in range(2):
        ring = [(sine(440, i / RATE) + sine(480, i / RATE)) * (0.6 + 0.4 * sine(20, i / RATE))
                for i in range(samples(0.8))]
        out += ring + [0.0] * samples(0.35)
    return out


def cash():
    out = knock(300)[: samples(0.08)]
    out += [0.0] * samples(0.03)
    b1 = bell(1568, 0.9)
    b2 = bell(2093, 0.9)
    out += [b1[i] + (b2[i - samples(0.07)] if i >= samples(0.07) else 0.0) for i in range(len(b1))]
    return out


def sad_bloop():
    out = []
    for f0 in (392, 330, 262):
        n = samples(0.22)
        out += [sine(f0 * (1.0 - 0.06 * i / n), i / RATE) * env_ad(i / RATE, 0.01, 0.12) for i in range(n)]
    return out


def sweep(f_from, f_to, seconds):
    out = []
    phase = 0.0
    n = samples(seconds)
    for i in range(n):
        f = f_from + (f_to - f_from) * i / n
        phase += TAU * f / RATE
        out.append((math.sin(phase) + 0.3 * math.sin(2 * phase)) * (1.0 - i / n) ** 0.5)
    return out


def snap():
    lp = LowPass(6000)
    return [(lp(noise()) + 0.5 * sine(2600, i / RATE)) * env_ad(i / RATE, 0.0005, 0.025)
            for i in range(samples(0.25))]


def door_bell():
    first = bell(659, 1.0)
    second = bell(523, 1.4)
    offset = samples(0.45)
    total = offset + len(second)
    return [(first[i] if i < len(first) else 0.0) + (second[i - offset] if i >= offset else 0.0) for i in range(total)]


def step():
    lp = LowPass(500)
    return [lp(noise()) * env_ad(i / RATE, 0.004, 0.035) for i in range(samples(0.15))]


def mail_ding():
    a = bell(988, 0.6)
    b = bell(1319, 0.8)
    offset = samples(0.1)
    return [(a[i] if i < len(a) else 0.0) + (b[i - offset] if i >= offset else 0.0) for i in range(offset + len(b))]


# --- Schleifen (Maschinen) --------------------------------------------------

def mill_loop():
    lp = LowPass(3000)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        whine = sine(1320 + 40 * sine(0.5, t), t) * 0.35 + sine(2640, t) * 0.1
        cut = lp(noise()) * (0.5 + 0.5 * sine(7, t))
        out.append(whine + 0.5 * cut)
    return seamless(out)


def furnace_loop():
    lp = LowPass(300)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        out.append(0.6 * sine(50, t) + 0.3 * sine(100, t) + 0.8 * lp(noise()))
    return seamless(out)


def printer_loop():
    lp = LowPass(1500)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        steps = 0.6 * sine(220, t) * (0.5 + 0.5 * math.copysign(1, sine(3, t)))
        out.append(steps + 0.15 * lp(noise()))
    return seamless(out)


def vibrator_loop():
    lp = LowPass(900)
    out = []
    for i in range(samples(1.0)):
        t = i / RATE
        rattle = lp(noise()) * (0.5 + 0.5 * sine(50, t))
        out.append(rattle + 0.3 * sine(100, t))
    return seamless(out)


def grinder_loop():
    lp = LowPass(5000)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        out.append(0.4 * sine(1760 + 120 * sine(1.3, t), t) + 0.35 * lp(noise()))
    return seamless(out)


def keyboard_loop():
    out = [0.0] * samples(2.0)
    t = 0.05
    while t < 1.9:
        key = click()
        start = samples(t)
        for i, x in enumerate(key):
            if start + i < len(out):
                out[start + i] += x * random.uniform(0.5, 1.0)
        t += random.uniform(0.09, 0.25)
    return out


def scanner_loop():
    lp = LowPass(800)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        out.append(0.4 * sine(180 + 20 * sine(0.5, t), t) + 0.4 * lp(noise()))
    return seamless(out)


def water_loop():
    """Plätschern: Rauschen mit Blasen in zufälliger Tonhöhe."""
    lp = LowPass(1400)
    out = [0.35 * lp(noise()) for _ in range(samples(2.0))]
    t = 0.0
    while t < 1.9:
        freq = random.uniform(420, 1100)
        start = samples(t)
        for i in range(samples(0.06)):
            k = i / RATE
            if start + i < len(out):
                out[start + i] += 0.22 * sine(freq * (1.0 + 3.0 * k), k) * env_ad(k, 0.004, 0.018)
        t += random.uniform(0.02, 0.07)
    return seamless(out)


def powder_loop():
    """Rieseln: helles, unregelmäßig pulsierendes Rauschen."""
    low = LowPass(2200)
    wobble = LowPass(12)
    out = []
    for _ in range(samples(2.0)):
        n = noise()
        out.append((n - low(n)) * (0.5 + 6.0 * abs(wobble(noise()))))
    return seamless(out)


def drill_loop():
    """Kleiner Bohrer bzw. Handstück: hohes Surren mit etwas Rauschen."""
    lp = LowPass(6500)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        whirr = 0.35 * sine(620, t) + 0.22 * sine(1240, t) + 0.12 * sine(2480, t)
        out.append(whirr * (0.85 + 0.15 * sine(9, t)) + 0.22 * lp(noise()))
    return seamless(out)


def saw_loop():
    """Handsäge in Gips: Rauschen, das im Hub hin und her an- und abschwillt."""
    lp = LowPass(3600)
    low = LowPass(500)
    out = []
    for i in range(samples(2.0)):
        t = i / RATE
        n = lp(noise())
        out.append((n - low(n)) * (0.12 + 0.88 * abs(sine(1.5, t))))
    return seamless(out)


def main():
    os.makedirs(OUT, exist_ok=True)
    write("click", click(), volume=0.5)
    write("pick_up", knock(520), volume=0.6)
    write("put_down", knock(260), volume=0.7)
    write("machine_done", beeps([1046, 1046, 1318]), volume=0.5)
    write("phone_ring", phone_ring(), volume=0.5)
    write("order_in", mail_ding(), volume=0.5)
    write("cash", cash(), volume=0.6)
    write("complaint", sad_bloop(), volume=0.6)
    write("power_down", sweep(400, 60, 1.0), volume=0.7)
    write("power_up", sweep(80, 500, 0.7), volume=0.6)
    write("tool_break", snap(), volume=0.8)
    write("door_bell", door_bell(), volume=0.6)
    write("step", step(), volume=0.5)
    write("loop_mill", mill_loop(), loop=True, volume=0.5)
    write("loop_furnace", furnace_loop(), loop=True, volume=0.5)
    write("loop_printer", printer_loop(), loop=True, volume=0.4)
    write("loop_vibrator", vibrator_loop(), loop=True, volume=0.5)
    write("loop_grinder", grinder_loop(), loop=True, volume=0.4)
    write("loop_keyboard", keyboard_loop(), loop=True, volume=0.5)
    write("loop_scanner", scanner_loop(), loop=True, volume=0.4)
    write("loop_water", water_loop(), loop=True, volume=0.5)
    write("loop_powder", powder_loop(), loop=True, volume=0.25)
    write("loop_drill", drill_loop(), loop=True, volume=0.35)
    write("loop_saw", saw_loop(), loop=True, volume=0.45)


if __name__ == "__main__":
    main()
