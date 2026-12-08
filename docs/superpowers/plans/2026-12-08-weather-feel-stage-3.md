# Weather feel (stage 3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The weather of stage 2 changes how the game plays: catching, fumbling, footing, sliding, slipping over, puddles, a wet ball, hail, and a CPU that knows about it; all of it tunable live on an F4 FEEL tab.

**Architecture:** The numbers live in one new static class, `WeatherFeel` (`scripts/weather_feel.gd`): built-in defaults, ranges, the values in use, read from and saved to `assets/look/weather.cfg` (as `MatchLook` does its look). `Conditions` turns its state and those numbers into factors (`grip_feet()`, `catch_factor()`, ...). `play_controller.gd`, `player.gd`, `ball.gd` and `play_caller.gd` multiply by the factors where `RubberBand.good/bad` is applied today; none of them reads the weather's state itself. A player reaches the conditions through `play.game.conditions`, the ball through `Ball.conditions` (Game sets it).

**Tech Stack:** Godot 4.7.2, GDScript.

**Spec:** `docs/superpowers/specs/2026-12-08-time-of-day-and-weather-design.md`

## Global Constraints

- "Changes your tactics", not "hopeless": the weather's share off a catch is capped (`catch_cap`); coverage is eased in all weather (`cover_penalty` 0.95 to 0.85, `catch_min_chance` 0.12 to 0.18, `catch_base_chance` 0.96 to 0.97).
- Snow is the slipperiest, a wet field less. Dives and knocked-down bodies slide visibly farther; running is looser (slower to stop and to cut); spins, jukes and hard cuts at speed can make a player slip over.
- A slip puts a player on the ground for a moment and he gets up: a ball carrier who slips is NOT down (my call until Andreas has tried it; `slip_down_time` on the panel).
- Puddles slow runners a little, make slides longer, kill a loose ball's bounce and wet the ball.
- Ball wetness is its own value: it rises while rain or hail falls and in a puddle, dries in about a minute, and makes catching and holding slightly harder under any sky.
- Hail: worst ball-handling odds, stamina refills slower, loose balls bounce more wildly.
- A match with clear, dry conditions plays exactly as before, save the eased coverage numbers: every factor is exactly 1.0 (or 0.0 for a chance) there.
- Online: nothing sent yet (stage 4); a client and a server are both clear and dry.
- CLAUDE.md: new presets `slip` and `splash` in `Rumble.PRESETS`, played beside their effect; `tests/rumble_check.gd` passes.
- Godot and git commands as in the stage 2 plan. Movement is measured with `--fixed-fps 60`.

## Review Focus

- A slip in the middle of a throw, a catch, a handoff or a drag: no stuck state, no ball left in the air with nobody.
- CPU players slipping over again and again on a snow field (every cut rolls): the game must stay playable for both sides.
- A dive that slides out of bounds or into the wall on snow: ends as any other.
- Second half / overtime / replay: `ball_wet` and the factors carry over sensibly.
- Two-player: both pads get their own player's `slip`.

---

### Task 1: The numbers and the factors

**Files:** Create `scripts/weather_feel.gd`, `assets/look/weather.cfg`, `tests/weather_feel_check.gd`; modify `scripts/conditions.gd`, `export_presets.cfg` (add `assets/look/weather.cfg` to the include filter), `tools/devtui/catalog.toml`.

**Interfaces (produced):**

```gdscript
class_name WeatherFeel
const DEFAULTS: Dictionary[String, float]   # below
const RANGES: Dictionary[String, Array]     # [least, most, step]
static var file: String = "res://assets/look/weather.cfg"
static var values: Dictionary[String, float]
static func get_value(name: String) -> float     # loads on first use
static func load_values() -> void
static func save_values() -> Error
```

