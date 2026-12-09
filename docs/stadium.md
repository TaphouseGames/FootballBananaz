# The stadium

The bowl round the field: wall, tiered stands with aisles and tunnel mouths, about 6,750 fans at 0.7 of the players' size, ad boards, two jumbotrons, four light towers and a hot dog stand. It stands right on the field, as in an arena: the wall is `Tuning.wall_gap` (0.7 yards) past the sidelines and the end lines, on all four sides. It is scenery, except for the wall, which is solid and part of the game (see The wall), and the stands, which a ball that clears the wall lands on (`Stadium.surface_height()`). The teams' mascots are not part of it any more: they stand on the field with their teams (see Mascots).

## How it is put together

- `scripts/stadium.gd` (`Stadium`) builds everything in code when `Field.setup()` runs, from the field's size in `Tuning` (100 yards by 53.33, the NFL's 160 feet, with 10-yard end zones), so a change to `field_width` or `field_length` moves the wall, the stands and the props with it. The plays do not follow by themselves: `tools/stretch_plays.py` rewrites their lateral spacing for a new width. It is the `Stadium` node in `scenes/field.tscn`, so the match and the main menu both get it.
- The outline is a rectangle with tight corners: eight "runs" (four straights, four quarter circles of `CORNER_RADIUS`, 1.5 yards; any rounder and the wall would cut across the corners of the end zones). Every row is that outline pushed `ROW_DEPTH` (1.05) further out and `ROW_RISE` (0.525) higher. The sizes are the constants at the top of the script (`ROW_DEPTH`, `SEAT_PITCH`, ...) and `Tuning.wall_gap`.
- Everything built in code (wall, rows, steps, rails, seats, ad boards) is drawn with one shader, `assets/stadium/stands.gdshader`. A surface's colour is its vertex colour and the alpha says what it is made of (`Stadium.Finish`: concrete, padding, metal, plastic, a lit board, which nothing uses any more); the shader adds the blotches and joints of concrete, the seams of the wall's padding, the gloss of metal and plastic, the glow of a board, and darkens the foot of a wall and the back of a floor (`UV2.x`, set by `_strip()`). The helpers are `_strip()` (a face along a run), `_slab()` (a bar along a run), `_tube()` and `_rail()` (rails), `_box()` and `_quad()`.
- The wall has a padded face in panels, a kick plate, a cap and a rail; every ad board a frame; every aisle a painted edge on its steps and a handrail in flights; the walkway a rail in front and, on the back wall, a band in the colour of that part's fans and a pilaster behind each aisle. The sizes are the `RAIL_*`, `CAP_OVERHANG`, `KICK_HEIGHT` and `BOARD_FRAME*` constants.
- Every place a fan can sit has a seat: a moulded shell on a leg (`Stadium._seat_mesh()`, about 70 triangles), drawn as a `MultiMesh` for each piece of the stands under `Seats`, in the colour of that part of the crowd; beyond `crowd_lod_far` a piece shows two plain boxes a seat instead. The seats and the fans take their places from the same list (`_seat_spots()`), so they cannot come apart; the sizes are the `SEAT_*` constants, set to fit the sitting pose `tools/prep_crowd.py` bakes. Empty seats show where `crowd_density` leaves one free.
- The fans are 0.7 of the players' size (`FAN_SCALE`): at the players' size they looked like giants behind a player at the wall. The seats and rows are sized to fit them: 19 rows, about 7,900 seats, about 6,750 fans. Each is put together from a **head**, a **torso** (the outfit: jersey, hoodie, tank top) and **legs** out of a kit of parts, `assets/stadium/crowd_kit.glb`. `tools/prep_crowd.py` cuts the kit from whole Tripo characters, fits the parts to each other, and bakes them sitting, because a `MultiMesh` cannot have a skeleton. `Stadium._seat()` gives every seat a gender, a head, an outfit and legs at random; the three parts are `MultiMesh` instances with the same transform, so they move as one. The crowd is cut into 40 pieces (one per bay of a straight, three per corner). Each piece holds its fans three times, at three levels of detail, and shows the one that fits its distance from the camera: parts in full detail (about 1,000 triangles a fan) up to `crowd_lod_near` yards, plainer parts (about 360) up to `crowd_lod_far`, and one whole plain fan per gender (about 140) beyond. The levels blend over `LOD_BLEND` yards.
- All of them share `assets/stadium/crowd.gdshader`. It does the bobbing, cheering, sulking and the wave from a per-fan phase and speed, so the CPU only sets a few uniforms per frame and no two fans move in step. The arms swing up about the shoulders by how much each vertex belongs to an arm, which `prep_crowd.py` writes into the second UV set, along with which part a vertex is on. Colour comes from two pictures the script makes: `crowd_atlas.png` (every source fan's texture, with cloth, hair and skin reduced to their shading) and `crowd_mask.png` (red: paint with the part's colour, green: paint with the skin tone). The shirt colour, skin tone, hair colour and trouser colour are per fan (`Stadium._fan()`); a shoe, an eye or the number on a jersey is not painted and keeps the texture's colour.
- The signs are separate flat boards (`assets/stadium/crowd_sign.gdshader`), one per fan with the arms up, 1.75 yards wide. `Stadium._pick_sign_holders()` settles who holds one for the whole bowl at once: `SIGN_SHARE` of the fans (0.7 %, about 47), none within `SIGN_SPACING_SEATS` (8) seats of another. Both shaders include `assets/stadium/crowd_motion.gdshaderinc`, so a board moves with the hands that hold it.
- Reactions come from the audio: `AudioDirector.crowd_react()` calls `Stadium.react(for_home, size)`. Anything that already makes the crowd cheer or groan moves the stands too. `Game._ready()` calls `stadium.watch(self)` so the stadium can read the score (jumbotrons), `audio.excitement` (livelier bobbing) and the state (a wave only starts between plays).

## The wall

The wall is 2.3 yards high (`WALL_HEIGHT`), a little taller than a player (1.95), and nothing goes through it. There is no out of bounds: the strip between the lines and the wall is live turf, and the play goes on until somebody is down, scores, or the ball lands.

