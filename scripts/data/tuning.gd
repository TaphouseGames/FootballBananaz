class_name Tuning
extends Resource
## Every gameplay-feel number in one place. Edit resources/tuning.tres in the inspector.
## Distances are yards (1 unit = 1 yard), times are seconds, speeds are yards/second.

@export_group("Field")
@export var field_length: float = 100.0
@export var end_zone_depth: float = 10.0
## 160 feet, as in the NFL. The plays hold their lateral spacing in yards: after
## changing this, run tools/stretch_plays.py.
@export var field_width: float = 53.33
## Yard line (from own goal) where a new drive starts.
@export var drive_start_yard: float = 25.0
@export var touchback_yard: float = 20.0

@export_group("Rules")
@export var downs_per_series: int = 4
@export var yards_to_gain: float = 30.0
## Game clock in seconds, played as two halves. Only runs while the ball is live.
@export var game_length: float = 360.0
## The first time a half's clock gets down to this many seconds, the play is
## finished and then the game stops for a warning before the next snap or
## kickoff (like the NFL's two-minute warning). 0 turns it off.
@export var warning_time: float = 30.0
## Seconds the warning banner stays up.
@export var warning_banner_time: float = 2.5
@export var touchdown_points: int = 6
@export var safety_points: int = 2
## After a touchdown: one untimed play from this many yards out, worth this much.
@export var conversion_points: int = 2
@export var conversion_distance: float = 3.0
## Seconds the game stays on the try after its whistle (on top of the late hit
## window) before the teams line up for the kickoff.
@export var conversion_linger: float = 5.0

@export_group("Time of day")
## Hours of the day that go by in a minute of a match (Conditions): at 0.1 a
## match of twenty minutes sees two hours of the sun's way.
@export var day_hours_per_minute: float = 0.1
## Hours of the day that go by at halftime, while the teams are in.
@export var halftime_day_hours: float = 0.5

@export_group("Kickoff")
## Yard line (from the kicking team's own goal) the ball is kicked from.
@export var kickoff_yard: float = 35.0
## The kick comes down between these two, in yards from the receiving team's
## goal line (negative = in its end zone)...
@export var kickoff_land_min: float = -5.0
@export var kickoff_land_max: float = 20.0
## ...and within this share of the field's width, around the middle.
@export var kickoff_land_width: float = 0.6
## Seconds the kick is in the air.
@export var kickoff_hang_time: float = 3.4
## Seconds between the line-up and the kick.
@export var kickoff_delay: float = 1.5
## The kicking team lines up this far behind the ball.
@export var kickoff_run_up: float = 2.0
@export var halftime_banner_time: float = 4.0
## Seconds the "overtime" banner stays up before the kickoff that opens
## sudden death (a second half that ends level).
@export var overtime_banner_time: float = 4.0
## After the final whistle the menu waits at least `min` seconds, and for the
## booth to have been silent for `breath`; after `max` it comes up regardless.
@export var game_over_menu_min: float = 3.0
@export var game_over_menu_breath: float = 1.2
@export var game_over_menu_max: float = 60.0

@export_group("Movement")
@export var run_speed: float = 7.6
@export var acceleration: float = 42.0
@export var deceleration: float = 55.0
@export var line_speed_scale: float = 0.86
## Pass rushers lined up within this many yards of the ball count as linemen.
@export var line_depth: float = 1.25
## Near the goal line the defense is squeezed up so that its deepest man and
## zone stay this many yards inside the back of the end zone.
@export var def_back_margin: float = 1.5
@export var carrier_speed_scale: float = 0.97
## The side without the ball runs this much faster, so a man in the clear can
## be run down from behind (see PlayController.chasing_team).
@export var defense_speed_scale: float = 1.05
@export var player_radius: float = 0.5
## Opponents who are not blocking each other keep this much room each, so they
## can brush shoulders but never stand in the same spot.
@export var body_radius: float = 0.4
## Share of the speed two such opponents run into each other with that turns
## into sliding past each other.
@export var body_slip: float = 1.0

@export_group("Body size")
## A footballer is as wide as his or her model: half the breadth of the trunk
## as it stands on the field (PlayerModel.body_half, in yards) is set against
## this, the league's median (tests/body_size_probe.gd prints it), and the
## difference is added to player_radius and body_radius for that player (see
## Player.extra_radius). A player of this breadth is exactly as wide as those
## two say.
@export var body_size_reference: float = 0.34
## How much of that difference counts: 0 makes everybody the same width again.
@export var body_size_weight: float = 1.0
## The most a body is narrower (x) and wider (y) than the median for it, in
## yards of radius.
@export var body_size_limits: Vector2 = Vector2(-0.1, 0.15)
## A footballer reaches as far as he or she is tall: the model's height in
## metres (PlayerModel.body_height) is set against this, the league's median
## (tests/body_size_probe.gd prints it), and this share of how much taller or
## shorter he or she is, kept within the limits, is added to or taken off the
## reach of the hands: for a catch, an interception and a tipped ball (how far
## and how high). See Player.reach_scale. A pass batted at the line needs none
## of it: that is the ball running into the model itself (line_tip_bounce).
@export var body_height_reference: float = 1.75
@export var body_reach_weight: float = 0.6
@export var body_reach_limits: Vector2 = Vector2(-0.08, 0.08)
## What the small get for it (see Player.smallness(): 1 is the smallest the
## limits above allow, narrow and short both; 0 anyone of the median build or
## bigger). There is less of them to get hold of: a tackle on the smallest
## carrier has this much less of a chance.
@export_range(0.0, 1.0) var body_small_tackle_cut: float = 0.12
## And they are harder to stay with: the defender covering the smallest
## receiver is this much later and slower on his or her cuts, and bites on
## them this much more often (on top of the get-open rating).
@export var body_small_open_gain: float = 0.15

## The meter is the stamina bar: sprinting drains it and every move spends a
## share of it (secure_turbo_cost and the *_stamina_cost values under Actions).
@export_group("Turbo")
@export var turbo_speed_multiplier: float = 1.35
## Meter is 0..1. Units per second while held.
@export var turbo_drain: float = 0.42
@export var turbo_refill: float = 0.16
## After emptying the meter it must refill to this before turbo works again.
@export var turbo_restart_threshold: float = 0.2

@export_group("Actions")
@export var dive_speed: float = 13.5
@export var dive_time: float = 0.28
@export var dive_recover_time: float = 1.0
## After getting up from a dive he accelerates at dive_get_up_accel_scale of the
## usual rate, easing back to full over dive_get_up_time seconds of running.
@export var dive_get_up_time: float = 0.8
@export var dive_get_up_accel_scale: float = 0.35
## Human defender: a dive auto-aims at the carrier (or late-hit victim) inside this range.
@export var dive_trigger_range: float = 6.5
@export var shove_radius: float = 2.0
## Minimum dot product between shove direction and the victim (cone width).
@export var shove_arc_dot: float = 0.15
@export var shove_time: float = 0.28
@export var shove_lunge_speed: float = 6.0
@export var shove_knockdown_impulse: float = 10.0
## Shared by spin and stiff arm: seconds before the next one of either kind.
@export var move_cooldown: float = 0.9
## A spin keeps the running line and cannot be steered. Started with the stick
## leaned to one side it also sidesteps that way (spin_juke_distance).
@export var spin_time: float = 0.4
## Yards a juking spin carries him sideways.
@export var spin_juke_distance: float = 2.0
## Window in which tackles against a spinning carrier mostly slide off.
@export var spin_evade_time: float = 0.45
@export var spin_speed_scale: float = 0.85
## How long the arm stays out. The carrier can still steer.
@export var stiff_arm_time: float = 0.5
@export var stiff_arm_speed_scale: float = 0.9
## A carrier who jumps at the wall and presses jump again in the air next to
## it (his middle within wall_kick_range yards of its face, and the stick not
## leaned away from it by wall_kick_lean or more) plants a foot on it and
## flies back infield: wall_kick_angle degrees off the wall, the way he was
## running along it, at wall_kick_speed_scale times his speed for
## wall_kick_time seconds. He leaves it at the height his jump had him at,
## goes up wall_kick_height yards more over the line down to the turf, and
## cannot steer until he lands. On his feet next to the wall with the stick
## leaned at it, one press does both. It shares move_cooldown with the spin
## and the stiff arm.
@export var wall_kick_range: float = 1.2
@export_range(0.0, 1.0) var wall_kick_lean: float = 0.3
@export var wall_kick_angle: float = 45.0
@export var wall_kick_time: float = 0.55
@export var wall_kick_speed_scale: float = 1.35
@export var wall_kick_height: float = 0.6
## Securing the ball (one press): both arms round it, shoulder down, for
## secure_time seconds. He is this much faster for it.
@export var secure_speed_scale: float = 1.15
@export var secure_time: float = 0.6
## Share of the turbo meter a press spends, for a player of 50 endurance (the
## rating scales it, see endurance_drain_low). With less than this left he spends
## what there is, and the move is that much shorter and weaker (its time and
## every one of its effects); with none left the press does nothing. 0 = free.
@export var secure_turbo_cost: float = 0.20
## Share of the stamina meter each of the other moves spends (0 = free), for a
## player of 50 endurance (the rating scales it, see endurance_drain_low). A dive
## out of a jump pays for both. With less than this left he spends what there
## is and the move is that much weaker, down to move_min_strength of a full one
## on an empty meter: a lower jump, a shorter dive, a slower spin and a spin or
## stiff arm that takes less off the tackle.
@export var jump_stamina_cost: float = 0.20
@export var dive_stamina_cost: float = 0.08
@export var spin_stamina_cost: float = 0.10
@export var stiff_arm_stamina_cost: float = 0.10
@export var wall_kick_stamina_cost: float = 0.10
@export_range(0.0, 1.0) var move_min_strength: float = 0.3
## Seconds from the press before he can do it again.
@export var secure_cooldown: float = 2.5
## Multiplies his chance of fumbling when he is tackled.
@export var secure_fumble_scale: float = 0.8
## He runs over a tackler on his feet in front of him with this chance per
## point his strength is above the tackler's, up to the most. "In front" is the
## least dot of his facing with the way to the tackler, and he has to be moving
## at this speed or more. He keeps this share of his speed through it.
@export var secure_truck_chance_per_point: float = 0.018
@export var secure_truck_chance_max: float = 0.75
@export var secure_truck_front_dot: float = 0.5
@export var secure_truck_min_speed: float = 3.0
@export var secure_truck_speed_keep: float = 0.6
## Multiplies the chance against a tackler who dives at his legs.
@export var secure_truck_dive_scale: float = 0.5
## Wrapped up while securing he drags the tackler this much longer, and is this
## much likelier (added to the chance) to shake him off at the end of it.
@export var secure_drag_time_scale: float = 1.25
@export var secure_shake_off_bonus: float = 0.15
@export var knockdown_time: float = 1.1
@export var knockdown_friction: float = 16.0

@export_group("Jump")
@export var jump_time: float = 0.45
## Yards his feet leave the turf at the top, before his juke rating
## (jump_height_scale_low and _high).
@export var jump_height: float = 1.3
## A carrier in the air whose feet are at least this high when a diving tackler
## gets to him goes over the dive. Lower than that he is tackled like any other.
@export var hurdle_clear_height: float = 0.55
## Seconds after landing before the next jump.
@export var jump_cooldown: float = 0.35
## Catch and interception radius multiplier for a player in the air.
@export var jump_catch_radius_scale: float = 1.5
## A jump for a pass that comes down within this many yards carries the player
## toward it.
@export var jump_ball_range: float = 3.5