`DEFAULTS`: `snow_slick 1.0`, `wet_slick 0.45`, `hail_slick 0.6` (how slippery each makes the ground, 0..1); `feet_loss 0.45` (share of acceleration and deceleration lost on the slickest ground); `ground_loss 0.5` (share of sliding friction lost); `puddle_slide 0.5` (share of friction lost in a puddle's middle, on top); `puddle_slow 0.15`, `snow_slow 0.06` (share of top speed lost); `catch_rain 0.14`, `catch_hail 0.3`, `catch_snow 0.15`, `catch_wet_ball 0.12` (shares off a catch), `catch_cap 0.3`; `fumble_wet_ball 0.6`, `fumble_hail 0.8`, `fumble_cold 0.3` (added to 1 for the fumble scale: wet ball, hail falling, snow falling); `slip_move 0.25` (chance a spin or juke on the slickest ground ends on the turf), `slip_cut 0.12` (the same for a hard cut at speed), `slip_speed 0.7` (share of his top speed below which nobody slips), `slip_down_time 0.7`; `hail_refill 0.4` (share of stamina refill lost in the hardest hail); `hail_bounce 0.8` (added to 1 for how wild a loose ball bounces); `wet_spray 0.5` (yards a throw of a soaked ball can stray, added to the miss); `ball_wets_in 30`, `ball_dries_in 60` (seconds), `puddle_wets 0.5` (ball wetness added by landing in a puddle); `cpu_run_shift 0.3` (how far the CPU's calls shift to runs and short throws at severity 1).

**`Conditions` gains:** `var ball_wet: float`; `func slick() -> float`; `grip_feet() -> float`; `grip_ground(position: Vector3) -> float`; `speed_factor(position: Vector3) -> float`; `catch_factor() -> float`; `fumble_factor() -> float`; `slip_chance(cut: bool) -> float`; `refill_factor() -> float`; `bounce_wildness() -> float`; `spray() -> float`; `severity() -> float` (0..1: `(1 - catch_factor()) / catch_cap` or `slick()`, whichever is greater); `wet_ball(by: float) -> void`. `step` moves `ball_wet` (up by `(rain + hail + 0.3·snow amount) / ball_wets_in`, down by `1 / ball_dries_in` when nothing falls); `roll_weather` starts it at the rain's amount or, on a clear wet field, at `wetness · 0.5`; `dry()` zeroes it; `stale` does not count it.

- [ ] Tests first (`weather_feel_check.gd`, headless): clear dry gives every factor exactly 1.0 and both slip chances 0.0; an hour of the hardest snow gives `grip_feet() == 0.55`, `grip_ground(anywhere) == 0.5`; a wet field is between clear and snow; a puddle's middle has less grip and speed than beside it; over 2000 rolls and through every `set_weather`, `catch_factor() >= 1 - catch_cap` and every factor stays in its bounds; ball wetness reaches 0.9 in 40 s of the hardest rain and is under 0.1 ninety seconds after it stops; values round-trip through a file in `user://`, out-of-range values are clamped, nonsense ignored.
- [ ] Implement, pass, commit.

### Task 2: Hands

**Files:** `scripts/play_controller.gd` (`catch_chance` :2901, `_try_fumble` :3810, `lateral_risk` :1973, `_grab_loose_ball` :3924, `throw_ball` :2590), `scripts/data/tuning.gd` (the three eased numbers), test in `weather_feel_check.gd`.

- `catch_chance`: `chance *= conditions.catch_factor()` beside `RubberBand.good`; the same factor wherever a defender's chance at the ball (tip, break-up, pick) is rolled.
- `_try_fumble`: split out `fumble_chance(carrier, kind, secured) -> float` (pure) and multiply by `fumble_factor()`; `lateral_risk` and a failed `_grab_loose_ball` take the same factor.
- `throw_ball`: the miss grows by `conditions.spray()`.
- [ ] Tests first: an open receiver's `catch_chance` in a clear match is at least 0.95, in the worst storm at least `0.97 · (1 - catch_cap) - 0.01` and under the clear one; `fumble_chance` in hail with a soaked ball is over 1.5 times the clear one; eased numbers are what the constraints say. Implement, pass, run `possession_check`, `dive_catch_check`; commit.

### Task 3: Feet and bodies

**Files:** `scripts/player.gd` (`_move_normal` :1289, DOWN :1253, `max_speed` :916, `start_spin` :1033, turbo refill at :1254 and :1302), `scripts/rumble.gd`, `scripts/field_fx.gd` (a pop kind `slip`, snow or spray thrown up), test.

