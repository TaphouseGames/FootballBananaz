# Weather look (stage 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A match rolls its weather (clear, rain, hail, snow) with a history, the weather can change once mid-match, and all of it shows: sky, light, air, turf, puddles, falling rain, hail and snow. Nothing plays differently yet (stage 3).

**Architecture:** `Conditions` (stage 1) grows the weather state and its rules; it stays the one owner. `MatchLook.apply` lays a weather layer over the hour's look and hands the ground's state to the turf shader through global shader values and a puddle list. A new `WeatherFx` node drops the precipitation round the camera. The F4 panel gets a WEATHER tab.

**Tech Stack:** Godot 4.7.2, GDScript, spatial and sky shaders, `CPUParticles3D`.

**Spec:** `docs/superpowers/specs/2026-12-08-time-of-day-and-weather-design.md`

## Global Constraints

- About half of matches start clear; about one in three sees a change; a second change in one match is rare (each change is followed by another 15 % of the time), with no hard limit. A hail squall arriving and passing counts as one change. A change can wait for halftime; half an hour of the day goes by at halftime.
- Hail is short squalls only. No wind.
- A clear sky can follow rain: the field can start wet under a clear sky.
- Snow turns the field white; lines, numbers and end zones stay readable.
- A season fixture gets the same weather, history, change and puddles every time. The final stays at 21:00.
- Puddle places come from a seed (both online machines must agree in stage 4).
- A match nobody gave conditions (galleries, checks, online until stage 4) is 13:00, clear, dry, standing still: its pictures must not change.
- No feel: nothing in `play_controller.gd`, `player.gd`, `ball.gd` changes. No ball wetness, no lightning, no sound, no callout (stages 3 and 5).
- Particle counts scale with `Settings.quality`.
- Godot: `GODOT="/mnt/c/Users/Andre/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"`; check: `"$GODOT" --headless --fixed-fps 60 --path . --script res://tests/conditions_check.gd`, passing prints `conditions_check: PASSED`. A new `class_name` needs `"$GODOT" --headless --path . --import` first.
- Commit on `main` with `"/mnt/c/Program Files/Git/cmd/git.exe"`; do not push.

## Review Focus

- The graphics quality is changed in the options mid-match: the precipitation keeps falling, at the new count.
- The camera cuts far away (kickoff, replay, the second view): rain is round the new place at once, not left behind.
- A match is left in a storm and the main menu comes back: the menu is dry and bright.
- LOW quality in the heaviest snow: the frame rate holds (measure with `tests/stadium_perf.gd`).
- White field: the line of scrimmage, the first-down line, the ball's shadow and the cleat prints still read.

---

### Task 1: Conditions holds the weather

**Files:**
- Modify: `scripts/conditions.gd`
- Test: `tests/conditions_check.gd` (new `_check_weather()`, called from `_initialize`)

**Interfaces (produced):**

```gdscript
enum Kind { CLEAR, RAIN, HAIL, SNOW }
const KIND_NAMES: PackedStringArray = ["clear", "rain", "hail", "snow"]
const MAX_PUDDLES: int = 16

var kind: Kind                       # what falls now (or is coming in)
var strength: float                  # 0..1, how hard `kind` falls once it is in
var wetness: float                   # 0..1 the ground
var puddles: float                   # 0..1
var snow: float                      # 0..1
var hail_cover: float                # 0..1
var seed: int                        # where the puddles lie
var changes: Array[Array]            # still to come: [seconds from now on the match's clock, Kind, strength]
var elapsed: float                   # seconds stepped
var held: bool                       # the weather stands still (dev panel)
var stale: float                     # how far the look has moved since somebody zeroed it

func amount(of: Kind) -> float                       # 0..1 how hard `of` falls this moment
func gloom() -> float                                # 0..1 how overcast
func roll_weather(rng: RandomNumberGenerator) -> void
func set_weather(to: Kind, hard: float, minutes: float) -> Conditions   # now, in full, after `minutes` of it; no changes to come
func change_now() -> void                            # the next change at once (makes one up if none)
func lay_puddles(length: float, width: float, end_zone: float) -> void
func puddle_shapes() -> Array[Vector3]               # (x, z, radius now) of those showing, at most MAX_PUDDLES
func puddle_at(position: Vector3) -> float           # 0 outside, up to 1 at a puddle's middle
```