# TODO(jump-dive): shelved 2026-11-19. Re-enable or delete once we decide whether to keep it.
# The move's code is commented out, so the jump_dive_* and ai_*jump_dive_* values
# do nothing for now, except jump_dive_daze_time and jump_dive_get_up_time (and
# the injury values), which a player flattened against the wall still uses.
@export_group("Jump dive")
## A dive started in the air (dive pressed during a jump) goes this much faster
## than dive_speed.
@export var jump_dive_speed_scale: float = 1.25
## Seconds added to dive_time for one started at the top of the jump; less in
## proportion from lower down.
@export var jump_dive_extra_time: float = 0.14
## He ploughs into the turf: this share of his speed is left for the slide.
@export var jump_dive_landing_speed_scale: float = 0.5
## He lands dazed: this long on the turf, in place of dive_recover_time.
@export var jump_dive_daze_time: float = 2.6
## In place of dive_get_up_time after a daze.
@export var jump_dive_get_up_time: float = 1.2
## Once he is up from a daze he is injured: every rating is multiplied by
## this for the rest of the play and for this many plays after it. Hurting
## himself again while injured only starts that count again.
@export var injury_rating_scale: float = 0.75
@export var injury_plays: int = 1
## Added to dive_tackle_bonus for a tackle made with a jump dive.
@export var jump_dive_tackle_bonus: float = 0.1
## A CPU player who went up meaning to jump dive lets go when this share of
## the jump is left: just past the top.
@export var jump_dive_ai_release: float = 0.5

@export_group("Diving catch")
## Catch and interception radius multiplier for a player diving at the ball.
@export var dive_catch_radius_scale: float = 2.2
## Seconds after hitting the turf that a dive still counts for the catch.
@export var dive_catch_grace: float = 0.2
## A dive at a pass that comes down within this many yards is aimed at it.
@export var dive_ball_range: float = 6.0
## Slowest such dive: a short lunge at a ball that is close.
@export var dive_ball_min_speed: float = 5.0
## Defenders within this many yards of a diving receiver, or of the spot the
## ball comes down, reduce his catch chance (in place of cover_radius).
@export var dive_cover_radius: float = 5.0
## Chance removed by one defender right on him (in place of cover_penalty; no shielding).
@export var dive_cover_penalty: float = 0.65
## Each defender after the first inside this range takes off dive_crowd_penalty more.
@export var dive_crowd_radius: float = 3.0
@export var dive_crowd_penalty: float = 0.15

@export_group("Passing")
## Pass power runs from 0 (lob) to 1 (bullet) and sets the flat speed between
## these two. Gravity is fixed, so a slower pass flies longer and arcs higher.
@export var pass_lob_speed: float = 16.0
@export var pass_bullet_speed: float = 32.0
## Holding a pass button this long or less is a tap: power 0.
@export var pass_tap_time: float = 0.12
## Holding this long is full power; the ball is thrown without waiting for release.
@export var pass_charge_time: float = 0.45
@export var pass_gravity: float = 22.0
@export var pass_release_height: float = 1.9
@export var pass_catch_height: float = 1.3
## A receiver is never led by more than this long a flight: about what the
## longest lob in anyone's range takes.
@export var pass_max_lead_time: float = 4.0
## A pass in the air longer than `from` seconds is put further along the
## receiver's run than his pace takes him, so that he catches it on the run and
## does not wait for it: by this share of the ground sprinting gains him while
## it is in the air, in full from `full` seconds. A lead pass goes on from there.
@export var pass_deep_lead_share: float = 0.6
@export var pass_deep_lead_from: float = 1.0
@export var pass_deep_lead_full: float = 2.0
## Throwing it away: flat speed of the ball, how many yards past the sideline it
## comes down (over the wall, in the stands), and how many yards downfield of
## the quarterback.
@export var throwaway_speed: float = 24.0
@export var throwaway_past_sideline: float = 4.0
@export var throwaway_downfield: float = 12.0
## Seconds after letting go of turbo before the QB's feet are set again. 0 = at
## once. Only turbo unsets them: moving about without it never does. For show
## only (his stance and the acrobatic throw): a pass is no
## less accurate without them.
@export var pass_set_feet_time: float = 1.2
## Pump fake: the right bumper let go within pump_tap_time of going down, with
## no pass button held. The arm goes for pump_time, and he cannot do it again
## for pump_cooldown.
@export var pump_tap_time: float = 0.2
@export var pump_time: float = 0.3
@export var pump_cooldown: float = 0.8
## Chance that a coverage defender (or a rusher close enough to jump at it)
## bites on a pump fake, before his coverage rating; for how long he is out of
## the play; scale for a deep zone; and what each further fake on the same play
## is worth next to the one before.
@export var pump_bite_chance: float = 0.35
@export var pump_bite_time_min: float = 0.6
@export var pump_bite_time_max: float = 1.1
@export var pump_deep_scale: float = 0.5
@export var pump_repeat_scale: float = 0.5
## Hit as he throws. A quarterback winding up when the tackler gets there gets
## the ball away this often (times hit_throw_dive_scale against a dive or a big
## hit); wrapped up, a pass button always gets it away. Such a throw is clean
## hit_throw_clean_chance of the time (low and high by his strength); otherwise
## it floats, comes down at between these shares of the way to where he aimed,
## and misses by up to hit_throw_error more yards per yard thrown.
@export var hit_throw_chance: float = 0.5
@export var hit_throw_dive_scale: float = 0.6
@export var hit_throw_clean_chance_low: float = 0.08
@export var hit_throw_clean_chance_high: float = 0.35
@export var hit_throw_short_min: float = 0.45
@export var hit_throw_short_max: float = 0.8
@export var hit_throw_error: float = 0.3
@export var hit_throw_power: float = 0.25
## A pass on its way up out of the passer's hand is batted by whatever of a
## defender it runs into: his hands, his arms, his head, his body, as he is
## posed at that moment (PlayerAnimator.ball_blockers). Nothing is rolled for.
## The ball is this thick (its radius, in yards). It comes off him like a ball
## off anything: of its pace into him it keeps line_tip_bounce, back the other
## way, and of its pace along him line_tip_keep.
@export var line_tip_ball_radius: float = 0.12
@export_range(0.0, 1.0) var line_tip_bounce: float = 0.35
@export_range(0.0, 1.0) var line_tip_keep: float = 0.75
## A throw on the run is an acrobatic one (a spin, a leap, a fade): how long
## the move lasts, and the slow-motion beat and camera kick at full sprint.
@export var flair_time: float = 0.5
@export var flair_stop_scale: float = 0.6
@export var flair_camera_punch: float = 5.0
## Chance that a pass to a receiver on the move is led too far, and by how many
## yards past the furthest he could sprint to. He has to jump or dive to get
## there.
@export var pass_overlead_chance: float = 0.15
@export var pass_overlead_min: float = 2.0
@export var pass_overlead_max: float = 5.0
## Lead pass: the ball goes further along the receiver's run, by this share of
## the ground he can make up by sprinting while it is in the air plus `base`
## yards, and never more than `max`. He has to speed up to get there.
@export var pass_lead_share: float = 0.5
@export var pass_lead_base: float = 0.3
@export var pass_lead_max: float = 5.0
## A lead pass multiplies pass_overlead_chance by this, and can miss long or
## short by up to this share of the extra lead (long twice as far as short).
@export var pass_lead_overlead_scale: float = 2.6
@export var pass_lead_error: float = 0.6
## Underthrown pass: whatever his route, the ball comes down short of where the
## receiver is as it is thrown, on the line from him to the quarterback, by this
## share of the ground he could cover while it is in the air: at least `min`
## yards, never more than `max`. He has to stop and come back for it.
@export var pass_under_share: float = 0.3
@export var pass_under_min: float = 2.0
@export var pass_under_max: float = 4.0
## An underthrown pass can come up shorter still, by up to this share of that.
@export var pass_under_error: float = 0.4
## A lead looks at the nearest defender within `range` yards of the receiver:
## one ahead of him on his run shortens it by up to this share, one trailing
## him lengthens it.
@export var pass_place_cover_range: float = 5.0
@export var pass_place_cover_scale: float = 0.35
## Reach of a receiver on his feet. Jumping and diving reach further.
@export var catch_radius: float = 1.6
## Over the last part of its flight the ball bends toward the hands of whoever
## is about to make a play on it. Looks only: the catch is decided as before.
@export var catch_guide_time: float = 0.3
## Seconds the hands take to bring a caught ball in.
@export var catch_blend_time: float = 0.18
@export var catch_base_chance: float = 0.97
## Defenders closer than this to the receiver reduce the catch chance.
@export var cover_radius: float = 3.5
## Chance removed by one defender standing right on the receiver.
@export var cover_penalty: float = 0.85
## How fast that penalty falls away with distance: 1 = evenly out to
## cover_radius, more = a man right on him costs far more than one a step off.
@export var cover_penalty_curve: float = 1.2
## Share of that penalty a receiver takes off by shielding the ball: he is
## standing still or coming back to it, and the defender is behind him.
@export var cover_shield: float = 0.4
## Share added to that penalty for a defender who has got in front of such a
## receiver, between him and the ball.
@export var cover_front: float = 0.25
@export var catch_min_chance: float = 0.18
## A pass that comes down off the spot the quarterback aimed at (his accuracy:
## see accuracy_error_low) is harder to hold on to, even for a man who gets to
## it: catch chance lost per yard it missed by, beyond the first pass_miss_free.
@export var pass_miss_free: float = 1.0
@export var pass_miss_penalty: float = 0.1
@export var defender_catch_radius: float = 1.7
## Interception chance when the receiver fails the catch and a defender is at the ball.
@export var interception_chance: float = 0.18
## Interception chance when no receiver is near the ball at all.
@export var interception_chance_open: float = 0.5
## Interception chance for a defender within reach of the ball and squarely in
## front of a receiver who waits for it or comes back to it. Rolled before the
## receiver's catch; less the further round to the side the defender is.
@export var interception_chance_front: float = 0.12
## Chance removed by each defender in the air within reach of the ball.
@export var contest_penalty: float = 0.15
## A pass nobody held on to stays in the air, and live, until it lands. Dropped
## by the receiver it keeps this share of its flat speed and pops up a little...
@export var tip_drop_speed_share: float = 0.25
@export var tip_drop_up_min: float = 2.5
@export var tip_drop_up_max: float = 4.5
## ...batted by a defender it goes up higher, and anywhere.
@export var tip_bat_speed_min: float = 2.0
@export var tip_bat_speed_max: float = 6.0
@export var tip_bat_up_min: float = 4.0
@export var tip_bat_up_max: float = 7.0
## Chance that a man within reach of a tipped ball comes down with it (on the
## offense, on the defense), and how high it can be for a man on his feet to
## get a hand on it. One try a team.
@export var tip_catch_chance: float = 0.35
@export var tip_intercept_chance: float = 0.12
@export var tip_catch_height: float = 2.2
## Seconds after a tip before anyone can get a hand on it again.
@export var tip_retry_time: float = 0.3
## How many of each team go for a tipped ball.
@export var ai_tip_chasers: int = 2

## Run plays: a runner within `handoff_reach` yards of the quarterback is handed
## the ball, which takes `handoff_time` seconds to change hands. Further away it
## is tossed to him at `toss_speed`, on an arc `toss_height` yards high for
## every yard it travels.
@export var handoff_reach: float = 1.8
@export var handoff_time: float = 0.12
@export var toss_speed: float = 13.0
@export var toss_height: float = 0.12

## Laterals: the carrier pitches the ball to the nearest teammate on his feet
## within `lateral_range` yards who is level with him or behind him (up to
## `lateral_forward_slack` yards ahead still counts as level). He cannot pitch
## again for `lateral_cooldown` seconds after the ball gets there.
@export var lateral_range: float = 14.0
@export var lateral_forward_slack: float = 0.25
@export var lateral_cooldown: float = 0.15
## Chance the pitch goes wrong and is a fumble: the base, more with a tackler
## hanging on him, more for every defender within `lateral_pressure_radius`
## yards of the teammate or of the ball's way to him, and more the further
## past `lateral_safe_range` it has to go (`lateral_long_fumble_add` at the
## full range).
@export var lateral_fumble_chance: float = 0.03
@export var lateral_grasp_fumble_add: float = 0.3
@export var lateral_pressure_radius: float = 2.5
@export var lateral_pressure_fumble_add: float = 0.15
@export var lateral_safe_range: float = 7.0
@export var lateral_long_fumble_add: float = 0.15
## The pitch man: a teammate who follows the carrier this many yards behind
## and to the side, ready for it. A quarterback has to have run with the ball
## for `lateral_trail_tuck_time` seconds behind the line before he gets one.
@export var lateral_trail_back: float = 3.5
@export var lateral_trail_side: float = 4.5
@export var lateral_trail_tuck_time: float = 0.3
## A CPU carrier pitches with a tackler `ai_lateral_lead` seconds away and a
## pitch man who has `ai_lateral_open` yards to himself, with this chance for
## each tackler (the second for the sharper team), and with
## `ai_lateral_grasp_chance` once he is wrapped up. With the clock run out and
## points needed he always does.
@export var ai_lateral_lead: float = 0.25
@export var ai_lateral_open: float = 5.0
@export var ai_lateral_chance: float = 0.08
@export var ai_edge_lateral_chance: float = 0.3
@export var ai_lateral_grasp_chance: float = 0.1

