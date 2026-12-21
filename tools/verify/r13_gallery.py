"""Package 60 Hz offscreen readbacks and verified stems into one offline HTML file."""
import base64
import json
import mmap
from pathlib import Path
import sys

import numpy as np
import soundfile as sf

from r13_mix import ROOT, RATE, STEP, ffmpeg, stem

OUTPUT = ROOT / '实机照片/R13_破风/听剑.html'


def index_frames(images):
    pos, offsets = 0, []
    while True:
        pos = images.find(b'\xff\xd8\xff', pos)
        if pos < 0:
            break
        offsets.append(pos)
        pos += 3
    offsets.append(len(images))
    return offsets


def render(folder, images, offsets, shot, kind):
    style = shot['style']
    key = f'{style}_{kind}'
    origin = shot['start'] + 1
    count = shot['frames']
    events = [[f, name.split('_')[1]] for f, name, gain in shot['events'] if gain == -6]
    if kind == 'pair':
        # The two isolated notes start 93 ms and 653 ms into this short edit.
        origin += 34
        count = 85
        audio = np.zeros((count * STEP, 2))
        for i, at in enumerate([93, 653]):
            sample = stem(style, f'note{i}')
            audio[at*48:at*48+len(sample)] += sample*.5
        events = [[6, 'note0'], [39, 'note1']]
    else:
        suffix = 'mix' if kind == 'scene' else 'audio'
        audio, rate = sf.read(folder / f"{style}_{shot['kind']}_{suffix}.wav")
        assert rate == RATE
        if kind == 'charge':
            count = 117
            audio = audio[:count*STEP]
            events = events[:2]
        else:
            events.append([shot['hold'], 'cancel' if kind == 'cancel' else 'release'])
    assert len(audio) == count * STEP
    fade = 4096 if kind in ('charge', 'scene') else 768
    audio[:480] *= np.linspace(0,1,480)[:,None]
    audio[-fade:] *= np.linspace(1,0,fade)[:,None]
    clip = folder / f'{key}.mp4'
    if not clip.exists():
        sound = folder / 'clip.wav'
        sf.write(sound, audio, RATE)
        ffmpeg('-f', 'mjpeg', '-framerate', '60', '-i', 'pipe:0', '-i', sound,
               '-vf', 'scale=1024:432:flags=lanczos,format=yuv420p',
               '-c:v', 'libx264', '-threads', '6', '-crf', '24', '-preset', 'medium', '-g', '40',
               '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', clip,
               data=images[offsets[origin]:offsets[origin+count]])
    wave = np.array([np.sqrt(np.mean(x*x)) for x in np.array_split(audio, 240)])
    print(key, count, clip.stat().st_size, flush=True)
    return dict(frames=count, events=sorted(events), wave=np.round(99*np.sqrt(wave/wave.max())).astype(int).tolist())


def build(folder):
    takes = json.loads((folder / 'takes.json').read_text())
    assert len(takes)==18 and (folder / 'levels.json').exists(), 'Run r13_mix.py first'
    contents = {}
    with (folder / 'frames.mjpg').open('rb') as f, mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) as images:
        offsets = index_frames(images)
        assert len(offsets)-1 == takes[-1]['start']+takes[-1]['frames']+8
        for shot in takes:
            base = shot['kind']
            modes = {'full':['full','scene'], 'long':['long','charge','pair']}.get(base,[base])
            for kind in modes:
                key = str(shot['style'])+'_'+kind
                contents[key] = render(folder, images, offsets, shot, kind)
    template = Path(__file__).with_name('r13_gallery.html').read_text(encoding='utf8')
    before, after = template.replace('/*MANIFEST*/{}',json.dumps(contents, separators=(',',':'))).split('<!--MEDIA-->')
    OUTPUT.parent.mkdir(exist_ok=True, parents=True)
    with OUTPUT.open('wb') as out:
        out.write(before.encode('utf8'))
        for key in contents:
            out.write(f'<script type="application/octet-stream" id="media_{key}">'.encode())
            out.write(base64.b64encode((folder / f'{key}.mp4').read_bytes()))
            out.write(b'</script>\n')
        out.write(after.encode('utf8'))
    print(len(contents), OUTPUT, OUTPUT.stat().st_size)


if __name__ == '__main__':
    build(Path(sys.argv[1]))
