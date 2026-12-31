"""Regenerate a Capi motion track from the corresponding finished MP3.

Usage: python tool/capi_sync.py assets/audio/capi/f_welcome.mp3
Requires numpy and ffmpeg and rhubarb on PATH. No network access required.
"""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile
import wave

import numpy as np


# Rhubarb mouth cue -> (opening, width) on the Capi rig.
POSES = {
    "A": (0, .46), "B": (.19, .94), "C": (.58, .77),
    "D": (1, .72), "E": (.64, .22), "F": (.32, .04),
    "G": (.14, .61), "H": (.48, .61), "X": (0, .5),
}


def motion(samples, cues):
    # 40 ms windows, 20 ms apart. Attenuate unvoiced, high-frequency sounds.
    frames = np.lib.stride_tricks.sliding_window_view(
        np.pad(samples, (480, 480)), 960
    )[::480]
    rms = np.sqrt(np.mean(frames ** 2, axis=1))
    db = 20 * np.log10(rms + 1e-6)
    spectrum = np.abs(np.fft.rfft(frames * np.hanning(960))) ** 2
    low = spectrum[:, 5:35].sum(1)
    mid = spectrum[:, 35:120].sum(1)
    high = spectrum[:, 120:300].sum(1)
    width = np.clip(.55 + .19 * np.log10((mid + 1e-7) / (low + 1e-7)), .13, .98)
    volume = np.clip((db + 43) / 28, 0, 1) ** 1.22
    volume *= np.clip(1 - high / (low + mid + high + 1e-8), .18, 1)
    stress = np.clip((np.convolve(volume, np.ones(7) / 7, mode="same") - .42) * 2.2, 0, 1)
    opening = np.zeros_like(volume)
    for cue in cues:
        # Anticipate by one frame to compensate for smoothing in CapiPainter.
        start = max(0, round(cue["start"] * 50) - 1)
        end = max(start, round(cue["end"] * 50) - 1)
        amount, shape = POSES[cue["value"]]
        v = volume[start:end]
        opening[start:end] = amount * (.63 + .37 * v) * np.minimum(1, v * 10)
        width[start:end] = shape * .86 + width[start:end] * .14
    return (np.stack([opening, width, stress], axis=1) * 255).round().astype("uint8")


def sync(clip):
    if clip.suffix.lower() != ".mp3":
        raise ValueError("Expected an MP3 file")
    with tempfile.TemporaryDirectory() as directory:
        wav = Path(directory) / "voice.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-i", clip,
                        "-ac", "1", "-ar", "24000", "-c:a", "pcm_s16le", wav], check=True)
        result = subprocess.check_output(["rhubarb", "-r", "phonetic", "-f", "json", "-q", wav])
        with wave.open(str(wav)) as source:
            samples = np.frombuffer(source.readframes(source.getnframes()), dtype="<i2") / 32768
        motion(samples, json.loads(result)["mouthCues"]).tofile(clip.with_suffix(".bin"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("clips", type=Path, nargs="+")
    for item in parser.parse_args().clips:
        sync(item)
