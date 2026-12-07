"""Puts players dressed by tools/fit_uniform.py into the game.

Run from the project root, with the ids of the players as they are in
tools/players.json (handlebar_jones, not handlebar_jones_bare):

    python tools/bare_into_game.py <id> [<id> ...]      into the game
    python tools/bare_into_game.py back <id> [<id> ...] the roster back to the painted kit

For each it adds "<id>_bare" to PEOPLE in scripts/look/player_parts.gd (if it
is not there yet) and makes the roster that plays <id> play <id>_bare. The
painted player stays in PEOPLE, so `back` only has to turn the roster round.
It refuses a player whose dressed model (assets/player/people/<id>_bare.glb)
is not there.
"""

import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARTS = os.path.join(ROOT, "scripts", "look", "player_parts.gd")
OPENING = "const PEOPLE: Dictionary[String, Dictionary] = {"


def read(path):
    with open(path, encoding="utf-8", newline="") as handle:
        return handle.read()


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)


def main():
    ids = sys.argv[1:]
    back = bool(ids) and ids[0] == "back"
    if back:
        ids = ids[1:]
    if not ids:
        sys.exit(__doc__)
    players = json.loads(read(os.path.join(ROOT, "tools", "players.json")))["players"]
    parts = read(PARTS)
    line = "\r\n" if "\r\n" in parts else "\n"
    for player in ids:
        bare = player + "_bare"
        if player not in players:
            sys.exit("%s is not in tools/players.json" % player)
        if not back:
            if not os.path.exists(os.path.join(ROOT, "assets", "player", "people", bare + ".glb")):
                sys.exit("%s: assets/player/people/%s.glb is not there (run tools/fit_uniform.py)" % (player, bare))
            if '"%s": {' % bare not in parts:
                entry = line.join([
                    '\t"%s": {' % bare,
                    '\t\t"name": "%s",' % players[player]["name"],
                    '\t\t"path": "res://assets/player/people/%s.glb",' % bare,
                    '\t\t"mask": "res://assets/player/people/%s_mask.png",' % bare,
                    '\t\t"garments": true,',
                    "\t},",
                ]) + line
                at = parts.index(OPENING) + len(OPENING) + len(line)
                parts = parts[:at] + entry + parts[at:]
                print("PEOPLE: added %s" % bare)
        old, new = ('person = "%s"' % bare, 'person = "%s"' % player) if back else ('person = "%s"' % player, 'person = "%s"' % bare)
        found = False
        for roster in sorted(glob.glob(os.path.join(ROOT, "resources", "rosters", "*.tres"))):
            text = read(roster)
            if old in text:
                write(roster, text.replace(old, new))
                print("%s: %s" % (os.path.basename(roster), new))
                found = True
        if not found:
            print("%s: no roster has %s (already done?)" % (player, old))
    write(PARTS, parts)


main()