@export_group("Tackling")
@export var tackle_radius: float = 1.1
@export var dive_tackle_radius: float = 1.5
@export var tackle_base_chance: float = 0.74
@export var dive_tackle_bonus: float = 0.2
@export var tackle_retry_time: float = 0.6
## A carrier lying on the turf with the ball is down once an opponent on his
## feet or in a dive is this close to him. Untouched he gets up and plays on.
@export var down_touch_radius: float = 1.2
## Tackle chance multiplier for a defender who is tied up by a blocker.
@export var blocked_tackle_scale: float = 0.5
## While the ball is live a dive takes out one man who is not the carrier and
## no more: it keeps this share of its speed once it has flattened him.
@export_range(0.0, 1.0) var dive_hit_speed_keep: float = 0.3
## A man who is blocking mostly holds against a dive: it flattens him with this
## chance, times the diver's strength rating and the blocker's blocking rating
## (the scales below). Otherwise the diver bounces off him and is on the turf
## for dive_stuffed_time seconds. 0 = a blocker is never taken out by a dive.
@export var dive_blocker_chance: float = 0.25
@export var dive_blocker_strength_scale_low: float = 0.4
@export var dive_blocker_strength_scale_high: float = 1.6
@export var dive_blocker_blocking_scale_low: float = 1.6
@export var dive_blocker_blocking_scale_high: float = 0.4
@export var dive_stuffed_time: float = 1.1
@export var broken_tackle_stun: float = 0.75
@export var tackle_knockdown_impulse: float = 8.0

@export_group("Ratings")
## Each pair is the value for a player rated 0 and one rated 100; ratings in
## between blend linearly, so 50 sits halfway.
## Run speed multiplier.
@export var speed_scale_low: float = 0.60
@export var speed_scale_high: float = 1.14
## Stamina multiplier: how fast sprinting drains the meter and what every move
## costs (see Player.stamina_cost).
@export var endurance_drain_low: float = 1.5
@export var endurance_drain_high: float = 0.5
## Catch chance multiplier (interception chance too).
@export var catch_scale_low: float = 0.8
@export var catch_scale_high: float = 1.1
## Tackle chance multiplier while the carrier's spin window is active (juke rating).
## A little weaker than the stiff arm: the spin works on every side and can juke.
@export var spin_tackle_scale_low: float = 0.7
@export var spin_tackle_scale_high: float = 0.16
## Tackle chance multiplier for a tackler who runs into a stiff arm (strength rating).
@export var stiff_arm_tackle_scale_low: float = 0.6
@export var stiff_arm_tackle_scale_high: float = 0.1
## Tackle chance multiplier while a carrier springs off the wall (juke rating):
## the tackler who had him pinned to it goes by.
@export var wall_kick_tackle_scale_low: float = 0.7
@export var wall_kick_tackle_scale_high: float = 0.2
## Multiplies jump_height (juke rating). With hurdle_clear_height this is what
## decides how much of his jump a carrier spends above a diving tackler.
@export var jump_height_scale_low: float = 0.5
@export var jump_height_scale_high: float = 1.15
## Longest throw in yards. A pass aimed further comes up short.
@export var pass_range_low: float = 28.0
@export var pass_range_high: float = 62.0
## Bullet pass speed multiplier.
@export var pass_speed_scale_low: float = 0.85
@export var pass_speed_scale_high: float = 1.15
## Yards a pass can miss by per yard thrown.
@export var accuracy_error_low: float = 0.12
@export var accuracy_error_high: float = 0.015
## A deep ball is harder to put on the spot: the error per yard above is as it
## is up to accuracy_deep_from yards thrown, and grows to accuracy_deep_scale
## times that at accuracy_deep_full yards and beyond. 1 = no further than its
## distance alone makes it.
@export var accuracy_deep_from: float = 15.0
@export var accuracy_deep_full: float = 45.0
@export var accuracy_deep_scale: float = 3.0
## Multiplies pass_overlead_chance.
@export var accuracy_overlead_scale_low: float = 1.5
@export var accuracy_overlead_scale_high: float = 0.5
## Tackle chance multiplier from the carrier's strength.
@export var strength_tackle_scale_low: float = 1.1
@export var strength_tackle_scale_high: float = 0.9
## Tackle chance multiplier from the tackler's tackling rating.
@export var tackling_scale_low: float = 0.85
@export var tackling_scale_high: float = 1.15
## Multiplies the time it takes to shed a block: the blocker's blocking rating...
@export var blocking_shed_scale_low: float = 0.7
@export var blocking_shed_scale_high: float = 1.3
## ...and the strength of the man being blocked.
@export var strength_shed_scale_low: float = 1.3
@export var strength_shed_scale_high: float = 0.7
## Multiply block_pancake_chance: the blocker's blocking rating and the strength
## of the man he is blocking.
@export var pancake_blocking_scale_low: float = 0.4
@export var pancake_blocking_scale_high: float = 1.6
@export var pancake_strength_scale_low: float = 1.6
@export var pancake_strength_scale_high: float = 0.4
## Multiplies ai_move_mistime_chance and ai_move_wrong_side_chance (juke rating).
@export var move_mistime_scale_low: float = 1.6
@export var move_mistime_scale_high: float = 0.4
## Speed multiplier for a quarterback running with the ball tucked or past the
## line: he is not built like a running back.
@export var qb_run_speed_scale: float = 0.94
## A CPU quarterback's taste for running, from his speed: multiplies
## ai_qb_keeper_chance. A pocket passer
## hardly ever goes; a quick one goes often. Below zero counts as never.
@export var qb_mobility_scale_low: float = -1.0
@export var qb_mobility_scale_high: float = 3.0
## Multiply ai_cover_lag and ai_cover_cut_slow: the defender's coverage rating...
@export var coverage_scale_low: float = 1.4
@export var coverage_scale_high: float = 0.6
## ...and the get-open rating of the receiver he is covering.
@export var get_open_scale_low: float = 0.7
@export var get_open_scale_high: float = 1.3
## Multiply ai_cover_bust_chance: the receiver's get-open rating and the
## defender's coverage rating.
@export var bust_get_open_scale_low: float = 0.4
@export var bust_get_open_scale_high: float = 1.6
@export var bust_coverage_scale_low: float = 1.6
@export var bust_coverage_scale_high: float = 0.4
## A receiver working open after his route: seconds between looks for a better
## spot, yards of error in judging each spot, and his speed multiplier.
@export var get_open_rethink_low: float = 1.0
@export var get_open_rethink_high: float = 0.3
@export var get_open_noise_low: float = 3.0
@export var get_open_noise_high: float = 0.0
@export var get_open_speed_scale_low: float = 0.7
@export var get_open_speed_scale_high: float = 1.0
## Seconds a wrapped-up carrier drags his tackler before going down. Negative
## counts as none, so only carriers stronger than average drag anyone.
@export var drag_time_low: float = -0.9
@export var drag_time_high: float = 0.9
## Chance that the drag ends with the tackler shaken off instead.
@export var shake_off_chance_low: float = -0.35
@export var shake_off_chance_high: float = 0.35

## Chance that a tackle knocks the ball loose.
@export var fumble_chance_low: float = 0.153
@export var fumble_chance_high: float = 0.027
## A pass that has been caught (or picked off) is only his once he has held it
## for possession_time seconds or run possession_run yards with it (two steps
## at speed). Brought down before that he cannot fumble: the ball either stays
## with him or (catch_breakup_chance, times fumble_big_hit_scale on a dive or a
## big hit) comes out as a pass that is still in the air, incomplete when it
## lands.
@export var possession_time: float = 0.5
@export var possession_run: float = 3.0
@export var catch_breakup_chance: float = 0.2

@export_group("Fumbles")
## Multiplies the fumble chance on a dive or shove tackle.
@export var fumble_big_hit_scale: float = 1.5
## Flat speed the ball leaves the carrier at, and how fast it pops upward.
@export var fumble_pop_speed_min: float = 3.0
@export var fumble_pop_speed_max: float = 8.0
@export var fumble_pop_up_min: float = 2.5
@export var fumble_pop_up_max: float = 6.0
## How much of the carrier's own speed the ball keeps.
@export var fumble_carry_share: float = 0.5
## Degrees either side of the direction of the hit the ball can come out at: a
## standing big hit, a diving one, and a ball that comes out as he is wrestled
## down.
@export var fumble_spread_high: float = 70.0
@export var fumble_spread_low: float = 35.0
@export var fumble_spread_wrap: float = 150.0
## Nobody can get hold of the ball for this long after it comes out or is
## bobbled, nor while it is higher off the turf than this.
@export var fumble_pickup_delay: float = 0.3
@export var fumble_pickup_height: float = 1.4
## How close a player on his feet has to be to scoop it up, and one diving to
## fall on it.
@export var fumble_scoop_radius: float = 1.0
@export var fumble_dive_radius: float = 1.6
## Chance that a scoop comes off (times his catching), less this much for every
## yard per second the ball is moving. Falling on it is surer.
@export var fumble_scoop_chance: float = 0.6
@export var fumble_scoop_speed_penalty: float = 0.05
@export var fumble_dive_chance: float = 0.85
## A miss knocks the ball away at up to this speed, and he cannot try again for
## this long.
@export var fumble_bobble_speed: float = 5.0
@export var fumble_retry_time: float = 0.5
## A ball nobody has got hold of after this long is whistled dead where it lies.
@export var fumble_dead_time: float = 8.0
## Seconds before a CPU player right there and looking at it sees the ball is
## out...
@export var ai_fumble_notice_min: float = 0.1
@export var ai_fumble_notice_max: float = 0.35
## ...plus up to this much for one who is ai_fumble_notice_range yards away or
## has his back to it.
@export var ai_fumble_notice_far: float = 1.2
@export var ai_fumble_notice_range: float = 20.0
## Chance that he has no idea (more likely with his back to it), and how much
## longer it then takes him.
@export var ai_fumble_clueless_chance: float = 0.3
@export var ai_fumble_clueless_time_min: float = 1.2
@export var ai_fumble_clueless_time_max: float = 2.8
## A ball this close in front of him he sees whatever else he was doing.
@export var ai_fumble_wake_range: float = 3.5
## How many on each team go for the ball; the rest who have seen it come over
## and block.
@export var ai_fumble_chasers: int = 3
## This close to the ball he decides once whether to dive on it: the chance with
## room to pick it up, and with an opponent as close as ai_fumble_contest_range.
@export var ai_fumble_dive_range: float = 2.4
@export var ai_fumble_dive_chance: float = 0.3
@export var ai_fumble_dive_contested: float = 0.6
@export var ai_fumble_contest_range: float = 3.5

@export_group("Dragging")
## Drags shorter than this do not happen: the carrier just goes down.
@export var drag_min_time: float = 0.2
## Multiplies the drag time after a dive or a shove.
@export var drag_big_hit_scale: float = 0.5
## Carrier speed multiplier with a tackler hanging on.
@export var drag_speed_scale: float = 0.38
## How far behind the carrier the tackler hangs.
@export var drag_hold_distance: float = 0.8

