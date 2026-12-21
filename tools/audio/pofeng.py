"""Prepare only the approved 48 kHz stems. Run before Godot --import."""
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / '制作记录/R12_听剑/两响分声'
DEST = ROOT / 'assets/audio/pofeng'
RATE = 48000


def single(wind):
    # A short draw earns its only edge at .396. Move the first breath
    # forward by .259 and crossfade to the steady loop before the next swell.
    lead = wind[259*48:899*48].copy()
    tail = wind[1510*48:]
    t = np.linspace(0, np.pi/2, 96*48)[:, None]
    lead[-len(t):] = lead[-len(t):]*np.cos(t) + wind[1510*48-len(t):1510*48]*np.sin(t)
    return np.vstack((lead, tail))


def prepare():
    DEST.mkdir(parents=True, exist_ok=True)
    for style in range(3):
        kit = {}
        for path in SOURCE.glob(f'{style}0-*.flac'):
            cue = path.stem.split('-')[1]
            if cue == 'finish':
                continue
            data, rate = sf.read(path)
            assert rate == RATE and data.shape[1] == 2
            if cue.startswith('cut'):
                # The audition can anticipate a cut. Live combat waits for
                # launch. Retain a short gust (67, 63, 96 ms) into each edge.
                start = [28, 20, 112][int(cue[-1])] * 48
                data = data[start:]
                data[:384] *= np.linspace(0, 1, 384)[:, None]
            kit[cue] = data
        assert len(kit) == 18
        kit['single'] = single(kit['charge'])
        for cue, data in kit.items():
            sf.write(DEST / f'{style}_{cue}.wav', data, RATE, subtype='PCM_16')


if __name__ == '__main__':
    prepare()