`roll(rng)` and `for_fixture` call `roll_weather` (the final too, after its fixed hour). `at()` stays clear, dry, no changes.

**Rules (all consts in `conditions.gd`; the roll happens before a `Tuning` exists):**
- Start: clear 50 %, rain 28 %, snow 16 %, hail 6 %. Strength 0.3 to 1.0. Age 0 to 90 minutes, filled by running the same settling rule the match runs (steps of 5 s).
- A clear start has a 30 % chance of rain or snow that ended 2 to 30 minutes ago (age it, then dry it that long).
- Change: hail at start always has its passing scheduled (20 to 70 s in, to clear or rain). Otherwise 30 % of matches get one, 45 to 600 s in: from clear to rain, snow or a hail squall (60/25/15); from rain to clear or a hail squall (70/30); from snow to clear. A squall is two entries: hail in, then 50 to 90 s later back to what it was.
- Each kind's amount drifts toward its target (the strength for `kind`, 0 for the others) by 1/20 a second, so a change comes in over about 20 s and two kinds cross.
- Settling a second, with `r`, `h`, `s` the amounts of rain, hail, snow:
  wetness `+= r/60 + h/90 + s/600`, and dries by `1/600` when nothing falls, never below `puddles * 0.5` nor (while snow lies) `0.25`;
  puddles `+= r/600 + h/900` once wetness is over 0.6, and dry by `1/1500` when no rain or hail falls;
  snow `+= s/900`, melts by `r/120`, and by `1/3000` under a clear sky;
  hail_cover `+= h/45`, melts by `1/120` always.
- `gloom()`: `smoothstep(0, 0.25, m) * (0.6 + 0.4 * m)` with `m` the greatest amount.
- Puddles: 14 discs from `seed`, radius 1.5 to 4 yards, middle anywhere on the field and its end zones, half a radius clear of the edge. Disc `i` shows once `puddles > 0.7 * i / 14` and reaches its radius 0.3 later.
- `stale` grows by the absolute change of every amount and ground value in `step`.

- [ ] **Step 1: Write the failing tests** in `_check_weather()`:
  - 4000 rolls (seed 7): clear starts are 45 to 55 %; rain, snow and hail each start at least once; matches with any change are 28 to 42 %; `changes.size() <= 2`, and where it is 2 the first is `HAIL`; a hail start has exactly one change; 5 to 45 % of clear starts have `wetness > 0.05`; every value is within 0..1.
  - `for_fixture(3, 1, 4)` twice: same `kind`, `strength`, `wetness`, `snow`, `seed`, `changes`. `for_fixture(Season.FINAL_ROUND, 0, 1).time == 21.0`.
  - `Conditions.at(13.0, true)`: `kind == CLEAR`, all ground values 0, `changes` empty, `gloom() == 0`.
  - `set_weather(RAIN, 1.0, 60)`: `wetness > 0.9`, `puddles > 0.5`, `amount(RAIN) == 1`. `set_weather(RAIN, 1.0, 0.5)`: `puddles == 0`, `0.2 < wetness < 1`. `set_weather(SNOW, 1.0, 60)`: `snow > 0.9`. `set_weather(SNOW, 1.0, 2)`: `snow < 0.2`.
  - Wet field (`set_weather(RAIN, 1, 60)` then `set_weather(CLEAR, 0, 0)` must keep the ground): stepped 20 minutes, `wetness < 0.3`. Hail cover 1.0 is under 0.05 after 3 minutes clear.
  - A change `[10.0, RAIN, 0.8]` on a clear match: at 9 s `kind == CLEAR` and `amount(RAIN) == 0`; at 11 s `kind == RAIN` and `0 < amount(RAIN) < 0.2`; at 80 s `amount(RAIN)` is 0.8 within 0.01; `changes` empty; `stale > 0`.
  - A stopped clock (`frozen`) still lets the weather move; `held` stops the weather and lets the clock move.
  - `change_now()` on a clear match with no change: `kind != CLEAR`.
  - Puddles: same seed gives the same discs, another seed others; every disc inside the field; `puddles = 0` gives no shapes and `puddle_at` 0 everywhere; `puddles = 1` gives 14 shapes and `puddle_at(middle of the first) > 0.9`; `puddles = 0.2` gives fewer than 14.
