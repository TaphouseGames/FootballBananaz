---
name: dress-players
description: Use when a player or a whole team that already exists as painted-kit characters should wear the uniform as real cloth garments instead (body made again without a kit, jersey and pants fitted over it). Takes a player id or a team name. Triggers - "do the cloth uniform for the Peachez", "dress the Grapes like the Bananaz", "/dress-players coconuts", "/dress-players pops_blossom", "redo Tiny Bunch's fit", "the sleeves on X are torn", "no more mask painting for team Y".
---

# Dress players in the cloth uniform

A player made by `make-team-players` is one mesh that came wearing a grey kit, tinted through
a mask that mostly needed painting by hand. This makes the same person again **without** the
kit (`<id>_bare`) and puts one shared uniform on as garments of their own: a jersey and
pants, drawn in close to the body. The home kit is a white jersey over pants in the
team's colour, the away kit a jersey in the team's colour over white pants. No socks (`SOCKS = False` in `tools/fit_uniform.py`:
they never sat right over boots and high shoes), so shins are bare. No mask, no painting. The Bananaz are the reference: all eight are done this way.

**Argument:** a player id from `tools/players.json` (`tiny_bunch`), or a team: a file name in
`resources/rosters/` without `.tres` (`peachez`), whose players are its `person = "..."`
lines. Skip any whose `person` already ends in `_bare`: they are dressed. If all are (or the call is to redo a fit), nothing is made again: take the id without `_bare` and go to step 5 for a refit, then steps 7 on. No argument: ask which.

## Before spending

About **105 Tripo credits a player** (edit 5, model 55, UV 20, rig 25): 840 for a team of
eight. Run the balance check, tell the user the cost and what is left, and stop if it does
not cover the job. Every `make_bare.sh` step costs again when rerun: never rerun one that
printed `"status":"success"`.

From WSL, `tripo` and `python` run through Git Bash, Blender and Godot by full path:

```bash
B="/mnt/c/Program Files/Git/bin/bash.exe"
BL="/mnt/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
G=/mnt/c/Users/Andre/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe
cmd.exe /c "set TRIPO_CLIENT_APP=claude&& tripo balance"
```

## Steps

Give `make_bare.sh` **at most three ids a call** (Tripo refuses more at once), and wait for
each call. `<id>` is always the painted player's id, never `<id>_bare`.

1. **Concept** (5 each): `"$B" tools/make_bare.sh concept <id> <id> <id>`. It edits the
   concept picture the player's model was made from (a player often has rejected takes
   beside it; `make_bare.sh which <id>` says which it takes, free): a man into plain
   briefs, anybody else (by `character.gender`) into a sleeveless undershirt and shorts.
2. **Look at every picture** before step 3: the newest
   `assets/player/source/tripo/<id>_bare_concept/tripo-out/*/generated_image.png`, **beside
   the painted player** (`<id>_model/tripo-out/*/preview.png`). Each must show: the same
   face, hair and build as that model; the same shoes; arms out; bare arms and bare legs;
   no jersey, no socks (bare shins are what the game will show). A picture that fails is made again (step 1 for that id), not
   modelled: the 100 credits after it are the expensive part.
3. **Model, UV, rig**: `"$B" tools/make_bare.sh model ...`, then `uv ...`, then `rig ...`,
   each for all ids in threes. Each call ends with one `== <id>_bare ...` line a player:
   run a step again **only for the ids whose line is not `"status":"success"`** (on a
   concurrency refusal, after a minute).
4. **Enter** (free): `"$B" tools/make_bare.sh enter <id> ...` writes `<id>_bare` into
   `tools/players.json` (`kit: false`, `bare_of`, `source`).
5. **Clean and fit**, per player:
   ```bash
   "$BL" -b --factory-startup --python tools/prep_player.py -- only=<id>_bare
   "$BL" -b --factory-startup --python tools/fit_uniform.py -- only=<id>_bare "preview=$(wslpath -w <folder>)"
   ```
   `<folder>` here and in step 7 is any folder outside the project (the session's scratch
   folder works: Blender and Godot write to `\\wsl.localhost\...` paths). Read the `FIT`,
   `TURNED`, `HAIR`, `LOPSIDED`, `BASE`, `BONES`, `OPEN`, `PUSHED`, `HIDDEN` lines and **look at** `<id>_bare_fit_front.png`,
   `_back.png`, `_below.png` and `_chest.png` in the folder. See "Judging a fit".
