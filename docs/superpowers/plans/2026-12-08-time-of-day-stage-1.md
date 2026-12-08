# Time of Day (Stage 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every match starts at a random time of day between morning and night, the sun moves on while it is played, and the F4 panel can set the clock and tune each moment of the day live.

**Architecture:** A new `Conditions` object on `Game` holds the clock of day (weather joins it in stage 2). `MatchLook` stops storing `[day, night]` pairs and stores six keyed moments, blending between the two nearest by the clock. `Game.night` (a bool) goes away; everything that read it reads `game.conditions`.

**Tech Stack:** Godot 4.7.2, GDScript, Forward+.

**Spec:** `docs/superpowers/specs/2026-12-08-time-of-day-and-weather-design.md`

## Global Constraints

- Godot is not on PATH: `/mnt/c/Users/Andre/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe` (below: `$GODOT`). Headless check: `"$GODOT" --headless --fixed-fps 60 --path . --script res://tests/<name>.gd`. Galleries run without `--headless`.
- Commit on `main` with `"/mnt/c/Program Files/Git/cmd/git.exe"`; message file needs a Windows path (`-F "$(wslpath -w <file>)"`). End messages with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`. Do not push.
- Roll range: 7.0 to 23.0 hours. A season fixture gives the same time every time; the final (round >= `Season.FINAL_ROUND`) is at 21.0.
- Only the F4 panel overrides the roll. The (Y) day/night toggle on team select is removed.
- Online stays a fixed, frozen 13.0 in this stage (both machines must agree; sending comes in stage 4).
- The main menu is always shown by day.
- No rumble in this stage (nothing the player feels changes).
- Code style: typed GDScript, `##` doc comments in the plain voice of the existing files.

## Review Focus

- **Pause:** the clock of day must not move while the match is paused; F4 sliders must still work while paused.
- **Next match:** a season fixture's fixed time must not stick to the exhibition match played after it; each exhibition match rolls afresh.
- **Old saved look:** an existing `assets/look/match_look.cfg` with only `[day]` and `[night]` must load without losing Andreas's tuned values.
- **Midnight:** a match that starts at 23.0 runs past 24.0; time wraps to 0 and the look stays night with no jump.
- **Menu after a night match:** returning to the main menu shows it by day.

---

### Task 1: `Conditions`, the clock of day

**Files:**
- Create: `scripts/conditions.gd`, `tests/conditions_check.gd`
- Modify: `scripts/data/tuning.gd` (add `@export var day_hours_per_minute: float = 0.1` with a doc comment, in a new "Time of day" group), `tools/devtui/catalog.toml` (a `[check.conditions_check]` note: headless, a few seconds)

**Interfaces — Produces:**
```gdscript
class_name Conditions extends RefCounted
const ROLL_FROM: float = 7.0
const ROLL_TO: float = 23.0
const FINAL_TIME: float = 21.0
var time: float            # hours, 0 <= time < 24
var hours_per_minute: float = 0.1   # hours of the day per real minute
var frozen: bool = false
static func at(hours: float, frozen: bool = false) -> Conditions
static func roll(rng: RandomNumberGenerator) -> Conditions      # uniform ROLL_FROM..ROLL_TO
static func for_fixture(round: int, home: int, away: int) -> Conditions  # rng seeded with hash([round, home, away]); final -> FINAL_TIME
func step(delta: float) -> void    # time += delta / 60 * hours_per_minute, wrapped; nothing when frozen
func night_amount() -> float       # 0 by day, 1 at night; smoothstep 19.0..20.5 in, 5.5..7.0 out
func is_night() -> bool            # night_amount() > 0.5
```

- [ ] **Step 1: Write the failing test** `tests/conditions_check.gd` (`extends SceneTree`, no scene loaded, prints `conditions_check PASSED` or `FAIL:` lines, `quit(0|1)`), asserting:
  - 2000 rolls from one rng: every `time` in `[7.0, 23.0)`; at least 15% below 12.0; at least 15% at or above 19.0.
  - `for_fixture(3, 1, 4).time == for_fixture(3, 1, 4).time`; over rounds 0..9 with teams (0,1) at least 5 distinct times; `for_fixture(Season.FINAL_ROUND, 0, 1).time == 21.0`.
  - `at(10.0)` stepped 60.0 s gives `10.1` (±0.0001); with `frozen = true` stays `10.0`.
  - `at(23.95)` stepped 60.0 s gives `0.05` (±0.0001).
  - `night_amount()`: 0.0 at 13.0, 1.0 at 22.0 and at 2.0, 0.0 at 7.0; non-decreasing over 19.0, 19.5, 20.0, 20.5.