@export_group("Blocking")
## Speed multiplier for a defender tied up by a blocker.
@export var block_slow_factor: float = 0.22
@export var block_shed_time_min: float = 1.3
@export var block_shed_time_max: float = 3.0
## How long a beaten blocker stays on the ground.
@export var block_beaten_time: float = 0.9
@export var block_immune_time: float = 1.2
## Run plays only: chance, each time a block is made, that the blocker puts his
## man on the ground (before ratings), how far into the block it happens, and
## how long the defender stays down.
@export var block_pancake_chance: float = 0.1
@export var block_pancake_time_min: float = 0.2
@export var block_pancake_time_max: float = 0.7
@export var block_pancake_down_time: float = 2.5
## A lead blocker (a blocker with a path drawn for him on a run play) leaves
## his path for the first defender nobody is blocking who comes within this
## many yards.
@export var ai_lead_block_range: float = 3.5
## Run plays aimed inside: the hole is where the back's path crosses the line
## of scrimmage, if that is within this many yards of the ball. A play that
## goes wider (a toss, a sweep) has no hole and is blocked as before.
@export var hole_max_width: float = 7.0
## Such a play is blocked for its hole (PlayController._assign_run_blocks): the
## hole is moved to the nearest gap between two linemen, every lineman is one
## side of it or the other and has a man on his side, and he stands inside and
## behind that man, never nearer the middle of the lane than `hole_lane_half`
## yards (to the edge of his body).
@export var hole_lane_half: float = 1.0
## The hole moves to a gap only if one is within this many yards of where the
## path is drawn, and a lineman with nobody over him goes up to a defender no
## deeper than `hole_climb_depth` yards.
@export var hole_snap_range: float = 1.5
@export var hole_climb_depth: float = 7.0
## A block within `hole_range` yards of the hole is rolled once: the blocker's
## blocking rating minus the defender's strength (as a share of 100) plus
## `hole_drive_base`, plus or minus `hole_drive_luck`. At zero or less the block
## is lost and the defender is moved away from the hole at `hole_drive_lost`
## yards a second, which he mostly walks back; just above zero at
## `hole_drive_min`, and at `hole_drive_full` or more at `hole_drive_speed`.
## A lead blocker (the fullback through the hole) comes with a run at his man:
## `hole_lead_bonus` is added to his roll.
@export var hole_range: float = 6.0
@export var hole_lead_bonus: float = 0.25
@export var hole_drive_lost: float = 0.8
@export var hole_drive_min: float = 3.0
@export var hole_drive_speed: float = 5.0
@export var hole_drive_base: float = 0.25
@export var hole_drive_luck: float = 0.15
@export var hole_drive_full: float = 0.45
## He is taken sideways until he is this far from the middle of the lane (the
## next man out on the same side a body further), and downfield at
## `hole_drive_forward` yards a second, no further from the line than
## `hole_drive_depth`. The person's own defender goes at
## `hole_drive_human_scale` of the speed.
@export var hole_clear_width: float = 2.4
@export var hole_drive_forward: float = 1.0
@export var hole_drive_depth: float = 4.5
@export var hole_drive_human_scale: float = 0.5
## Seconds after the snap: no block won at the hole is shed before
## `hole_hold_time`, and at `hole_close_time` the blockers stop moving their
## men, so the hole closes on a back who is late.
@export var hole_hold_time: float = 1.6
@export var hole_close_time: float = 2.1
## Tackle chance multiplier for a defender tied up in a block at the hole (in
## place of blocked_tackle_scale).
@export var hole_blocked_tackle_scale: float = 0.15
## The person's back behind the line with the stick pushed upfield is pulled
## sideways toward the middle of the open lane this hard (next to the 1 of the
## stick). Leaning the stick sideways by `hole_magnet_release` or more switches
## it off.
@export var hole_magnet: float = 0.35
@export var hole_magnet_release: float = 0.6
## Neither the person's back nor a CPU back is pulled toward a lane whose
## middle is further than this to one side of him.
@export var hole_pull_range: float = 2.5
## A back who crosses the line inside a lane at least `hole_burst_min_width`
## yards wide (clear of bodies) before `hole_close_time` runs this much faster
## for `hole_burst_time` seconds.
@export var hole_burst_speed: float = 1.25
@export var hole_burst_time: float = 0.6
@export var hole_burst_min_width: float = 1.6
## Draws the lane, who blocks whom and which way each man is being moved
## (scripts/hole_debug.gd).
@export var hole_debug: bool = false
## CPU back behind the line on such a play: a lane at least `ai_hole_min_room`
## yards wide pulls him toward its middle this hard (next to the 1 that takes
## him straight upfield), and he does not steer away from the men his blockers
## have at the hole. With no such lane he runs as usual.
@export var ai_hole_read: bool = true
@export var ai_hole_min_room: float = 1.1
@export var ai_hole_pull: float = 1.6

@export_group("Impact Feel")
## Real-time seconds of hit-stop on a tackle.
@export var hit_stop_time: float = 0.09
@export var hit_stop_time_scale: float = 0.05
## Camera trauma (0..1) added per event.
@export var tackle_shake: float = 0.75
@export var shove_shake: float = 0.4
@export var shake_decay: float = 2.2
@export var shake_max_offset: float = 1.1
## A player flashes for a moment when he gets the ball (white) and when he
## loses it (red): seconds it lasts and how strong it starts, 0..1.
@export var flash_time: float = 0.4
@export var possession_flash: float = 0.4
@export var fumble_flash: float = 0.55

@export_group("Rumble")
## The gamepad shakes with what happens to the person's player (see Rumble for
## what each moment feels like). Off stops it all.
@export var rumble_enabled: bool = true
## Scales every rumble, 0..1, and how much of a hit comes through when the
## person's player was not part of it (0 = none).
@export var rumble_strength: float = 1.0
@export var rumble_others: float = 0.2

@export_group("Audio")
## Off silences everything (the calls still count, for the tests).
@export var audio_enabled: bool = true
## Bus levels in dB: everything, hits and whooshes, the crowd, the quarterback
## and the huddle, and the menu blips.
@export var audio_master_db: float = 0.0
@export var audio_sfx_db: float = 0.0
@export var audio_crowd_db: float = -5.0
@export var audio_voice_db: float = -2.0
@export var audio_ui_db: float = -14.0
## The broadcast music (`music_*`): its bus level in dB, its linear volume, the
## level it ducks to while Jim or Tony is talking, and seconds to fade in or out.
@export var audio_music_db: float = -6.0
@export var audio_music_level: float = 1.0
@export var audio_music_duck: float = 0.35
@export var audio_music_fade: float = 0.8
## Linear volume (0..1) of the steady crowd murmur, of the roar at full
## excitement, of a chant and of the huddle's muttering.
@export var audio_crowd_bed_level: float = 0.45
## The share of the crowd's murmur lost in the gloomiest weather (people have
## gone home, and the rest are under their coats).
@export var audio_crowd_weather_cut: float = 0.3
## How loud the hardest rain, hail and (for snow) wind are.
@export var audio_weather_level: float = 0.42
@export var audio_crowd_roar_level: float = 0.9
@export var audio_chant_level: float = 0.7
@export var audio_huddle_level: float = 0.6
## Linear volume of the announcer.
@export var audio_announcer_level: float = 1.0
## The announcer's remarks on a play ("What a catch!"): real seconds he waits
## between two of them, and a scale on how often he makes one (0 = never).
@export var audio_remark_gap: float = 8.0
@export var audio_remark_scale: float = 1.0
## Tony, the color commentator: his linear volume, the real seconds he waits
## between two quips and before saying the same line again, a scale on how often
## he has one (0 = never), and the chance of idle chatter while a play is picked.
@export var audio_color_level: float = 1.0
@export var audio_color_gap: float = 10.0
@export var audio_color_repeat_gap: float = 120.0
@export var audio_color_scale: float = 1.0
@export var audio_color_idle_chance: float = 0.25
## The booth's stories (BoothStory), told a chapter at a time in the huddle: on
## or off, the most chapters of all threads in one match (each thread has its
## own share, BoothStory.PER_MATCH), the huddles that go by before the first
## and between two, the chance of one in a huddle where it may come, and how
## much of the idle chatter is noises from the closet while the commissioner
## is in it.
@export var story_enabled: bool = true
@export var story_per_match: int = 3
@export var story_first_huddle: int = 4
@export var story_huddle_gap: int = 8
@export_range(0.0, 1.0) var story_chance: float = 0.35
@export_range(0.0, 1.0) var story_captive_chance: float = 0.35
## In a game of the season: how often the broadcast opens with a word about
## the season in place of a usual opening (a playoff game always opens with
## its own), and how much of the idle chatter is about the season, the
## playoffs or the cup.
@export_range(0.0, 1.0) var season_intro_chance: float = 0.5
@export_range(0.0, 1.0) var season_idle_chance: float = 0.35
## How much of the idle chatter is about the mascots.
@export_range(0.0, 1.0) var mascot_idle_chance: float = 0.12
## His idle chatter is about a rout when the margin is at least this many
## points, and about a tight one in the second half within this many.
@export var audio_blowout_points: int = 17
@export var audio_close_points: int = 7
## The booth warns that the half or the game is nearly over with no more than
## this many plays' worth of clock left.
@export var audio_late_plays: float = 3.0
## Jim and Tony on the main menu (MenuBooth). Seconds the menu is up before they
## welcome the person; seconds a button has to stay highlighted before they
## remark on it, and the same for EXIT, which Tony cannot bear; seconds before
## the same kind of remark may come again, and the same for EXIT; the chance of
## a remark on a highlighted button and on a change in the team select; seconds
## without input before they wonder if anyone is there; and the longest the
## game waits for their last word before it quits or the match loads.
@export var menu_voice_welcome_delay: float = 1.2
@export var menu_voice_dwell: float = 0.55
@export var menu_voice_exit_dwell: float = 0.15
@export var menu_voice_repeat_gap: float = 7.0
@export var menu_voice_exit_gap: float = 1.5
@export var menu_voice_highlight_chance: float = 0.7
@export var menu_voice_select_chance: float = 0.45
@export var menu_voice_idle_time: float = 25.0
@export var menu_voice_exit_wait: float = 2.5
@export var menu_voice_go_wait: float = 1.5
## A touchdown is a walk-in when no defender on his feet is within this many
## yards of the scorer, and a long one when the play gained at least this many.
@export var audio_walk_in_yards: float = 6.0
@export var audio_long_score_yards: float = 25.0
## A completed pass play gaining at least this many yards lights the defense up.
@export var audio_hot_pass_yards: float = 20.0
## A completion thrown at least this far past the line is a great throw.
@export var audio_deep_throw_yards: float = 25.0
## Crowd excitement lost per second once nothing is happening.
@export var audio_crowd_decay: float = 0.22
## Chance the crowd starts a chant while a play is being picked.
@export var audio_chant_chance: float = 0.35

@export_group("Pregame intro")
## The broadcast opening before the first kickoff of a match started from the
## main menu. Off goes straight to the kickoff.
@export var intro_enabled: bool = true
## Seconds of fanfare before the booth starts talking.
@export var intro_voice_delay: float = 0.7
## The intro lasts at least this long, ends this long after the booth's last
## word, and never runs past the maximum.
@export var intro_min_time: float = 4.0
@export var intro_tail: float = 0.45
@export var intro_max_time: float = 12.0
## How long it lasts when there is nothing to hear (audio off).
@export var intro_silent_time: float = 5.0
## Seconds the camera takes over its whole move.
@export var intro_shot_time: float = 10.0

@export_group("Halftime show")
## The halftime report: the score, the team stats and a word from the booth.
## Off (and with the CPU playing both teams) it is the plain banner, for
## `halftime_banner_time`.
@export var halftime_show_enabled: bool = true
## Seconds the report stays up. If the booth is still talking it waits for the
## end of the sentence, but never past the maximum.
@export var halftime_show_time: float = 10.0
@export var halftime_show_max: float = 12.5
## Seconds of buzzer before the booth starts talking.
@export var halftime_voice_delay: float = 0.9
## How often one of the booth's non sequiturs comes up even though the half
## gave them something to talk about.
@export_range(0.0, 1.0) var halftime_random_chance: float = 0.15
## What the booth takes for a rout (a lead of this many), a tight one (within
## this many) and a defensive struggle (no more than this many points in all).
@export var halftime_blowout_points: int = 21
@export var halftime_close_points: int = 3
@export var halftime_slugfest_points: int = 7
## A comeback: a team that trailed by the first is now within the second.
@export var halftime_comeback_from: int = 14
@export var halftime_comeback_to: int = 7
## One team has had the ball this share of the half.
@export_range(0.5, 1.0) var halftime_possession_share: float = 0.65
## A big day in the air or on the ground: this many yards that way between the
## two teams, and this many times what they have the other way.
@export var halftime_big_yards: int = 100
@export var halftime_big_yards_ratio: float = 2.0
## Giveaways, late hits and dives between the two teams that get a mention.
@export var halftime_turnovers: int = 3
@export var halftime_late_hits: int = 3
@export var halftime_dives: int = 12
## A run this long gets a mention, and so does a player with this many touchdowns.
@export var halftime_long_run: int = 40
@export var halftime_star_tds: int = 2

