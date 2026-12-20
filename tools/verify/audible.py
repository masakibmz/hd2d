"""Validate the decoded movie soundtrack against the actual short charge takes."""
from pathlib import Path
import re
import shutil
import subprocess
import soundfile as sf
import numpy as np
from scipy.signal import butter, correlate, sosfilt

root = Path(__file__).resolve().parents[2]
evidence = root / "实机照片/R9/定版"
work = root / "制作记录/R9/定版"
video = evidence / "槐渡问剑·退亦有方与四时景致.mp4"
ff = shutil.which("ffmpeg")
if not ff:
    import imageio_ffmpeg
    ff = imageio_ffmpeg.get_ffmpeg_exe()
rate = 48000
cmd = [ff, "-loglevel", "error", "-i", str(video), "-map", "0:a:0", "-ac", "2",
       "-ar", str(rate), "-f", "f32le", "-"]
audio = np.frombuffer(subprocess.check_output(cmd), dtype="<f4").reshape(-1, 2)
log = (work / "实录/movie.log").read_text(encoding="utf-8")
shots = dict((s, int(start) / 60) for start, s in re.findall(r"SHOT (\d+) (\S+) ", log))
frames = int(re.search(r"(\d+) frames at 60 FPS", log)[1])
assert abs(len(audio) - frames * rate / 60) <= 1024
assert np.isfinite(audio).all() and np.max(abs(audio)) < 1
start, end = (round(shots[t] * rate) for t in ["引剑三鸣", "五键至木桩"])
sf.write(evidence / "引剑三鸣·实机混音.wav", audio[start:end], rate, subtype="PCM_16")
start, end = (round(shots[t] * rate) for t in ["常态一刃", "退亦有方"])
sf.write(evidence / "无盾一鸣·实机混音.wav", audio[start:end], rate, subtype="PCM_16")
print(f"60 fps  {frames} frames / 48 kHz stereo / peak {20*np.log10(max(abs(audio).max(),1e-9)):.1f} dBFS")

# Match the transient and texture, not just the loudest overtone. Restrict
# each search to the actual action's chapter, then check the two intervals.
band = butter(3, [1300, 9600], btype="band", fs=rate, output="sos")
z = sosfilt(band, audio.mean(axis=1))
def matches(x,y,reference=None):
    # Normalise against the unchanged mix. Otherwise removing a near-perfect
    # match amplifies a tiny codec residual to the level of an actual hit.
    original=x if reference is None else reference
    energy = np.cumsum(np.r_[0., original*original])
    energy = np.maximum(1e-14, energy[len(y):] - energy[:-len(y)])
    return correlate(x, y, mode="valid") / np.sqrt(energy * np.dot(y, y))

scores,templates = [],[]
for i in (1, 2, 3):
    cue, sr = sf.read(root / f"assets/audio/sfx/chime{i}_01.wav")
    assert sr == rate
    y = sosfilt(band, cue)
    templates.append(y)
    scores.append(matches(z,y))

for title in ["第四剑接蓄力", "引剑三鸣", "三刃疾射与落墨", "盾内迎敌"]:
    a = round(shots[title] * rate)
    offsets = [a + np.argmax(s[a:a + 2*rate]) for s in scores]
    diff = np.diff(offsets) * 1000 / rate
    match = [s[o] for s, o in zip(scores, offsets)]
    print(title, " / ".join(f"{o / rate:.4f}s ({m:.3f})" for o, m in zip(offsets, match)),
          "gaps", " / ".join(f"{ms:.2f}ms" for ms in diff))
    assert min(match) > .5
    # A hit on the ward briefly freezes the combat clock, including charge.
    assert min(diff) > 376 and max(diff) < (510 if title=="盾内迎敌" else 447)
for title in ["常态一刃", "与沈霜切磋"]:
    a = round(shots[title] * rate)
    b = round((shots[title] + (2.55 if title=="常态一刃" else 1.66)) * rate)
    # The three steel takes share partials. A response to the *same*
    # transient 15-40 ms later is not another attack. Subtract the best-fit
    # first recording, then search the entire residual for any more strikes.
    hit=a+np.argmax(scores[0][a:b])
    assert .31 < (hit-a)/rate < .59
    first=[s[hit-round(.12*rate):hit+round(.12*rate)].max() for s in scores]
    original=z[a:b+max(map(len,templates))]
    residual=original.copy()
    y=templates[0]
    strike=residual[hit-a:hit-a+len(y)]
    strike -= y*np.dot(strike,y)/np.dot(y,y)
    elsewhere=[matches(residual,s,original)[:b-a].max() for s in templates]
    later=[s[a+round(.70*rate):b].max() for s in scores]
    print(title, f"{hit/rate:.4f}s", "first transient scores", " / ".join(f"{m:.3f}" for m in first),
          "residual", " / ".join(f"{m:.3f}" for m in elsewhere),
          "after 700ms (raw)", " / ".join(f"{m:.3f}" for m in later))
    assert first[0] > .5 and first[0] > max(first[1:])+.15
    assert max(elsewhere) < .25
    assert max(later) < .15
print("PASS · 14 / 14 recorded charge accents, no extra strikes on long unshielded holds")