- **Where it is.** `Stadium.wall_distance(tuning, x, z)` is the distance to its face (below 0 on the field) and `Stadium.wall_normal(tuning, x, z)` the way it faces, round the corners too. Both are static and go by the `Tuning` alone, so the wall is there for the players even with `stadium_enabled` off. `Stadium.keep_inside()` brings a spot back inside it.
- **Players on their feet** are stopped `wall_standoff` (0.4 yards) short of it and slide along it, like a skater on the boards (`Player.keep_on_field()`, `Player._meet_wall()`). A carrier is not down for touching it.
- **No part of a player is in the wall.** It is not only his middle that is held back: after he is posed each tick, `Player._clear_wall()` measures how far his body reaches toward the wall (every bone below the top of it, plus `LIMB_THICKNESS`) and moves him out by whatever is in it. So one lying with his head to the wall is about a yard off it, a diver meets it with his hands, and one tipping off it after being flattened keeps his feet at the foot of it. `Player._wall_room()` is the room his middle needs.
- **Players thrown at it** are flattened against it. Anyone who goes into it in a dive or while knocked down (a tackle, a shove, a dive hit) at `wall_splat_speed` (4 yd/s straight at it) or more, with his middle within `wall_splat_range` (1.2 yards) of it as he meets it, sticks to it, arms and legs out and pressed thin, for `wall_splat_stick_time` (0.8 s), then tips off it like a board, lands on the turf and lies there dazed, stars round his head, for `wall_splat_daze_time` (2.6 s). He gets up injured, exactly as after a jump dive: his ratings are halved for the rest of the play and the one after it (`injury_rating_scale`, `injury_plays`) (`Player.splat()`, `PlayerFall.Kind.SPLAT`; the look is the `SPLAT_*` constants in `scripts/player_fall.gd`). Slower than that, or further off (stretched out in a dive or a slide, so that only his hands or his head reach it), he just comes back off it a little (`wall_bounce`). A carrier's own dive into the wall is down where he hits it. Mascots are players, so it happens to them as well. The stat is `wall_splats`.
- **The ball** comes back off it (`Ball._off_wall()`): what was going into the wall returns at `Ball.WALL_BOUNCE` (0.4) of it and the rest carries on along the wall. A pass that meets its face is live like a tipped one, for either team, until it touches the turf (`PlayController._pass_off_wall()`, stat `wall_passes`). A ball that goes over the wall is gone: a pass into the stands is incomplete, which is what the throw-away does (it is aimed at the seats), and a fumble into the stands is dead where it left, with the team that had it (`Result.OUT_OF_PLAY`, stat `fumbles_out_of_play`).
- **Nothing marks the edge on the turf.** There are no sidelines, end lines or pylons: the mown grass, the yard lines and the end zone colour run on to the foot of the wall (`margin` in `assets/field/turf.gdshader`, set by `Field.setup()`). The turf shader also paints the hash marks (the inner rows `hash_offset`, 3.08 yards, either side of the middle, as in the NFL) and the yard numbers (`number_inset`, 11 yards, in from each side; each row's feet toward its own side, with an arrow to the nearer goal line), the teams' names across their end zones and the two mascots either side of the 50, facing each other (see Mascots). The numerals and the names are drawn once with a real typeface (`Field._bake_paint()`, `NUMBER_FONTS` and `NAME_FONTS`: a viewport that is thrown away) into one picture the shader paints into the grass; each numeral is stretched to fill its cell, so it is exactly `digit_half` in size whatever the typeface. For the first frames, and headless, the shader's own plain numerals and two flat labels stand in.
- **Round the bowl** the same shader paints a paved walk (`plaza_width`) and a car park with cars in most bays (`parking_width`), starting `bowl_reach` yards out from the lines, which `Field.setup()` works out from the rows.
- The CPU still steers by the lines (`half_width()` less a yard or two in `scripts/player_brain.gd`), which keeps runners and routes off the wall. It does not yet use the wall on purpose.

## Changing things

| What | Where |
| --- | --- |
| Team colours | Nothing to set. Fans, seats and props take `team_color` from the two teams, so they follow the team select. |
| Crowd density | `crowd_density` in the Stadium group of `resources/tuning.tres` (0..1 of about 7,900 seats). |
| A different crowd | `crowd_seed`: who sits where and what they look like. The same number gives the same crowd. |
| One head, outfit or pair of legs for everybody | `crowd_head`, `crowd_torso` and `crowd_legs`: the id of a fan in `tools/crowd_parts.json` (`m5`, `m8`, `m11`: the heads; `m6`, `m9`, `m10`: the outfits; `m7`: the legs). Empty, as they are now, for one at random out of the kit: with three heads and three outfits in it, the crowd is split evenly between them. A fan keeps its head and its outfit at every level of detail: the plainest level is drawn in parts too (the kit's one whole fan at that level, with the parts named by `far_head`, `far_torso` and `far_legs`, is only for the viewer and the gallery). |
| Rows | `stadium_rows`. Past about 26 the stand reaches the game camera. |
| Size of the fans and room each one gets | `FAN_SCALE` (0.875: the players are 1.25, the scale in `player.tscn`), `SEAT_PITCH`, `ROW_DEPTH`, `ROW_RISE` and the `SEAT_*` sizes in `scripts/stadium.gd`. They go together: for fans of another size, multiply all of them by the same number, and `stadium_rows`, `BAY_SEATS` and `TUNNEL_ROWS` by one over it, so the bowl stays the size it is. `crowd_lod_near` and `crowd_lod_far` go with the size too. |
| Who sits where | `crowd_home_share` (the -Z stand and the home end), `crowd_away_share` (the +Z stand and the other end), `crowd_neutral_share` (fans in no team's colour). Corners are half and half. `crowd_female_share` once the kit has women. |
| How dark the crowd is | `crowd_dim`, `crowd_saturation`; `self_lit` in the shader lifts the stand that faces away from the sun. |
| How round and how bright the fans look | In the shader: `wrap` (how far the sun reaches round a body), `rim` (glow along the outline), `brightness` (the unpainted parts), `light_skin` and `dark_skin` (the two ends of the skin tones). |
| Where the detail drops | `crowd_lod_near`, `crowd_lod_far` (yards from the camera to a piece of the stands). |
| Waves | `wave_min_gap`, `wave_max_gap`, `wave_lap_time`. |
| Everything off | `stadium_enabled`. |
| How the concrete, the padding and the boards look | The uniforms of `assets/stadium/stands.gdshader`: `corner_shade`, `pad_panel`, `joint`, `board_glow`. |
| The typeface of the yard numbers and the end zone names | `NUMBER_FONTS` and `NAME_FONTS` in `scripts/field.gd` (the first one installed is used); `NAME_DEPTH` for how big the names are. |
| What lies round the bowl | `plaza_width`, `parking_width`, `paving_color` and `asphalt_color` in `assets/field/turf.gdshader`. |
| Ad boards | `ADS` in `scripts/stadium.gd`: per sponsor its name, small print, the initials in its badge, colours, background (`AdArt.Style`), badge shape (`AdArt.Badge`) and what moves (`AdArt.Motion`). `AD_STAY` is how long a board shows one before the next rolls in. How bright they are: `day_light` and `night_light` in `assets/stadium/ad_board.gdshader`. |
| Signs in the crowd | `SIGN_TEXTS` in `scripts/stadium.gd` (16 of them, one per cell of `SIGN_GRID`); paper and ink colours in `SIGN_PAPER` and `SIGN_INK`. The lettering is sized to fit. How big a board is: `SIGN_WIDTH`. |
| Mix of fans | In `scripts/stadium.gd`: `SIGN_SHARE` (fans holding a sign), `SIGN_SPACING_SEATS` (seats between two signs at least), `HAIR_COLORS`, `PANTS_COLORS`, `TEAM_PANTS_SHARE`, and the ranges for height and width in `_fan()`. |

## The ad boards

The boards on the wall are screens. Their frames are part of the stands' mesh; the screens are one mesh of their own (`Boards/Screens`) with `assets/stadium/ad_board.gdshader`.

- Every advertisement is drawn once, when the stadium is built, by `scripts/look/ad_art.gd` (`AdArt`: a background in the sponsor's colours, a badge with its initials, the name, the small print) into one picture, a cell each (`Stadium._bake_ads()`, a viewport that is thrown away, like the crowd's signs). The home team gets one of its own in its colour (`_home_ad()`). Headless, and for the first frames, the boards are dark.
- A board shows two advertisements in turn; the next rolls down over the last, one board after another along the wall. Which two, how each moves and where in the turn it starts are in the mesh (`_screen()`), so all boards are one draw call and nothing is set per frame.
- Each advertisement moves in one way (`AdArt.Motion`): a shine crossing it, the whole of it running sideways (the `TICKER` ones, drawn to meet themselves at the edge), a slow beat, or arrows running along its edges. Close to, a board shows its rows of lamps.
- After a touchdown all of them show TOUCHDOWN! running along the wall in the scorers' colour for as long as the jumbotrons flash (`FLASH_TIME`; the `takeover` uniforms, set in `_follow_score()`).
- They are lit from inside: brighter than their surroundings by day, and bright enough at night to bloom (see The look below).

## Where the objects are

All under `Field/Stadium/Props` at run time (the nodes are made in `Stadium._build_props()`, which is where to move them):

- `Jumbotrons/Jumbotron0` and `Jumbotron4`: behind the back wall at each end. The score is a `Label3D` on a quad just in front of the model's screen (`SCREEN_RECT` and `SCREEN_DEPTH`, which are the SCREEN line `tools/prep_prop.py` prints for the model). On the main menu `Stadium.show_title()` puts the game's title and subtitle on `Jumbotron0` in place of the score (`Title`, `Subtitle`), and stands it `MainMenu.JUMBOTRON_SCALE` times its size.
- `LightTowers/LightTower1, 3, 5, 7`: outside the four corners.
- `HotDogStand`: on the walkway at the top of the home stand (-Z), about 30 % of the way along.
- `BoothAnchor`: an empty marker at the top of the home stand at midfield.
- `PressBox`: on the walkway at the top of the home stand at midfield, `PRESS_BOX_BAYS` (2) bays wide, in a gap in the roof.
- `Tunnels/Tunnel<run>_<n>`: a mouth on each of the 10 tunnels, let into rows `TUNNEL_ROWS`, its roof level with the row behind it.
- `Facade/Facade<run>_<bay>`: the outside wall, one bay of it for each bay of a straight and `CORNER_BAYS` (4) round each corner, `FACADE_DEPTH` out from the back wall. The white banner of each bay is dyed the colour of the fans behind it (`assets/stadium/facade.gdshader`, an instance uniform).
- `Roof/Roof<run>_<bay>`: the roof over the walkway, laid out the same way, `ROOF_HEIGHT` high and `ROOF_DEPTH` deep. It reaches 0.4 yards over the top row and no further, so the game camera never has it in front of the field.

`Stadium._build_ring()` lays the facade and the roof out. On a straight a bay is the model stretched to the bay's width; round a corner it is a copy of the mesh bent about the corner's middle (`_bent()`, made once and turned to each of the four corners), so the bays meet without gaps. `Stadium._fitted()` stretches the tunnel's model to the block it stands for. A piece whose file is missing is left out, and a tunnel is then the plain block of `_tunnel()`.

## Assets and how to rebuild them

Blender is at `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`. From the project root:

```
blender -b --factory-startup --python tools/prep_crowd.py -- [preview=<dir>] [rig=<file.blend>]
blender -b --factory-startup --python tools/prep_prop.py -- assets/stadium/source/tripo/<prop>/tripo-out/<task>/model.glb assets/stadium/<prop>.glb tris=5000 yaw=-90
```

- `crowd_kit.glb`, `crowd_atlas.png` and `crowd_mask.png` are the crowd's parts; see "The crowd's parts" below. The kit's import has `generate_lods` off, since the levels are made by the script. (`fan.glb` and `tools/prep_fan.py` are the old single-model crowd and are no longer used.)
- The signs are not files. `Stadium._bake_signs()` writes the 16 texts into one picture at the start of a match (a viewport that is thrown away afterwards) and the crowd shader shows one cell on the front of each board. The picture is ready by the second frame of a match. Headless runs skip the bake.
- `hot_dog_stand.glb` is a Tripo model (prompt in its `task.json`), `jumbotron.glb` is one too (see The jumbotron below), and `light_tower.glb` is made from `TripoModels/industrial_floodlight_3d_model/industrial_floodlight_3d_model.fbx` (`tris=9000`, down from 27,000, and no `yaw`; the script reads FBX too). The hot dog stand is cut to 5,000 triangles and a 1024 px texture. `yaw=-90` because Tripo's models came out facing +X. `Stadium._prop()` scales each to the height it wants, and shows a plain box if a file is missing.
- The sky of a match is `assets/stadium/cartoon_sky.gdshader`, set on the environment in `scenes/main.tscn` and `scenes/main_menu.tscn`: its colours, how many clouds (`cloud_cover`), their size (`cloud_columns`) and drift (`cloud_speed`) are the shader's parameters. The clouds sit low, just over the stands, since that is all of the sky the intro's camera sees.
- `assets/stadium/source/` has a `.gdignore`, so Godot does not import the raw models.

## The modelled pieces

The tunnel mouth, the facade bay, the roof bay and the press box are Tripo models in the style of the light towers, made like the jumbotron (below): a concept picture from `light_tower_ref.png`, the model with `tripo-p2` and PBR, Smart UV, then `tools/prep_prop.py`. `tools/make_stadium_part.sh` holds the four prompts and runs the first three steps (5 credits for a concept, about 140 for a model; 580 for all four on 2026-11-18):

```
tools/make_stadium_part.sh concept <tunnel|facade_bay|roof_bay|press_box>
tools/make_stadium_part.sh model <piece> [faces]
blender -b --factory-startup --python tools/prep_prop.py -- assets/stadium/source/tripo/<piece>/uv/tripo-out/<task>/model.glb assets/stadium/<piece>.glb tris=<n> yaw=-90 texture=1024 clean=1 level=1 preview=<dir>
```

`tris` was 6000 for the tunnel, 4000 for the facade bay, 5000 for the roof bay and 12000 for the press box. Look at the concept before paying for the model, and at the previews before importing. The game stretches each piece to the size it needs, so only its proportions matter: the facade bay came back as a square gatehouse and is squashed to `FACADE_DEPTH`.

## The jumbotron

A steel housing with a row of lamps on two lattice towers, in the style of the light towers: 17,862 triangles, the model's own normals, and 2048 px colour, normal and roughness/metal maps. It is seen close on the main menu and in the intro, so it is not thinned. From `assets/stadium/source/tripo/jumbotron` (145 credits in all: 5, 120 and 20):

```
tripo generate image-to-image ./light_tower_ref.png --prompt "<in v3_concept's task.json>" -o v3_concept
tripo make ./v3_concept/tripo-out/<task>/generated_image.png --model tripo-p2 -p face_limit=20000 -p pbr=true -p texture_quality=detailed -o v3
tripo mesh uv <the model's task id> -o v3_uv
```

`light_tower_ref.png` is a render of `light_tower.glb`, so the concept picture takes its style from the towers. P2 is Tripo's Smart Mesh, `mesh uv` its Smart UV. Then, from the project root:

```
blender -b --factory-startup --python tools/prep_prop.py -- assets/stadium/source/tripo/jumbotron/v3_uv/tripo-out/<task>/model.glb assets/stadium/jumbotron.glb tris=20000 yaw=-90 texture=2048 clean=1 level=1 screen=1 preview=<dir>
```

- `clean=1` drops faces without area, loose points and specks, and keeps the model's own normals (its hard edges) when it is not thinned. Tripo builds such a model from over a hundred separate pieces (every bolt and lamp is one), so small pieces are kept.
- `level=1` turns the model so its front faces exactly forward, stands it upright and makes its underside flat.
- `screen=1` finds the screen (the largest flat dark area facing forward), makes it one plane and prints `SCREEN middle <x> <y> size <w> <h> depth <d>`. Those five numbers go into `SCREEN_RECT` and `SCREEN_DEPTH` in `scripts/stadium.gd`: the housing's rim, the lamps and the base stand further forward than the screen, so the picture is put on the screen's own plane.

`v2` and `v2_concept` there are an earlier blue and yellow design that is not used.

## The crowd's parts

The kit is cut from whole characters, not modelled part by part: Tripo is good at a whole figure and poor at a loose torso, and parts cut from figures of the same build fit each other. `tools/crowd_parts.json` lists the source fans (prompt, model, which of its parts are used); `tools/prep_crowd.py` rebuilds the whole kit from it in about a minute.

What the script does with each fan: finds its joints from its shape, bends it onto one skeleton per gender (the average of that gender's fans, arms straight out), cuts it at the neck and the waist, brings the cut edges to one size for the gender, closes them, thins each part to its budget (`budgets` in the JSON) and seats it. A collar or a hood stays with the outfit, not the head. The skeleton is only used here: in the game the shader moves the fans. `rig=<file.blend>` also saves the full-detail parts standing in the T-pose with that skeleton and their weights, for anything that needs real bones.

To add a head or an outfit:

1. Add a fan to `tools/crowd_parts.json`: copy one, change `who` (the template's `{who}`), and list in `use` which of its parts go into the kit. Ask for plain light grey for whatever should take the team's colour, hair clearly darker or lighter than the skin, bare hands, and trousers or shorts (not a skirt).
2. Make a concept picture in the mascots' style, then the model (5 + about 110 credits):
   ```
   tripo generate image-to-image ./assets/stadium/source/tripo/mascot/tripo-out/mascot-07cf547b/generated_image.jpeg --prompt "A new character: a human sports fan, <who>. Full body, front view, standing upright in a T-pose with arms straight out to the sides and legs slightly apart, smooth skin. Chunky stylized cartoon character with simple shapes, a big head and big sneakers, in exactly the smooth vinyl toy 3D art style and lighting of image[1]. Single isolated figure on a plain grey background." -p template=t_pose -o assets/stadium/source/tripo/fans/<id>_concept
   tripo make ./<the concept's generated_image.png> --model tripo-p2 -p pbr=false -p face_limit=30000 -o assets/stadium/source/tripo/fans/<id>
   ```
   Look at the concept before paying for the model. If the model comes back grey, texture it from the concept (`tripo model texture <task id> -p pbr=false -p 'texture_prompt={"image":"./<concept>"}'`, 10 credits) and then run `tripo mesh uv <that task id>` (20 credits), or its face will not survive the thinning.
3. Put the path of `model.glb` into the fan's `source` and run `prep_crowd.py` with `preview=<dir>`. Look at `<id>_joints_front.png` (the skeleton it found; override a joint under `joints`), `<id>_mask.png` (red: painted with the part's colour, green: skin; override a sampled colour under `keys`) and `kit_<gender>_near_front.png`.
4. `godot --headless --path . --import`, then the crowd gallery (under Checks) for every head on every outfit with the real shader.

Nothing in the game needs changing: `Stadium` reads what is in the kit.

The kit is now made of parts that came by themselves, each a fan with `only` (the whole characters it was first cut from, `m1` to `m4`, are gone; the skeleton they gave is kept as the gender's `skeleton` in `crowd_parts.json`, and a run with whole fans prints a new one after SKELETON):

- `"only": "head"`: a head with its neck (`TripoModels/crowd_head_m5_brown_beard`, fan `m5`). It is not cut, only put on the gender's neck: `neck` says how far up the model its neck line is, `size` and `shift` adjust it. With `"keys": {"skin": null, "hair": null}` it keeps the colours of its own texture, so every fan has the same face whatever the skin tone of the arms; without that it is repainted like the others, which needs clean, flat-coloured skin and hair to look right.
- `"only": "torso"`: a torso with its arms, open at the neck and at the waist (`TripoModels/crowd_torso_m6_grey_vneck`, fan `m6`). Its collar goes to the gender's neck and its hem to the waist, its arms are found and bent like a whole fan's, and its shirt and skin are repainted as usual, unless `keys` says otherwise: `m6` has `"keys": {"shirt": null, "skin": null}` and keeps the colours of its own texture, so its shirt is the same grey on both teams. To repaint a torso like it, with short sleeves on arms whose skin is near the shirt's colour, give it `"options": {"bare": "elbow"}`.

- `"only": "legs"`: trousers and shoes, open at the waist (`TripoModels/crowd_legs_m7_jeans_sneakers`, fan `m7`). They stand on the ground with the waistband at the gender's waist, and the legs are found and bent like a whole fan's. `m7` keeps its own colours too (`"keys": {"pants": null, "skin": null}`).

`tools/crowd_viewer.tscn` (F6) opens on the head, the outfit and the legs the whole crowd has; B comes back to them.

## Mascots

Every team has a fruit mascot: `assets/stadium/mascot_<team>.glb`, where `<team>` is the team's short name in lower case (`mascot_peachez.glb`). A team without a file gets the banana. All six in one picture: `docs/images/mascot_lineup.png`.

- **Same build for all.** A fruit body with the face on it, thin black arms and legs, white gloves, sneakers, arms raised. 5,000 triangles or fewer, one 1024 px texture, one unit tall, feet on the origin, facing +Z.
- **Same skeleton.** `Root`, `Body`, and `UpperArm`, `Forearm`, `Hand`, `Thigh`, `Shin`, `Foot` with `.L` and `.R`. The legs hang from `Root`, so the feet stay put when the body sways.
- **Same clips.** `idle`, `cheer`, `sulk`, `wave`, `run`, `point`, `flex`, `faint`, 30 frames a second. `Mascot._update_visual()` picks one: `faint` while it is knocked down, `run` while it is moving, a clip it has been asked to act out, `cheer` or `sulk` after a touchdown, else `idle`.
- **Size.** `MASCOT_HEIGHT` (2.8 yards, the banana), but no wider than `MASCOT_WIDTH` (2 yards), so the round ones stand about 2 yards tall.

### After a touchdown

There is no room between the lines and the wall, so the mascots are not on the field during a play: each team's `Mascot` (`scripts/mascot.gd`, `scenes/mascot.tscn`, a `Player`) is hidden and is in neither `PlayController.players` nor `Team.players`. Only a touchdown brings one on, and only the scorer's.

- **It comes on out of sight.** `PlayController._invite_mascot()` puts the scoring team's mascot at `_mascot_entry_spot()`: from the scorer toward the camera, `MASCOT_ENTRY_MARGIN` (2 yards) past the first spot where neither its feet nor its head are in the picture, and inside the wall. That is about 15 yards from the scorer, so it runs in from the bottom of the screen in about two seconds.
- **It joins the huddle.** From then until the next line-up it is one of `Team.players` and of `PlayController.players`: it gets a place in the ring like any teammate, cheers, can be the victim of a cheap shot, and dives onto the heap with the rest when the person's player dives during the celebration (`PlayController.start_pile_on()`). It is `mascot_extra_radius` (0.4 yards) wider than a footballer. Knocked down, it plays `faint` (a model without that clip tips over on its back) and gets up again.
- **It leaves at the next line-up.** `_dismiss_mascot()` (from `_reset_play()`) takes it out of both lists and hides it. `Tuning.mascot_joins_party` turns the whole thing off.
- `Mascot.react(clip)` holds a clip (`point`, `flex`, `faint` or any other) for `ACT_TIME` seconds; `faint` is played once and held (`ONE_SHOT`), and a model without one of the three plays a stand-in (`STAND_INS`). The game no longer asks for these (nobody would see them); the gallery does.
- `tests/mascot_check.gd` checks that neither mascot is to be seen or on the field during a play, that one never has the ball, and the wall (players kept inside it, a ball landing on the stands).

### On the team select

`TeamSelect` stands each side's mascot on the top edge of its panel (`_build_mascot()`, `_show_mascot()`): the same model, drawn in a small world of its own (a `SubViewport` with a camera and a light) only while the screen is up. It cheers on the side the controller is under and idles on the other. Here a round mascot is not kept small as on the field: each is scaled to `MASCOT_TALL`, unless that makes it wider than `MASCOT_WIDE`. `tests/menu_check.gd` checks that each side shows its own team's.

### A new mascot

To add a mascot for a new team:

1. Add the team to `tools/mascots.json` with a prompt. Copy one of the others and change only the costume and its accessories.
2. `tools/make_mascot.sh <team>` generates the model with Tripo (about 110 credits). Put the path of its `model.glb` into the team's `source`.
3. `blender -b --factory-startup --python tools/prep_mascot.py -- <team> preview=<dir>` cleans it up, rigs it, writes the clips and exports the GLB. Look at the previews: `<team>_bones_front.png` shows the skeleton, the others a few poses.
4. `blender -b --factory-startup --python tools/mascot_lineup.py -- docs/images/mascot_lineup.png [clip=sulk]` renders all of them side by side.

`prep_mascot.py` finds the joints from the separate pieces Tripo builds these figures from (body, gloves, shoes, tubes for the limbs). If a limb came out fused to its glove or shoe, it says so and that limb moves as one piece (the apple's arms). If a joint lands in the wrong place, set it by hand under `joints` in `mascots.json`. To change a clip, edit `CLIPS` in the script and run it again for every team.

### The pictures at midfield

`tools/mascot_decal.py` (Blender, run like `mascot_lineup.py`, with team keys or none for all) renders each mascot flat-lit on a clear background to `assets/field/mascot_<team>.png`, turned to look toward the right of the picture. `Field` gives the picture of the team on each half to the turf shader (`left_mascot`, `right_mascot`; the banana's if a team has none), which paints them `mascot_size` (8 yards) square either side of the 50, heads toward -z, the right-hand one mirrored. `stadium_gallery.gd -- only=field` shows them and the numbers.

## Checks

- `godot --headless --path . --script res://tests/stadium_check.gd` (real time, about 10 s): built, fans behind the wall, shares per side, the number of signs and the room between them, reactions, jumbotron, density, off switch.
- `godot --path . --resolution 1280x720 --script res://tests/stadium_gallery.gd -- out=<dir> [only=<text>]` (window): screenshots from the game camera, the intro's first and last shot, the wall along a sideline and at an end, each prop, both mascots stood by the sidelines (`only=mascot home=<team> away=<team>` picks the teams), what they act out and one knocked over, a cheer and a wave. `only=tunnel`, `roof`, `press_box` and `facade` show the modelled pieces. A run with `only=` takes its shots in the first frames, before the signs' and the field's lettering are drawn: blank signs and plain numerals there are not a fault.
- `godot --headless --fixed-fps 60 --path . --script res://tests/wall_probe.gd -- seconds=400` (about a minute): the CPU plays both teams and every bone of every player and mascot is looked at every frame; it fails if any is in the wall, and says in which state.
- `godot --headless --fixed-fps 60 --path . --script res://tests/wall_check.gd` (a few seconds): the wall as a solid thing. A player run at it stays up and slides along it, one shoved at it from close by is flattened, sticks and gets up, a carrier's dive into it is down (and not flattened when only his hands reach it), a loose ball and a pass come back off it (the pass still live), a carrier or a ball past the sideline is in play, and a ball in the stands is dead. The gallery's `only=wall` shots show the wall's height against a player and the squish from hit to getting up.
- `tests/celebration_check.gd` checks that the mascot of the scorer's team comes on outside the picture, reaches the huddle and is off the field again at the next line-up.
- `godot --path . --resolution 1400x1000 --script res://tests/crowd_gallery.gd -- out=<dir>` (window): every head on every outfit with the crowd's shader, from the front, behind, the side and in a cheer, each row close up, a fan with a sign and the plainest level.
- `godot --path . --resolution 1280x720 --script res://tests/stadium_perf.gd -- [stop=jumbotron]` (window): frame times with the stadium off and on; with `stop=jumbotron`, from one stop that looks straight at a jumbotron.

## Cost

Measured 2026-11-14 on an RTX 4070 Ti / i7-9700K, v-sync off, eight camera stops, 4x MSAA, stadium on, three runs each:

| | frame time (fps) | most triangles in a frame | most draw calls in a frame |
| --- | --- | --- | --- |
| One placeholder man, 1280x720 | 2.06 to 2.49 ms (401 to 485) | 2.1 to 2.2 million | 2,420 |
| One placeholder man, 1920x1080 | 1.95 to 2.27 ms (441 to 514) | 2.2 to 2.8 million | 2,420 |
| Kit of parts (men), 1280x720 | 1.85 to 2.11 ms (475 to 542) | 1.5 to 1.6 million | 2,468 |
| Kit of parts (men), 1920x1080 | 1.80 to 1.88 ms (532 to 557) | 1.4 to 1.6 million | 2,468 |

So the kit is a little faster than the one man it replaced: about a third fewer triangles for 48 more draw calls. Runs differ by up to 0.4 ms on the same build, so read the frame times as "no slower, probably 10 % faster". The women's parts will add draw calls (more meshes per piece of the stands) and no triangles. The game runs at about 500 fps on this machine and is not limited by the graphics card, so this says little about a weak GPU; there, lower `crowd_lod_near` and `crowd_lod_far` first, then `crowd_density`, then `anti_aliasing/quality/msaa_3d` in the project settings.

The jumbotron went from 5,000 to 17,862 triangles on 2026-11-17 (two of them, so about 26,000 more). Measured the same day, same machine, 1280x720, three runs each, old model and new:

| | old | new |
| --- | --- | --- |
| The eight game-camera stops, mean frame time | 4.31 to 4.53 ms | 4.13 to 4.37 ms |
| Looking straight at a jumbotron (`stop=jumbotron seconds=5`), mean | 3.34 to 3.39 ms | 3.34 to 3.65 ms |
| The same, median | 2.96 to 3.00 ms | 2.94 to 3.20 ms |
| The same, most triangles in a frame | 222,000 to 265,000 | 234,000 to 239,000 |

No difference outside the spread between runs. The game camera never has a jumbotron in view; the second stop is the worst case.

The moulded seats, the rails, the tunnel mouths, the facade, the roof and the press box were added on 2026-11-18. Same machine, the eight game-camera stops, a 3840x2160 window, two runs: mean 4.44 and 4.47 ms with the stadium on (3.46 and 3.52 ms with it off), at most 2.06 million triangles and 714 draw calls in a frame. That is inside the 4.13 to 4.53 ms measured the day before, so the pieces cost nothing that shows here.

## Open issues

- The game camera looks down at the field and never sees above the top rows, so the jumbotrons and light towers only show in the intro, on the menu (the far jumbotron with the title on it, between its two towers) and in shots from further out.
- When the ball carrier is deep in their own end zone, the stand behind fills the bottom third of the picture (the camera is over its rows). It does not cover the field.
- A ball in the stands lies on the row it landed on, among the fans; it does not bounce off them, and nobody throws it back.
- With no sideline to run out of, plays to the edge gain more than they did and the clock never stops for a carrier going out. Nothing has been retuned for that yet.
- Being flattened on the wall has no sound of its own: it plays the big hit lower.
- The kit has men only so far (3 heads, 3 outfits, 1 pair of legs, all in the colours of their own textures, so shirts do not show the teams' colours); the women are to come. Until then `crowd_female_share` does nothing.
- A fan with a sign always wears the first outfit (the jersey): only that one is made with the arms up, to save draw calls.
- Beyond `crowd_lod_far` every fan of a gender has the same shape (colours still differ), and at the middle level the faces are rough. Neither shows from the game camera; they do in a close shot of a far stand.
- A head keeps its own size, and the first fan's is big: on the lean hoodie it looks a little heavy.
- Hands are thinned to a few triangles and the fingers come out as points when seen close.
- A source model whose texture is in many small islands (the re-textured hoodie fan was) loses its face when thinned; `tripo mesh uv` on it fixes that.
- The hot dog stand stands between two posts of the roof and touches one of them.
- The cars round the bowl are flat paint; from the intro's height they read as cars, from the ground outside they would not.
- The roof's bays do not join into one sheet: a thin gap shows between two of them from below.
- No props besides the signs yet (foam finger, hat, hot dog).
- The fans sit with their legs bent even when they are up in a cheer; only the arms and the height change.
- The lineup render's colours are flatter than the game's.

## The look, and what it costs

Since 2026-12-08 the match has a warm sun, a colour grade, glow, ambient occlusion, a graphics setting (OPTIONS on the main menu: LOW, MEDIUM, HIGH; `scripts/settings.gd`) and a time of day (see The time of day below). What a setting means:

| | LOW | MEDIUM | HIGH (the default) |
| --- | --- | --- | --- |
| MSAA | 2x | 4x | 4x |
| Ambient occlusion | off | half size, low quality | full size, medium quality |
| Sun's shadow map | 2048, hardly softened | 4096, softened a little | 4096, softened well |

Glow and the colour grade are on at every setting.

### The time of day

A match is played at an hour of the day (`Game.conditions`, a `Conditions` from `scripts/conditions.gd`), and the hour moves on while it is played (`Tuning.day_hours_per_minute`, 0.1: two hours of the sun's way in a match of twenty minutes; not while the match is paused).

- An exhibition match rolls an hour from 7 to 23. A game of the season always gets the same one, worked out from its round and its two teams (`Conditions.for_fixture`); the final is at 21. The menu does the rolling: a match that is given nothing (`Game.start_conditions` empty: a check, a gallery) is at 13 with the clock stopped.
- `scripts/look/match_look.gd` (`MatchLook`) holds the look of six moments, dawn (6:30), morning (9), noon (13), afternoon (16:30), dusk (19:30) and night (22): the sun's strength, height and side, the ambient light, glow, the kits' edge light, the grade, and the colours of the sun, the air and the sky. An hour between two moments gets the look between theirs (`MatchLook.blend`); after the night comes the dawn, over midnight, but the night stays as it is until 5:30. The numbers are in `assets/look/match_look.cfg`, a section a moment; the colours are constants in the script.
- The shaders read the global `night`, now anything from 0 to 1 (`Conditions.night_amount()`: it rises from 19 to 20:30 and falls from 5:30 to 7): crowd darker, boards and jumbotrons brighter, more light on the players' edges. With it the towers' halos fade in, the sky's own light gives way to the ambient colour (`ambient_light_sky_contribution`) and the stars come out. Past half way the fireworks are drawn additively.
- The match is lit again each time the clock has moved 0.005 hours (`Game.light()`), not every frame: a change to the sky has the engine work out its light anew.
- F4 in a debug build opens the dev panel (`scripts/dev/look_panel.gd`). LOOK: choose a moment (the clock goes there and stops) and move its sliders; SAVE writes the file. TIME: the clock, how fast it goes, FREEZE / RUN and RE-ROLL.

At halftime half an hour of the day goes by (`Tuning.halftime_day_hours`), over four seconds, so that the sun is seen to move.

### The weather

The same `Conditions` holds the weather: what falls (`kind`: clear, rain, hail, snow), how hard (`strength`, 0.3 to 1), what lies on the ground from what fell (`wetness`, `puddles`, `snow`, `hail_cover`, each 0 to 1), and the changes still to come (`changes`). The rules and their numbers are constants at the top of `scripts/conditions.gd`.

- The roll (`roll_weather`): half the matches start clear, 28 % in rain, 16 % in snow, 6 % in a squall of hail. The weather has up to 90 minutes behind it, which the ground shows; a clear start is always dry, and snow a match starts in has been falling for at least five minutes (`SNOW_START_AGE`), so some of it lies. About a third of matches see a change (hail always passes; 30 % of the others), 45 to 600 seconds in or, for a third of those, at halftime (`Conditions.halftime`). After a change another follows 15 % of the time: two in a match is rare, and there is no limit. A squall of hail lasts 50 to 90 seconds and gives way to what was there before. A game of the season gets the same weather every time.
- What falls comes in and goes over 20 seconds (`amount(kind)`), so two kinds cross. The ground takes it in real seconds: the hardest rain wets it through in a minute and floods it in ten more; snow covers it in fifteen; hail in under one, and melts in two. A clear sky dries a wet field in ten minutes, the puddles in twenty-five.
- The puddles are 14 places chosen from `seed` (`lay_puddles`), which show one after the other as the field floods. `puddle_shapes()` gives them to the turf, `puddle_at(position)` gives them to the game.
- The turf (`assets/field/turf.gdshader`) reads the globals `wetness`, `snow_cover`, `hail_cover` and `rain` (`MatchLook.set_shaders`; the menu sets them back to 0) and the list of puddles (`Field.set_puddles`): darker and shinier when wet, water with a muddy edge and the rain's rings, snow that comes in by patches and is kept swept off the lines, the numbers, the mascots and (thinly) the end zones, and hailstones.
- `MatchLook.apply` lays the weather over the hour's look by `Conditions.gloom()`: a weaker sun with fainter shadows, duller colours, thicker and greyer air, a grey sky full of cloud with no sun or stars in it. The numbers are `MatchLook.weather` (section `[weather]` of the same file). At night the light is the stadium's own and loses only 30 % as much (`NIGHT_DIM`), and snow on the ground makes the night lighter (`snow_glow`). On a clear day every value is what it was without weather.
- `scripts/look/weather_fx.gd` (`WeatherFx`) draws what falls: for each kind four emitters in a box of air 84 by 60 yards over the place the camera looks at (the whole field from the game's camera), lit one after the other as it falls harder, with hopping hailstones on the ground. Where the rain lands is drawn by the turf itself, as rings all over the ground. LOW has 600 drops at the hardest, MEDIUM 1300, HIGH 2200. An emitter that is not emitting is hidden: one that never has draws a white wall.
- `FieldFx` takes `Game.conditions`: dust thrown up is spray on a wet field and snow on a white one, and steps in snow are blue-grey.
- The match is lit again once the weather has moved a little (`Conditions.stale`, `Game.RELIGHT_STALE`).
- F4, WEATHER: the kind, its strength, the ground's four values and how wet the ball is (moving one holds the weather, RUN lets it go), CHANGE NOW, RE-ROLL, DRY, what is to come, and the sliders of `MatchLook.weather`.

Measured 2026-12-08, 1280x720 on LOW, an hour of the hardest weather (`weather=rain|hail|snow`): clear 5.24 ms, snow 5.53 ms, rain 5.54 ms; snow on HIGH 6.90 ms. Snow is 1.8 times the rain's count, and its flakes are born all through the box's height and live 3.5 seconds, so that a cut or a pan of the camera finds them at every height (born at the top, they took 6.7 seconds to come down, and working that out on a cut cost a frame of 50 ms).

### What the weather does to the game

The numbers are `WeatherFeel` (`scripts/weather_feel.gd`): its `DEFAULTS`, and over them whatever `assets/look/weather.cfg` has (written by SAVE on the F4 FEEL tab; there is no such file until then). `Conditions` makes factors of them and of its own state, and the game multiplies by those where it applies the comeback assist; on a clear, dry day every factor is exactly 1.

- **Slippery ground** (`slick()`): 1 under deep snow, 0.45 on a soaked field, 0.6 under hailstones. It takes up to 45 % off a runner's acceleration and stopping (`grip_feet()`, in `Player._move_normal`) and up to half off what slows a body on the turf (`grip_ground(position)`, `Player.slide_friction()`), so a dive or a knocked-down man slides twice as far on deep snow. A puddle's middle halves that friction again and takes 15 % off a runner's top speed; deep snow takes 6 % (`speed_factor`).
- **Slipping over** (`Player.slip()`): only while the ball is live, never on a tick a client predicts, and going faster than 70 % of a player's top speed (a man sent somewhere at a walk is not going fast), a spin or a juke ends on the turf 15 % of the time on the slickest ground, a hard cut (wanting to go more than 100 degrees off the way he is going) 4 %. He is down for 0.7 seconds and gets up; with the ball he is no more down for it than for a dive (only if touched there). Rumble `slip`, effect `slip`, stat `slips`. A wall kick never slips.
- **Hands**: `catch_factor()` multiplies every catch, tip, pick and scoop: the hardest rain takes 14 %, hail 30 %, snow 15 %, a soaked ball 12 %, together never more than 30 % (`catch_cap`). `fumble_factor()` multiplies fumbles, broken-up catches and risky pitches: a soaked ball +40 %, hail +50 %, snow +20 %. A wet ball's throw strays up to half a yard (`spray()`). Coverage is a little easier on the receiver in all weather than it was (`catch_base_chance` 0.97, `cover_penalty` 0.85, `catch_min_chance` 0.18).
- **The ball's wetness** (`ball_wet`) is its own value: it rises to what falls (rain and hail soak it in 30 seconds, snow only to 0.3), 0.5 more for landing in a puddle, and dries in a minute.
- **A loose ball** that comes down in a puddle keeps a fifth of its bounce and 40 % of its pace (`Ball._splash`, once a second at the most, signal `splashed`, rumble and effect `splash`) and rolls to a stop sooner there; in hail it bounces off at up to 1.8 times the angle.
- **Hail** takes up to 40 % off the stamina's refill (`refill_factor()`).
- **The CPU** works out a pile-on dive with `Player.slide_distance`, and calls more runs and short throws by `severity()` (`PlayCaller.WEATHER_MIX`, `cpu_run_shift`).
- F4, FEEL: a slider for each number, what they come to in the weather as it is, SAVE, RELOAD, DEFAULTS.

Whole CPU games, 2026-12-08, an hour of the hardest of each all game long (`tests/smoke_test.gd -- games=1 weather=snow`), touchdowns / completions of passes / fumbles / slips: clear 12, 35 of 68, 8, 0 and 6, 32 of 61, 13, 0; snow 5, 25 of 57, 12, 37 and 9, 31 of 59, 11, 34; rain 5, 22 of 61, 16, 11; hail (which never lasts a game) 4, 18 of 56, 20, 20. The first numbers tried (a slip at 25 % and 12 %, snow soaking the ball) gave a snow game of 2 touchdowns, 18 fumbles and 89 slips.

Check: `tests/weather_feel_check.gd` (headless, `--fixed-fps 60`).

### Showing and telling it

- **Lightning** (`Conditions.struck`, `Game.lightning(near)`): in rain from 0.6 up and in any hail, every 8 to 22 seconds in the hardest storm. The sky goes white (the `lightning` global in `cartoon_sky.gdshader`) and a light from above swells and fades over the stadium, once and without a flicker, also while the game is paused (`WeatherFx.flash_now`); the thunder comes 0.2 to 3.5 seconds later by how near it was (`thunder_1..3`, rumble `thunder`), and the booth may say a word. F4, WEATHER: LIGHTNING.
- **The weather turns** (`Conditions.turned`): "RAIN!", "SNOW!", "HAIL!" or "CLEARING UP!" stands under the score bug for three seconds (`HUD.show_weather_note`, its own label: no play's banner is touched), Jim calls it (`announcer_turn_<kind>`) and Tony has a thought (`color_turn_<kind>`).
- **Before the game** the intro card's last line is the hour and the weather (`IntroCard.conditions_line`: "7:30 PM  -  HEAVY SNOW"; `Conditions.describe()`), and in weather the booth opens with an exchange about it in place of their usual opening (`chat_sky_rain|snow|hail|wet_*`, `AudioDirector.sky_moment`).
- **The score bug** has the sky beside the half (`WeatherIcon`): sun, moon, or a cloud with rain, hail or snow under it.
- **Sound**: `rain_loop`, `hail_loop` and (for snow, and a little for hail) `wind_loop` by how hard it falls (`AudioDirector.weather_level`, `Tuning.audio_weather_level`); the crowd's murmur loses up to 30 % in the gloom (`audio_crowd_weather_cut`); a slip is a soft scuff (`slip`, at 0.6, and at 0.3 of that for anybody but the person's own player or the carrier: `AudioDirector.slipped`), and whoever slipped may say one of their own `ouch` lines about it, likelier the more they matter to the play (`slip_word_chance`: the carrier 0.75, a defender within 4.5 yards of the carrier 0.55, the person's own player 0.35, a blocker beside the carrier 0.3, anybody else 0.06); the booth has lines for a carrier's slip and for a ball in a puddle (`announcer_slip`, `color_slip`, `color_splash`).
- **The players** (`assets/player/stains.gdshaderinc`, globals `soak` and `frost` from `Conditions.soak()` and `frost()`): wet through, cloth goes dark and shiny in streaks and hardly flutters (`PlayerModel.SOAKED_FLUTTER_CUT`); in snow it lies in patches on whatever of a player faces the sky above the waist. In the cold (`Conditions.cold()`) every player's breath shows (`WeatherFx`, `FieldFx.breath`).
- **The crowd**: 16 % of the fans have an umbrella (`Stadium.umbrellas`, one MultiMesh), and they go up by how hard it rains or hails, half as many in snow (`set_umbrellas`).
- **Mist**: a soaked field under a sky that has cleared thickens the air a little (`MatchLook.weather["mist"]`).

- **Puddles mirror** (`PuddleMirror`, `scripts/look/puddle_mirror.gd`): while there are puddles a second camera, the game's own mirrored in the ground, draws the players, the stadium and the sky at half the screen's size, and the turf's shader lays that picture on the standing water (`mirror_tex`, read from the bottom up; `MIRROR_SHARE`, `MIRROR_LIGHT`), shaken by the rain's rings. A planar mirror, not ray tracing. The crowd and the players' name tags are left out of it (layers 2 and 3). Not on LOW quality nor with REFLECTIONS off on the options screen (`Settings.reflections`), where the water only takes the sky's light. Measured 2026-12-08 at 1080p on HIGH in the hardest rain: about 1 ms a frame (`tests/stadium_perf.gd -- weather=rain off=mirror` against a run without `off=`).
- **Puddles** (`FieldFx.water_at`): blood that lands in one runs into the water, a wider, paler cloud with no hard edge (`blood_splat.gdshader`, the custom's third number); a foot in one leaves a ripple and a little spray and no print (`footprint`); a slide through one throws a thin, tall wall of water up on either side of the player every 0.8 yards, as a truck does on a flooded road (streaks that rise about three yards from a line along the slide and lean out a little) (`slide_mark`, `_make_wave`), heard once a slide, felt by the one sliding (rumble `splash`) and breaking over whoever stands within 3.5 yards to the side (`Game._on_waved`, pop `doused`).
- **Mud** (`PlayerStains.mud`, set by `MatchLook`: the field's wetness where no snow lies): a fall or a slide on a soaked field leaves up to 3.2 times the soil on the kit and less green (`MUD_SOIL`, `MUD_GRASS_CUT`). A slide through a puddle washes half the dirt off the one sliding (`rinse`, `Game.WAVE_RINSE`) and leaves specks and runs of muddy water on those it breaks over (`splash_mud`).
- Snow lies no further out than the upper arm (`stain_arm`): not on forearms and hands.
- When the rain stops over a soaked field the booth has its exchange about the wet field at the next huddle (`AudioDirector.sky_cleared`, `color_sky_wet`).
- A clear match always starts dry: puddles under a clear sky are only seen where the rain was seen to stop.

Online all of it follows the server: lightning, the note and every sound are sent as they happen (`NetEvents`: `Game.lightning`, `HUD.show_weather_note`, the audio's own starts); the looks come of the conditions each machine is sent.

Check: `tests/weather_show_check.gd` (headless, `--fixed-fps 60`).

### Online

The server rolls the hour and the weather once, when the match is called (`NetServer`, like an exhibition), and START carries them: the conditions' `seed` (the puddles' places) and `Conditions.net_pack()`, twelve numbers: the hour, the kind, its strength, the ground's four values, the ball's wetness and how much falls of each kind. The same twelve go with every state (`NetState`, the last of "the rest"). The other machines make theirs with `Conditions.from_net()`: clock stopped and weather held, moved only by `net_apply()`, which also says when the match is to be lit again. So the changes to come, the halftime's half hour and a squall of hail are the server's alone, and everybody sees them. The game there is as slippery and the ball as hard to hold as on the server, for the player a person runs ahead of it; nobody slips over there by their own dice (`Player._slips`): the server's slip is shown. The server must play by the same `WeatherFeel` numbers as the others, so `assets/look/weather.cfg` is in both exports' include filters (and FEEL on a client's F4 changes that machine only). The server draws nothing that falls (no `WeatherFx`). Protocol 11. `-- weather=rain|hail|snow` on a debug server (and on `tests/net_view_check.gd`, which then checks that this end shows it) plays in an hour of the hardest of it.

Pictures: `godot --path . --script res://tests/weather_gallery.gd -- out=<dir> [times=13,21] [quality=<level>] [only=<text>]` (window): every weather, fresh and an hour old, from the game's camera, from high up and from low down.

Measured 2026-12-08 on the RTX 4070 Ti, `tests/stadium_perf.gd -- stadium=on size=<WxH> quality=<level> [time=<hour>] [night]`, mean frame time (median), one run each (runs differ by up to 0.4 ms):

| | before | LOW | MEDIUM | HIGH |
| --- | --- | --- | --- | --- |
| 1280x720, day | 5.1 ms (3.3) | 5.04 ms | 5.14 ms | 5.12 ms |
| 1920x1080, day | | 5.07 ms (3.31) | 5.22 ms (3.40) | |
| 3840x2160, day | 6.1 ms (4.15) | 6.19 ms (4.24) | 8.62 ms (6.57) | 9.44 ms (7.46) |
| 3840x2160, night | | 6.27 ms (4.15) | 8.39 ms (6.43) | 9.40 ms (7.25) |

The ad screens came after these runs and changed nothing (4K by day with them: LOW 6.22 ms, HIGH 9.48 ms). So nothing is lost up to 1080p, and night costs the same as day. At 4K, MEDIUM costs about 2.5 ms and HIGH about 3.3 ms, nearly all of it ambient occlusion: with it on, the renderer draws every object's normals once more, under MSAA, before the picture itself. Glow is about 0.5 ms at 4K; the grade, the softer shadows and the blended shadow splits cost nothing that can be measured. `off=ssao,glow,grade,blend,soft` on the benchmark's command line switches each off to see.

Pictures: `godot --path . --script res://tests/light_gallery.gd -- out=<dir> [quality=<level>] [time=<hour>] [night] [only=<text>] [home=<team>] [away=<team>]` (window): the game camera's views, a close-up, a pass, the red zone, the ad boards and a touchdown's fireworks.