- [ ] **Step 2: Run it** — expected: fails to parse (`Conditions` unknown).
- [ ] **Step 3: Implement `scripts/conditions.gd`** to the interface above.
- [ ] **Step 4: Run it** — expected: `conditions_check PASSED`.
- [ ] **Step 5: Commit** "Add the clock of day".

### Task 2: `MatchLook` in six keyed moments

**Files:**
- Modify: `scripts/look/match_look.gd`, `assets/look/match_look.cfg` (rewritten by the migration, see step 5), `tests/conditions_check.gd`

**Interfaces — Consumes:** `Conditions` (Task 1). **Produces:**
```gdscript
const MOMENTS: PackedStringArray = ["dawn", "morning", "noon", "afternoon", "dusk", "night"]   # also the cfg sections
const MOMENT_HOURS: PackedFloat32Array = [6.5, 9.0, 13.0, 16.5, 19.5, 22.0]
const TUNABLES: Dictionary[String, Array]   # name -> [dawn, morning, noon, afternoon, dusk, night]
const RANGES: Dictionary[String, Array]     # name -> [least, most, step]
static var values: Dictionary[String, Array]     # name -> six floats
static func blend(time: float) -> Array          # [from: int, to: int, weight: float]; wraps night -> dawn over midnight
static func value(name: String, time: float) -> float
static func color(table: Array, time: float) -> Color     # for SUN_COLOR, FOG_COLOR, SKY rows
static func apply(game: Game) -> void                     # reads game.conditions
static func set_shaders(night: float) -> void
```
`season_night` is deleted (Task 3 replaces its one caller).

Default values per moment (dawn, morning, noon, afternoon, dusk, night). Today's day values go to morning, noon and afternoon; today's night values to night; dawn and dusk are new:

| name | dawn | morning | noon | afternoon | dusk | night |
|---|---|---|---|---|---|---|
| sun_energy | 0.8 | 1.1 | 1.15 | 1.1 | 0.75 | 0.99 |
| sun_pitch | 24 | 42 | 60 | 40 | 22 | 76 |
| sun_yaw (new, range -180..180, step 1) | -75 | -50 | 0 | 50 | 75 | 0 |
| ambient_energy | 0.5 | 0.68 | 0.7 | 0.68 | 0.45 | 0.38 |
| glow_intensity | 0.6 | 0.5 | 0.5 | 0.5 | 0.65 | 0.7 |
| glow_threshold | 2.1 | 2.3 | 2.3 | 2.3 | 2.0 | 1.8 |
| rim_scale | 1.4 | 1.0 | 1.0 | 1.1 | 1.6 | 2.0 |
| exposure, contrast, saturation | as today in all six |

Colours: `SUN_COLOR` dawn `(1.0, 0.78, 0.6)`, morning `(1.0, 0.94, 0.84)`, noon today's day, afternoon `(1.0, 0.9, 0.74)`, dusk `(1.0, 0.62, 0.4)`, night today's night. `FOG_COLOR` and every `SKY` row likewise get six entries: noon = today's day, night = today's night, morning and afternoon a slight warm shift of day, dawn and dusk an orange-pink horizon under a deep blue top with `stars` 0.3 at dusk and 0.2 at dawn. Exact dawn/dusk colours are the implementer's first pass; Andreas tunes them in F4 (colours are not on the panel, so pick them with the gallery in Task 5).

- [ ] **Step 1: Add failing tests** to `tests/conditions_check.gd`:
  - `MatchLook.blend(13.0) == [2, 3, 0.0]`; `blend(14.75)` is `[2, 3, 0.5]`; `blend(2.0)` is from 5 to 0 with weight 4.0/8.5 (±0.001); `blend(22.0)[0] == 5`.
  - With `values` reset to `TUNABLES`: `value("sun_pitch", 13.0) == 60.0`, `value("sun_pitch", 22.0) == 76.0`, `value("sun_energy", 14.75)` is the mean of noon and afternoon.
  - Old file: write a cfg with only `[day] sun_energy=1.3` and `[night] sun_energy=0.5` to a temp path, load it (make `FILE` a `static var` so the test can point it elsewhere, as `Settings.save_path` does), and expect morning, noon, afternoon `sun_energy == 1.3`, night `0.5`, dawn and dusk their `TUNABLES` values.
  - Save then load round-trips all six sections; a value outside `RANGES` in the file is clamped.
