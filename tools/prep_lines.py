"""Turns the raw takes of the players' lines into the game's files.

    uv run --no-project --with soundfile --with numpy python tools/prep_lines.py <takes> [language] [only=<player id>]

<takes> holds one folder per player with one take per line, named after the
line's id in resources/player_lines.json: <takes>/<player id>/<line id>.mp3
(or .wav/.ogg). Each is cut to the words (the silence before and after goes),
levelled to the loudness of the old quarterback lines and written to
assets/audio/players/<language>/<player id>/<line id>.ogg, `en` if no language
is given. A take whose name is no line of that player is refused; lines with no
take are listed at the end. See docs/player_lines.md.

With `pa` among the arguments the takes are the stadium announcer's: one take
a line straight in <takes>, named after the line's id in
resources/pa_lines.json, written to assets/audio/pa/<language>/<line id>.ogg.
"""
import json
import os
import sys

import numpy as np
import soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = os.path.join(ROOT, "resources", "player_lines.json")
OUT = os.path.join(ROOT, "assets", "audio", "players")

RATE = 44100
# The loudness of the words (RMS over the cut take): that of the old qb_cadence files.
TARGET_RMS = 0.134
# Peaks above this are rounded off, not clipped.
KNEE = 0.8
# What counts as silence, as a share of the take's peak, and what is kept round the words.
SILENCE = 0.02
PAD = 0.04
FADE = 0.01


def load(path):
    data, rate = sf.read(path, dtype="float32", always_2d=True)
    mono = data.mean(axis=1)
    if rate != RATE:
        at = np.arange(0, len(mono), rate / RATE)
        mono = np.interp(at, np.arange(len(mono)), mono).astype(np.float32)
    return mono


def trim(mono):
    peak = float(np.abs(mono).max()) if len(mono) else 0.0
    if peak <= 0.0:
        return mono
    # Loudness in 10 ms steps, so a click does not count as a word.
    step = RATE // 100
    count = len(mono) // step
    if count == 0:
        return mono
    level = np.sqrt((mono[:count * step].reshape(count, step) ** 2).mean(axis=1))
    loud = np.nonzero(level > SILENCE * peak)[0]
    if len(loud) == 0:
        return mono
    pad = int(PAD * RATE)
    start = max(loud[0] * step - pad, 0)
    end = min((loud[-1] + 1) * step + pad, len(mono))
    return mono[start:end]


def soften(mono):
    """Rounds off what is over the knee and leaves the rest alone."""
    over = np.abs(mono) > KNEE
    out = mono.copy()
    out[over] = np.sign(mono[over]) * (KNEE + (1.0 - KNEE) * np.tanh((np.abs(mono[over]) - KNEE) / (1.0 - KNEE)))
    return out


def level(mono):
    for _ in range(4):
        rms = float(np.sqrt((mono ** 2).mean()))
        if rms <= 1e-6:
            break
        mono = soften(mono * (TARGET_RMS / rms))
    return mono


def fade(mono):
    n = min(int(FADE * RATE), len(mono) // 2)
    if n > 0:
        ramp = np.linspace(0.0, 1.0, n, dtype=np.float32)
        mono[:n] *= ramp
        mono[-n:] *= ramp[::-1]
    return mono


def write(path, mono):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # In blocks: soundfile gives up without a word on one long Vorbis buffer.
    with sf.SoundFile(path, "w", samplerate=RATE, channels=1, format="OGG", subtype="VORBIS") as out:
        for at in range(0, len(mono), 4096):
            out.write(mono[at:at + 4096])


def stadium(takes, language):
    """The stadium announcer's takes: one voice, no folders."""
    lines = json.load(open(os.path.join(ROOT, "resources", "pa_lines.json"), encoding="utf-8"))["lines"]
    out = os.path.join(ROOT, "assets", "audio", "pa", language)
    done = 0
    refused = []
    for name in sorted(os.listdir(takes)):
        line, ext = os.path.splitext(name)
        if ext.lower() not in (".mp3", ".wav", ".ogg"):
            continue
        if line not in lines:
            refused.append(name)
            continue
        mono = fade(level(trim(load(os.path.join(takes, name)))))
        write(os.path.join(out, line + ".ogg"), mono)
        done += 1
        print("%-34s %5.2f s" % (line, len(mono) / RATE))
    missing = [line for line in lines if not os.path.exists(os.path.join(out, line + ".ogg"))]
    print("written: %d" % done)
    if refused:
        print("refused (no such line):", ", ".join(refused))
    print("lines with no recording in '%s': %d %s" % (language, len(missing), ", ".join(missing[:12])))


def main():
    takes = os.path.abspath(sys.argv[1])
    language = "en"
    only = ""
    announcer = False
    for arg in sys.argv[2:]:
        if arg.startswith("only="):
            only = arg[5:]
        elif arg == "pa":
            announcer = True
        else:
            language = arg
    if announcer:
        stadium(takes, language)
        return
    players = json.load(open(TABLE, encoding="utf-8"))["players"]
    done = 0
    refused = []
    for player in sorted(os.listdir(takes)):
        folder = os.path.join(takes, player)
        if not os.path.isdir(folder) or (only and player != only):
            continue
        if player not in players:
            refused.append(player + "/")
            continue
        for name in sorted(os.listdir(folder)):
            line, ext = os.path.splitext(name)
            if ext.lower() not in (".mp3", ".wav", ".ogg"):
                continue
            if line not in players[player]["lines"]:
                refused.append("%s/%s" % (player, name))
                continue
            mono = fade(level(trim(load(os.path.join(folder, name)))))
            write(os.path.join(OUT, language, player, line + ".ogg"), mono)
            done += 1
            print("%-26s %-12s %5.2f s" % (player, line, len(mono) / RATE))
    missing = []
    for player, entry in players.items():
        if only and player != only:
            continue
        for line in entry["lines"]:
            if not os.path.exists(os.path.join(OUT, language, player, line + ".ogg")):
                missing.append("%s/%s" % (player, line))
    print("written: %d" % done)
    if refused:
        print("refused (no such player or line):", ", ".join(refused))
    by_player = sorted(set(m.split("/")[0] for m in missing))
    print("lines with no recording in '%s': %d (players: %s)" % (language, len(missing), ", ".join(by_player) or "none"))


if __name__ == "__main__":
    main()