6. **Into the game**: `python3 tools/bare_into_game.py <id> ...` adds each to `PEOPLE` in
   `scripts/look/player_parts.gd` and turns the roster to `<id>_bare`
   (`python3 tools/bare_into_game.py back <id>` turns it back). Then import:
   `"$G" --headless --path . --import`.
7. **See them in the game's own shader** (needs a window, so no `--headless`):
   ```bash
   "$G" --path . --script res://tests/model_gallery.gd -- "out=$(wslpath -w <folder>)" only=people team=<team>
   ```
   `team=` is the file name in `resources/teams`, the same as the roster's. Read
   `people_<team>.png` cut into close-ups (with Blender's Python: bpy and numpy; WSL has no
   PIL): the sheet is 11440 px wide and details vanish at full size. Check every player front, quarter and back, home and away.
8. **Play one game** for script errors:
   `"$G" --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd -- games=1`
   and grep the output for `SCRIPT ERROR`.
9. Report with the pictures and what is still wrong. Commit only when asked.

## Judging a fit

| What you see | What it is | What to do |
|---|---|---|
| Jersey and pants torn all over, skin through them in blocks, no sleeves | the body came with its faces inside out, so outside it counted as inside | the fit turns them (`TURNED <id>: n of m faces`); if most of a garment is still `PUSHED ... in the body`, look at the body's faces first, not at the sizes |
| Sleeve torn, a wing or a trumpet | sleeve rebuilt round the wrong line or width | read `FIT sleeve`: `from`/`to` must match left and right, the cuff a little wider than the arm. Fix `fit_jersey`, not the mesh |
| No sleeve on a thick arm | sleeve ends inside the shoulder | `SLEEVE_BY_GIRTH`, `SLEEVE_LENGTH` |
| Grey base layer at the small of the back when bent over | body kept near the jersey hem or waistband | `hide_skin` skips those two edges; check with `tests/cloth_gallery.gd` |
| Grey spots on the pants | the grey base layer coming through | `hide_skin` takes the body under the pants out down to `SEAT_ABOVE_HEM`; check `HIDDEN` |
| Pants show the shape of the briefs, or are ragged | cloth pushed over every bump | `PANTS_SMOOTH`, `MARGIN_PANTS` |
| Skin through the leg ends of the pants | smoothing drew them into the thigh | the last `push_out` in `push_all` (leg ends only) |
| `OPEN ... left closed` / `does not go through` | a garment end kept its lid | look at that end in the pictures: a closed cuff or leg end is a flat cap |
| Cloth hangs like a tube, baggy on a big body | not drawn in enough | `SNUG_JERSEY`, `SNUG_PANTS`, `SLACK` (less is tighter); `DRAW_MOST` caps it |
| Pants torn or crushed on thin legs under a belly | drawn in too far, or cut for the belly | `DRAW_MOST`; `FIT pants` depth should follow the seat |
| Skin texture scrambled in the game after a body was made again | Godot kept the textures it took out of the old model | delete `assets/player/people/<id>_bare_*.jpg`, their `.import` and `<id>_bare.glb.import`, **refit the player** (Godot takes the textures out again only from a model that changed; without the refit the player has no model at all), then import |
| Body bends in the wrong places in motion (belly swings with an arm, chest follows the head), though it stands right | the rig Tripo made has its weights scrambled: `BONES jersey` lists forearms, head or thighs first and little or no `Spine`/`Waist` | no fit mends it: `make_bare.sh model`, `uv`, `rig` again for that id (about 100 credits), then enter, prep, fit |
| Jersey a wide box on a slight player with long hair | hair to the waist was measured as chest | the trunk is measured from spine, waist and hip bones only (`self.core` in `Body`); read `HAIR`: it should count the mane (`HAIR_FAR`, `HAIR_PALER`, `HAIR_MOST`) |
| `HAIR ... many of them on the arms: skin` on a player who does have long hair | the crown's colour is close to the skin's | `HAIR_ON_ARMS`; the `LOPSIDED` line may still catch it |
| A few small flecks on the seat of a heavy player | pant legs crossing, cloth coarser than the body | known, not solved: say so in the report |

Fix the script (`tools/fit_uniform.py`: the constants at its top say what each does) and
**refit every player already dressed**, the Bananaz included, since one script fits them
all: a fix for a heavy body must not spoil a thin one. `dry=1` fits without writing.