- [ ] **Step 2: Run** — expected: fails on `blend`.
- [ ] **Step 3: Implement.** In `apply`: sun rotation from blended `sun_pitch` and `sun_yaw`; ambient always `AMBIENT_SOURCE_COLOR` with `ambient_light_sky_contribution = 1.0 - night_amount()` (replaces the day/night switch of the source); `set_shaders(night_amount())`; `game.field.fx.night = is_night()`; `game.field.stadium.set_night(night_amount())` (Task 3 changes its signature; until then pass `is_night()`).
- [ ] **Step 4: Run** — expected: `conditions_check PASSED`.
- [ ] **Step 5: Migrate the saved file:** load the existing `assets/look/match_look.cfg` through the new code and `save_values()` once, so it holds the six sections. Check `git diff` shows noon and night equal to the old day and night.
- [ ] **Step 6: Commit** "Key the match's look to six moments of the day".

### Task 3: The match runs on the clock

**Files:**
- Modify: `scripts/game.gd` (remove `static var night`, line 36-37; `_ready` near 151; add stepping), `scripts/stadium.gd:639-686`, `scripts/field_fx.gd:119-120, 992, 1084`, `scripts/main_menu.gd:107, 263, 350, 405`, `scripts/team_select.gd` (lines 99-101, 220, 320-338, the label near 469, the hint near 716), `scripts/intro_card.gd:171, 197`, `tests/menu_check.gd:154-188`, `tests/light_gallery.gd`, `tests/stadium_perf.gd`
- Test: `tests/conditions_check.gd`, `tests/menu_check.gd`

**Interfaces — Produces:**
```gdscript
# game.gd
static var start_conditions: Conditions = null   # what the next match starts with; null = roll. Taken (set back to null) by _ready.
var conditions: Conditions
# stadium.gd
func set_night(amount: float) -> void   # halos' alpha and the jumbotron gain follow amount; halos hidden below 0.01
```

- `Game._ready`: `conditions = start_conditions` or `Conditions.roll(rng)` with a randomized rng; `conditions.hours_per_minute = tuning.day_hours_per_minute`; then `start_conditions = null`, before `MatchLook.apply(self)`.
- `Game._process`: `conditions.step(delta)` then `MatchLook.apply(self)`. `Game` already stops with the tree when paused; confirm, and if its `process_mode` is ALWAYS, skip the step while `get_tree().paused`. Skip stepping in `NetMode.CLIENT`.
- `main_menu.gd`: season -> `Game.start_conditions = Conditions.for_fixture(...)` with the three arguments `season_night` took; exhibition -> `null`; online -> `Conditions.at(13.0, true)`; line 107 -> `MatchLook.set_shaders(0.0)`.
- `team_select.gd`: delete `night`, `toggle_night`, the (Y)/N handling, `_time_label`, `NIGHT_COLOR` if unused, and the hint text.
- `intro_card.gd`: `game.conditions.is_night()` in place of `Game.night`.
- `field_fx.gd`: the spark and ray emitters take their blend mode from `night` when fired, not when made (they are pooled and a match can now cross dusk).
- `light_gallery.gd`, `stadium_perf.gd`: argument `time=<hours>` sets `Game.start_conditions = Conditions.at(hours, true)`; bare `night` stays as a short form of `time=22`; default `time=13`. Gallery file names use `%04.1fh` of the time in place of `day|night`.

- [ ] **Step 1: Failing tests.** In `conditions_check.gd`, a second part that loads `scenes/main.tscn` with `Game.autoplay` as other checks do:
  - `Game.start_conditions = Conditions.at(19.0)`; after the game is in the tree `game.conditions.time` is within 0.01 of 19.0 and `Game.start_conditions == null`.
  - Run 120 physics frames: `game.conditions.time > 19.0`. Set `paused = true`, note the time, run 60 frames: unchanged.
  - Free the game, add a second with `start_conditions` left null: `conditions.time` in `[7, 23)`.
  - `Conditions.at(23.99)` with `hours_per_minute = 30.0`, 120 frames: time is below 1.0 and `RenderingServer.global_shader_parameter_get(&"night") == 1.0`.
  In `menu_check.gd`: replace lines 154-188's night assertions with: the team select has no `toggle_night` method; after starting an exhibition match `Game.start_conditions == null` at launch.