- `Player.weather() -> Conditions` (null when there is no match). Acceleration and deceleration `× grip_feet()`; DOWN friction `× grip_ground(position)`; `max_speed() × speed_factor(position)`; both refills `× refill_factor()`.
- `Player.slip() -> void`: `knock_down(velocity · 0.8, slip_down_time, LOW)`, `fx.pop(&"slip", ...)`, `rumble.play_mine(&"slip", self)`. Rolled in `start_spin` (chance `slip_chance(false)`, only above `slip_speed` of his top speed) and once per hard cut in `_move_normal` (wanted direction more than 100 degrees off his velocity, above `slip_speed`; armed again once he runs the way he wants).
- `Player.slide_distance(speed: float) -> float`: how far a body going `speed` slides on the ground where he is.
- Rumble presets: `slip` (weak 0.5, strong 0.4, 0.18 s), `splash` (weak 0.35, strong 0.15, 0.12 s; played in Task 4).
- [ ] Tests first, in a match at `--fixed-fps 60`: a free dive on deep snow ends at least 1.4 times as far as on a dry field (the flight is the same, the slide twice as long), and one through a puddle farther than beside it; a runner at full speed who lets go of the stick takes at least 1.4 times as far to stop on snow; with `slip_move` forced to 1 a spin at speed on snow puts him DOWN and the same spin on a dry field or at a walk does not; stamina refills slower in hail. Implement, pass, run `dive_check`, `stamina_check`, `rumble_check`, `move_fx_check`; commit.

### Task 4: The ball

**Files:** `scripts/ball.gd` (`_bounce_wild` :360 and the bounce), `scripts/game.gd` (`ball.conditions`), test.

- A loose ball that comes down in a puddle (`puddle_at > 0.2`): its bounce keeps 0.2 of its height and 0.4 of its pace, the ball gets `puddle_wets` wetter, `fx.pop(&"splash", ...)` and `rumble.play(&"splash")` beside the bounce's own sound.
- `_bounce_wild` spreads by `bounce_wildness()`.
- [ ] Tests first: the same drop bounces under a third as high in a puddle as beside it and leaves the ball wetter; the spread of 200 wild bounces in hail is wider than in clear. Implement, pass, commit.

### Task 5: The CPU

**Files:** `scripts/play_controller.gd` (`pile_spot` / `pile_dive_speed` :1707, `_ball_dive_speed` :3339 use `Player.slide_distance`), `scripts/ai/play_caller.gd` (or where the CPU's call is picked), test.

- Where the CPU works out how far a dive carries, it uses `slide_distance` in place of `knockdown_friction` directly.
- The CPU's offensive call: runs and short throws gain weight by `cpu_run_shift · severity()`.
- [ ] Tests first: over 400 calls in the worst storm the CPU calls runs clearly more often than in clear (at least a tenth of all calls more); a CPU dive for a spot on snow starts from farther out or goes slower than on a dry field. Implement, pass, run `smoke_test` with 2 games; commit.

### Task 6: The FEEL tab, the write-up, the review

**Files:** `scripts/dev/look_panel.gd`, `docs/stadium.md` (or a new `docs/weather.md` if the section outgrows it), `tests/light_gallery.gd` (panel shot).

- FEEL tab: a slider for every `WeatherFeel` value (label from its name), live read-outs of `slick`, `grip_feet`, `catch_factor`, `fumble_factor`, a `ball wet` slider (also on the WEATHER tab), SAVE (to `weather.cfg`), RELOAD, DEFAULTS.
- [ ] Test first: moving the `feet_loss` slider changes `conditions.grip_feet()` on snow at once; SAVE and RELOAD round-trip through a `user://` file. Implement, pass.
- [ ] Run the suite: `conditions_check`, `weather_feel_check`, `rumble_check`, `dive_check`, `dive_catch_check`, `possession_check`, `stamina_check`, `versus_check`, `season_check`, `menu_check`, `move_fx_check`, `net_view_check`, `smoke_test` (2 games). Write up. Commit. One fresh reviewer over the whole stage; fix Critical and Important with tests.
