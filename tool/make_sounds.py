"""Synthesises the three gentle alarm sounds in sounds/ (run once; output is committed).

Each sound is about 6 seconds, mono 22.05 kHz, grows slightly louder towards the
end so it is calm at first but hard to miss when Android loops it.
"""
import wave
from pathlib import Path
import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / 'sounds'


def bell(freq, dur, decay=2.5):
    t = np.arange(int(SR * dur)) / SR
    # Bell partials are slightly inharmonic, giving a soft metallic shimmer.
    parts = [(1, 1.0), (2.01, .45), (2.98, .22), (4.1, .1), (5.4, .05)]
    s = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * (1 + r / 3)) for r, a in parts)
    attack = np.minimum(1, t / 0.008)
    return s * attack


def pluck(freq, dur, damp=.996):
    """Karplus-Strong plucked string, close to the sound of a đàn tranh."""
    n = int(SR * dur)
    period = int(SR / freq)
    rng = np.random.default_rng(int(freq))
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = damp * .5 * (buf[i % period] + buf[(i + 1) % period])
    # Light vibrato-free body resonance.
    return np.convolve(out, np.hanning(9) / 4.5, mode='same')


def place(track, sound, at, gain=1.0):
    i = int(at * SR)
    end = min(len(track), i + len(sound))
    track[i:end] += gain * sound[: end - i]


def finish(name, track):
    # Gentle crescendo over the clip and short fades at both ends.
    t = np.linspace(0, 1, len(track))
    track = track * (0.55 + 0.45 * t)
    fade = int(SR * .05)
    track[:fade] *= np.linspace(0, 1, fade)
    track[-fade:] *= np.linspace(1, 0, fade)
    track = track / np.max(np.abs(track)) * 0.7
    pcm = (track * 32767).astype(np.int16)
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def wind_chime():
    track = np.zeros(SR * 6)
    notes = [1046.5, 1174.7, 1396.9, 1568.0, 1760.0, 2093.0]  # C6 pentatonic
    pattern = [0, 2, 4, 5, 3, 1, 4, 2, 5, 3, 0, 4]
    for k, n in enumerate(pattern):
        place(track, bell(notes[n], 2.2, decay=2.2), .15 + k * .42, .6 + .03 * k)
    return track


def zither():
    track = np.zeros(SR * 6)
    # Vietnamese pentatonic phrase (Đô Rê Fa Sol La), two rising phrases.
    hz = {'C': 523.3, 'D': 587.3, 'F': 698.5, 'G': 784.0, 'A': 880.0, 'c': 1046.5}
    phrase = ['C', 'D', 'F', 'G', 'A', 'G', 'c', None, 'A', 'G', 'F', 'G', 'c', 'A']
    for k, n in enumerate(phrase):
        if n:
            place(track, pluck(hz[n], 2.0), .1 + k * .38, .9)
    return track


def soft_bell():
    track = np.zeros(SR * 6)
    for k in range(4):
        start = .1 + k * 1.45
        place(track, bell(880.0, 2.5, decay=1.6), start, .9)  # A5
        place(track, bell(659.3, 2.5, decay=1.6), start + .45, .8)  # E5
    return track


OUT.mkdir(exist_ok=True)
finish('chuong_gio', wind_chime())
finish('dan_tranh', zither())
finish('chuong_ngan', soft_bell())
print('ok', sorted(p.name for p in OUT.iterdir()))