@export_group("Turf FX")
@export var blood_enabled: bool = true
## Drops sprayed by a tackle, and by a shove or dive that flattens someone.
@export var blood_drops_tackle: int = 17
@export var blood_drops_knockdown: int = 8
## Splats, cleat prints and scuffs kept on the field: more of each than a game
## leaves, so they all stay to the end. Past this the oldest is reused.
@export var max_blood_splats: int = 6000
@export var max_footprints: int = 40000
@export var max_scuffs: int = 6000
## Distance run between cleat prints.
@export var footprint_stride: float = 0.9
## Dirt, grass and blood on the players' kits (see PlayerStains). The rates are
## how fast a kit gets dirty and bloody: at 1 a player who is often on the turf
## is plainly dirty by halftime and filthy at the end.
@export var kit_stains_enabled: bool = true
@export var kit_dirt_rate: float = 1.0
@export var kit_blood_rate: float = 1.0
## What a move throws up for a moment (FieldFx.pop and _watch): dust, bits of
## turf, streaks, rings and stars.
@export var move_fx_enabled: bool = true
## Dust behind a ball carrier and a person's own player on turbo.
@export var turbo_trail_enabled: bool = true
## A cut throws up dust when a player who was running at this speed or more
## turns this many degrees off the way he was going.
@export var move_fx_cut_speed: float = 4.0
@export var move_fx_cut_angle: float = 55.0

@export_group("Farts")
## Players break wind now and then (Farts): a sound, a green cloud with their
## team's colour in it, and maybe a word about it. Nothing in the play changes.
@export var farts_enabled: bool = true
## Seconds from one to the next, anywhere on the field (x to y, at random).
@export var fart_gap: Vector2 = Vector2(42.0, 114.0)
## How much faster that time runs in the hush before the snap.
@export var fart_presnap_hurry: float = 1.5
## One of its own for whoever takes a big hit, is pancaked, does a taunt that
## bends or strains (bow, flex), or dances after scoring.
@export_range(0.0, 1.0) var fart_hit_chance: float = 0.04
@export_range(0.0, 1.0) var fart_pancake_chance: float = 0.05
@export_range(0.0, 1.0) var fart_taunt_chance: float = 0.07
@export_range(0.0, 1.0) var fart_dance_chance: float = 0.05
## Scales how often the one who did it says so (each player's own `fart_says`
## in resources/player_lines.json); 0 and nobody owns up.
@export_range(0.0, 2.0) var fart_line_chance: float = 1.0
## How often somebody standing near says something about a plain one that its
## owner kept quiet about; a big or a silent one is remarked on more often.
@export_range(0.0, 1.0) var fart_whiff_chance: float = 0.35
## How near that somebody has to be.
@export var fart_reach: float = 4.0
## How often Tony has a word about a big one with the ball dead or before the
## snap, or any by the ball carrier (Jim a little less often).
@export_range(0.0, 1.0) var fart_booth_chance: float = 0.25
## Loudness against the other sound effects.
@export_range(0.0, 2.0) var fart_volume: float = 0.8

@export_group("Play Flow")
@export var pre_snap_delay: float = 0.5
@export var cpu_snap_delay_min: float = 1.0
@export var cpu_snap_delay_max: float = 1.8
## Seconds the person has to snap the ball before it is snapped for them, and
## to pick a play before the highlighted one is taken. 0: no limit.
@export var play_clock: float = 13.0
@export var play_select_time: float = 15.0
## The last seconds of either, shown in red with a tick each second.
@export var clock_warning: float = 3.0
## Shortest time between two shouts of the person's quarterback (B).
@export var qb_call_gap: float = 0.25
## How often a shout, and the cadence that opens a line-up, is a silly line.
@export_range(0.0, 1.0) var qb_silly_chance: float = 0.2
@export_range(0.0, 1.0) var qb_silly_open_chance: float = 0.15

## The stadium's loudspeaker announcer (AudioDirector.pa, resources/pa_lines.json):
## off, Jim calls the downs and the thirty seconds as he used to.
@export var pa_enabled: bool = true
## How loud his bus is, and his lines on it.
@export var pa_db: float = -3.0
@export var pa_level: float = 1.0
## He calls the down as the teams go to the huddle, and Jim only what is to go.
@export var pa_calls_downs: bool = true
## How often he names the tackler, the catcher and the carrier of a long run.
## A sack, an interception and a touchdown he always calls.
@export_range(0.0, 1.0) var pa_tackle_chance: float = 0.3
@export_range(0.0, 1.0) var pa_catch_chance: float = 0.25
@export_range(0.0, 1.0) var pa_carry_chance: float = 0.5
## How often a silly notice follows the down.
@export_range(0.0, 1.0) var pa_silly_chance: float = 0.05
## Seconds between the pieces of one message (a lead-in and a name), and
## between one message and the next.
@export var pa_join_gap: float = 0.03
@export var pa_message_gap: float = 0.35

## The players' own lines (AudioDirector.player_say, resources/player_lines.json).
@export var player_lines_enabled: bool = true
## The language the lines are said in: a folder of assets/audio/players. A line
## not recorded in it is said in English.
@export var voice_language: String = "en"
## Scales every chance of a line being said: 0 and nobody but the quarterback talks.
@export_range(0.0, 2.0) var player_line_chance: float = 1.0
## Seconds after a line starts before anybody may start another.
@export var player_line_gap: float = 1.6
## How loud a line is. It comes from where the player stands: at full level
## within `player_line_near_distance` metres of the camera, falling to
## `player_line_far` of it at `player_line_far_distance` and beyond (the camera
## is about 31 m from the middle of its picture). `player_line_pan` is how
## far to the left or right it is heard (0 not at all, 1 fully).
@export var player_line_level: float = 1.0
@export_range(0.0, 1.0) var player_line_far: float = 0.7
## Off, a line is heard the same wherever its player stands.
@export var player_line_placed: bool = true
@export var player_line_near_distance: float = 30.0
@export var player_line_far_distance: float = 60.0
@export_range(0.0, 1.0) var player_line_pan: float = 0.45
## The Field bus the lines go through takes a little of the studio off them
## (some of the lows and the top, a touch of open air, no echo): off, they are
## heard as recorded.
@export var player_line_field: bool = true
@export var player_line_field_db: float = 0.5
## How often a player taunts after a sack, a tackle for a loss, an
## interception or a pancake, or after carrying the ball for a first down or a
## long gain, and how long after the whistle he has to get to his feet for it.
@export_range(0.0, 1.0) var taunt_chance: float = 1.0
@export var taunt_window: float = 2.6
## How often somebody standing about after a play says something.
@export_range(0.0, 1.0) var chatter_chance: float = 0.2
## Longest a CPU quarterback holds the snap to finish a silly line.
@export var cpu_silly_hold_max: float = 4.0
## Motion before the snap (LB) or (RB). A short motion, a return and one into the
## backfield are jogged at this share of his speed; across is run, a jet sprinted.
@export_range(0.3, 1.0) var motion_jog_scale: float = 0.8
## Seconds before the man covering him sets off after him.
@export var motion_follow_delay: float = 0.25
## Seconds before a zone defense starts to shift, the most yards any of them
## moves, and the share of his speed he walks it at.
@export var motion_zone_delay: float = 0.4
@export var motion_zone_shift_max: float = 3.0
@export_range(0.2, 1.0) var motion_zone_walk_scale: float = 0.5
## How often a CPU offense sends its man when the play has a motion, how long
## after lining up, and how long it waits once he is set before it snaps.
@export_range(0.0, 1.0) var ai_motion_chance: float = 0.35
@export var ai_motion_time: float = 0.4
@export var ai_motion_set_time: float = 0.25
## A CPU side looks across the ball this long after the teams are set. When
## what it sees asks for another play (PlayCaller.cpu_audible_offense and
## cpu_audible_defense) it calls an audible this often. The other play has to
## fit what it sees better by this much (0..1): an offense's against the kind
## of defense it is looking at, a defense's against the offense's formation.
## A formation says far less about the play than a defense does, and with the
## defense's margin any lower a CPU defense would have a reason on most downs.
@export var ai_audible_time: float = 0.1
@export_range(0.0, 1.0) var ai_audible_chance: float = 0.3
@export_range(0.0, 1.0) var ai_audible_margin: float = 0.06
@export_range(0.0, 1.0) var ai_audible_defense_margin: float = 0.25
## How long a CPU offense takes over an audible or a hot route before it snaps:
## the quarterback's signal has to be seen, and the men have to be set.
@export var ai_audible_set_time: float = 1.0
## How often a CPU quarterback gives a receiver a hot route when the defense
## shows a look that asks for one (PreSnapState._cpu_hot_route), and how deep
## a route has to be drawn to be worth cutting short, in yards.
@export_range(0.0, 1.0) var ai_hot_route_chance: float = 0.3
@export var ai_hot_route_depth: float = 10.0
## A hot route to sit down in a zone is only called with this many yards or
## fewer to go.
@export var ai_hot_route_curl_to_go: float = 8.0
## A jet sweep: the man takes the ball at a sprint and runs `hole_burst_speed`
## times as fast for this long, which is what gets him to the edge.
@export var jet_sweep_burst_time: float = 1.5
## Seconds after the whistle during which late hits are allowed.
@export var late_hit_window: float = 1.6
@export var scored_banner_time: float = 5.0
@export var turnover_banner_time: float = 2.2

@export_group("Celebration")
## The scorer's teammates gather on a ring this far from him.
@export var celebration_ring_radius: float = 2.4
## Seconds after the whistle that the scorer spikes the ball.
@export var celebration_spike_time: float = 0.5
## A person's scorer holds the ball up while they pick his dance with a face
## button: seconds after the whistle before a press counts (a button mashed on
## the way in picks nothing), and seconds after it that the pick is over and
## the dance is rolled for them.
@export var celebration_pick_delay: float = 0.35
@export var celebration_pick_time: float = 2.5
## A person's carrier who made a first down, or this many yards from scrimmage,
## may dance too (the same buttons, until the late-hit window closes): picked,
## the next play waits for this many seconds of him dancing on his feet.
@export var celebration_gain_yards: float = 15.0
@export var celebration_gain_dance_time: float = 2.0
## The scoring team's mascot runs onto the field and joins the huddle
## round the scorer.
@export var mascot_joins_party: bool = true
## The person's player dives during his team's celebration and the rest pile on
## him: how far from where he ends up they leave their feet (the dive and the
## slide after it carry them the rest), and the seconds between one going and
## the next (four waves).
@export var pile_on_dive_range: float = 6.0
@export var pile_on_stagger: float = 0.12
## Chance per score that one of the beaten team takes a run at a celebrating
## player, how long he stews first, how close to the scorer he has to be at
## the whistle to be the one, and how far out he leaves his feet.
@export var cheap_shot_chance: float = 0.3
@export var cheap_shot_delay_min: float = 1.2
@export var cheap_shot_delay_max: float = 2.4
@export var cheap_shot_range: float = 18.0
@export var cheap_shot_dive_range: float = 3.2

