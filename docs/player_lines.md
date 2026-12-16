# The players' own lines

Every player speaks in a voice of their own: a word after a tackle, a catch or
a score, a taunt, something said while standing about, and for a quarterback
the cadence and the shouts before the snap. The booth (Jim and Tony) is in
`docs/booth.md`; this is the players.

## Where things are

| What | Where |
|---|---|
| What each player says, in which voice, and their taunts | `resources/player_lines.json` |
| The recordings | `assets/audio/players/<language>/<player id>/<line id>.ogg` |
| Saying a line | `AudioDirector.player_say(player, moment, chance)` in `scripts/audio_director.gd` |
| A quarterback's lines | `AudioDirector.say / qb_open / qb_call / qb_motion` (the same calls as before) |
| Taunts | `PlayController._offer_taunt / can_taunt / do_taunt`, `PlayerAnimator.taunt` |
| Reading the table in the game | `PlayerLines` (`scripts/data/player_lines.gd`) |
| The stadium announcer: words, recordings, saying a message | `resources/pa_lines.json`, `assets/audio/pa/<language>/`, `AudioDirector.pa / pa_name` |
| Raw takes into game files | `tools/prep_lines.py` |
| Takes against the script | `tools/check_lines.py` |
| Check | `tests/player_lines_check.gd`, pictures of the taunts `tests/taunt_gallery.gd` |

`resources/player_lines.json` is the only place a line's words live. A line's
id is `<moment>_<n>` (`tackle_2`); the recording has the same name, so the
game needs no list of files: every `<moment>_<n>.ogg` in a player's folder is
one more line for that moment.

## The moments

| Moment | Said by | When (in `scripts/play_controller.gd`) | How often |
|---|---|---|---|
| `tackle` | the tackler | with the taunt after a tackle (`do_taunt`) | most tackles |
| `big` | the tackler; a blocker | a sack or a tackle for a loss (`_finish_tackle`), a pancake (`_check_block`) | 0.75, 0.6 |
| `ouch` | the one it happened to | tackled, sacked, a tackle of theirs broken, a pass dropped, intercepted, the ball knocked out | only if the other said nothing |
| `beat` | the carrier | `_break_tackle`, a hurdle (`_check_hit`) | 0.45, 0.6 |
| `got_it` | the catcher | `_complete_pass`, `_grab_loose_ball` | 0.35, 0.5 |
| `throw` | the passer | `_complete_pass`, if the catcher said nothing | 0.3 |
| `takeaway` | the defender | `_intercept`, `_ball_out` | 0.8, 0.6 |
| `cheer` | the scorer | a touchdown (`_start_celebration`): screamed, over anybody else | always |
| `score` | the scorer | a try that is good; and a touchdown by somebody with no `cheer` | always |
| `taunt` | the taunter | `do_taunt`, always, over anybody else | 1 |
| `oof` | whoever is knocked down while saying something | `Player.knock_down` -> `AudioDirector.knocked`: the line is cut off by it | always |
| `chatter` | anybody on their feet | once a play, 0.9 s after the whistle (`_chatter`) | `Tuning.chatter_chance` |
| `fart` | whoever broke wind | 0.6 s after it (`Farts`, see "Farts" below) | the player's own `fart_says` |
| `whiff` | whoever stands nearest, within `Tuning.fart_reach` | after one its owner kept quiet about, a big one or a silent one | 0.35, 0.6, 0.85 |
| `cadence`, `hut`, `call`, `silly`, `motion` | the quarterback | lining up, the snap, the (B) shout, in place of either now and then, sending a man in motion | as before |

A player with no line for a moment says one for a near moment
(`AudioDirector.LINE_FALLBACK`) or nothing. All 48 players are recorded; the
old shared `qb_*` clips are gone.

One player talks at a time, and nobody talks over the quarterback: whoever
asks while a line is being said, or within `Tuning.player_line_gap` of its
start, says nothing. So the call that matters most is made first. Jim's and
Tony's queued lines wait for a player to finish; their shouts cut in.
`Tuning.player_line_chance` scales every chance; 0 leaves only the quarterback.

