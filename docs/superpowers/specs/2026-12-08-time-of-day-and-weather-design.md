# Time of day and weather

## Context

A match today is either day or night (`Game.night`, a bool), picked by a (Y) toggle in
exhibition, a fixed formula in a season, and forced to day online. There is no weather.
Andreas wants every match to feel different: a random time of day that moves on during
play, and weather (clear, rain, hail, snow) with a history ("how long it has been
happening") that shows on the field and changes how the game plays, enough to change
tactics without making passing hopeless. Everything must be adjustable live in the F4
dev panel.

## What was decided (Andreas's answers)

- **Time of day**: random from morning to night; the sun moves visibly during a match
  (a game covers an hour or two). Season fixtures get the same time and weather every
  time they are played. Exhibition loses its (Y) day/night toggle. Only F4 overrides.
- **Weather**: clear, rain, hail, snow. About half of matches start clear; about one in
  three sees a change; more than one in a match is rare but possible (decided 2026-12-08).
  A change can start at halftime, and half an hour of the day goes by then. Changes drift in gradually at any time and
  are called out: comic burst + booth line. The booth also mentions conditions pregame.
- **History**: the roll includes how long the weather has lasted, which sets starting
  wetness, puddles, snow depth. A clear sky can follow rain: wet ball, wet field.
- **Ball wetness** is separate from the sky, makes catching slightly harder, dries fast.
- **Puddles** affect players and ball: slow runners a little, dives slide farther, a
  loose or bouncing ball stops dead or skids and gets wetter.
- **Slipperiness**: snow most, wet field less. Ground slides go farther, running is
  looser (slower to stop and cut), and hard cuts, spins and jukes at speed can make a
  player slip over.
- **Hail**: short violent squalls only; worst ball-handling odds, stamina refills slower,
  loose balls bounce more wildly; leaves stones that melt.
- **Catching**: ease coverage penalties in all weather and cap the weather penalty, so
  the worst storm takes a fixed share rather than stacking to near zero.
- **Snow cover**: field goes white, lines/numbers/end zones stay readable (swept);
  players leave tracks and dive trails that fill back in.
- **Extras, all in**: lightning and thunder; soaked/snowy/muddy players and steaming
  breath; crowd umbrellas and thinner crowd sound; mist and heavier cloud.
- **Telling the player**: intro card names the conditions; score bug carries an icon.
- **CPU**: play calling adapts (more runs, shorter throws in rain and hail) and movement
  judgement accounts for the slippery field.
- **Online**: included now; server rolls and sends.
- **Look approach**: keyed moments of the day blended by the clock, weather as a layer
  on top. **Delivery**: staged, Andreas tries each stage in F4 before the next starts.

**My calls (not asked, say if wrong):** no wind; a hail squall arriving and passing
counts as the match's one change; the season final stays a night game; puddle positions
come from a seed so both online machines agree; a season fixture's mid-game change is
fixed too; feel numbers tuned in F4 are saved to a project cfg like the look values.

**Non-goals:** punts/field goals, wind, a weather option in the options screen,
per-match weather choice, split screen.

## Design

### One conditions state (`scripts/conditions.gd`, `game.conditions`)

Owned by the offline game or the server; everything else only reads it.

- State: `time` (hours), `kind`, `intensity` 0..1, pending change (`next_kind`, when),
  ground `wetness`, `puddles`, `snow`, `hail_cover`, `ball_wet`, `seed`.
- `Conditions.roll(rng)` picks time, kind, age; age fills the ground values by the same
  accumulation rules that run live. Exhibition/online use a fresh rng; a season uses one
  seeded from round + teams (replaces `MatchLook.season_night`, `match_look.gd:122`).
- `step(delta)` advances the clock of day, drifts intensity, accumulates and dries,
  starts the scheduled change and fires the callout.
- Puddles: a seeded list of discs (centre, radius) that grow with `puddles`; given to the
  turf shader as a uniform array and to gameplay as `puddle_at(position)`.
- Derived factors, all in this one file, next to how `RubberBand.good/bad` is applied:
  `grip_feet()`, `grip_ground(position)`, `catch_factor()` (capped), `fumble_factor()`,
  `slip_chance()`, `refill_factor()`, `bounce_wildness()`, `severity()` for the CPU.
- Numbers are new `@export`s in `scripts/data/tuning.gd` (a weather group).

### Look

- `scripts/look/match_look.gd`: replace `[day, night]` pairs with six keyed moments
  (dawn, morning, noon, late afternoon, dusk, night) for `TUNABLES`, `SUN_COLOR`,
  `FOG_COLOR`, `SKY`; blend by `time`. Sun gets yaw as well as pitch. Existing
  `match_look.cfg` `[day]`/`[night]` values seed noon and night. The global `night`
  uniform (already a float) becomes continuous; add globals `wetness`, `snow_cover`,
  `hail_cover` in `project.godot`.
- Weather layer applied after the time blend: sun/ambient/saturation down, fog density
  and `cloud_cover` (unused today in `cartoon_sky.gdshader`) up, sky toward grey.
- `Stadium.set_night(bool)` (`stadium.gd:642`) takes an amount so lamps fade in at dusk.
  `FieldFx.night` is read only when emitters are made (`field_fx.gd:992, 1084`); make it
  apply at fire time.
- `assets/field/turf.gdshader`: wet darkening and lower roughness, puddle discs, snow
  cover that leaves paint readable, hail speckle. `Field` keeps a reference to the
  material (it is local today, `field.gd:45-79`).
- New `scripts/look/weather_fx.gd`: continuous `CPUParticles3D` rain, hail and snow that
  follow `camera_rig`, counts scaled by `Settings.quality`; splashes and snow kick-up
  through the existing `FieldFx` pools; cleat prints and scuffs tinted for snow and faded.
- Remove the (Y) toggle from `scripts/team_select.gd`; `main_menu.gd:263, 350, 405`
  set the conditions instead of `Game.night`.

### Feel (all in `play_controller.gd`, `player.gd`, `ball.gd`)

- Catching: `catch_chance` (`play_controller.gd:2901`) gets softer cover penalties and a
  higher `catch_min_chance`, then `× catch_factor()`. Same factor on tipped balls,
  break-ups and picks.
- Fumbles: `_try_fumble` (:3810), `lateral_risk` (:1973), `_grab_loose_ball` (:3924).
  Small throw spray for a wet ball in `throw_ball` (:2590).
- Footing: `_move_normal` (`player.gd:1289`) scales acceleration and deceleration by
  `grip_feet()`; DOWN friction (:1255) by `grip_ground()`; puddles slow `max_speed`.
- Slipping over: rolled on spin/juke/wall kick and on a hard change of direction at
  speed. What a slip does to a ball carrier (down, or back up) is settled with Andreas
  when he tries stage 3.
- Ball: puddle kills bounce and adds `ball_wet`; hail widens `_bounce_wild`
  (`ball.gd:360`). Stamina refill × `refill_factor()` (`player.gd:1254` and the run refill).
- CPU: one `Player.slide_distance()` helper replaces the direct `knockdown_friction` use
  in `pile_spot`/`pile_dive_speed` (:1707) and feeds dive trigger ranges and
  `_ball_dive_speed` (:3339); `play_caller.gd` shifts toward runs and short throws by
  `severity()`.
- Rumble (CLAUDE.md): presets `slip`, `splash`, `thunder`, played beside their sounds;
  keep call sites where `tests/rumble_check.gd` scans, or widen its scan.

### Online

Server rolls conditions; initial state rides `START` (`net_server.gd:286`,
`net_play.gd:279`), live values ride the game table in `net_state.gd`, callouts go
through `NetEvents` (add to `ALLOWED`). Client prediction reads grip from the received
state. Bump `net_protocol.gd` `VERSION`. Drop `Game.night = false`.

### Telling the player

Intro card line (`intro_card.gd:171, 197`), score-bug icon (`ui/scoreboard.gd`), comic
burst through `HUD.show_banner`, booth lines for change and pregame (new takes made with
the ElevenLabs flow in memory `elevenlabs-sfx-flow.md`; spends credits, confirm count
first), rain/hail/wind loops via `_make_loop` (`audio_director.gd:1683`), thunder.

### F4 panel (`scripts/dev/look_panel.gd`)

Tabs LOOK / TIME / WEATHER / FEEL. Adds choice rows (cycle buttons) beside sliders.
- LOOK: today's sliders, per keyed moment (pick the moment).
- TIME: clock of day, speed, freeze.
- WEATHER: kind, intensity, wetness, puddles, snow, hail cover, ball wetness,
  "change now", "lightning now", re-roll.
- FEEL: grip on feet, grip on ground, catch cap, fumble scale, slip chance, puddle slow,
  hail refill, bounce wildness.
SAVE writes look values to `assets/look/match_look.cfg` and feel values to a new
`assets/look/weather.cfg` (added to the export include filter).

## Stages (each ends with checks run and Andreas trying it in F4)

0. Save this design to `docs/superpowers/specs/2026-12-08-time-of-day-and-weather-design.md`,
   commit on main with `git.exe`, then write the stage plan with superpowers:writing-plans.
1. **Time of day**: `Conditions` (time only), keyed `MatchLook`, moving sun, lamps fade,
   toggle removed, season seeding, F4 LOOK + TIME tabs.
2. **Weather look**: kinds, history, accumulation, change schedule, turf shader, puddle
   discs, precipitation, sky and fog layer, F4 WEATHER tab.
3. **Weather feel**: catch/fumble/footing/slip/puddle/ball/hail, CPU, rumble, F4 FEEL tab.
4. **Online**: send and apply, protocol bump.
5. **Extras and voices**: lightning, players show it, crowd, mist, intro card, score bug,
   callouts, booth and ambience audio.

## Verification

Godot path and headless command are in memory (`godot-executable-location.md`); known
failures in `godot-test-catalogue.md`. Measure movement with `--fixed-fps`, not
`time_scale` alone (`headless-time-scale-gotcha.md`).

- New `tests/conditions_check.gd` (headless): roll shares over many rolls, season
  fixture gives the same result twice, accumulation and drying, at most one change,
  factors stay in bounds, weather catch penalty never exceeds its cap.
- New `tests/weather_feel_check.gd`: dive distance clear vs snow vs puddle, stop distance
  on feet, slip only above the speed threshold, catch rate over many throws per weather.
- New `tests/weather_gallery.gd` (windowed): grid of keyed moments × weather, plus fresh
  vs long-running snow and rain.
- Update `light_gallery.gd` and `stadium_perf.gd` (`night` arg becomes a time) and
  `menu_check.gd:154-188` (toggle gone).
- Re-run: `rumble_check`, `audio_check`, `dive_check`, `dive_catch_check`,
  `possession_check`, `stamina_check`, `smoke_test`, `versus_check`, `season_check`,
  `settings_check`, and after stage 4 `online_check`, `net_view_check`, `net_input_check`.
- By hand each stage: start matches, open F4, sweep the clock and each weather, force a
  change, and play a few downs in heavy snow and a downpour.
