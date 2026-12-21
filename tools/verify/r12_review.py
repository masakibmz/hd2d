"""Decode the R12 take, check in-game cue timing and the final container.

Requires Python, NumPy, OpenCV and FFmpeg. No desktop or loopback capture.
"""
import argparse
import math
import os
from pathlib import Path
import re
import subprocess

import cv2
import numpy as np


def db(x):
    return round(20 * math.log10(max(1e-7, float(x))), 2)


def decode_audio(file, binary):
    args = [binary, '-v', 'error', '-xerror', '-i', str(file),
            '-vn', '-ac', '1', '-ar', '48000', '-f', 'f32le', 'pipe:1']
    pcm = subprocess.run(args, check=True, stdout=subprocess.PIPE,
                         creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    return np.frombuffer(pcm.stdout, np.float32)


def check_picture(path, expected):
    video = cv2.VideoCapture(str(path))
    assert video.isOpened()
    fps = video.get(cv2.CAP_PROP_FPS)
    assert abs(fps - 60) < .001, fps
    dark, frozen = [], []
    count, last = 0, None
    while True:
        ok, im = video.read()
        if not ok:
            break
        assert im.shape == (810, 1920, 3)
        thumb = im[::7, ::7].copy()
        if thumb.mean() < 9:
            if dark and dark[-1][1] == count - 1:
                dark[-1][1] = count
            else:
                dark.append([count, count])
        elif last is not None and np.array_equal(last, thumb):
            frozen.append(count)
        count += 1
        last = thumb
    video.release()
    print(f"Decoded {count} / {expected} frames at {fps:g} fps, 1920x810. {count/fps:.3f} s.")
    print("Dark frames including fades", dark, "identical lit neighbours", frozen)
    assert count == expected
    assert all(b - a < 16 for a, b in dark)
    assert not frozen


def locate(audio, cue, sample):
    # Measure the onset from the live recording in the corresponding
    # mixer block, allowing AAC encoder delay and one display frame.
    margin = 2600
    p = (cue - 12) * 800
    win = audio[p-margin:p+margin+len(sample)]
    sig = sample - sample.mean()
    corr = np.correlate(win, sig, 'valid') / np.linalg.norm(sig)
    at = int(corr.argmax())
    score = corr[at] / np.linalg.norm(win[at:at+len(sample)])
    return round((at - margin) / 48., 2), round(float(score), 3)


def run():
    parser = argparse.ArgumentParser()
    parser.add_argument("video", type=Path)
    parser.add_argument("log", type=Path)
    parser.add_argument("--ffmpeg", default=os.getenv("FFMPEG", "ffmpeg"))
    args = parser.parse_args()
    notes = args.log.read_text(encoding="utf-8")
    assert "ERROR:" not in notes and "0 failures" in notes
    count = int(re.search(r"R12 FILM (\d+) frames", notes)[1]) - 13
    check_picture(args.video, count)
    audio = decode_audio(args.video, args.ffmpeg)
    peak = float(np.max(np.abs(audio)))
    print("Audio length", round(len(audio)/48000, 4), "peak dBFS", db(peak))
    assert abs(len(audio) - count * 800) < 2048
    assert .05 < peak < 1
    levels = [db(np.sqrt(np.mean(a*a))) for a in np.array_split(audio, round(count/60))]
    print("RMS dBFS", levels)
    assert min(levels) > -53
    sounds = Path(__file__).resolve().parents[2] / "assets/audio/sfx"
    for i in (1, 2, 3):
        frames = list(map(int, re.findall(r"CUE (\d+) chime" + str(i), notes)))
        assert len(frames) == 4
        sample = decode_audio(sounds / f"chime{i}_01.wav", args.ffmpeg)
        points = [locate(audio, f, sample) for f in frames]
        print(f"Chime {i}: signed offset in ms and correlation", points)
        assert all(abs(t) < 24 and q > .17 for t, q in points)
    for part in notes.split("CUT ")[1:4]:
        hits = list(map(int, re.findall(r"CUE (\d+) (?:release_wave|crosswind|undertow)", part)))
        print("Release frame gaps", np.diff(hits).tolist())
        assert len(hits) == 3 and 9 <= hits[1]-hits[0] <= 11 and 26 <= hits[2]-hits[1] <= 30
    print("R12 MOVIE PASS")


if __name__ == "__main__":
    run()