- [ ] **Step 2: Run** the check. Expected: FAIL (a script error naming a missing member counts as red only once; then make each assertion fail for its own reason as the members arrive).
- [ ] **Step 3: Implement** the interface above.
- [ ] **Step 4: Run** the check. Expected: `conditions_check: PASSED`.
- [ ] **Step 5: Commit** `Give a match its weather: what falls, how long it has, and the one change to come`.

### Task 2: The ground shows it

**Files:**
- Modify: `project.godot` (`[shader_globals]`: `wetness`, `snow_cover`, `hail_cover`, `rain`, all float 0.0)
- Modify: `assets/field/turf.gdshader`, `scripts/field.gd`, `scripts/look/match_look.gd`, `scripts/game.gd`
- Test: `tests/conditions_check.gd` (`_check_match`)

**Interfaces:**
- Consumes: Task 1.
- Produces: `Field.set_puddles(shapes: Array[Vector3]) -> void` (fills the turf's `puddle_discs` `vec4[16]` and `puddle_count`); `MatchLook.set_shaders(night: float, conditions: Conditions = null)` (null: dry ground); `Game.light()` zeroes `conditions.stale`; `Game._process` relights when `conditions.stale >= 0.004` as well as on the clock; `Game._ready` calls `conditions.lay_puddles(...)` with the tuning's field sizes.

**Turf shader (global uniforms `wetness`, `snow_cover`, `hail_cover`, `rain`):**
- Wet: grass and paint darker (to 0.72), roughness toward 0.35, specular toward 0.3.
- Puddle: inside a disc (edge wobbled by `patch_noise`, by no more than a tenth of the radius): dark water tinted by `uniform vec3 puddle_color` (MatchLook sets it to the sky's horizon colour), roughness 0.05, specular 0.6, no blade normal; rings while `rain > 0`. Under snow it is grey slush.
- Snow: comes in by patches (noise against `snow_cover`), white with a blue shade in the mowing stripes' place. Swept: a strip a yard wide on every five-yard line, the hash rows, the numbers' boxes and the mascots keep at most 15 % of the snow; the end zones keep at most 55 %, so the team's colour shows.
- Hail: white stones in a share of the cells of a 0.12-yard grid, the share by `hail_cover`.
- Outside the field (apron, walk, car park) the same wet, snow and hail, nothing swept.

- [ ] **Step 1: Write the failing tests** in `_check_match` (a match made with `Game.start_conditions`):
  - Heavy rain an hour old: `RenderingServer.global_shader_parameter_get(&"wetness") > 0.9`; the turf material's `puddle_count >= 8`.
  - Snow an hour old: global `snow_cover > 0.9`.
  - Unset conditions: `wetness`, `snow_cover`, `hail_cover`, `rain` all 0 and `puddle_count == 0`.
  - A clear match with the change `[0.5, RAIN, 1.0]`: after 3 s of frames, global `rain > 0.05` (the match relit by itself).
  - `MatchLook.set_shaders(0.0)` after a storm match: all four globals 0.
- [ ] **Step 2: Run.** Expected: FAIL on the first new assertion.
- [ ] **Step 3: Implement.** `Field` keeps the turf's material in `var turf_material: ShaderMaterial`.
- [ ] **Step 4: Run** `conditions_check`, `stadium_check`, `menu_check`. Expected: all PASSED.
- [ ] **Step 5: Commit** `Wet the turf, lay the puddles, the snow and the hail`.

### Task 3: The sky, the light and the air

**Files:**
- Modify: `scripts/look/match_look.gd`, `assets/look/match_look.cfg`
- Test: `tests/conditions_check.gd`

**Interfaces:**
- Produces: `MatchLook.WEATHER: Dictionary[String, float]` = `{"sun_cut": 0.6, "shadow_cut": 0.65, "ambient_cut": 0.2, "saturation_cut": 0.25, "fog_density": 0.0025, "snow_fog": 0.002}`; `MatchLook.WEATHER_RANGES` ([least, most, step]: cuts 0..1 by 0.01, fog 0..0.03 by 0.0005); `static var weather: Dictionary[String, float]` (in use; loaded from and saved to the `[weather]` section of `MatchLook.file` by `load_values`/`save_values`); `const CLEAR_FOG: float = 0.0008`.

**The layer, with `g = conditions.gloom()`, applied after the hour's values:**
- sun energy `× (1 - sun_cut·g)`, `sun.shadow_opacity = 1 - shadow_cut·g`, ambient energy `× (1 - ambient_cut·g)`, saturation `× (1 - saturation_cut·g)`.
- `fog_density = CLEAR_FOG + fog_density·g + snow_fog·amount(SNOW)`; fog colour toward grey by `g`.
- Sky: `top_color` and `horizon_color` toward a grey (day `Color(0.46, 0.5, 0.56)` / `Color(0.66, 0.69, 0.73)`, scaled toward a tenth of that by `night_amount()`) by `0.9·g`; `cloud_cover` from 0.65 to 1.0; `cloud_color` toward `cloud_shade_color` by `0.6·g`; `sun_size × (1 - g)`; `stars × (1 - g)`.
- With `g == 0` every value written is exactly what stage 1 wrote.

- [ ] **Step 1: Write the failing tests:**
  - Two matches at 13:00, one clear and one in heavy rain: the rain's sun energy is under 0.5 of the clear one's, its `fog_density` over 0.002, its `shadow_opacity` under 0.5, its sky `sun_size` 0 within 0.001.
  - The clear one: `fog_density == 0.0008`, `shadow_opacity == 1.0`, sun energy equals `MatchLook.value("sun_energy", 13.0)`.
  - Heavy snow: `fog_density` over the heavy rain's.
  - `weather` round trip through `LOOK_PATH`: change `sun_cut`, save, load: kept; a value outside its range in the file is clamped; a file with no `[weather]` section gives `WEATHER`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `conditions_check`. Expected: PASSED.
- [ ] **Step 5: Commit** `Draw the clouds in, dim the sun and thicken the air with the weather`.

### Task 4: What falls

**Files:**
- Create: `scripts/look/weather_fx.gd` (`class_name WeatherFx extends Node3D`)
- Modify: `scripts/game.gd` (adds it in `_ready`, as `var weather_fx: WeatherFx`), `scripts/field_fx.gd`
- Test: `tests/conditions_check.gd`

**Interfaces:**
- Produces: `WeatherFx.setup(game: Game) -> void`; `WeatherFx.falling(of: Conditions.Kind) -> int` (particles of that kind asked for now, 0 when none); `WeatherFx.COUNTS: Dictionary` (per `Settings.Quality`, the rain's count at full strength: LOW 350, MEDIUM 800, HIGH 1400; snow × 1.0, hail × 0.3); `FieldFx.conditions: Conditions` (Game sets it).

**How:**
- One `CPUParticles3D` a kind, in world space (`local_coords = false`), a box 46 × 34 yards over the place the camera looks at (`camera_rig`'s target), moved there every frame; after a jump of more than 15 yards, `restart()` with `preprocess` of its lifetime so the air is full at once.
- Rain: thin tall quads, `BILLBOARD_FIXED_Y`, unshaded, about 26 yd/s. Hail: small white unshaded quads, about 30 yd/s. Snow: small soft quads, billboarded, about 2.5 yd/s, with sideways drift.
- `amount_ratio` follows `conditions.amount(kind)`; `emitting` is off under 0.01.
- On the ground, in the same box: rain splashes (flat rings, 0.25 s) and hopping hail stones, by the same amounts.
- The quality is read every frame; a change remakes the counts.
- `FieldFx`: `ground_tint` and the cleat prints go toward snow's colours by how much snow lies at that spot (`conditions.snow`), and puffs thrown on a wet field (`wetness > 0.5`) are spray-coloured.

- [ ] **Step 1: Write the failing tests:**
  - Heavy rain match: after 10 frames `weather_fx.falling(RAIN) > 0`, `falling(SNOW) == 0`, `falling(HAIL) == 0`. Clear match: all three 0.
  - `Settings` quality set to LOW then HIGH (use the check's existing way of setting it; restore after): `falling(RAIN)` at HIGH is over twice that at LOW, in the same match, without restarting it.
  - The camera's target moved 60 yards in one frame: the rain's emitter is within 1 yard of the new place (x, z) the next frame.
  - Snow an hour old: `fx.ground_tint(Vector3(50, 0, 0))` has every channel over 0.7; clear: unchanged from before (compare with a clear match's).
- [ ] **Step 2: Run** (`--import` first: new class). Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `conditions_check`, `move_fx_check`, `versus_check`. Expected: PASSED.
- [ ] **Step 5: Commit** `Let it rain, hail and snow round the camera`.

### Task 5: The WEATHER tab, the pictures, the write-up

**Files:**
- Modify: `scripts/dev/look_panel.gd`, `tests/light_gallery.gd` (shot `look_panel_weather`), `tools/devtui/catalog.toml`, `docs/stadium.md`
- Create: `tests/weather_gallery.gd`
- Test: `tests/conditions_check.gd` (the panel), the pictures by eye

**The tab:**
- `kind` choice row (sets `kind` at once, `strength` kept, at least 0.6 when coming from clear; clears `changes`).
- Sliders 0..1: `strength` (sets the amount at once), `wetness`, `puddles`, `snow`, `hail cover`. Moving a ground slider sets `held`, so the weather does not undo it.
- Buttons: `HOLD` / `RUN` (`held`), `CHANGE NOW` (`change_now()`), `RE-ROLL` (`roll_weather`), `DRY` (clear, all ground values 0).
- Sliders for each of `MatchLook.weather`, and `SAVE` (the same `MatchLook.save_values`).
- The note says what is to come: "next: hail in 2:10" or "no change to come".
- The sliders follow the weather while it moves and nobody holds them.

**The gallery** (`tests/weather_gallery.gd`, windowed, `-- out=<folder>`, optional `times=13,21` and `quality=`): for each time, shots from the game camera and from high over the field of: clear dry, clear after rain, rain fresh, rain an hour old, hail squall, snow fresh, snow an hour old. Names `<kind>_<age>_<HH>h_<view>.png`.

- [ ] **Step 1: Write the failing test:** a match with a `LookPanel` made by hand (`setup(game)`, added to the tree): `show_tab("WEATHER")` shows that tab and hides the others; calling the kind step once makes `game.conditions.kind == RAIN` and the global `rain` is over 0 after `game.light()`; setting the snow slider's value to 1.0 makes `game.conditions.snow == 1.0` and `held == true`.
- [ ] **Step 2: Run.** Expected: FAIL (no such tab).
- [ ] **Step 3: Implement** the tab, the gallery and the panel shot.
- [ ] **Step 4: Run** `conditions_check`: PASSED. Run the gallery at 13 and 21 on HIGH, look at every picture, and tune the shader and `MatchLook.WEATHER` until: paint reads on the white field; puddles read as water, not holes; rain is visible against grass and stands at night; snowfall does not hide the players; the clear-dry pictures match a `light_gallery` picture of the same view from before this stage.
- [ ] **Step 5: Run** `tests/stadium_perf.gd` on LOW in clear and in heavy snow (set through `Game.start_conditions` by a new `weather=` argument): report both frame times.
- [ ] **Step 6: Run the suite:** `conditions_check`, `menu_check`, `season_check`, `versus_check`, `stadium_check`, `net_view_check`, `move_fx_check`, `settings_check`, `rumble_check`, and `halftime_check` (real time, no `--fixed-fps`). Expected: PASSED, save the known failures in the test catalogue.
- [ ] **Step 7: Write up** "The weather" in `docs/stadium.md` and the gallery in `tools/devtui/catalog.toml`. Commit `Add the dev panel's WEATHER tab and a gallery of every weather`.