@export_group("AI")
@export var ai_qb_min_time: float = 0.9
@export var ai_qb_max_time: float = 3.0
## Receiver counts as open when the nearest defender is at least this far away.
@export var ai_qb_open_distance: float = 2.6
@export var ai_qb_pressure_radius: float = 3.0
## Until this many seconds after the snap the CPU quarterback only looks at
## receivers at least `ai_qb_min_depth` yards downfield; after that (or under
## pressure) he will take a checkdown.
@export var ai_qb_checkdown_time: float = 2.0
@export var ai_qb_min_depth: float = 3.0
## Out of time with every receiver covered this tightly, the CPU quarterback
## tucks the ball and runs instead of forcing a throw.
@export var ai_qb_scramble_open: float = 2.0
## Chance (before his mobility) that a CPU quarterback keeps the ball by design
## on a pass play: between `time_min` and `time_max` seconds after the snap he
## runs around one side, `width` yards out before he turns upfield, going
## `forward` yards upfield for every yard across on the way.
@export var ai_qb_keeper_chance: float = 0.08
@export var ai_qb_keeper_time_min: float = 0.4
@export var ai_qb_keeper_time_max: float = 0.8
@export var ai_qb_keeper_width: float = 9.0
@export var ai_qb_keeper_forward: float = 0.35
## An open receiver at least this far away gets a lob to run under.
@export var ai_qb_lob_distance: float = 22.0
## ...as long as he is running downfield at least this fast and no defender
## within `ai_qb_lob_clear` yards of him is deeper than he is.
@export var ai_qb_lob_min_speed: float = 3.0
@export var ai_qb_lob_clear: float = 9.0
## Pass power the CPU uses for a lob, a regular pass and a bullet.
@export var ai_qb_lob_power: float = 0.0
@export var ai_qb_normal_power: float = 0.55
@export var ai_qb_bullet_power: float = 1.0
## Pass power for a long throw that is not safe to lob.
@export var ai_qb_drive_power: float = 0.85
## The CPU quarterback leads or underthrows a receiver only when that spot looks
## at least this many yards more open than the regular one. His judgment of
## each spot is off by up to `noise` yards (before his accuracy rating), so he
## is sometimes wrong.
@export var ai_qb_lead_margin: float = 1.6
@export var ai_qb_under_margin: float = 1.5
@export var ai_qb_placement_noise: float = 0.8
## A lead also needs the receiver to have this much turbo left.
@export var ai_qb_lead_min_turbo: float = 0.3
## An underthrow brings the receiver back to the ball with his man behind him.
## The CPU quarterback throws one only at least this many yards long, with the
## nearest defender on the far side of the receiver, and with nobody within
## `lane` yards of the path of the ball or the spot it comes down. Even then he
## thinks of it only this share of the time (the sharper CPU team: `ai_edge_under_chance`).
@export var ai_qb_under_min_distance: float = 8.0
@export var ai_qb_under_lane: float = 4.5
@export var ai_qb_under_chance: float = 0.3
## Seconds after the snap before pass rushers start using turbo.
@export var ai_rush_turbo_delay: float = 0.7
## Seconds after the snap a green dog (DefenseAssignment.green_dog) needs to
## see that his man is staying in to block, before he rushes.
@export var ai_green_dog_delay: float = 0.5
## A man defender whose man is still in the backfield (a back) does not go in
## after him: he waits this many yards past the line and stays across from him,
## and comes up once the man is nearly at the line. He aims `lead` seconds
## ahead of the man's run across, and sprints when he is more than `slack`
## yards from where he should be.
@export var ai_cover_back_depth: float = 1.5
@export var ai_cover_back_lead: float = 0.4
@export var ai_cover_back_slack: float = 1.5
## Peel: a back nobody covers who has come this many yards out of his stance
## without blocking is picked up by the rusher told to watch him (see
## PlayController._assign_peel).
@export var ai_peel_release: float = 2.5
## Seconds a coverage defender takes to read a change in his receiver's movement.
@export var ai_cover_lag: float = 0.42
## Share of his speed a coverage defender loses for a moment when his receiver
## makes a full change of direction (less for a gentler cut).
@export var ai_cover_cut_slow: float = 0.8
## Seconds ahead of the receiver a coverage defender aims.
@export var ai_cover_lead: float = 0.15
## Yards a coverage defender stays on the deep side of his receiver.
@export var ai_cover_cushion: float = 1.8
## Technique, rolled per man defender per play (see PlayController._roll_technique).
## Chance that he plays off: `off_cushion` yards deep of his man at the line,
## down to ai_cover_cushion once the man is `off_depth` yards downfield. When
## the man pulls up short the cushion closes at `off_close` yards a second.
@export var ai_cover_off_chance: float = 0.3
@export var ai_cover_off_cushion: float = 5.0
@export var ai_cover_off_depth: float = 10.0
@export var ai_cover_off_close: float = 3.0
## Chance that he trails instead: `trail_cushion` yards on the quarterback's
## side of his man. Only in a play with a deep defender behind him.
@export var ai_cover_trail_chance: float = 0.15
@export var ai_cover_trail_cushion: float = 1.0
## A man defender drawn within this many yards of the line is pressing: he
## plays tight whatever the roll.
@export var ai_cover_press_depth: float = 2.5
## Leverage: he shades up to this many yards to one side of his man (rolled per
## play), so a route breaking the other way gains a step.
@export var ai_cover_leverage: float = 1.0
@export var ai_cover_speed_scale: float = 1.0
## A defender uses turbo to recover once his receiver is this far past him,
## or this far away in any direction.
@export var ai_cover_beaten_depth: float = 1.0
@export var ai_cover_beaten_gap: float = 4.0
## Chance that a coverage defender bites on a sharp cut by his receiver, before
## the ratings of the two are applied.
@export var ai_cover_bust_chance: float = 0.32
## A receiver on his route jukes at a cut (PlayerAnimator.route_juke) when a
## defender is within this many yards of him.
@export var ai_route_juke_range: float = 6.0
## A cut sold that way works better the shorter the route: for `time` seconds
## the defenders on him bite `bust_gain` more often (0.35 = x1.35) and, until
## they have read the cut, aim `carry` seconds further along the way they
## thought he was going (the step of separation). In full up to `full_depth`
## yards past the line, fading to nothing at `end_depth`: a cut on a long route
## gains nothing.
@export var ai_cut_short_bust_gain: float = 0.35
@export var ai_cut_short_carry: float = 0.25
@export var ai_cut_short_time: float = 1.2
@export var ai_cut_short_full_depth: float = 6.0
@export var ai_cut_short_end_depth: float = 13.0
## Seconds he chases the wrong way, and his speed multiplier while he does.
@export var ai_cover_bust_time: float = 1.0
@export var ai_cover_bust_speed: float = 0.6
## How sharp a cut has to be to count (1 = a full stop or start, 2 = a full
## turnaround), seconds before the same defender can be fooled again, and
## seconds after the snap before anyone can be.
@export var ai_cover_bust_surprise: float = 0.8
@export var ai_cover_bust_cooldown: float = 1.2
@export var ai_cover_bust_min_time: float = 0.6
## Seconds a receiver waits at the end of his route before he goes looking for
## open space (each receiver rolls his own), and how far away he looks.
@export var ai_get_open_delay_min: float = 0.3
@export var ai_get_open_delay_max: float = 1.1
@export var ai_get_open_radius: float = 5.0
## With the nearest defender at least this far away he is in no hurry to leave:
## the wait runs down at `stay_scale` of its normal speed and he holds his spot.
@export var ai_get_open_stay_distance: float = 5.0
@export var ai_get_open_stay_scale: float = 0.35
## A receiver calls for the ball once the nearest defender is this much further
## away than `ai_qb_open_distance`, and stops once he is this much closer.
@export var ai_call_open_margin: float = 0.4
@export var ai_call_close_margin: float = 0.3
## He keeps this far from other receivers, and avoids spots with a defender
## within `lane_width` yards of the line from the quarterback.
@export var ai_get_open_spacing: float = 6.0
@export var ai_get_open_lane_width: float = 1.5
@export var ai_get_open_lane_penalty: float = 2.0
## Zone defenders judge receivers by where they will be this many seconds on.
@export var ai_zone_anticipate: float = 0.5
## How far from the middle of his zone a defender goes to sit on a receiver (0..1).
@export var ai_zone_tightness: float = 0.85
## With the zone empty, how far he leans toward the nearest receiver (share of radius).
@export var ai_zone_lean: float = 0.35
## An underneath zone defender with a deep zone behind him lets a receiver go
## once the man is this many yards past the middle of his zone: the deep man
## has him from there, and the underneath man takes the next one in.
@export var ai_zone_pass_off_depth: float = 6.0
## The flat a curl-flat defender (DefenseAssignment.flat) owns reaches this
## many yards past the line of scrimmage, and from the middle of his zone to
## the sideline.
@export var ai_zone_flat_depth: float = 6.0
## Yards a deep-zone defender stays behind the deepest receiver.
@export var ai_deep_cushion: float = 3.5
## A deep-zone defender comes no shallower than this share of his radius in
## front of the middle of his zone, however short the receivers stay.
@export var ai_deep_step_up: float = 0.4
## A receiver thrown to this many times in the last few passes is "hot": zone
## defenders pick him up from further away and prefer him over others.
@export var ai_hot_targets: int = 3
@export var ai_hot_memory: int = 5
@export var ai_hot_zone_scale: float = 1.5
@export var ai_hot_bonus: float = 6.0
## How much the defense makes of what it has seen the offense do (0 = nothing,
## 1 = normal): recognising a play it keeps seeing, and spying a quarterback who
## keeps running. See Scout. Only a defense the CPU calls the plays for adjusts.
@export var ai_scout_strength: float = 1.0
## Recognised play: multiplies how late and slow the defender covering its
## favourite receiver is on his cuts (fully recognised; less in between).
@export var ai_scout_cover_scale: float = 0.45
## Recognised play: chance (when fully recognised) that a second defender leaves
## his own job to sit in front of the favourite receiver. Never the only man on
## another receiver: a zone defender underneath, or a second man on somebody.
@export var ai_scout_bracket_chance: float = 0.6
## Recognised play: share of ai_ball_react_time and ai_run_read_time the defense
## saves.
@export var ai_scout_react_saving: float = 0.7
## A spy waits this many yards past the line, across from the quarterback, and
## goes for him once he has tucked the ball for `react_time` seconds or comes
## within `trigger_depth` yards of the line.
@export var ai_spy_depth: float = 4.5
@export var ai_spy_react_time: float = 0.2
@export var ai_spy_trigger_depth: float = 1.5
## Underneath zone defenders come up for a quarterback who has had the ball
## tucked this long and is running at the line, within this many yards of them.
@export var ai_scramble_read_time: float = 0.45
@export var ai_scramble_read_range: float = 14.0
## Chance per coverage defender (before his coverage rating) that he blows his
## assignment at the snap: for a random time between the two below he is slow
## off the mark (`speed` of his own), then has to catch up. One defender a play
## at most, and only in a play with a deep zone behind him.
@export var ai_blown_coverage_chance: float = 0.04
@export var ai_blown_coverage_speed: float = 0.4
@export var ai_blown_coverage_time_min: float = 1.3
@export var ai_blown_coverage_time_max: float = 2.2
## Seconds coverage defenders keep covering after a handoff before they read run.
@export var ai_run_read_time: float = 0.4
## Play action: chance per coverage defender (before his coverage rating, how
## much the offense has been running and how well the play is recognised) that
## he comes up for the faked handoff. A deep zone bites `deep_scale` as often.
## He keeps coming for a random time between the two below after the fake ends.
@export var ai_play_action_bite_chance: float = 0.2
@export var ai_play_action_deep_scale: float = 0.2
@export var ai_play_action_bite_time_min: float = 0.2
@export var ai_play_action_bite_time_max: float = 0.5
## Play action: the bite chance is multiplied by `low` for an offense that never
## runs and `high` for one that only runs.
@export var ai_play_action_run_scale_low: float = 0.3
@export var ai_play_action_run_scale_high: float = 1.5
## Flea flicker: the play-action bite chance is multiplied by this, since the
## back really is given the ball.
@export var ai_flea_flicker_bite_scale: float = 1.6
## Play action: seconds after the fake that the back keeps running as if he had
## the ball.
@export var play_action_sell_time: float = 0.6
## A CPU quarterback with nobody open and no rusher on him pumps this often,
## each time he looks. One hit as he looks to throw, or wrapped up in the
## pocket, tries to get the ball away this often (once a tackle).
@export var ai_qb_pump_chance: float = 0.05
@export var ai_qb_hit_throw_chance: float = 0.3
## A defender this close to the passer, and in the way of the throw, puts his
## hands up and jumps as the ball comes out this often (the sharper CPU:
## ai_edge_line_tip_jump_chance). One who bites on a pump fake from this close
## jumps at it.
@export var line_tip_jump_range: float = 3.0
@export var ai_line_tip_jump_chance: float = 0.35
@export var ai_edge_line_tip_jump_chance: float = 0.55
## Delay before defenders break on a thrown ball.
@export var ai_ball_react_time: float = 0.25
@export var ai_ball_react_radius: float = 14.0
## The closest few defenders who are within `radius` of the landing spot, and can
## get within `margin` yards of it in time, go for the ball; the rest run to cut
## off the catch.
@export var ai_ball_breakers: int = 2
@export var ai_ball_break_margin: float = 3.0
@export var ai_ball_break_radius: float = 9.0
## Yards downfield of the landing spot the others aim for.
@export var ai_ball_cut_off: float = 4.0
## The defender covering the intended receiver plays a short ball tighter: on a
## pass this many yards short of the receiver's run he aims ai_cover_cushion
## yards past the landing spot instead (in between for less).
@export var ai_ball_short_full: float = 3.0
## A defender this close to the landing spot, this long before the ball arrives,
## may jump for it.
@export var ai_contest_range: float = 2.6
@export var ai_contest_time: float = 0.3
@export var ai_contest_chance: float = 0.6
## Chance (before his coverage rating) that a defender going for the ball tries
## to get in front of a receiver who waits for it or comes back to it:
## `undercut_depth` yards toward the quarterback from where it comes down. He
## has to be able to get there `undercut_margin` seconds before the ball, and
## `undercut_safe_margin` more if he is a deep zone or nobody is behind him.
@export var ai_undercut_chance: float = 0.5
@export var ai_undercut_depth: float = 0.9
@export var ai_undercut_margin: float = 0.1
@export var ai_undercut_safe_margin: float = 0.25
@export var undercut_coverage_scale_low: float = 0.6
@export var undercut_coverage_scale_high: float = 1.3
## Chance that a defender who will not get to the ball dives at the receiver
## it is meant for instead, to put him on the ground before it arrives. There
## is no pass interference. He has to be within `range` yards of him with no
## more than `time` seconds of flight left; a miss leaves him on the turf.
@export var ai_air_hit_chance: float = 0.15
@export var ai_air_hit_range: float = 2.5
@export var ai_air_hit_time: float = 0.3
## Chance that a CPU player who cannot reach the ball on his feet jumps or dives
## for it. Decided once per pass, this long before the ball arrives.
@export var ai_catch_effort_chance: float = 0.4
## Multiplies that chance on the person's team: there the jump and the dive are
## mostly left to the person.
@export var ai_catch_effort_human_scale: float = 0.6
## Shorter than dive_time, so a dive is still in the air when the ball gets there.
@export var ai_catch_effort_time: float = 0.26
## The man a pass is thrown to times his run to be there as the ball is, easing
## off to no less than this share of his pace. Needing less than that he would
## be far too early: he runs to the spot and waits.
@export var ai_catch_pace_min: float = 0.7
## Max seconds ahead of the carrier a pursuer aims.
@export var ai_pursuit_max_lead: float = 1.5
@export var ai_turbo_range: float = 9.0
## A carrier this many yards past the line of scrimmage (or any man running a
## turnover back) is loose in the open field. From then on every pursuer
## sprints, and one who is still ahead of him aims up to `cutoff_lead` seconds
## ahead: the angle that cuts him off instead of the line that chases him.
@export var ai_pursuit_open_yards: float = 4.0
@export var ai_pursuit_cutoff_lead: float = 4.0
## Contain on a loose carrier `min_width` yards or more from the middle of the
## field: the defender ahead of him who is furthest toward that sideline (and
## no more than `reach` yards inside him) aims `width` yards outside the point
## he would meet him at, so the carrier is turned back in to the others.
@export var ai_contain_min_width: float = 4.0
@export var ai_contain_reach: float = 3.0
@export var ai_contain_width: float = 1.5
## The last man ahead of a loose carrier, with no teammate within `help` yards
## of the carrier and the goal line more than `goal_yards` away, does not sell
## out. On his way he stays `cushion` yards on the goal side of him. Within
## `range` yards he squares up and moves only sideways with him, aiming `mirror`
## seconds ahead, and he dives only from `dive_range` (a tackle on his feet
## reaches about that far anyway).
@export var ai_last_man_help: float = 5.0
@export var ai_last_man_goal_yards: float = 8.0
@export var ai_last_man_cushion: float = 3.0
@export var ai_last_man_range: float = 6.0
@export var ai_last_man_mirror: float = 0.35
@export var ai_last_man_dive_range: float = 1.4
@export var ai_dive_range: float = 2.3
@export var ai_dive_chance: float = 0.6
## Chance that a CPU carrier answers a tackler straight ahead with a spin.
@export var ai_spin_chance: float = 0.45
## Chance that a CPU carrier stiff-arms a tackler closing from the side.
@export var ai_stiff_arm_chance: float = 0.45
## How far to the side the tackler must be (0 = straight ahead, 1 = level with him).
@export var ai_stiff_arm_side_dot: float = 0.6
## A carrier whose strength is this many points above his juke rating stiff-arms
## a tackler in front of him too, where he would otherwise spin; one whose juke
## is that far above his strength spins off a tackler at his side.
@export var ai_move_rating_margin: float = 15.0
## A CPU carrier starts a well-timed move this many seconds before the tackler
## gets to him, and never looks at a tackler further away than `range`.
@export var ai_move_lead: float = 0.2
@export var ai_move_range: float = 7.0
## Chance (before his juke rating) that he gets the timing wrong: half the time
## too early, by starting this many seconds before contact, so the move is over
## when the tackler arrives; half the time too late, by this many seconds.
@export var ai_move_mistime_chance: float = 0.4
@export var ai_move_early_min: float = 0.55
@export var ai_move_early_max: float = 0.95
@export var ai_move_late_min: float = 0.15
@export var ai_move_late_max: float = 0.4
## Chance (before his juke rating) that a stiff arm goes out on the wrong side.
@export var ai_move_wrong_side_chance: float = 0.12
## Chance that a CPU carrier secures the ball for a tackler about to get to him
## (rolled once per tackler), starting this many seconds before contact.
@export var ai_secure_chance: float = 0.5
@export var ai_secure_lead: float = 0.35
## A carrier this many points stronger than the tackler in front of him lowers
## his shoulder to run him over instead of trying a spin or a stiff arm. A
## defender that much weaker than a carrier who is securing the ball goes for
## his legs with a dive, which is harder to run over.
@export var ai_secure_strength_margin: float = 10.0
## The least chance of that dive (ai_dive_chance or its edge value if higher).
@export var ai_secure_dive_chance: float = 0.85
## The runner secures the ball through the line with this many yards or fewer
## to go for the first down or the goal line.
@export var ai_secure_short_yards: float = 2.0
## A chaser behind or beside the carrier, within this many yards and gaining:
## the carrier uses the burst to pull away (same chance as ai_secure_chance).
@export var ai_secure_chase_range: float = 3.0
## A CPU carrier dives when the goal line or the first-down marker is this close
## and a defender is nearer than the matching pressure distance.
@export var ai_dive_reach: float = 3.0
@export var ai_dive_goal_pressure: float = 2.6
@export var ai_dive_marker_pressure: float = 1.8
## Chance that a CPU player goes for a jump dive where one fits: a tackle
## nothing else will make, a line an ordinary dive is short of, a pass a dive
## does not reach. He lands dazed, so never where a plain dive would do.
@export var ai_jump_dive_chance: float = 0.1
## A defender jump dives at a carrier who is getting away from him between
## ai_dive_range and this many yards off, with nobody else left to stop him.
@export var ai_jump_dive_range: float = 5.5
## A carrier jump dives for the goal line or the marker between ai_dive_reach
## and this many yards short of it.
@export var ai_jump_dive_reach: float = 6.0
## The tackler has to be this close for it (further than for a plain dive:
## going up takes a moment).
@export var ai_jump_dive_pressure: float = 4.0
@export var ai_carrier_avoid_radius: float = 9.0
## Chance per second that a CPU player takes a cheap shot after the whistle.
@export var ai_late_hit_chance: float = 0.1

