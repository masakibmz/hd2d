"""Cut the three charge accents from local takes, with no transposition.

Run from the project with Python, numpy, scipy, soundfile and pyloudnorm.
The WAV files are ready for Godot. This offline cut list is only needed to
remaster the accents. It never rewrites a swing, impact or music track.
"""
from fractions import Fraction
from functools import lru_cache
from pathlib import Path
import csv
import numpy as np
import pyloudnorm
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

ROOT = Path(__file__).resolve().parents[2]
LIBRARY = ROOT.parent / "槐渡镇_参考与文案/sfx_ref"
LIB = {f.stem: f for f in LIBRARY.rglob("*") if f.suffix.lower() in (".ogg", ".wav")}
FX = ROOT / "assets/audio/sfx"
WORK = ROOT / "制作记录/R9"
PHOTO = ROOT / "实机照片/R9"
SR = 48000
MS = SR // 1000
METER = pyloudnorm.Meter(SR, block_size=.1)
NAMES = [f"chime{i}_01.wav" for i in (1, 2, 3)]
CUTS = []


@lru_cache(maxsize=None)
def recording(name):
    path = LIB[name] if name in LIB else ROOT / "assets/audio/foley/ambience" / name
    samples, rate = sf.read(path, always_2d=True)
    ratio = Fraction(SR, rate)  # Format conversion only. No change in playback speed.
    return resample_poly(samples.mean(axis=1), ratio.numerator, ratio.denominator)


def strike(i):
    def cut(name, gain, start, end, hp, lp, fade, delay, tail, decay=None):
        CUTS.append((NAMES[i], name, start, end, gain, hp, lp, fade, delay, tail, decay))
        band = butter(3, [hp, lp], fs=SR, btype="band", output="sos")
        clip = sosfilt(band, recording(name))[start * MS:end * MS].copy()
        ms = np.arange(len(clip)) / MS
        clip *= np.minimum(ms / fade, 1)**1.6 * np.minimum((ms[-1] - ms) / tail, 1)**1.6
        if decay:
            clip *= np.exp(-ms / decay)
        clip *= 10**(gain / 20) / np.max(np.abs(clip))
        return np.pad(clip, (delay * MS, SR - delay * MS - len(clip)))

    # Three takes of the same steel. Keep its shared upper partial while the
    # angle and pressure of each recorded contact change the surrounding noise.
    t = [110, 83, 306][i]
    steel = cut(f"sword-knife-clash-{[7, 9, 6][i]:02d}", 0, t,
                t + [272, 284, 329][i], 1590, 4850, [2.4, 2.1, 2.2][i],
                0, [123, 95, 132][i])
    # The landing is only felt underneath the second and third inward pulls.
    body = cut(f"boots-leather-jump-{[3, 1, 3][i]:02d}", [-17, -1, -.5][i],
               [36, 47, 35][i], [183, 216, 212][i], 45, 740, 8, 2, 54)
    push = [-15, -10, -13][i]
    air = cut(f"cloth_{i + 1:02d}.wav", push, [332, 360, 337][i],
              [662, 662, 630][i], 97, 2570, [90, 64, 66][i], 0, [162, 156, 157][i])
    air += cut("air.ogg", push - 4, [917, 1564, 1391][i],
               [1260, 1862, 1745][i], 80, 1840, 35, 0, 137)
    edge = cut(f"sword_clash.{[8, 4, 10][i]}", [-15, -7, -6][i],
               [149, 46, 204][i], [302, 218, 399][i], 855, 8830, 1, [0, 0, 2][i], 45, 173)
    catch = cut(f"sword-knife-clash-{[35, 4, 4][i]:02d}", [-9, -6, -3][i],
                [33, 61, 63][i], [207, 259, 277][i], 1800, 7350, 2, [7, 4, 2][i], 120)
    slide = cut(f"sword.{[2, 1, 7][i]}", [-22, -18, -13][i],
                [310, 241, 270][i], [497, 446, 542][i], 380, 4270, 27, 3, 105, 129)
    x = steel + body + air + edge + catch + slide
    x = x[:np.flatnonzero(abs(x) > .00005)[-1] + 158]
    x *= 10**(([-20.7, -17.9, -17.5][i] - METER.integrated_loudness(x)) / 20)
    assert np.isfinite(x).all() and np.max(abs(x)) < .8
    assert len(x) < 390 * MS and np.argmax(abs(x)) < 34 * MS
    return x


def proof(folder):
    # Reference buttons in the gallery follow the attack clock and the near-field
    # gain spread. The film separately contains Godot's real stereo bus mix.
    result = np.zeros(1640 * MS)
    for filename, ms, gain in zip(NAMES, (396, 806, 1219), (-11., -10.2, -9.67)):
        x, rate = sf.read(folder / filename)
        assert rate == SR and x.ndim == 1
        head = (ms - 196) * MS
        result[head:head+len(x)] += x * 10**((gain + 9.67) / 20)
        power = abs(np.fft.rfft(x, n=SR))**2
        peak = 1700 + np.argmax(power[1700:7600])
        after = np.cumsum(x * x)
        print(folder.name, filename, f"{len(x)/MS:.0f} ms  "
              f"{METER.integrated_loudness(x):.1f} LUFS  "
              f"{20*np.log10(max(abs(x))):.1f} dBFS  "
              f"attack {np.argmax(abs(x))/MS:.1f} ms  "
              f"95% energy {np.argmax(after >= after[-1]*.95)/MS:.0f} ms  "
              f"metal peak {peak} Hz")
        if folder == FX:
            assert 4290 < peak < 4310
    return result


if __name__ == "__main__":
    if not LIB:
        raise SystemExit(f"Local recording library missing at {LIBRARY}")
    WORK.mkdir(parents=True, exist_ok=True)
    PHOTO.mkdir(parents=True, exist_ok=True)
    masters = [strike(i) for i in range(3)]
    for name, samples in zip(NAMES, masters):
        sf.write(FX / name, samples, SR, subtype="PCM_16")
    with (WORK / "剑鸣剪辑表.csv").open("w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow("output source start_ms end_ms gain_db hp_hz lp_hz rise_ms delay_ms fade_ms decay_ms".split())
        w.writerows(CUTS)
    new = proof(FX)
    sf.write(PHOTO / "引剑三鸣·新版.wav", new, SR, subtype="PCM_16")
    prior = WORK / "旧提示音"
    if prior.exists():
        before = proof(prior)
        ab = np.r_[before, np.zeros(350 * MS), new]
        sf.write(PHOTO / "引剑三鸣·先旧后新.wav", ab, SR, subtype="PCM_16")
