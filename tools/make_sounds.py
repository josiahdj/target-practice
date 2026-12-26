"""Makes every sound in sounds/. Plain Python, nothing to install.

Run from the project folder: python3 tools/make_sounds.py
Then open the project in Godot once, or run it with --import.
"""
import array
import math
import pathlib
import random
import wave

RATE = 44100
HIT_DELAY = 0.05
OUT = pathlib.Path(__file__).resolve().parent.parent / "sounds"


def low_pass(sound, pitch, passes=2):
    amount = 1 - math.exp(-2 * math.pi * pitch / RATE)
    for _ in range(passes):
        held = 0.0
        result = []
        for sample in sound:
            held += (sample - held) * amount
            result.append(held)
        sound = result
    return sound


def loudest(sound):
    return max(map(abs, sound)) or 1.0


def noise(seconds, low, high):
    """Noise limited to a band of pitches."""
    raw = low_pass([random.uniform(-1, 1) for _ in range(int(seconds * RATE))], high)
    rumble = low_pass(raw, low, 1)
    band = [a - b for a, b in zip(raw, rumble)]
    top = loudest(band)
    return [sample / top for sample in band]


def ring(seconds, partials, strike=0.0008):
    """Partials are (pitch, loudness, seconds until it fades by 60 dB)."""
    count = int(seconds * RATE)
    result = [0.0] * count
    for pitch, loudness, length in partials:
        # A spinning point that shrinks a little every sample.
        turn = 2 * math.pi * pitch / RATE
        shrink = math.exp(-6.9 / (length * RATE))
        c, s = math.cos(turn) * shrink, math.sin(turn) * shrink
        x, y = loudness, 0.0
        for i in range(min(count, int(length * 1.3 * RATE))):
            result[i] += y
            x, y = x * c - y * s, x * s + y * c
    soft = max(1, int(strike * RATE))
    for i in range(min(soft, count)):
        result[i] *= i / soft
    return result


def thump(seconds, start, end, drop, length):
    """A low note that falls in pitch, like a drum or a muzzle blast."""
    result = []
    phase = 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += 2 * math.pi * (end + (start - end) * math.exp(-t / drop)) / RATE
        result.append(math.sin(phase) * math.exp(-6.9 * t / length) * min(1, t / 0.001))
    return result


def fade(sound, seconds, rise=0.0005):
    return [v * math.exp(-6.9 * i / RATE / seconds) * min(1, i / RATE / rise) for i, v in enumerate(sound)]


def mix(*layers):
    """Each layer is (sound, loudness, delay in seconds)."""
    result = [0.0] * max(len(s) + int(d * RATE) for s, _, d in layers)
    for sound, loudness, delay in layers:
        start = int(delay * RATE)
        for i, sample in enumerate(sound):
            result[start + i] += sample * loudness
    return result


def space(sound, seconds, amount, high=3000):
    """Adds a soft echo, as if in the open with trees and walls around."""
    dry = sound + [0.0] * int(seconds * RATE)
    source = low_pass(dry, high, 1)
    wet = [0.0] * len(dry)
    for delay in (0.0297, 0.0371, 0.0411, 0.0437, 0.0533, 0.0617):
        size = int(delay * RATE)
        keep = 10 ** (-3 * delay / seconds)
        line = [0.0] * size
        held = 0.0
        for i, sample in enumerate(source):
            out = line[i % size]
            held += (out - held) * 0.45  # each echo is duller than the last
            line[i % size] = sample + held * keep
            wet[i] += out
    for delay in (0.0051, 0.0127):
        size = int(delay * RATE)
        line = [0.0] * size
        for i, sample in enumerate(wet):
            out = line[i % size]
            line[i % size] = sample + out * 0.6
            wet[i] = out - 0.6 * line[i % size]
    scale = amount * loudest(sound) / loudest(wet)
    return [a + b * scale for a, b in zip(dry, wet)]


def save(name, sound, peak):
    end = int(0.03 * RATE)
    for i in range(end):
        sound[-1 - i] *= i / end
    top = loudest(sound)
    sound = [math.tanh(1.3 * sample / top) for sample in sound]
    scale = peak / loudest(sound) * 32767
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(array.array("h", [int(sample * scale) for sample in sound]).tobytes())


def shot():
    crack = fade(noise(0.12, 700, 6000), 0.06)
    body = fade(noise(0.3, 200, 1500), 0.16)
    boom = thump(0.2, 150, 60, 0.02, 0.11)
    return space(mix((crack, 1.0, 0), (body, 0.8, 0), (boom, 0.4, 0)), 0.5, 0.18, 2500)