@export_group("CPU edge")
## How much sharper the team playing against the person is than the person's
## own CPU teammates (0 = no different, 1 = everything below in full). With no
## person playing, both teams get it. See PlayController.cpu_edge().
@export_range(0.0, 1.0) var cpu_skill: float = 1.0
## At full edge these take the place of ai_catch_effort_chance,
## ai_contest_chance, ai_qb_keeper_chance, ai_rush_turbo_delay and
## ai_ball_react_time.
@export var ai_edge_catch_effort_chance: float = 0.9
@export var ai_edge_contest_chance: float = 0.9
## In place of ai_undercut_chance and ai_air_hit_chance.
@export var ai_edge_undercut_chance: float = 0.8
@export var ai_edge_air_hit_chance: float = 0.25
@export var ai_edge_keeper_chance: float = 0.28
@export var ai_edge_rush_turbo_delay: float = 0.35
@export var ai_edge_ball_react_time: float = 0.15
## In place of ai_qb_under_chance.
@export var ai_edge_under_chance: float = 0.6
## Defenders going for a pass in the air, in place of ai_ball_breakers.
@export var ai_edge_ball_breakers: int = 3
## A quarterback with nobody open and an unblocked defender within
## `escape_range` yards leaves the pocket round the other side, as on a keeper,
## with this chance (times his mobility, at full edge). Rolled once per play.
@export var ai_edge_escape_chance: float = 0.85
@export var ai_edge_escape_range: float = 5.5
## Out of the pocket like that, he throws to the first man who comes open, and
## gets rid of the ball once a rusher is this close again.
@export var ai_edge_escape_dump_range: float = 3.0
## From this long after the snap a quarterback with nobody open looks at both
## sides of the line: with no unblocked defender on one of them, up to
## `lane_depth` yards ahead of him and `lane_width` yards out, he goes round
## it, with this chance (times his mobility, at full edge). Rolled once per
## play. Out of time with nobody open he goes round the emptier side anyway.
@export var ai_edge_lane_time: float = 1.0
@export var ai_edge_lane_depth: float = 10.0
@export var ai_edge_lane_width: float = 11.0
@export var ai_edge_lane_chance: float = 0.6
## He takes the empty side unless a receiver is at least this open, and looks
## again this many seconds after deciding against it.
@export var ai_edge_lane_open: float = 4.0
@export var ai_edge_lane_retry: float = 0.5
## Nobody open and no empty side either: from this long after the snap he
## breaks out round the emptier one, with this chance (times his mobility, at
## full edge). Rolled once per play.
@export var ai_edge_bail_time: float = 2.0
@export var ai_edge_bail_chance: float = 0.5
## The least mobility a quarterback's taste for running is worked out from at
## full edge, so that a pocket passer runs now and then too.
@export var ai_edge_mobility_floor: float = 0.6
## At full edge these take the place of ai_move_mistime_chance and
## ai_move_wrong_side_chance, of both ai_spin_chance and ai_stiff_arm_chance,
## and of ai_dive_chance (a dive tackle is a big hit: it knocks the ball loose
## more often than wrapping up does).
@export var ai_edge_move_mistime_chance: float = 0.17
@export var ai_edge_move_wrong_side_chance: float = 0.02
@export var ai_edge_move_chance: float = 0.85
@export var ai_edge_dive_chance: float = 0.95
## At full edge this takes the place of ai_secure_chance.
@export var ai_edge_secure_chance: float = 0.9
## At full edge this takes the place of ai_jump_dive_chance.
@export var ai_edge_jump_dive_chance: float = 0.25
## A carrier jumps over a tackler who dives at him from within this range,
## with this chance (at full edge), if his jump would have him high enough
## (hurdle_clear_height) when the dive gets there.
@export var ai_edge_hurdle_range: float = 3.5
@export var ai_edge_hurdle_chance: float = 0.37
## A carrier within ai_edge_wall_kick_reach yards of the wall, with a tackler
## closing on him from infield or ahead inside ai_edge_wall_kick_range, makes
## for the wall with this chance (at full edge), jumps at it and kicks off it.
## He gives it up if he has not got there after ai_edge_wall_kick_patience
## seconds.
@export var ai_edge_wall_kick_reach: float = 4.5
@export var ai_edge_wall_kick_range: float = 5.5
@export var ai_edge_wall_kick_chance: float = 0.6
@export var ai_edge_wall_kick_patience: float = 1.2
## At full edge these multiply ai_cover_bust_chance and ai_blown_coverage_chance.
@export var ai_edge_bust_scale: float = 0.6
@export var ai_edge_blown_scale: float = 0.5
## Chance per play (at full edge) that one coverage defender means to flatten
## a receiver or the back before the ball is thrown, and that a second one
## does too. He goes this long after the snap: from `takeout_close_range`
## yards he runs at the man, from `takeout_range` he dives, and he gives it up
## `takeout_give_up` seconds after the snap.
@export var ai_takeout_chance: float = 0.45
@export var ai_takeout_second_chance: float = 0.25
@export var ai_takeout_close_range: float = 7.0
@export var ai_takeout_time_min: float = 0.5
@export var ai_takeout_time_max: float = 1.6
@export var ai_takeout_range: float = 2.3
@export var ai_takeout_give_up: float = 3.0

