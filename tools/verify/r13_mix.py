"""Check stereo game recordings against the exact dry stems, then save verified tracks for the offline gallery."""
from pathlib import Path
import json
import os
import subprocess
import sys

import numpy as np
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
RATE = 48000
STEP = 800
STEMS = ROOT / 'assets/audio/pofeng'


def ffmpeg(*args, data=None):
    exe = os.environ.get('FFMPEG')
    if not exe:
        import imageio_ffmpeg
        exe = imageio_ffmpeg.get_ffmpeg_exe()
    subprocess.run([exe, '-nostdin', '-loglevel', 'error', '-y', *args], check=True, input=data)


def matches(audio, ref, length=8160, threshold=.55):
    # Suppress the shared low thud. The individual metal, wood and air
    # textures identify each sound even under overlapping impacts.
    hp = signal.butter(3, 950, fs=RATE, btype='highpass', output='sos')
    audio = signal.sosfilt(hp, audio, axis=0)
    ref = signal.sosfilt(hp, ref[:length], axis=0)
    values = sum(signal.correlate(audio[:, c], ref[:, c], mode='valid', method='fft') for c in range(2))
    energy = np.sum(ref**2)
    power = np.r_[0., np.cumsum(np.sum(audio**2, axis=1))]
    window = power[len(ref):]-power[:-len(ref)]
    cosine = values/np.sqrt(energy*np.maximum(1e-12, window))
    values = np.where(values > .24*energy, cosine, 0.)
    peaks = signal.find_peaks(values, distance=RATE*.14, height=threshold)[0]
    return peaks, values


def stem(style, cue):
    x, rate = sf.read(STEMS / f'{style}_{cue}.wav')
    assert rate == RATE and x.shape[1] == 2
    return x


def audit(take, blades, master):
    style, kind = take['style'], take['kind']
    expected = {'short': 1, 'single': 1, 'cancel': 1}.get(kind, 2)
    launches = {'short': 2, 'single': 1, 'cancel': 0}.get(kind, 3)
    audible = {}
    for track, source in [('blades', blades), ('master', master)]:
        times = []
        for i in range(2):
            peaks, _ = matches(source, stem(style, f'note{i}'))
            times.extend(peaks.tolist())
            assert len(peaks) == int(i < expected), (kind, track, i, peaks)
        ms = [round(t / 48, 2) for t in times]
        target = [396] if kind == 'single' else [655, 1215][:expected]
        assert max(abs(a-b) for a,b in zip(target, ms)) < 32, (kind, ms)
        if len(ms) == 2:
            assert 530 <= ms[1]-ms[0] <= 580
        audible[track] = ms
    for cue in ['cut', 'back']:
        for i in range(3):
            peaks, _ = matches(blades, stem(style, cue+str(i)), 30000 if cue == "back" else 8160,
                               .17 if cue == "back" else .42)
            assert len(peaks) == int(i < launches), (style, kind, cue, i, peaks)
    wood = []
    for i in range(3):
        _, values = matches(blades, stem(style, f'wood{i}'), 1900)
        wood.append(values)
    # The three wood attacks share some harmonics. Count loud contacts across takes.
    impacts = signal.find_peaks(np.max(wood, axis=0), height=.54, distance=.14*RATE)[0]
    assert len(impacts) == (0 if kind == 'air' else launches), (style, kind, impacts)
    audible['wood_ms'] = (impacts / 48).round(2).tolist()
    for name, source in [('peak_blades', blades), ('peak_master', master)]:
        peak = np.max(np.abs(signal.resample_poly(source, 4, 1, axis=0)))
        audible[name] = round(float(20*np.log10(peak)), 2)
        assert 0 < peak < 1
    print('MIX', style, kind, audible, flush=True)
    return audible


def read_capture(folder):
    takes = json.loads((folder / 'takes.json').read_text())
    ffmpeg('-i', folder / 'mix.avi', '-vn', folder / 'master.wav')
    master, rate = sf.read(folder / 'master.wav')
    blades = np.fromfile(folder / 'blades.f32', np.float32).reshape(-1, 2)
    assert rate == RATE and master.shape[1] == 2 and abs(len(master)-len(blades)) < 2048
    report = {}
    for take in takes:
        # As in R12, the SubViewport readback trails the mixer by one frame.
        first = (take['start']-1)*STEP
        last = first + take['frames']*STEP
        key = f"{take['style']}_{take['kind']}"
        take['audio'] = blades[first:last]
        take['mix'] = master[first:last]
        report[key] = audit(take, take['audio'], take['mix'])
        for track in ['audio', 'mix']:
            sf.write(folder / f'{key}_{track}.wav', take[track], RATE)
    (folder / 'levels.json').write_text(json.dumps(report, indent=2))
    return takes


if __name__ == '__main__':
    work = Path(sys.argv[1])
    clips = read_capture(work)
