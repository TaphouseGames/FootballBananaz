#!/usr/bin/env bash
# Makes the raw model of a player WITHOUT the kit, from a player who is already
# made (tools/make_player.sh): the same person, in the same pose and shoes,
# wearing only a base layer. tools/prep_player.py cleans it and
# tools/fit_uniform.py dresses it in the uniform as garments of their own.
# Run from the project root (in Git Bash, where `tripo` and `python` are on PATH;
# from WSL: "/mnt/c/Program Files/Git/bin/bash.exe" tools/make_bare.sh ...):
#
#     tools/make_bare.sh concept <id> [<id> ...]   the concept picture the player's model was made from, edited (5 credits each)
#     tools/make_bare.sh which <id> [<id> ...]     only says which picture that is (free)
#     tools/make_bare.sh model <id> [<id> ...]     the model from it (55): smart low poly, 10k quads, PBR
#     tools/make_bare.sh uv <id> [<id> ...]        its UVs laid out again (20)
#     tools/make_bare.sh rig <id> [<id> ...]       an ActorCore skeleton on it (25)
#     tools/make_bare.sh enter <id> [<id> ...]     writes <id>_bare into tools/players.json (free)
#
# <id> is the player as he is in tools/players.json (handlebar_jones); what is
# made is <id>_bare. Look at the concepts before the models are made. Everything
# lands in assets/player/source/tripo/<id>_bare_concept, _model, _uv and _rig.
# What the player wears goes by `character.gender` in players.json: a man plain
# briefs, anybody else a sleeveless undershirt and shorts. The players of one
# call run side by side, and Tripo refuses more than about three at once: give
# it at most three ids.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
step="$1"
shift
export TRIPO_CLIENT_APP="${TRIPO_CLIENT_APP:-claude}"
cd "$root/assets/player/source/tripo" || exit 1

KEEP="Exactly the same character: the same face, head, hair, skin colour, body shape and build, the same T-pose, the same shoes, the same clay art style, lighting and background. Change only the clothes:"
MAN="he wears nothing but plain light grey boxer briefs and his shoes. Bare chest, bare shoulders, bare belly, bare thighs, bare shins and ankles, no socks, no shirt, no shorts. A smooth simple cartoon torso in the same skin colour as the arms."
OTHER="the character wears only a plain light grey fitted sleeveless athletic undershirt with a low round neckline and narrow shoulder straps, plain light grey fitted athletic shorts that end at the top of the thighs, and the shoes. Bare arms and shoulders, bare thighs, bare shins and ankles, no socks, no jersey, no long shorts. Skin in the same colour as the arms."

# The id of the newest task under a step's folder.
task_of() {
    python -I -c "import glob, json, os, sys; print(json.load(open(sorted(glob.glob(sys.argv[1] + '/tripo-out/*/task.json'), key=os.path.getmtime)[-1], encoding='utf-8'))['task_id'])" "$1"
}

# The concept picture a player's model was made from: the last one Tripo made
# before that model (by the times in the task files: the files' own dates are
# those of a copy). A later picture that no model was made from was a reject.
concept_of() {
    python -I -c "
import glob, json, os, sys
player = sys.argv[1]
def made(path):
    with open(path, encoding='utf-8') as handle:
        return json.load(handle).get('created_at', '')
models = sorted(made(p) for p in glob.glob(player + '_model/tripo-out/*/task.json'))
takes = sorted((made(p), os.path.dirname(p)) for p in glob.glob(player + '_concept/tripo-out/*/task.json') if os.path.exists(os.path.join(os.path.dirname(p), 'generated_image.png')))
if not takes:
    sys.exit(player + ': no concept picture under ' + player + '_concept')
before = [take for take in takes if models and take[0] <= models[-1]]
print((before or takes)[-1][1].replace(os.sep, '/') + '/generated_image.png')
" "$1"
}

if [ "$step" = "enter" ]; then
    python -I - "$root/tools/players.json" "$@" <<'EOF'
import glob, json, os, sys
path, ids = sys.argv[1], sys.argv[2:]
with open(path, encoding="utf-8") as handle:
    config = json.load(handle)
for player in ids:
    rigs = sorted(glob.glob("%s_bare_rig/tripo-out/*/model.fbx" % player), key=os.path.getmtime)
    if not rigs:
        sys.exit("%s: no rigged model under %s_bare_rig" % (player, player))
    entry = config["players"].setdefault(player + "_bare", {})
    entry["name"] = config["players"][player]["name"]
    entry["bare_of"] = player
    entry["kit"] = False
    entry["source"] = "assets/player/source/tripo/" + rigs[-1].replace("\\", "/")
    print("== %s_bare: %s" % (player, entry["source"]))
with open(path, "w", encoding="utf-8", newline="\r\n") as handle:
    json.dump(config, handle, indent=2, ensure_ascii=False)
EOF
    exit $?
fi

if [ "$step" = "which" ]; then
    for id in "$@"; do echo "$id: $(concept_of "$id")"; done
    exit 0
fi

for id in "$@"; do
    bare="${id}_bare"
    case "$step" in
    concept)
        picture="$(concept_of "$id")" || exit 1
        echo "== ${id}: from ${picture}"
        gender="$(python -I -c "import json, sys; print(json.load(open(sys.argv[1], encoding='utf-8'))['players'][sys.argv[2]].get('character', {}).get('gender', ''))" "$root/tools/players.json" "$id")" || exit 1
        if [ "$gender" = "man" ]; then wear="$MAN"; else wear="$OTHER"; fi
        tripo generate image-to-image "./$picture" --prompt "$KEEP $wear" --name "player_${bare}_concept" -o "${bare}_concept" --no-open --yes --json > "${bare}_concept.log" 2>&1 &
        ;;
    model)
        picture="$(ls -t "${bare}_concept"/tripo-out/*/generated_image.png | head -n 1)"
        [ -n "$picture" ] || { echo "== ${bare}: no concept picture"; continue; }
        tripo generate image-to-model "./$picture" --model tripo-v3.1 -p smart_low_poly=true -p quad=true -p face_limit=10000 -p pbr=true -p texture_quality=detailed --name "player_${bare}" -o "${bare}_model" --no-open --yes --json > "${bare}_model.log" 2>&1 &
        ;;
    uv)
        task="$(task_of "${bare}_model")" || exit 1
        tripo mesh uv "$task" --name "player_${bare}_uv" -o "${bare}_uv" --no-open --yes --json > "${bare}_uv.log" 2>&1 &
        ;;
    rig)
        task="$(task_of "${bare}_uv")" || exit 1
        tripo anim rig "$task" --model v3.0 --rig-type biped --spec actorcore --out-format fbx --name "player_${bare}_rig" -o "${bare}_rig" --no-open --yes --json > "${bare}_rig.log" 2>&1 &
        ;;
    *)
        echo "usage: make_bare.sh concept|model|uv|rig|enter <id> [<id> ...]"
        exit 2
        ;;
    esac
done
wait
for id in "$@"; do
    log="${id}_bare_${step}.log"
    echo "== ${id}_bare $(grep -o '"status":"[a-z]*"\|"credits_consumed":[0-9]*\|"model_file":"[^"]*"\|"error":"[^"]*"\|"message":"[^"]*"' "$log" | tr '\n' ' ')"
done