@export_group("AI deep threat")
## How much a CPU defense does about an offense that throws long (0 = nothing):
## one whose roster is built for it, or one that keeps doing it. See
## PlayController.deep_alert. Like the other sharper-CPU behaviour it scales
## with cpu_skill, and the person's own teammates do none of it.
@export var ai_deep_alert_strength: float = 1.0
## A pass that comes down this many yards or more past the line is a deep one.
@export var ai_deep_pass_yards: float = 15.0
## Fully alert, the play caller expects a deep pass this much more (0..1)...
@export_range(0.0, 1.0) var ai_deep_alert_call: float = 0.6
## ...calls a play with no deep zone this much as often, and one with two or
## more this much as often.
@export var ai_deep_alert_no_safety: float = 0.25
@export var ai_deep_alert_safety: float = 1.5
## Fully alert, chance that a play with fewer than two deep zones gets one
## more: a blitzer, an underneath zone or a second man on a receiver drops back
## to `depth` yards behind the line as a safety, with a zone of `radius` yards.
@export_range(0.0, 1.0) var ai_deep_alert_safety_chance: float = 0.8
@export var ai_deep_alert_safety_depth: float = 16.0
@export var ai_deep_alert_safety_radius: float = 14.0
## Fully alert, a deep-zone defender gives a faster receiver more room: this
## many yards for every yard a second the man is faster than he is.
@export var ai_deep_speed_cushion: float = 1.2
## Fully alert, the man on a receiver faster than himself plays off him this
## often (in place of ai_cover_off_chance) and never trails him.
@export_range(0.0, 1.0) var ai_deep_alert_off_chance: float = 0.7
## Fully alert, in place of ai_takeout_chance, and how soon after the snap the
## man on the fastest receiver goes for him.
@export_range(0.0, 1.0) var ai_takeout_deep_chance: float = 0.85
@export var ai_takeout_deep_time_min: float = 0.25
@export var ai_takeout_deep_time_max: float = 0.7
## A deep pass in the air: in place of ai_air_hit_chance (at full edge),
## ai_air_hit_range and ai_air_hit_time.
@export_range(0.0, 1.0) var ai_air_hit_deep_chance: float = 0.6
@export var ai_air_hit_deep_range: float = 3.5
@export var ai_air_hit_deep_time: float = 0.45
## A pursuer of a loose carrier works out where to meet him from where the
## carrier is going: this much of the way from his heading now to the straight
## line to the goal line.
@export_range(0.0, 1.0) var ai_pursuit_goal_bias: float = 0.5
## A CPU quarterback throws to a receiver who is not open yet but has his man
## beaten deep (level with him or past him, faster, nobody over the top) this
## often each time he looks, times his team's taste for the deep ball.
@export_range(0.0, 1.0) var ai_qb_go_ball_chance: float = 0.5
## ...with the receiver at least this many yards past the line.
@export var ai_qb_go_ball_depth: float = 10.0
## On a deep pass play a team that likes the deep ball waits up to this much
## longer before it takes a checkdown (multiplies ai_qb_checkdown_time), and
## until then looks only at men up to ai_qb_go_ball_depth yards downfield (in
## place of ai_qb_min_depth).
@export var ai_qb_deep_patience: float = 1.3

@export_group("CPU play calling")
## The clock only runs while the ball is live, so the time left is really a
## number of plays: the clock divided by how long a play lasts. This is the
## starting guess, in seconds; the play caller corrects it as the game goes.
@export var ai_call_play_time: float = 5.0
## Within this many yards of the goal line the CPU calls the plays marked
## `goal_line`, on both sides of the ball; further out it leaves them alone.
@export var ai_goal_line_distance: float = 10.0
## An offense that needs points before the clock runs out compares the yards it
## needs per play it has left with a normal gain (yards_to_gain over
## downs_per_series). Below `calm_pace` times normal it calls plays as usual;
## at `urgent_pace` times normal it throws downfield almost every down.
@export var ai_call_calm_pace: float = 0.6
@export var ai_call_urgent_pace: float = 2.0
## Share of that hurry a team keeps at the end of the first half when it leads.
@export var ai_call_half_urgency_leading: float = 0.5
## A team leading in the second half starts running the clock down with this
## many plays left, more and more as they run out.
@export var ai_call_kill_plays: float = 12.0
## With no more than this many plays' worth of clock left, the play counts as
## the last one. On it, a team that needs a touchdown from further out than
## `heave_distance` calls its deepest pass and the quarterback heaves it.
@export var ai_call_last_play: float = 1.2
@export var ai_call_heave_distance: float = 15.0
## How much each yard downfield is worth to a CPU quarterback choosing a
## receiver (in yards of openness): normally, and when fully in a hurry.
@export var ai_qb_depth_bonus: float = 0.08
@export var ai_qb_urgent_depth_bonus: float = 0.25
## A heave is thrown at the latest this long after the snap, or once it would
## come down within `heave_range_margin` yards of the end of his range.
@export var ai_qb_heave_max_time: float = 5.0
@export var ai_qb_heave_range_margin: float = 4.0

@export_group("Comeback assist")
## A quiet nudge for the team that is well behind: its catches stick a little
## more, it throws a few less picks, breaks a few more tackles and fumbles a
## little less; the team ahead gets a smaller nudge the other way. See RubberBand.
@export var comeback_enabled: bool = true
## No effect at this margin or less (one score here is a touchdown and the
## two-point try)...
@export var comeback_dead_zone: int = 8
## ...then it grows smoothly, reaching full strength at this margin.
@export var comeback_full_gap: int = 24
## At full strength: share added to the trailing team's good rolls and taken
## off its bad ones, and the (smaller) share the other way for the leader.
@export var comeback_max_boost: float = 0.06
@export var comeback_max_penalty: float = 0.03
## Over the second half's last this many plays' worth of clock the strength is
## multiplied by up to `late_scale`, still capped at full strength.
@export var comeback_late_plays: float = 12.0
@export var comeback_late_scale: float = 1.3
## At full strength a CPU offense that trails leans this far toward throwing
## downfield; one that leads leans toward running the clock (scaled by
## max_penalty / max_boost).
@export var comeback_ai_shift: float = 0.15

@export_group("Camera")
## The camera sits behind the followed player: this high and this far back.
@export var camera_height: float = 19.5
@export var camera_distance: float = 24.7
@export var camera_fov: float = 50.0
@export var camera_follow_speed: float = 5.0
## Yards in front of the followed player the camera aims at.
@export var camera_look_ahead: float = 9.0
## How much of the player's sideways position the camera follows (0..1).
@export var camera_z_follow: float = 0.85
## The close view (Select switches to it and back): lower and nearer, more
## behind the ball carrier than above him, and straight behind him sideways.
@export var camera_close_height: float = 8.75
@export var camera_close_distance: float = 16.25
@export var camera_close_fov: float = 58.0
@export var camera_close_look_ahead: float = 7.5
@export var camera_close_z_follow: float = 1.0
## Seconds the camera takes to glide from one view to the other.
@export var camera_view_time: float = 0.35
## While the person's quarterback can throw, the camera backs away (and moves
## sideways) until he and every receiver he can throw to are in the picture:
## how fast it goes there and comes back (higher = quicker), the most yards it
## backs away, and the share of the picture, from the middle out, they have to
## be in.
@export var camera_fit_speed: float = 1.5
@export var camera_fit_max: float = 35.0
@export_range(0.5, 1.0) var camera_fit_margin: float = 0.86
## Seconds the camera takes to circle round behind the other team when the ball
## changes sides in the middle of a play.
@export var camera_swing_time: float = 0.8

@export_group("Mascots")
## A mascot (on the field only for its team's touchdown party) is wider than a
## footballer by this much (yards added to its radius).
@export var mascot_extra_radius: float = 0.4

@export_group("Stadium")
## Yards from the sidelines and the end lines to the face of the wall: the
## stands are right on the field, as in an arena.
@export var wall_gap: float = 0.7
## How close to the face of the wall the middle of a player on his feet gets.
## Whatever of him reaches further than that (an arm, or all of him when he is
## lying with his head to it) holds him further off: see Player._wall_room().
@export var wall_standoff: float = 0.4
## Thrown, knocked or diving into the wall at this speed (yd/s, straight at
## it) or more, a player is flattened against it, if he is near enough (see
## wall_splat_range); he stays stuck to it for `wall_splat_stick_time` before
## he peels off and falls on the turf.
@export var wall_splat_speed: float = 4.0
## His middle has to be within this many yards of the face of the wall as he
## meets it to be flattened. Further off, touching it with an outstretched
## hand or his head, he only comes back off it (wall_bounce).
@export var wall_splat_range: float = 1.2
@export var wall_splat_stick_time: float = 0.8
## Once he has come off the wall he lies dazed for this long, and gets up
## injured, as after a jump dive (see injury_rating_scale, injury_plays).
@export var wall_splat_daze_time: float = 2.6
## Share of his speed a player sliding into the wall any slower comes back with.
@export var wall_bounce: float = 0.3
## The stands, the crowd and the dressing round the field (see Stadium).
@export var stadium_enabled: bool = true
## Share of the seats with a fan in them, 0..1. There are about 7,900 seats.
@export_range(0.0, 1.0) var crowd_density: float = 0.85
## Rows of seats, counted up from the wall.
@export var stadium_rows: int = 19
## Share of home fans on the home side (the stand at -Z and the left end) and
## of visiting fans on the other. The rest of each are the other lot.
@export_range(0.0, 1.0) var crowd_home_share: float = 0.85
@export_range(0.0, 1.0) var crowd_away_share: float = 0.7
## Share of the crowd in no team's colour.
@export_range(0.0, 1.0) var crowd_neutral_share: float = 0.15
## Share of the fans who are women (none while the kit has no parts for them).
@export_range(0.0, 1.0) var crowd_female_share: float = 0.45
## Who sits where and what they look like: another number, another crowd.
@export var crowd_seed: int = 4242
## The one person every fan is: an id in tools/crowd_people.json. Empty:
## everybody one of the people at random.
@export var crowd_person: String = ""
## The three below are for the older kit of parts, which the crowd is made of
## only while assets/stadium/crowd_people.glb is not there.
## The one head every fan gets: the id of a fan in tools/crowd_parts.json.
## Empty: every fan a head at random, as with the outfits.
@export var crowd_head: String = ""
## The same for the outfit (the torso and the arms).
@export var crowd_torso: String = ""
## And for the legs (the trousers and the shoes).
@export var crowd_legs: String = ""
## The crowd's colours are multiplied by `dim` and pulled toward grey by
## 1 - `saturation`, so the players and the ball stand out against the stands.
@export_range(0.0, 1.0) var crowd_dim: float = 0.55
@export_range(0.0, 1.0) var crowd_saturation: float = 0.7
## Yards from the camera to a piece of the stands up to which its fans are
## drawn in full detail, and beyond which they are drawn at their plainest
## (in between: the middle level). Lower both on a weak graphics card.
@export var crowd_lod_near: float = 32.0
@export var crowd_lod_far: float = 77.0
## Seconds between two stadium waves, and how long one takes to go round.
@export var wave_min_gap: float = 45.0
@export var wave_max_gap: float = 90.0
@export var wave_lap_time: float = 9.0


func half_width() -> float:
	return field_width * 0.5


## How far from the middle of the field a player can get before the side wall
## stops him (see Player.keep_on_field).
func side_limit() -> float:
	return half_width() + wall_gap - wall_standoff


## X of the goal line a team attacking in `dir` is trying to reach.
func goal_x(dir: int) -> float:
	return field_length if dir > 0 else 0.0


## X of the goal line a team attacking in `dir` defends.
func own_goal_x(dir: int) -> float:
	return 0.0 if dir > 0 else field_length


## World X for "own N yard line" of a team attacking in `dir`.
func yard_to_x(dir: int, yard: float) -> float:
	return yard if dir > 0 else field_length - yard