- [ ] **Step 2: Run both** — expected: fail (`start_conditions` unknown).
- [ ] **Step 3: Implement** the changes listed above.
- [ ] **Step 4: Run** `conditions_check`, `menu_check`, `intro_check`, `season_check`, `versus_check`, `smoke_test` — expected: all PASSED. Then `grep -rn "Game.night\|season_night\|toggle_night" scripts tests` — expected: no hits.
- [ ] **Step 5: Commit** "Start each match at a random time of day and let the sun move".

### Task 4: F4 panel, LOOK and TIME tabs

**Files:**
- Modify: `scripts/dev/look_panel.gd`, `tests/light_gallery.gd` (the `look_panel` shot)

**Interfaces — Consumes:** `MatchLook.MOMENTS`, `MOMENT_HOURS`, `TUNABLES`, `RANGES`, `values`; `game.conditions`.

Behaviour:
- A row of tab buttons at the top: LOOK, TIME. (WEATHER and FEEL are added in stages 2 and 3; build the tab row so a tab is a name plus a `VBoxContainer`.)
- **LOOK:** a choice row `<  NOON  >` picks the moment being edited. Picking one sets `conditions.time` to that moment's hour and `conditions.frozen = true`, so what is on screen is exactly that moment. Sliders as today, one per `TUNABLES` name with `RANGES`, writing `MatchLook.values[name][moment]`. Buttons SAVE, RELOAD, DEFAULTS as today (DAY / NIGHT is gone).
- **TIME:** slider `clock` 0..24 step 0.05 shown as `HH:MM` (writes `conditions.time`, and follows it each frame while the panel is open and the slider is not being dragged); slider `hours per minute` 0..2 step 0.01 (writes `conditions.hours_per_minute` and `game.tuning.day_hours_per_minute`); button FREEZE / RUN (toggles `conditions.frozen`); button RE-ROLL (`conditions.time = Conditions.roll(rng).time`).
- Title: `LOOK (dev)  -  HH:MM  (between DUSK and NIGHT)`.
- A reusable `_choice_row(label: String, options: PackedStringArray, on_pick: Callable) -> void` builds the `<  X  >` rows; stage 2 reuses it for the weather kind.
- Every control keeps `focus_mode = FOCUS_NONE`; the panel still works paused.

- [ ] **Step 1:** Extend `light_gallery.gd`'s `look_panel` shot to take two pictures, one per tab (`look_panel_look`, `look_panel_time`), switching tabs by calling the panel's tab function.
- [ ] **Step 2: Implement** the panel.
- [ ] **Step 3: Run** `"$GODOT" --path . --script res://tests/light_gallery.gd -- out=<scratch> only=look_panel time=18` and read both PNGs: both tabs drawn, no clipped rows, title shows 18:00.
- [ ] **Step 4: Run** `conditions_check` again (the panel is added in debug builds) — expected: PASSED.
- [ ] **Step 5: Commit** "Give the dev panel tabs, a clock and a look for each moment of the day".

### Task 5: Pictures, colours, docs, full run

**Files:**
- Modify: `scripts/look/match_look.gd` (dawn/dusk colours after seeing them), `docs/stadium.md:41-61, 250-273`, `tools/devtui/catalog.toml`

- [ ] **Step 1:** Run `light_gallery` with `only=wide` and `only=close` at `time=6.5, 9, 13, 16.5, 19.5, 22` and at two in-betweens (`18`, `20.5`). Read the pictures. Noon and night must match what the game looked like before this work (compare against a `git stash`-free baseline: run the same shots on commit `cc6b83c` in a `git worktree` first). Adjust dawn and dusk colours and sun values until both read clearly as dawn and dusk, with lamps fading in through 20.5.
- [ ] **Step 2:** If noon differs from the baseline because of the ambient change in Task 2 (`AMBIENT_SOURCE_COLOR` + sky contribution), fix it there so noon matches.
- [ ] **Step 3:** Update `docs/stadium.md`: night section becomes time of day (six moments, the clock, what `night` means to the shaders now, F4 tabs).
- [ ] **Step 4:** Full run: `conditions_check`, `menu_check`, `intro_check`, `season_check`, `season_hub_check`, `settings_check`, `stadium_check`, `versus_check`, `halftime_check`, `move_fx_check`, `online_check`, `net_view_check`, `smoke_test`. Expected: PASSED, apart from failures already listed as known in `tools/devtui/catalog.toml`.
- [ ] **Step 5: Commit** "Tune dawn and dusk, and write up the time of day".
- [ ] **Step 6:** Hand to Andreas to try in F4 before stage 2 is planned.