def steel(base, seconds, brightness):
    """A hanging steel plate. The ratios are how a flat round plate really rings.

    Keep low notes out of this: anything under about 400 Hz makes it a drum.
    """
    partials = []
    for ratio, loudness in [(1.0, 0.8), (1.73, 1.0), (2.33, 0.8), (3.91, 0.5), (4.11, 0.45), (6.3, 0.25)]:
        pitch = base * ratio * random.uniform(0.99, 1.01)
        loudness *= brightness ** (ratio - 1)
        length = seconds / ratio ** 0.45
        # Two close pitches beat against each other, which sounds like metal.
        partials += [(pitch, loudness, length), (pitch * 1.004, loudness * 0.6, length * 0.9)]
    clink = fade(noise(0.03, 1800, 7000), 0.015)
    # The short wait is the round's flight, and keeps the ring clear of the shot.
    return space(mix((ring(seconds, partials, 0.0004), 0.5, HIT_DELAY), (clink, 0.5, HIT_DELAY)), 0.4, 0.1)


def bullseye():
    sweet = ring(1.5, [(1046, 0.7, 1.4), (1568, 0.5, 1.1), (2093, 0.2, 0.7)], 0.002)
    return mix((steel(784, 1.5, 0.85), 1.0, 0), (sweet, 0.3, HIT_DELAY + 0.01))


def gold():
    layers = [(steel(784, 1.3, 0.85), 0.8, 0)]
    for i, pitch in enumerate([784, 988, 1175, 1568]):
        note = ring(1.4, [(pitch, 1.0, 1.2), (pitch * 2, 0.3, 0.7), (pitch * 3.01, 0.1, 0.3)], 0.003)
        layers.append((note, 0.4, HIT_DELAY + 0.03 + i * 0.065))
    return mix(*layers)


def miss():
    """A round thudding into dirt."""
    return mix((fade(noise(0.25, 200, 1300), 0.12, 0.002), 1.0, HIT_DELAY), (fade(noise(0.35, 800, 3500), 0.3, 0.03), 0.3, HIT_DELAY + 0.02))


def wrong():
    """Two low, dull notes going down."""
    def note(pitch):
        return ring(0.5, [(pitch, 1.0, 0.45), (pitch * 2, 0.45, 0.3), (pitch * 3, 0.2, 0.2), (pitch * 1.01, 0.6, 0.4)], 0.006)
    return space(mix((note(185), 1.0, 0), (note(131), 1.1, 0.15)), 0.3, 0.1, 1200)


def glass():
    layers = [(fade(noise(0.2, 1500, 7000), 0.1), 0.5, 0), (thump(0.1, 300, 150, 0.02, 0.07), 0.5, 0)]
    for _ in range(26):
        pitch = random.uniform(1400, 5200)
        piece = ring(0.4, [(pitch, 1.0, random.uniform(0.08, 0.3)), (pitch * 1.62, 0.4, 0.1)])
        layers.append((piece, random.uniform(0.08, 0.3), abs(random.gauss(0, 0.11))))
    return space(mix(*layers), 0.3, 0.12, 5000)


def can():
    tin = ring(0.45, [(610, 1.0, 0.22), (985, 0.8, 0.18), (1490, 0.6, 0.15), (2240, 0.35, 0.1), (3170, 0.2, 0.07)])
    return space(mix((tin, 0.6, 0), (fade(noise(0.06, 500, 4000), 0.04), 0.7, 0), (tin, 0.24, 0.11), (tin, 0.11, 0.19)), 0.25, 0.1)


def melon():
    layers = [(thump(0.25, 210, 70, 0.03, 0.18), 1.0, 0), (fade(noise(0.3, 150, 1400), 0.2, 0.002), 0.9, 0)]
    for _ in range(9):
        layers.append((fade(noise(0.08, 300, 2000), 0.06, 0.004), random.uniform(0.1, 0.3), random.uniform(0.04, 0.24)))
    return mix(*layers)


def tick():
    """A wooden block."""
    return mix((ring(0.16, [(640, 1.0, 0.09), (1010, 0.5, 0.06), (1720, 0.2, 0.03)]), 1.0, 0), (fade(noise(0.03, 300, 2500), 0.015), 0.4, 0))


def bell():
    """A hand bell. These ratios are the usual ones for a cast bell."""
    shape = [(0.5, 0.5, 2.4), (1.0, 1.0, 2.0), (1.2, 0.6, 1.5), (1.5, 0.35, 1.2), (2.0, 0.7, 1.1), (2.7, 0.25, 0.6), (4.1, 0.12, 0.3)]
    partials = [(392 * r * d, a * w, s) for r, a, s in shape for d, w in ((1, 1), (1.003, 0.6))]
    return space(ring(2.4, partials, 0.002), 0.6, 0.1)


if __name__ == "__main__":
    random.seed(12)
    OUT.mkdir(exist_ok=True)
    for i in range(3):
        save(f"shot{i + 1}", shot(), 0.6)
        save(f"hit{i + 1}", steel([620, 665, 585][i], 1.2, 0.8), 0.5)
    save("bullseye", bullseye(), 0.55)
    save("gold", gold(), 0.55)
    save("miss", miss(), 0.4)
    save("wrong", wrong(), 0.6)
    save("glass", glass(), 0.5)
    save("can", can(), 0.5)
    save("melon", melon(), 0.6)
    save("tick", tick(), 0.35)
    save("bell", bell(), 0.5)
    print(f"Wrote {len(list(OUT.glob('*.wav')))} sounds to {OUT}")