Never touch a `_mask.png` or `_mask_paint.png` for a `_bare` player, and leave the painted
`<id>` in `PEOPLE` and in `players.json`: `back` depends on it.

## What is where

| | |
|---|---|
| `tools/make_bare.sh` | the Tripo steps and the wording of the edit |
| `tools/prep_player.py` | cleans the rigged model; `kit: false` skips the kit search |
| `tools/fit_uniform.py` | fits the uniform, joins it to the body, writes `assets/player/people/<id>_bare.glb` |
| `assets/player/source/tripo/uniform_model/` | the one uniform every player wears |
| `assets/player/kit_cloth.gdshader` | team colours, weave, print; chosen by `"garments": true` in `PEOPLE` |
| `tools/bare_into_game.py` | `PEOPLE` entry and roster |

## Leaks in motion

Standing close-ups are not enough: a player can stand right and fall apart moving, and
the leak check counts only base layer, not a broken shape. After a fit, run (needs a window, about 3 minutes each):

```
"$G" --path . --resolution 700x700 --script res://tests/cloth_gallery.gd -- "out=$(wslpath -w <folder>)" team=<team> check=1
"$G" --path . --resolution 700x700 --script res://tests/cloth_gallery.gd -- "out=$(wslpath -w <folder>)" team=<team>
```

`<team>` is the file name in `resources/teams` (`berries`, not Berriez); a name that is
no team stops the run. The first shows the base layer in a colour nothing else has and searches every picture
for it: every player bent over before the snap, in the air, diving, on the ground,
cheering and sulking, and the scorer in every dance, front and back. It prints a `LEAK`
line per picture that shows some, saves only those, and exits 1 if there were any. Look
at each one it names; check that the scoreboard in it is the team you asked for. A
`NO MODEL <name>` line means that player's sway pictures were left out. The second saves all the pictures as the game shows them (3840x2160, about 5 MB each, 152 a team: tile what you need and delete the folder before the next team): tile
them and look for what the check cannot see (skin through cloth, a jersey off the pants,
cloth bunched up).

| Seen | Fix in `tools/fit_uniform.py` |
|------|------|
| `LEAK` up a pant leg or at the collar | `find_base_layer` did not take that colour for base layer: `BASE_COLOUR`, `BASE_NEAR` |
| Grey straps at the collar or grey at the knees in the game's own pictures | base layer outside the cloth, which cannot be taken out: `paint_base` paints it the skin's colour in the texture (`PAINTED <id>: n dots`); the base layer's colour comes from `seat_colour` (a ring round the hips), so check the printed `BASE` line is not near 0 apart |
| Cloth crumpled into shards in motion near braids or a ponytail | hair below the neck moved with an arm, and the cloth took its bones from the hair | `hang_hair` (`HUNG`) hangs it on the head and back; cloth under hair takes shape and bones from the cloth round it (`UNDER HAIR`) |
| Jersey bunched or its print distorted over a ponytail, braids or long hair | neither the `HAIR` line (by colour) nor the `LOPSIDED` line (hair on one side only, whatever its colour) counts it: `LOPSIDED`, `HAIR_COLOUR`, `HAIR_MOST` |
| A spot of skin or base layer standing out through the middle of a jersey | a bump of the body between the corners of a face of the cloth | `THROUGH` (skin this near cloth, away from its edges, is taken out) |
| Thigh cut off ragged inside a pant leg | `SKIN_UP_LEG` (skin kept up the leg), `LEG_WIDER` |
| Ragged hem, cuff or collar | `EDGE_SMOOTH` |

## Sway

Hems, cuffs and the ends of the pant legs move: they trail behind a runner, flutter with
speed and are thrown by a hit (`PlayerModel.sway`, `cloth_lag` in the shader). The fit
writes how free each bit of cloth is (`FREE_BAND`, `FREE_PANTS`). The gallery's
`6_sway_*` pictures show it at its furthest: if body shows there, lower `FREE_PANTS` or
`SWAY_MOST` in `scripts/look/player_model.gd`.

## Voices

A dressed player keeps the character's recorded lines and the announcer's name for them:
both go by `PlayerLook.character()`, which is the id without `_bare`. Run
`tests/player_lines_check.gd` after a team is switched over.
