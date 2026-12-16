"""Listens to the players' recorded lines and says which do not match the script.

    uv run --no-project --with faster-whisper --with soundfile --with numpy python tools/check_lines.py [language] [only=<player id>] [moments=<moment>,<moment>]

Each recording under assets/audio/players/<language> is transcribed (Whisper
`small`, on the CPU, about 3 s a clip) and set against its words in
resources/player_lines.json. A line is listed when under half of its words
were heard. Shouted one-word lines and made-up words ("Opa!", "Harrumph!")
are often misheard, so a listed line is one to listen to, not one that is
wrong. `moments=fart,whiff` checks only the lines for those moments. Nobody's ear replaces this: it only finds takes that went badly astray.
"""
import json
import os
import re
import sys

import numpy as np
import soundfile as sf
from faster_whisper import WhisperModel

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def words(text):
    text = re.sub(r"\[[^\]]*\]", " ", text.lower())
    return re.findall(r"[a-z0-9']+", text.replace("’", "'"))


def load(path):
    # Whisper's own decoder fails here on an `av` version; decode and resample by hand.
    data, rate = sf.read(path, dtype="float32", always_2d=True)
    mono = data.mean(axis=1)
    at = np.arange(0, len(mono), rate / 16000.0)
    return np.interp(at, np.arange(len(mono)), mono).astype(np.float32)


def main():
    # A take misheard as another language must not stop the list at a letter the console cannot print.
    sys.stdout.reconfigure(errors="replace")
    language = "en"
    only = ""
    moments = []
    for arg in sys.argv[1:]:
        if arg.startswith("only="):
            only = arg[5:]
        elif arg.startswith("moments="):
            moments = [moment for moment in arg[8:].split(",") if moment]
        else:
            language = arg
    players = json.load(open(os.path.join(ROOT, "resources", "player_lines.json"), encoding="utf-8"))["players"]
    folder = os.path.join(ROOT, "assets", "audio", "players", language)
    model = WhisperModel("small", device="cpu", compute_type="int8")
    heard_all = 0
    doubtful = []
    for player in sorted(os.listdir(folder)):
        if player not in players or (only and player != only):
            continue
        for name in sorted(os.listdir(os.path.join(folder, player))):
            line, ext = os.path.splitext(name)
            if ext != ".ogg" or line not in players[player]["lines"]:
                continue
            if moments and line.rsplit("_", 1)[0] not in moments:
                continue
            want = players[player]["lines"][line].get(language, "")
            segments, _info = model.transcribe(load(os.path.join(folder, player, name)), language=language, beam_size=5)
            got = " ".join(s.text.strip() for s in segments)
            wanted = words(want)
            heard = set(words(got))
            share = sum(1 for w in wanted if w in heard) / max(len(wanted), 1)
            heard_all += 1
            if share < 0.5:
                doubtful.append((player, line, want, got))
    print("checked: %d" % heard_all)
    for player, line, want, got in doubtful:
        print("LISTEN  %-24s %-11s script: %s | heard: %s" % (player, line, want, got))
    print("to listen to: %d" % len(doubtful))


if __name__ == "__main__":
    main()