## How a line sounds

A line comes from where its player stands (an `AudioStreamPlayer3D` that
follows the speaker; the game camera is the listener), so it is heard to the
left or right of the picture (`player_line_pan`). The engine's own fall-off
is off, since the camera is some 31 m from the field: the level is set by
hand from the distance to the camera, full within `player_line_near_distance`
and down to `player_line_far` of that at `player_line_far_distance`. A
quarterback's cadence and shouts are not placed: they are heard the same
wherever the camera is.

The takes are recorded close and dry. All of them, the quarterbacks' included,
go through the `Field` bus on the way to `Voice` (`AudioDirector.make_buses`),
which takes a little of the lows and the top off and adds a touch of open air.
It has no echo: with one the players sounded as if they were on the stadium's
loudspeakers. `Tuning.player_line_field` off plays them as recorded, and
`player_line_placed` off stops placing them on the field.

## Taunts

Every tackle earns the tackler a taunt at the player brought down, and so do
an interception, a pancake, and carrying the ball for a first down or a long
gain (a CPU carrier; a person's own carrier picks a dance instead). Once the
whistle has gone the player gets up, a CPU player walks over to stand by the
other (`taunt_walking`, `PlayerBrain._think_dead`), and does it:
`Tuning.taunt_chance` of the time (1: always), the last one earned on a play
being the one (`_offer_taunt`). A person can press a face button to do their
player's at once (`HumanController.update_dead`). No taunts after a touchdown
or while a dance is being picked. The next play waits for a taunt: up to
`taunt_window` for the player to get up and over there, then for the gesture.

A tackler says the line with the taunt, not at the tackle: `big` after a sack
or a stop behind the line, else one of the `tackle` lines or the `taunt` line.
Over a man who is down the gesture is done bent over him
(`PlayerAnimator.taunt(kind, lean)`), and every taunt bounces and rocks.

The taunter turns to the other player, does one of the gestures listed under
`taunts` for them in the table and says their `taunt` line. The gestures are
`PlayerAnimator.TAUNTS`, written in `_taunt()` like the other one-shot
gestures (arms only, over whatever the legs are doing). To add one: a name in
`TAUNTS`, a branch in `_taunt()`, and look at it with `tests/taunt_gallery.gd`
on a thin and a fat player (`player=4`, `player=1`): the arms are kept out of
a big belly, which moves them.

## Farts

Now and then somebody on the field breaks wind (`scripts/farts.gd`, reached
as `game.farts`; the "Farts" group of `Tuning`): lined up, running, on the
turf, in the middle of a taunt or a dance. It is comedy only. Nothing about
the play changes, it costs no stamina and there is no button for it.

- **When.** One timer for the whole field (`fart_gap`, 42 to 114 seconds,
  quicker before the snap by `fart_presnap_hurry`) picks somebody in the
  picture, a big body likelier. Four moments have a chance of their own
  (`Farts.maybe`): taking a big hit, being pancaked, the `bow` and `flex`
  taunts, and the scorer's dance. None during play select, halftime or after
  the final whistle. The mascot does it too.
- **Kinds** (`Farts.KINDS`): `squeak`, `toot`, `rip` (long; a trail behind
  somebody running), `wet`, `stutter` and `silent` (a hiss, the biggest
  cloud, and the neighbour's complaint after a pause). A big body leans to
  the heavy ones. The sounds are `assets/audio/fart_<kind>_<n>.ogg`, lower
  and louder the bigger it is (`AudioDirector.fart`).
- **The cloud** (`FieldFx.fart`): sickly green with the team's colour through
  it, from the seat of the pants (`Player.seat_position`); everything else
  about one cloud comes from one number, so it is the same on every machine
  in an online match, where the server alone decides (`NetEvents`). A team
  whose colour is near that green has it lightened (`FieldFx.fart_tints`).
- **Words.** Whoever did it says one of their `fart` lines, `fart_says` of
  the time (a number per player in the table: 1 for somebody who always
  apologises, 0.3 for somebody who says nothing about anything), scaled by
  `Tuning.fart_line_chance`. If they keep quiet, or it was a big or a silent
  one, whoever stands nearest may say their `whiff` line. The mascot says
  nothing. The booth: see "Farts" in `docs/booth.md`.
- **Felt** by the person whose player it was: rumble preset `fart`.
- **Checks:** `tests/fart_check.gd` (headless, seconds);
  `tests/fart_gallery.gd -- out=<folder> [home=<team>] [away=<team>] [only=<text>]`
  (window) saves a picture of every kind at three sizes for both teams.

## Writing lines

- Short. Most are under two seconds; a line said during a play is over before
  the next thing happens, and every character costs credits.
- In character first, football second. The table in `tools/players.json`
  (`character`) says who each one is.
- No gendered words for another player, and nothing that names a detail of
  the game still going to change (the same two rules as the booth's).
- A word of the player's own language is welcome (`Opa!`, `Yalla!`,
  `corazon`); give it a `note`. So is an accent, where the background
  suggests one: it is set in `voice.accent` and comes from the choice of
  voice, never from spelling the line oddly.
- No two players say the same line. A quarterback's `call` lines may be real
  football ("Omaha! Omaha!"); each is one quarterback's only.

## Recording

ElevenLabs, model `eleven_v4`, one take a line, the voice in the table
(`voice.id`; all are library voices). The prompt is the player's
`voice.delivery` tags (for a moment listed under `moment_delivery` in the
table, such as `cheer` and `oof`, the tags given there instead), a space, and
the words exactly as written:
`[grumbling] [annoyed] There. Happy now?`. About one credit per character of
the prompt, tags included (the Bananaz: 114 lines, about 4,600 credits).

1. Generate every line once into one flow per team; save each take as
   `<takes>/<player id>/<line id>.mp3`.
2. `uv run --no-project --with soundfile --with numpy python tools/prep_lines.py <takes>`
   cuts the silence, levels each take (RMS 0.134, as the old quarterback
   lines were) and writes the `.ogg` files. It lists lines with no recording.
3. `uv run --no-project --with faster-whisper --with soundfile --with numpy python tools/check_lines.py`
   transcribes them and lists the takes to listen to.
4. Godot `--headless --path . --import`, then `tests/player_lines_check.gd`.

Flows: Bananaz `GB8mx2VpWZvF0cg6LUC7`, Coconutz `lRC4NpqkBpxCVEtfRowv`, Peachez
`i93XPCSuslcq1e6sDIpI`, Applez `Ju8sPHQ7p3vqsn4cV0Zi`, Berriez
`sn8d1jlOsWhdRIxMe02S`, Grapez `9oECOrayA76U1cn4ECJ7`; the stadium announcer
`Gc504lJo5gtkgDGOqZk1`. A line must have something to say: tags alone
(`[long sigh]`) are refused.

To change one player's voice: set the new `voice` in the table, record their
lines again, and run step 2 with `only=<player id>`.

## Another language

Nothing in the game names a language except `Tuning.voice_language` (`en`).

1. Add the words under the new code beside `en` in the table:
   `"tackle_1": {"en": "There. Happy now?", "de": "So. Zufrieden?"}`. The
   `note` on a line says what the joke leans on; a line that does not travel
   is better replaced by one that fits the character than translated.
2. Pick a voice for that language if the English one does not speak it well,
   and record as above.
3. `tools/prep_lines.py <takes> de` writes `assets/audio/players/de/...`.
4. Set `voice_language` to `de`. A line with no recording in `de` is said in
   English, file by file, so a language can go in a player at a time.

Line ids, moments, taunts and every call in the game stay as they are.

## The stadium announcer

A third voice, on the stadium's loudspeakers: band-limited and echoing off
the stands (the `PA` bus, `AudioDirector.make_buses`). He says plain things.

| He says | When | How often |
|---|---|---|
| "Second down." (`down1`..`down4`) | as the teams go to the huddle (`announce_down`); Jim then adds what is to go | always (`Tuning.pa_calls_downs`) |
| "First down, Bananaz!" (`first_down_<team>`) | `Game.resolve_play`; no "First down." again at the huddle | always |
| "Touchdown, Bananaz!" "Scored by..." and the name | `_start_celebration` | always |
| "Quarterback sacked by..." and the name | `_finish_tackle` | always |
| "Intercepted by..." and the name | `_intercept` | always |
| "Tackle made by..." and the name | `_finish_tackle` | `pa_tackle_chance` |
| "Pass complete to..." and the name | `_complete_pass` | `pa_catch_chance` |
| "Ball carried by..." and the name | a run for a first down or a long gain (`end_play`) | `pa_carry_chance` |
| "Thirty seconds remaining." (`warning`) | the 30-second warning, in place of Jim's | always |
| a silly notice (`silly`) | after the down | `pa_silly_chance` |

His words are in `resources/pa_lines.json`, his recordings in
`assets/audio/pa/<language>/<line id>.ogg`. A message is pieces said one after
another (`AudioDirector.pa(keys)`): a name is one recording per player
(`name_<player id>`), said after a lead-in (`by_tackle`...) that was recorded
trailing off, `pa_join_gap` apart, and the echo runs over the join. A message
with a piece that has no recording is not said at all, so a player nobody
has recorded a name for is simply not named. While he is talking, ordinary
messages are dropped and the ones that matter wait their turn, the latest
only. The booth does not wait for him, except that Jim leaves him the second
it takes to call the down.

`Tuning.pa_enabled` off, and Jim calls the downs and the thirty seconds
himself, as before.

Recording: as for the players, with `[announcing]` in front of every line,
`[announcing] [trailing off, the sentence continues]` in front of a lead-in
and `[announcing] [deadpan]` in front of a silly notice. One take a line
straight into a folder, then
`uv run --no-project --with soundfile --with numpy python tools/prep_lines.py <takes> pa`.
A new player needs a `name_<player id>_1` line and its recording; a new team
its `first_down_` and `touchdown_` lines.

## The audit

`tools\audio_audit.bat [player=<id>]` (or F6 on `tools/audio_audit.tscn`) is
for listening: every player's lines, and their name as the stadium announcer
says it, beside their model. Each line is approved (`A`, which plays the next
one) or asked for again with a note on what is wrong (`R`); a player can be
asked a whole new voice (`V`) with a note on what it should be like. Lines play
through the Field bus as in a match unless "Field sound" is off.

What is marked is kept in `resources/audio_audit.json`, only what is marked:

```json
"big_fuzz_melba": {
  "voice_change": {"note": "older, gruffer", "voice_id": "...", "at": "2026-12-01"},
  "lines": {
    "taunt_1": {"status": "approved", "take": "5f2a9c01d3e4"},
    "oof_1": {"status": "redo", "take": "0b7c...", "note": "too long, just the grunt"}
  }
}
```

`take` is the start of the MD5 of the recording the mark was made on, and
`voice_id` the voice the change was asked about. So nothing is reset by hand
after a re-recording: a line whose file is another take shows as a new take to
be heard again, and a voice change counts as done once the table has another
voice.

To record what was asked for: `tools\audio_audit.bat report` lists the voices
to change and every line to record again with its words and note
(`name_<player id>_1 (announcer)` is a line of `resources/pa_lines.json`).
Change the voice in the table where one is asked for and record all of that
player's lines; record the single lines with the note in mind; install with
`prep_lines.py <takes> only=<player id>` (the announcer's with `pa`).

`tests/audio_audit_check.gd` (headless, seconds) checks the tool against a file
of its own under `user://`.

## The check

`godot --headless --fixed-fps 60 --path . --script res://tests/player_lines_check.gd`
(about four minutes; `-- table` for the table and files alone, seconds):
every character has an entry, a voice of their own and taunts that exist; a
quarterback has all five kinds of quarterback line; a recording is a line of
the table and a recorded player has all of theirs; and in a CPU game lines are
said, somebody taunts and nothing is asked for that has no file. It prints how
often each moment was asked for and said.
