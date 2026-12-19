class_name PlayerAnimator
extends RefCounted
## Procedural animation for one Player. There are no animation clips: every tick
## a target pose is built from what the player is doing, and the skeleton eases
## toward it.
##
## Pose angles are in degrees, in skeleton space at rest: +X is the character's
## left, +Y up, +Z forward.
##   x: pitch. Positive leans the torso forward, swings a hanging limb back and
##      bends a knee.
##   y: yaw / twist. For a lowered arm it turns the elbow; on the forearm,
##      negative bends the elbow.
##   z: roll. Negative lowers the left arm from the T-pose and leans the torso left.
## Right-side bones are written as if they were the left one and mirrored on the
## way to the skeleton, so a symmetric pose uses the same numbers on both sides.

enum B {
	HIPS, SPINE, CHEST, NECK, HEAD,
	ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R,
	THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R,
	COUNT,
}

const BONE_NAMES: PackedStringArray = [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "Forearm.L", "Hand.L", "UpperArm.R", "Forearm.R", "Hand.R",
	"Thigh.L", "Shin.L", "Foot.L", "Thigh.R", "Shin.R", "Foot.R",
]
## What the same bones are called in the base models PlayerModel builds on.
const BONE_NAMES_LOOK: PackedStringArray = [
	"Hip", "Waist", "Spine02", "NeckTwist01", "Head",
	"L_Upperarm", "L_Forearm", "L_Hand", "R_Upperarm", "R_Forearm", "R_Hand",
	"L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Foot",
]
const ARM_DOWN: float = -78.0
## Seconds before a pass arrives that the hands start following the ball itself.
const HANDS_TIME: float = 0.35
## Yards from a fumbled ball at which the hands start to go for it.
const LOOSE_REACH: float = 2.5
## Half the gap between the two hands on the ball, in metres.
const HANDS_APART: float = 0.11
## The hands never go for a ball further back than this far in front of the line
## of the shoulders, in metres.
const CHEST_CLEAR: float = 0.14
## Seconds before a handoff or toss that the back turns and gets his hands ready.
const HANDOFF_READY_TIME: float = 0.4
## A ball gripped to throw: how far from the wrist (0) to the palm point (1) its
## middle is, and how far off the palm, in metres.
const GRIP_ALONG: float = 1.0
## His body as far as his own arms are concerned, in skeleton units: a ball for
## the head (its middle this far above the head bone), a tube from hips to
## chest, and how thick an arm is. His arms are kept outside these. (The tube
## and the arm are only for a model nothing was measured on: see set_body.)
const HEAD_RADIUS: float = 0.235
const HEAD_RISE: float = 0.18
const TORSO_RADIUS: float = 0.14
const ARM_RADIUS: float = 0.055
## How thick the parts of him a ball can hit are round their bones, in
## skeleton units, where nothing was measured on his model: the head, a hand
## (from the wrist to the fingertips, FINGERS_PAST_PALM times as far as the
## middle of the palm), a thigh and a shin. His upper arm is this many times
## as thick as his forearm.
const BALL_HEAD_RADIUS: float = 0.13
const BALL_HAND_RADIUS: float = 0.05
const BALL_THIGH_RADIUS: float = 0.1
const BALL_SHIN_RADIUS: float = 0.065
const BALL_UPPER_ARM: float = 1.25
const FINGERS_PAST_PALM: float = 2.0
## The first pose branch that is a celebration.
const MODE_CELEBRATE: int = 30
## The ways there are of standing about: easy on one leg, hands on hips,
## hands on knees getting his breath, and staying loose on his toes.
const IDLES: int = 4
## A trunk this far out in front, in thigh lengths, is in the way of bending
## over with the hands on the knees.
const BELLY_IN_THE_WAY: float = 0.9
## How long he sinks into the landing of a jump.
const LAND_TIME: float = 0.22
const REST_NONE: int = 0
## How far behind the hip joints the seat of the pants is, in metres at scale 1.
const SEAT_DEPTH: float = 0.12
const REST_HIPS: int = 1
const REST_KNEES: int = 2
## The furthest over the turf a foot carries him while it is planted, in leg
## lengths: what a leg can reach in front of and behind a hip.
const STRIDE_REACH: float = 0.9
## The furthest a knee and an elbow fold, in degrees.
const KNEE_MOST: float = 150.0
const ELBOW_MOST: float = 152.0
## The most his legs are set apart to keep his thighs out of each other, in
## degrees a leg.
const SPLAY_MOST: float = 18.0
const GRIP_OUT: float = 0.12
## A ball tucked under the arm: its middle this far from the elbow (0) to the
## palm (1), so one end is in the hand and the other in the crook of the elbow.
## It lies along the inside of the forearm, against his body: on the trunk as
## measured off his model, this share of the way up it from the crotch to the
## neck, and this far round from straight ahead toward the arm that has it, in
## degrees. Pressed into his jersey by this share of its own half width.
const TUCK_ALONG: float = 0.68
const TUCK_HEIGHT: float = 0.62
const TUCK_ROUND: float = 42.0
const TUCK_PRESS: float = 0.2
## How far each joint of a finger bends round a ball in the hand, in degrees,
## and the fingers that do.
const FINGER_CURL: float = 34.0
const FINGERS: PackedStringArray = ["Index", "Mid", "Ring", "Pinky"]
## Seconds the ball takes to go from one hand to the other.
const HAND_SWITCH_TIME: float = 0.22
## How many dances a scorer has, ways his teammates cheer and ways the other
## team sulks. The last sulk is the one who walks off.
const DANCES: int = 4
const CHEERS: int = 3
const SULKS: int = 5
const SULK_TRUDGE: int = 4
const SPIKE_TIME: float = 0.4
## How long the quarterback's leg kick lasts when he sends a man in motion.
const MOTION_KICK_TIME: float = 0.7
## How long the quarterback's signals last when he changes the play at the line
## or gives a receiver a hot route.
const AUDIBLE_CALL_TIME: float = 1.0
## How long a taunt takes, and the taunts there are (taunt()). Which of them a
## player does is in resources/player_lines.json.
const TAUNT_TIME: float = 1.7
## An arm hanging at his side, and one brought up so that the bent forearm puts
## the hand at his face.
const TAUNT_HANG: Vector3 = Vector3(0.0, 0.0, -76.0)
const TAUNT_TO_FACE: Vector3 = Vector3(-70.0, 0.0, -86.0)
const TAUNTS: Array[StringName] = [
	&"point_laugh", &"flex", &"finger_wag", &"dust_off", &"wave_off", &"tap_wrist", &"yawn", &"bow",
	&"arms_crossed", &"pat_belly", &"push_glasses", &"blow_kiss", &"shush", &"shake_fist", &"peace_sign",
	&"slow_clap", &"blow_whistle", &"salute",
]
## Seconds a receiver's juke at a cut in his route takes, and seconds a defender
## who fell for it takes to lunge the wrong way and gather himself.
const ROUTE_JUKE_TIME: float = 0.42
const FAKED_OUT_TIME: float = 0.75
## Hands on hips, elbows out. The pose gets the elbows about right and the palms
## are then put on the hips: this far out to the side, up and forward of the
## hips bone, in skeleton units.
const HIP_ARM: Vector3 = Vector3(24.0, 0.0, -44.0)
const HIP_FORE: Vector3 = Vector3(0.0, -100.0, 0.0)
const HIP_HAND: Vector3 = Vector3(0.215, 0.03, 0.06)
## Pose branches for a block: waiting for someone, holding a man, being held.
const MODE_PUMP: int = 22
const MODE_FLAIR: int = 23
## How long the stamp lasts that a quarterback sets his feet with.
const PLANT_TIME: float = 0.26
## How far a quarterback with his feet set stands turned from the way he looks:
## side-on, his front shoulder downfield. Negative is to his right.
const HOLD_TURN: float = -62.0
## A pass, from the tick the ball leaves: how long the motion lasts, and when
## the arm gets to the release and to the end of the follow through, in seconds.
const THROW_TIME: float = 0.5
const THROW_RELEASE: float = 0.07
const THROW_SWING_TO: float = 0.27
## How long the small motion of a toss to the back lasts.
const TOSS_TIME: float = 0.32
## The pass itself, measured off Mixamo's "Quarterback Pass": each bone with
## the arm up by his ear, at the release, halfway down, and at the end of the
## follow through. Forward is where the pass goes. He has stepped onto his
## front (left) foot, the arm comes over the top and ends across his body by
## the other hip, the back heel coming up behind.
const THROW_KEY_RELEASE: float = 1.0
const THROW_KEYS: Array[Array] = [
	[B.HIPS, Vector3(-8.0, -24.0, -7.0), Vector3(2.0, -6.0, -5.0), Vector3(10.0, 2.0, -7.0), Vector3(18.0, 7.0, -8.0)],
	[B.SPINE, Vector3(-1.0, 4.0, -9.0), Vector3(6.0, 15.0, -15.0), Vector3(9.0, 19.0, -14.0), Vector3(11.0, 21.0, -9.0)],
	[B.CHEST, Vector3(-1.0, 4.0, -9.0), Vector3(6.0, 15.0, -15.0), Vector3(9.0, 19.0, -14.0), Vector3(11.0, 21.0, -9.0)],
	[B.HEAD, Vector3(0.0, 18.0, 28.0), Vector3(2.0, -22.0, 35.0), Vector3(-5.0, -43.0, 33.0), Vector3(-24.0, -51.0, 14.0)],
	[B.ARM_L, Vector3(18.0, -27.0, -31.0), Vector3(12.0, -36.0, -50.0), Vector3(9.0, -33.0, -57.0), Vector3(10.0, -41.0, -65.0)],
	[B.FORE_L, Vector3(0.0, -92.0, 0.0), Vector3(0.0, -68.0, 0.0), Vector3(0.0, -35.0, 0.0), Vector3(0.0, -28.0, 0.0)],
	[B.ARM_R, Vector3(-83.0, 31.0, -6.0), Vector3(-45.0, 5.0, -18.0), Vector3(-50.0, -74.0, -78.0), Vector3(-105.0, -74.0, -154.0)],
	[B.FORE_R, Vector3(0.0, -130.0, 0.0), Vector3(0.0, -71.0, 0.0), Vector3(0.0, -34.0, 0.0), Vector3(0.0, -34.0, 0.0)],
	[B.THIGH_L, Vector3(-50.0, -13.0, 5.0), Vector3(-57.0, -14.0, -2.0), Vector3(-59.0, -16.0, -3.0), Vector3(-64.0, -17.0, -5.0)],
	[B.SHIN_L, Vector3(63.0, 0.0, 0.0), Vector3(56.0, 0.0, 0.0), Vector3(52.0, 0.0, 0.0), Vector3(52.0, 0.0, 0.0)],
	[B.FOOT_L, Vector3(-5.0, -2.0, -11.0), Vector3(-3.0, -12.0, -5.0), Vector3(-5.0, -16.0, -4.0), Vector3(-8.0, -19.0, -4.0)],
	[B.THIGH_R, Vector3(19.0, 10.0, 9.0), Vector3(12.0, 29.0, -9.0), Vector3(5.0, 28.0, -10.0), Vector3(-2.0, 23.0, -5.0)],
	[B.SHIN_R, Vector3(77.0, 0.0, 0.0), Vector3(68.0, 0.0, 0.0), Vector3(61.0, 0.0, 0.0), Vector3(55.0, 0.0, 0.0)],
	[B.FOOT_R, Vector3(-20.0, 45.0, -50.0), Vector3(-45.0, 60.0, -30.0), Vector3(-31.0, 50.0, -34.0), Vector3(-26.0, 27.0, -29.0)],
]
const MODE_BLOCK_READY: int = 6
const MODE_BLOCK_HOLD: int = 8
const MODE_BLOCK_FIGHT: int = 9
## What the blocked man does with one arm when he changes side: over the top of
## the blocker's shoulder, or up through under his arm. Seconds each takes.
const MOVE_NONE: int = 0
const MOVE_SWIM: int = 1
const MOVE_RIP: int = 2
const MOVE_TIME: float = 0.38
## Yards between two men at which their hands are fully on each other, and at
## which they have let go.
const GRAB_NEAR: float = 1.3
const GRAB_FAR: float = 1.75
## Where a blocker's hands go on the other man's chest: this far either side of
## the middle and this far down from the line of the shoulders to the chest
## bone (0..1). Where the blocked man's go on a shoulder: this far up and
## forward of the joint. Skeleton units.
const GRAB_CHEST_APART: float = 0.09
const GRAB_CHEST_DOWN: float = 0.45
const GRAB_SHOULDER_UP: float = 0.05
const GRAB_SHOULDER_FRONT: float = 0.07

var player: Player
var skeleton: Skeleton3D

var _bone: PackedInt32Array = PackedInt32Array()
var _rest_local: Array[Quaternion] = []
var _rest_global: Array[Quaternion] = []
var _current: Array[Quaternion] = []
var _pose: PackedVector3Array = PackedVector3Array()
var _hips_rest: Vector3 = Vector3.ZERO
var _ankle_rest_y: float = 0.0
## Palm of each hand, in that hand bone's own space.
var _palm_l: Vector3 = Vector3(0.0, 0.15, 0.0)
var _palm_r: Vector3 = Vector3(0.0, 0.15, 0.0)
## The way each palm faces, in that hand bone's own space.
var _palm_out_l: Vector3 = Vector3.DOWN
var _palm_out_r: Vector3 = Vector3.DOWN
## The ball is gripped in one hand to throw, not clamped under the arm: it sits
## on the palm instead of round the fingers. `_grip_now` is the eased value.
var _grip: bool = false
var _grip_now: float = 0.0
## The ball is tucked between forearm and chest (see `_tuck_ball`); eased the
## same way.
var _tuck: bool = false
var _tuck_now: float = 0.0
## His trunk as measured off his own model (see set_body), from the crotch up
## to the neck. Per ring: the bone that carries it, its middle in that bone's
## own space, the directions "left" and "forward" there, and half its width
## and its depth in front of and behind that middle, in skeleton units.
var _ring_bone: PackedInt32Array = PackedInt32Array()
var _ring_local: PackedVector3Array = PackedVector3Array()
var _ring_left: PackedVector3Array = PackedVector3Array()
var _ring_fwd: PackedVector3Array = PackedVector3Array()
var _ring_size: PackedVector3Array = PackedVector3Array()
## The same rings as he is posed now, in skeleton space (see _pose_body).
var _ring_at: PackedVector3Array = PackedVector3Array()
var _ring_left_now: PackedVector3Array = PackedVector3Array()
var _ring_fwd_now: PackedVector3Array = PackedVector3Array()
## How thick his forearm is (skin to bone), in skeleton units.
var _forearm_radius: float = ARM_RADIUS
## How far each leg is turned out from straight down so that his thighs are
## not in each other, in degrees: 0 for a man whose thighs have the room.
var _leg_splay: float = 0.0
## The middle of each palm as his fingers say, and the way it faces, in that
## hand bone's own space. The same as `_palm_l` and so on on a model with no
## finger bones.
var _grip_l: Vector3 = Vector3(0.0, 0.15, 0.0)
var _grip_r: Vector3 = Vector3(0.0, 0.15, 0.0)
var _grip_out_l: Vector3 = Vector3.DOWN
var _grip_out_r: Vector3 = Vector3.DOWN
## Middle of the head, in the head bone's own space.
var _head_centre: Vector3 = Vector3(0.0, HEAD_RISE, 0.0)
## How much each hand is resting on its hip this tick (0..1).
var _hip_l: float = 0.0
var _hip_r: float = 0.0
## How much the arms are being kept out of the body just now (0..1).
var _clear_now: float = 0.0
## "Up" in the space the hips bone is positioned in.
var _hips_up: Vector3 = Vector3.UP
var _ground: float = 1.0
var _ground_current: float = 1.0
var _rate: float = 14.0
var _phase: float = 0.0
var _clock: float = 0.0
var _throw_timer: float = 0.0
var _spike_timer: float = 0.0
## What is left of the stamp a quarterback sets his feet with.
var _plant_timer: float = 0.0
## What is left of the leg kick, and the side it goes to (+1 his right).
var _kick_timer: float = 0.0
var _kick_side: float = 1.0
## What is left of the quarterback's signals at the line, and what they are: 0
## an audible, +1 or -1 a hot route for a man on his right or his left.
var _call_timer: float = 0.0
var _call_side: float = 0.0
var _taunt_timer: float = 0.0
var _taunt_kind: StringName = &""
## He does it leaning over a man on the ground.
var _taunt_lean: bool = false
## Seconds he still has to say of the line he is saying (talk()).
var _talk_timer: float = 0.0
## Above 0 while he jukes at a cut in his route, and the side he cuts to (+1 his
## right); the same for a defender who has been faked out and the side he lunges to.
var _juke_timer: float = 0.0
var _juke_side: float = 1.0
var _faked_timer: float = 0.0
var _faked_side: float = 1.0
var _was_thrower: bool = false
## Seconds left in which the ball leaving his hand is the throw his arm has
## made already (net_throw).
var _threw_ahead: float = 0.0
## The throwing motion being played is a toss to the back, not a pass.
var _toss: bool = false
var _ball_hand: int = B.HAND_L
## Which hand the ball is in just now: 0 the left, 1 the right, in between
## while it goes across from one to the other.
var _hand_now: float = 0.0
## The line across the knuckles of each hand, from the first finger to the
## little one, in that hand bone's own space: the way a ball in the hand lies.
var _across_l: Vector3 = Vector3.ZERO
var _across_r: Vector3 = Vector3.ZERO
## The joints of the fingers of each hand, the rotation each has at rest, and
## the axis (in its own space) it turns about to close on the palm. How far
## each hand is closed now (0 open, 1 round a ball), and as last written.
var _finger_l: PackedInt32Array = PackedInt32Array()
var _finger_r: PackedInt32Array = PackedInt32Array()
var _finger_rest_l: Array[Quaternion] = []
var _finger_rest_r: Array[Quaternion] = []
var _finger_axis_l: PackedVector3Array = PackedVector3Array()
var _finger_axis_r: PackedVector3Array = PackedVector3Array()
var _curl_l: float = 0.0
var _curl_r: float = 0.0
var _curl_l_set: float = 0.0
var _curl_r_set: float = 0.0
## His other hand is on the ball he holds in `_ball_hand` (a quarterback with
## his feet set). `_support_now` is the eased value.
var _support: bool = false
var _support_now: float = 0.0
## Above 0 while both hands follow the ball (a pass coming in, or one just
## caught): how strongly, and the world position they go to.
var _hands_weight: float = 0.0
var _hands_target: Vector3 = Vector3.ZERO
## The same for the hand that does not end up carrying the ball: it lets go
## once the catch is made.
var _off_hand_weight: float = 0.0
## How far from the midpoint of the shoulders both palms can meet, in skeleton
## units.
var _hands_reach: float = 0.5
## Shoulder to palm with the arm straight, in skeleton units.
var _arm_length: float = 0.6
## Where the ball hand would be without that, in world space.
var _anchor_rest: Vector3 = Vector3.ZERO
## Which shoulder he has turned over to see a ball behind him (+1 left, -1
## right, 0 not turned), and whether he turned to anything this tick.
var _twist_side: float = 0.0
var _turned: bool = false
## "Forward" in the chest bone's own space.
var _chest_forward: Vector3 = Vector3.BACK

## Which pose branch is active; a change eases in instead of snapping.
var _mode: int = 0
var _mode_prev: int = 0
var _settle: float = 1.0
## Blend rate that keeps up with the stride cycle (0 when not running).
var _cycle_rate: float = 0.0
var _scratch: PackedVector3Array = PackedVector3Array()

# Gait
var _run: float = 0.0
var _sprint: float = 0.0
var _turbo: float = 0.0
var _leg_length: float = 0.9
## Every bone the pose is written to, the rotation each had after the last
## tick and after the one before, and the same for where the hips are. Between
## ticks the screen is shown the blend (see present), so that his limbs move
## as often as the picture is drawn and not only as often as the game ticks.
var _shown: PackedInt32Array = PackedInt32Array()
var _shown_now: Array[Quaternion] = []
var _shown_was: Array[Quaternion] = []
var _hips_now: Vector3 = Vector3.ZERO
var _hips_was: Vector3 = Vector3.ZERO
## Whether the skeleton holds a blend at the moment, and not the last tick's pose.
var _presented: bool = false
## Standing about with nothing to do. Which of the IDLES ways he is standing,
## how long until he changes to another, which side he favours in it (1 or
## -1), how long he has stood still, and how far into it he is (0..1).
var _idle_kind: int = 0
var _idle_left: float = 0.0
var _idle_side: float = 1.0
var _still: float = 0.0
var _idle_now: float = 0.0
var _idle_used: bool = false
## For tests: the way of standing about he is made to use, or -1.
var idle_pick: int = -1
## For the galleries: the stance he lines up in whatever his job is, 0 for an
## offensive lineman's and 1 for a defensive lineman's. Below 0: his own.
var stance_pick: int = -1
## How much his right hand is put down on the turf (a lineman's stance), and
## how far in front of his shoulder, in leg lengths.
var _down_hand: float = 0.0
var _down_hand_ahead: float = 0.0
## How far below a lineman's usual stance his hips are, so that his hand
## reaches the turf. Skeleton units.
var _stance_sink: float = 0.0
## Seconds left of taking the landing of a jump in his knees, and whether he
## was in the air last tick.
var _land_timer: float = 0.0
var _was_jumping: bool = false
## Where his hands rest while he stands about (a REST_ value), and how far
## they are there (0..1).
var _rest: int = REST_NONE
## How far the front of his trunk is from the middle of it at its biggest.
var _belly: float = 0.0
var _rest_weight: float = 0.0
## Hip joint to knee and knee to ankle, in skeleton units.
var _thigh_len: float = 0.42
var _shin_len: float = 0.42
## Which way he is going against the way he faces, eased: 1 ahead, -1 back;
## 1 to his left, -1 to his right.
var _go_fwd: float = 1.0
var _go_side: float = 0.0
## Blend rate that keeps his legs up with the stride, and whether the stride
## had his legs on this tick and the last.
var _stride_rate: float = 0.0
var _stride: bool = false
var _stride_prev: bool = false
var _hop: float = 0.0
var _hop_current: float = 0.0
var _vel_prev: Vector3 = Vector3.ZERO
var _acc_fwd: float = 0.0
var _acc_left: float = 0.0
var _punch: float = 0.0
var _punch_wait: float = 0.0
## How far into the "throw it to me" wave he is (0..1), and his own point in
## the swing so that two open receivers do not wave in step.
var _wave: float = 0.0
var _wave_offset: float = 0.0

# Locked up in a block. The man being blocked keeps trying one side and then
# the other; the blocker reads which and slides with him a beat late.
## How strongly each hand is to hold on to the other man this tick, the eased
## values, who that is, and whether the hands go on his chest (the blocker's)
## or on his shoulders (the blocked man's).
var _grab_l: float = 0.0
var _grab_r: float = 0.0
var _grab_l_now: float = 0.0
var _grab_r_now: float = 0.0
var _grab_with: Player = null
var _grab_chest: bool = false
## The side he is working to: +1 his own left, -1 his right. `_fight_now` is
## the eased value, which is what the pose leans by.
var _fight_side: float = 1.0
var _fight_now: float = 0.0
var _fight_wait: float = 0.0
## The arm move the blocked man is throwing, and how much of it is left.
var _move: int = MOVE_NONE
var _move_timer: float = 0.0

# Loose limbs: a damped spring per bone, kicked by hits and landings.
var _flop: PackedVector3Array = PackedVector3Array()
var _flop_vel: PackedVector3Array = PackedVector3Array()
var _flop_stiffness: float = 160.0
var _flop_damping: float = 15.0

static var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_player: Player, p_skeleton: Skeleton3D) -> void:
	player = p_player
	skeleton = p_skeleton
	_pose.resize(B.COUNT)
	_scratch.resize(B.COUNT)
	_flop.resize(B.COUNT)
	_flop_vel.resize(B.COUNT)
	for i: int in B.COUNT:
		var bone_name: String = BONE_NAMES[i]
		var idx: int = skeleton.find_bone(bone_name)
		if idx < 0:
			idx = skeleton.find_bone(bone_name.replace(".", "_"))
		if idx < 0:
			idx = skeleton.find_bone(BONE_NAMES_LOOK[i])
		if idx < 0:
			push_error("PlayerAnimator: bone '%s' is missing from the player model" % bone_name)
		_bone.append(idx)
		var local: Quaternion = Quaternion.IDENTITY
		var global: Quaternion = Quaternion.IDENTITY
		if idx >= 0:
			local = skeleton.get_bone_rest(idx).basis.orthonormalized().get_rotation_quaternion()
			global = skeleton.get_bone_global_rest(idx).basis.orthonormalized().get_rotation_quaternion()
		_rest_local.append(local)
		_rest_global.append(global)
		_current.append(Quaternion.IDENTITY)
	if _bone[B.HIPS] >= 0:
		_hips_rest = skeleton.get_bone_rest(_bone[B.HIPS]).origin
		var hips_parent: int = skeleton.get_bone_parent(_bone[B.HIPS])
		if hips_parent >= 0:
			_hips_up = skeleton.get_bone_global_rest(hips_parent).basis.inverse() * Vector3.UP
	if _bone[B.FOOT_L] >= 0:
		_ankle_rest_y = skeleton.get_bone_global_rest(_bone[B.FOOT_L]).origin.y
		if _bone[B.HIPS] >= 0:
			_leg_length = maxf(skeleton.get_bone_global_rest(_bone[B.HIPS]).origin.y - _ankle_rest_y, 0.1)
		if _bone[B.THIGH_L] >= 0 and _bone[B.SHIN_L] >= 0:
			var knee: Vector3 = skeleton.get_bone_global_rest(_bone[B.SHIN_L]).origin
			_thigh_len = maxf(skeleton.get_bone_global_rest(_bone[B.THIGH_L]).origin.distance_to(knee), 0.05)
			_shin_len = maxf(knee.distance_to(skeleton.get_bone_global_rest(_bone[B.FOOT_L]).origin), 0.05)
	if _bone[B.CHEST] >= 0:
		_chest_forward = skeleton.get_bone_global_rest(_bone[B.CHEST]).basis.orthonormalized().inverse() * Vector3.BACK
	_palm_l = _palm_offset(B.HAND_L, B.FORE_L, _palm_l)
	_palm_r = _palm_offset(B.HAND_R, B.FORE_R, _palm_r)
	if _bone[B.HEAD] >= 0:
		_head_centre = skeleton.get_bone_global_rest(_bone[B.HEAD]).basis.orthonormalized().inverse() * Vector3(0.0, HEAD_RISE, 0.0)
	# The model stands with its arms out and its palms to the turf.
	if _bone[B.HAND_L] >= 0:
		_palm_out_l = skeleton.get_bone_global_rest(_bone[B.HAND_L]).basis.orthonormalized().inverse() * Vector3.DOWN
	if _bone[B.HAND_R] >= 0:
		_palm_out_r = skeleton.get_bone_global_rest(_bone[B.HAND_R]).basis.orthonormalized().inverse() * Vector3.DOWN
	if _bone[B.ARM_L] >= 0 and _bone[B.ARM_R] >= 0 and _bone[B.FORE_L] >= 0 and _bone[B.HAND_L] >= 0:
		var shoulder: Vector3 = skeleton.get_bone_global_rest(_bone[B.ARM_L]).origin
		var elbow: Vector3 = skeleton.get_bone_global_rest(_bone[B.FORE_L]).origin
		var palm: Vector3 = skeleton.get_bone_global_rest(_bone[B.HAND_L]) * _palm_l
		var arm: float = shoulder.distance_to(elbow) + elbow.distance_to(palm)
		var half_width: float = shoulder.distance_to(skeleton.get_bone_global_rest(_bone[B.ARM_R]).origin) * 0.5
		# Each arm runs from its own shoulder, so the two meet a little short of
		# a full arm's length from the middle.
		_hands_reach = sqrt(maxf(arm * arm - half_width * half_width, 0.01)) * 0.9
		_arm_length = arm
	_grip_l = _palm_l
	_grip_r = _palm_r
	_grip_out_l = _palm_out_l
	_grip_out_r = _palm_out_r
	_measure_palm(B.HAND_L, 1.0)
	_measure_palm(B.HAND_R, -1.0)
	# Where the fingers say the palm is and faces is what the ball goes by.
	_palm_out_l = _grip_out_l
	_palm_out_r = _grip_out_r
	set_body(PackedVector4Array(), 0.0, 0.0)
	# Start each player at a different point of the idle sway.
	_clock = float(player.index) * 1.7 + (0.0 if player.team == null else float(player.team.attack_dir))
	_wave_offset = _rng.randf_range(0.0, TAU)
	_idle_kind = _rng.randi() % IDLES
	_idle_left = _rng.randf_range(2.0, 8.0)
	_idle_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_fight_side = 1.0 if _rng.randf() < 0.5 else -1.0


## Finds the middle of a palm and the way it faces from the finger bones: half
## way from the wrist to the knuckle of the middle finger, facing square to the
## fingers and to the line across the knuckles. `side` is +1 for the left hand.
func _measure_palm(hand: int, side: float) -> void:
	if _bone[hand] < 0:
		return
	var prefix: String = "L_" if side > 0.0 else "R_"
	var mid: int = skeleton.find_bone(prefix + "Mid1")
	var index: int = skeleton.find_bone(prefix + "Index1")
	var pinky: int = skeleton.find_bone(prefix + "Pinky1")
	if mid < 0 or index < 0 or pinky < 0:
		return
	var to_hand: Transform3D = skeleton.get_bone_global_rest(_bone[hand]).affine_inverse()
	var knuckle: Vector3 = to_hand * skeleton.get_bone_global_rest(mid).origin
	var across: Vector3 = to_hand * skeleton.get_bone_global_rest(index).origin - to_hand * skeleton.get_bone_global_rest(pinky).origin
	var out: Vector3 = knuckle.cross(across) * side
	if out.length_squared() < 0.0000001:
		return
	if side > 0.0:
		_grip_l = knuckle * 0.5
		_grip_out_l = out.normalized()
		_across_l = -across.normalized()
	else:
		_grip_r = knuckle * 0.5
		_grip_out_r = out.normalized()
		_across_r = -across.normalized()
	# A finger closes by turning from the way it points toward the way the
	# palm faces.
	var hand_rest: Basis = skeleton.get_bone_global_rest(_bone[hand]).basis.orthonormalized()
	var hinge: Vector3 = (hand_rest * knuckle.normalized()).cross(hand_rest * out.normalized()).normalized()
	for finger: String in FINGERS:
		for joint: int in [1, 2, 3]:
			var idx: int = skeleton.find_bone("%s%s%d" % [prefix, finger, joint])
			if idx < 0:
				continue
			var rest: Quaternion = skeleton.get_bone_rest(idx).basis.orthonormalized().get_rotation_quaternion()
			var axis: Vector3 = skeleton.get_bone_global_rest(idx).basis.orthonormalized().inverse() * hinge
			if side > 0.0:
				_finger_l.append(idx)
				_finger_rest_l.append(rest)
				_finger_axis_l.append(axis)
			else:
				_finger_r.append(idx)
				_finger_rest_r.append(rest)
				_finger_axis_r.append(axis)


## Closes the fingers of each hand by `left` and `right` (0 open, 1 round a
## ball). Only writes to the skeleton when something has changed.
func _curl_fingers(left: float, right: float) -> void:
	if absf(left - _curl_l_set) > 0.005:
		_curl_l_set = left
		for i: int in _finger_l.size():
			skeleton.set_bone_pose_rotation(_finger_l[i], _finger_rest_l[i] * Quaternion(_finger_axis_l[i], deg_to_rad(FINGER_CURL) * left))
	if absf(right - _curl_r_set) > 0.005:
		_curl_r_set = right
		for i: int in _finger_r.size():
			skeleton.set_bone_pose_rotation(_finger_r[i], _finger_rest_r[i] * Quaternion(_finger_axis_r[i], deg_to_rad(FINGER_CURL) * right))


## Tells the animator the shape of this player's body, in skeleton units as he
## stands at rest: `rings` is his trunk from the crotch up to the neck (per
## ring its height, half its width, and how far it reaches in front of and
## behind the skeleton's origin). With no rings he is taken for a round tube
## from hips to chest, TORSO_RADIUS thick.
## `thigh_inner` is how far the inside of his thigh is from its bone.
func set_body(rings: PackedVector4Array, forearm_radius: float, thigh_inner: float) -> void:
	if forearm_radius > 0.0:
		_forearm_radius = forearm_radius
	_leg_splay = 0.0
	if thigh_inner > 0.0 and _bone[B.THIGH_L] >= 0 and _bone[B.SHIN_L] >= 0:
		# Halfway down the thigh its inside has to be on its own side of him.
		var hip: Vector3 = skeleton.get_bone_global_rest(_bone[B.THIGH_L]).origin
		var half: float = hip.distance_to(skeleton.get_bone_global_rest(_bone[B.SHIN_L]).origin) * 0.4
		_leg_splay = clampf(rad_to_deg(atan2(thigh_inner * 0.9 - absf(hip.x), maxf(half, 0.01))), 0.0, SPLAY_MOST)
	_ring_bone.clear()
	_ring_local.clear()
	_ring_left.clear()
	_ring_fwd.clear()
	_ring_size.clear()
	_belly = 0.0
	var spine: Array[int] = []
	for i: int in [B.HIPS, B.SPINE, B.CHEST, B.NECK]:
		if _bone[i] >= 0:
			spine.append(i)
	if spine.size() < 2:
		return
	if rings.is_empty():
		var low: Vector3 = skeleton.get_bone_global_rest(_bone[spine[0]]).origin
		var high: Vector3 = skeleton.get_bone_global_rest(_bone[spine[mini(2, spine.size() - 1)]]).origin
		for at: Vector3 in [low, high]:
			rings.append(Vector4(at.y, TORSO_RADIUS, at.z + TORSO_RADIUS, TORSO_RADIUS - at.z))
	for ring: Vector4 in rings:
		# The bone at or below this height carries the ring; its middle is on
		# the line of the spine there.
		var carrier: int = spine[0]
		var above: int = spine[1]
		for k: int in spine.size() - 1:
			if skeleton.get_bone_global_rest(_bone[spine[k]]).origin.y <= ring.x:
				carrier = spine[k]
				above = spine[k + 1]
		var rest: Transform3D = skeleton.get_bone_global_rest(_bone[carrier])
		var next: Vector3 = skeleton.get_bone_global_rest(_bone[above]).origin
		var rise: float = next.y - rest.origin.y
		var share: float = clampf((ring.x - rest.origin.y) / rise, 0.0, 1.0) if absf(rise) > 0.0001 else 0.0
		var middle: Vector3 = Vector3(lerpf(rest.origin.x, next.x, share), ring.x, lerpf(rest.origin.z, next.z, share))
		var to_bone: Basis = rest.basis.orthonormalized().inverse()
		_ring_bone.append(_bone[carrier])
		_ring_local.append(rest.affine_inverse() * middle)
		_ring_left.append(to_bone * Vector3.RIGHT)
		_ring_fwd.append(to_bone * Vector3.BACK)
		_ring_size.append(Vector3(ring.y, maxf(ring.z - middle.z, 0.02), maxf(ring.w + middle.z, 0.02)))
		_belly = maxf(_belly, maxf(ring.z - middle.z, 0.02))
	_ring_at.resize(_ring_bone.size())
	_ring_left_now.resize(_ring_bone.size())
	_ring_fwd_now.resize(_ring_bone.size())


## Works out where the rings of his trunk are as he is posed now.
func _pose_body() -> void:
	for i: int in _ring_bone.size():
		var pose: Transform3D = skeleton.get_bone_global_pose(_ring_bone[i])
		var basis: Basis = pose.basis.orthonormalized()
		_ring_at[i] = pose * _ring_local[i]
		_ring_left_now[i] = basis * _ring_left[i]
		_ring_fwd_now[i] = basis * _ring_fwd[i]


## Where `point` has to be for something `radius` thick there to be outside his
## trunk as measured off his model (itself, if it already is). In skeleton
## space, as he was posed when _pose_body() last ran.
func _outside_trunk(point: Vector3, radius: float) -> Vector3:
	var count: int = _ring_at.size()
	if count < 2:
		return point
	# The nearest place on the line through the middles of the rings.
	var best: float = INF
	var nearest: Vector3 = point
	var seg: int = 0
	var share: float = 0.0
	for i: int in count - 1:
		var along: Vector3 = _ring_at[i + 1] - _ring_at[i]
		var t: float = clampf((point - _ring_at[i]).dot(along) / maxf(along.length_squared(), 0.000001), 0.0, 1.0)
		var on: Vector3 = _ring_at[i] + along * t
		var d: float = point.distance_squared_to(on)
		if d < best:
			best = d
			nearest = on
			seg = i
			share = t
	var left: Vector3 = _ring_left_now[seg].lerp(_ring_left_now[seg + 1], share).normalized()
	var fwd: Vector3 = _ring_fwd_now[seg].lerp(_ring_fwd_now[seg + 1], share).normalized()
	var size: Vector3 = _ring_size[seg].lerp(_ring_size[seg + 1], share)
	var off: Vector3 = point - nearest
	var x: float = off.dot(left)
	var z: float = off.dot(fwd)
	var rest: Vector3 = off - left * x - fwd * z
	# Past either end of the trunk: only what is level with the end counts.
	if rest.length() > radius:
		return point
	var wide: float = size.x + radius
	var deep: float = (size.y if z >= 0.0 else size.z) + radius
	var inside: float = (x / wide) * (x / wide) + (z / deep) * (z / deep)
	if inside >= 1.0:
		return point
	if inside < 0.0001:
		# Dead centre there is no way out to prefer: forward will do.
		return nearest + rest + fwd * (size.y + radius)
	var grow: float = 1.0 / sqrt(inside)
	return nearest + rest + (left * x + fwd * z) * grow


## How far into his own trunk something `radius` thick at `point` is (0 when
## it is clear of it). `point` is in world space and the answer in metres.
## For tests.
func trunk_depth(point: Vector3, radius: float) -> float:
	_pose_body()
	var scale: float = skeleton.global_basis.get_scale().x
	var local: Vector3 = skeleton.global_transform.affine_inverse() * point
	return local.distance_to(_outside_trunk(local, radius / scale)) * scale


## How far into his own trunk his arms are, by his own measurements, in
## metres. For tests.
func arm_depth() -> float:
	_pose_body()
	var worst: float = 0.0
	for arm: Array in [[B.ARM_L, B.FORE_L, B.HAND_L, _grip_l], [B.ARM_R, B.FORE_R, B.HAND_R, _grip_r]]:
		var upper_idx: int = _bone[arm[0]]
		var fore_idx: int = _bone[arm[1]]
		var hand_idx: int = _bone[arm[2]]
		if upper_idx < 0 or fore_idx < 0 or hand_idx < 0:
			continue
		var elbow: Vector3 = skeleton.get_bone_global_pose(fore_idx).origin
		var hand: Transform3D = skeleton.get_bone_global_pose(hand_idx)
		var palm_local: Vector3 = arm[3]
		# The upper arm lies against his side whatever he does: from the elbow on.
		for point: Vector3 in [elbow, elbow.lerp(hand.origin, 0.5), hand.origin, hand * palm_local]:
			worst = maxf(worst, point.distance_to(_outside_trunk(point, _forearm_radius)))
	return worst * skeleton.global_basis.get_scale().x


## Every part of him a ball can hit, as he is posed now, in world space: for
## each one [where its bone starts, where it ends, how thick he is round it].
## His hands and arms, his head, his trunk as measured off his model, and his
## legs. Whatever pose he is in: arms up in a jump, down at his sides, flat on
## the turf.
func ball_blockers() -> Array[Array]:
	var parts: Array[Array] = []
	var to_world: Transform3D = skeleton.global_transform
	var scale: float = to_world.basis.get_scale().x
	for arm: Array in [[B.ARM_L, B.FORE_L, B.HAND_L, _palm_l], [B.ARM_R, B.FORE_R, B.HAND_R, _palm_r]]:
		if _bone[arm[0]] < 0 or _bone[arm[1]] < 0 or _bone[arm[2]] < 0:
			continue
		var shoulder: Vector3 = skeleton.get_bone_global_pose(_bone[arm[0]]).origin
		var elbow: Vector3 = skeleton.get_bone_global_pose(_bone[arm[1]]).origin
		var hand: Transform3D = skeleton.get_bone_global_pose(_bone[arm[2]])
		var palm: Vector3 = arm[3]
		parts.append([to_world * shoulder, to_world * elbow, _forearm_radius * BALL_UPPER_ARM * scale])
		parts.append([to_world * elbow, to_world * hand.origin, _forearm_radius * scale])
		parts.append([to_world * hand.origin, to_world * (hand * (palm * FINGERS_PAST_PALM)), BALL_HAND_RADIUS * scale])
	if _bone[B.HEAD] >= 0:
		var middle: Vector3 = to_world * (skeleton.get_bone_global_pose(_bone[B.HEAD]) * _head_centre)
		parts.append([middle, middle, BALL_HEAD_RADIUS * scale])
	_pose_body()
	for i: int in _ring_at.size() - 1:
		var low: Vector3 = _ring_size[i]
		var high: Vector3 = _ring_size[i + 1]
		# As round as he is wide and deep there, taken together.
		var girth: float = (low.x + high.x + (low.y + low.z + high.y + high.z) * 0.5) * 0.25
		parts.append([to_world * _ring_at[i], to_world * _ring_at[i + 1], girth * scale])
	for leg: Array in [[B.THIGH_L, B.SHIN_L, B.FOOT_L], [B.THIGH_R, B.SHIN_R, B.FOOT_R]]:
		if _bone[leg[0]] < 0 or _bone[leg[1]] < 0 or _bone[leg[2]] < 0:
			continue
		var hip: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[leg[0]]).origin
		var knee: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[leg[1]]).origin
		var ankle: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[leg[2]]).origin
		parts.append([hip, knee, BALL_THIGH_RADIUS * scale])
		parts.append([knee, ankle, BALL_SHIN_RADIUS * scale])
	return parts


## Each hand bone (left, right) in world space as he is posed now. For tests.
func hand_frames() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for hand: int in [B.HAND_L, B.HAND_R]:
		if _bone[hand] < 0:
			result.append(player.global_transform)
		else:
			result.append(skeleton.global_transform * skeleton.get_bone_global_pose(_bone[hand]))
	return result


## The middle of each palm (left, right) as his fingers say, in world space as
## he is posed now. For tests.
func palms() -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for hand: Array in [[B.HAND_L, _grip_l], [B.HAND_R, _grip_r]]:
		var local: Vector3 = hand[1]
		if _bone[hand[0]] < 0:
			result.append(player.global_position)
		else:
			result.append(skeleton.global_transform * (skeleton.get_bone_global_pose(_bone[hand[0]]) * local))
	return result


## The palm sits a little past the wrist, along the line of the forearm at rest.
## Worked out from the rest pose so it does not matter which way the hand bone's
## own axes point.
func _palm_offset(hand: int, fore: int, fallback: Vector3) -> Vector3:
	if _bone[hand] < 0 or _bone[fore] < 0:
		return fallback
	var hand_rest: Transform3D = skeleton.get_bone_global_rest(_bone[hand])
	var along: Vector3 = hand_rest.origin - skeleton.get_bone_global_rest(_bone[fore]).origin
	return hand_rest.basis.inverse() * (along * 0.45)


## World position of the hand that holds the ball. While the hands are following
## the ball this is where the hand is on its way to, so the ball is not chasing
## a hand that is chasing the ball.
func ball_anchor() -> Vector3:
	if _hands_weight > 0.0:
		return _anchor_rest
	return _palm_world()


## Midpoint between the shoulders, in world space, as he is posed now.
func shoulders() -> Vector3:
	if _bone[B.ARM_L] < 0 or _bone[B.ARM_R] < 0:
		return player.global_position + Vector3(0.0, 1.2, 0.0)
	var mid: Vector3 = (skeleton.get_bone_global_pose(_bone[B.ARM_L]).origin + skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin) * 0.5
	return skeleton.global_transform * mid


## Top of his neck, in world space, as he is posed now.
func head_position() -> Vector3:
	if _bone[B.HEAD] < 0:
		return shoulders() + Vector3(0.0, 0.25, 0.0)
	return skeleton.global_transform * skeleton.get_bone_global_pose(_bone[B.HEAD]).origin


## His hips, in world space, as he is posed now.
func seat_position() -> Vector3:
	var out: Vector3 = seat_out()
	if out == Vector3.ZERO:
		return player.global_position + Vector3(0.0, 0.9, 0.0)
	var to_world: Transform3D = skeleton.global_transform
	var left: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[B.THIGH_L]).origin
	var right: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[B.THIGH_R]).origin
	return (left + right) * 0.5 + out * (SEAT_DEPTH * to_world.basis.get_scale().x)


## The way the seat of the pants points, in world space, however the body is
## bent or lying: out behind someone standing, up and back from someone
## crouched at the line, up from someone face down. Zero without the bones to
## tell by.
func seat_out() -> Vector3:
	if _bone[B.HIPS] < 0 or _bone[B.CHEST] < 0 or _bone[B.THIGH_L] < 0 or _bone[B.THIGH_R] < 0:
		return Vector3.ZERO
	var turn: Basis = skeleton.global_basis
	var across: Vector3 = turn * (skeleton.get_bone_global_pose(_bone[B.THIGH_R]).origin - skeleton.get_bone_global_pose(_bone[B.THIGH_L]).origin)
	var up: Vector3 = turn * (skeleton.get_bone_global_pose(_bone[B.CHEST]).origin - skeleton.get_bone_global_pose(_bone[B.HIPS]).origin)
	var out: Vector3 = across.cross(up).normalized()
	# Flat on their back it would go into the turf: out toward the feet then.
	if out.y < -0.35:
		out = (-up.normalized() + Vector3(0.0, 0.5, 0.0)).normalized()
	return out


## How far straight out from there he can get both hands on a ball, in metres.
func hands_reach() -> float:
	return _hands_reach * skeleton.global_basis.get_scale().x


## The spot nearest to `point` that both palms can get to, with his shoulders
## moved `shift` from where they are now. All in world space.
func nearest_reach(point: Vector3, shift: Vector3) -> Vector3:
	if _bone[B.ARM_L] < 0 or _bone[B.ARM_R] < 0:
		return point
	var to_world: Transform3D = skeleton.global_transform
	var left: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[B.ARM_L]).origin + shift
	var right: Vector3 = to_world * skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin + shift
	var arm: float = _arm_length * to_world.basis.get_scale().x * 0.92
	var result: Vector3 = point
	# Pulling it inside one arm's reach can push it out of the other's, so the
	# two take turns a few times.
	for i: int in 4:
		for shoulder: Vector3 in [left, right]:
			var to: Vector3 = result - shoulder
			if to.length() > arm:
				result = shoulder + to.normalized() * arm
	return result


func _palm_world() -> Vector3:
	if _bone[B.HAND_L] < 0 or _bone[B.HAND_R] < 0:
		return player.global_position + Vector3(0.0, 1.1, 0.0)
	_pose_body()
	var share: float = smoothstep(0.0, 1.0, _hand_now)
	var held: Vector3
	if share <= 0.0:
		held = _held_point(false)
	elif share >= 1.0:
		held = _held_point(true)
	else:
		held = _held_point(false).lerp(_held_point(true), share)
	# Wherever the arm has got to, the ball is not inside him.
	if _tuck_now > 0.0 or (share > 0.0 and share < 1.0):
		held = _outside_trunk(held, _ball_radius() * (1.0 - TUCK_PRESS))
	return skeleton.global_transform * held


## Half the width of the ball, in skeleton units.
func _ball_radius() -> float:
	return GRIP_OUT / skeleton.global_basis.get_scale().x


## Middle of the ball as one hand has it, in skeleton space: on the palm, or
## tucked along that forearm.
func _held_point(right: bool) -> Vector3:
	var hand: Transform3D = skeleton.get_bone_global_pose(_bone[B.HAND_R if right else B.HAND_L])
	# Off the palm by half the ball's width, so the hand is round it and not
	# through it.
	var out: Vector3 = (hand.basis.orthonormalized() * (_palm_out_r if right else _palm_out_l)).normalized()
	var held: Vector3 = hand * (_palm_r if right else _palm_l) + out * _ball_radius()
	if _tuck_now > 0.0:
		held = held.lerp(_tuck_point(right), _tuck_now)
	return held


## Middle of a ball tucked under one arm, in skeleton space: halfway down the
## forearm, in off it toward his body by the arm's thickness and nearly half
## the ball's width.
func _tuck_point(right: bool) -> Vector3:
	var fore_idx: int = _bone[B.FORE_R if right else B.FORE_L]
	var hand_idx: int = _bone[B.HAND_R if right else B.HAND_L]
	if fore_idx < 0 or hand_idx < 0:
		return skeleton.get_bone_global_pose(maxi(hand_idx, 0)).origin
	var elbow: Vector3 = skeleton.get_bone_global_pose(fore_idx).origin
	var palm: Vector3 = skeleton.get_bone_global_pose(hand_idx) * (_palm_r if right else _palm_l)
	var along: Vector3 = elbow.lerp(palm, TUCK_ALONG)
	var axis: Vector3 = (palm - elbow).normalized()
	var to_body: Vector3 = _trunk_middle(TUCK_HEIGHT) - along
	var inward: Vector3 = to_body - axis * to_body.dot(axis)
	if inward.length_squared() < 0.000001:
		return along
	return along + inward.normalized() * (_forearm_radius + _ball_radius() * 0.85)


## The middle of his trunk `share` of the way up it (0 the crotch, 1 the neck),
## in skeleton space, as he was posed when _pose_body() last ran.
func _trunk_middle(share: float) -> Vector3:
	var count: int = _ring_at.size()
	if count < 2:
		return skeleton.get_bone_global_pose(maxi(_bone[B.CHEST], 0)).origin
	var at: float = clampf(share, 0.0, 1.0) * float(count - 1)
	var ring: int = mini(int(at), count - 2)
	return _ring_at[ring].lerp(_ring_at[ring + 1], at - float(ring))


## Where the middle of a ball tucked under one arm belongs: against the front
## of his body on that side, wherever his own shape puts that. Skeleton space,
## as he was posed when _pose_body() last ran.
func _tuck_spot(right: bool) -> Vector3:
	var count: int = _ring_at.size()
	if count < 2:
		return _tuck_point(right)
	var at: float = TUCK_HEIGHT * float(count - 1)
	var ring: int = mini(int(at), count - 2)
	var share: float = at - float(ring)
	var middle: Vector3 = _ring_at[ring].lerp(_ring_at[ring + 1], share)
	var left: Vector3 = _ring_left_now[ring].lerp(_ring_left_now[ring + 1], share).normalized()
	var fwd: Vector3 = _ring_fwd_now[ring].lerp(_ring_fwd_now[ring + 1], share).normalized()
	var size: Vector3 = _ring_size[ring].lerp(_ring_size[ring + 1], share)
	var reach: float = _ball_radius() * (1.0 - TUCK_PRESS)
	var round: float = deg_to_rad(TUCK_ROUND)
	var across: float = sin(round) / (size.x + reach)
	var ahead: float = cos(round) / (size.y + reach)
	var out: float = 1.0 / sqrt(across * across + ahead * ahead)
	return middle + (fwd * cos(round) + left * sin(round) * (-1.0 if right else 1.0)) * out


## Brings the arm that has the ball tucked under it to where that puts the ball
## against his body (see _tuck_spot), whatever his build. Runs after the pose
## has been written to the skeleton and works on the bones directly.
func _fit_tuck(right: bool, weight: float) -> void:
	if weight <= 0.0 or _ring_at.size() < 2:
		return
	var upper: int = B.ARM_R if right else B.ARM_L
	var fore: int = B.FORE_R if right else B.FORE_L
	var hand: int = B.HAND_R if right else B.HAND_L
	if _bone[upper] < 0 or _bone[fore] < 0 or _bone[hand] < 0:
		return
	var palm_local: Vector3 = _palm_r if right else _palm_l
	var want: Vector3 = _tuck_spot(right)
	# Moving the palm moves the middle of the forearm less far, so a few goes.
	for i: int in 3:
		var palm: Vector3 = skeleton.get_bone_global_pose(_bone[hand]) * palm_local
		_reach_arm(upper, fore, hand, palm_local, palm + (want - _tuck_point(right)), weight)


## Brings the hand that has the ball in it (not tucked) out to where the ball
## is clear of his body, where the pose alone would put it inside him: a pose
## made for a lean man has the hands of a big one in his chest. Runs after the
## pose has been written to the skeleton and works on the bones directly.
func _fit_grip(right: bool, weight: float) -> void:
	if weight <= 0.0 or _ring_at.size() < 2:
		return
	var upper: int = B.ARM_R if right else B.ARM_L
	var fore: int = B.FORE_R if right else B.FORE_L
	var hand: int = B.HAND_R if right else B.HAND_L
	if _bone[upper] < 0 or _bone[fore] < 0 or _bone[hand] < 0:
		return
	var hand_pose: Transform3D = skeleton.get_bone_global_pose(_bone[hand])
	var palm_local: Vector3 = _palm_r if right else _palm_l
	var out: Vector3 = (hand_pose.basis.orthonormalized() * (_palm_out_r if right else _palm_out_l)).normalized()
	var have: Vector3 = hand_pose * palm_local + out * _ball_radius()
	var want: Vector3 = _outside_trunk(have, _ball_radius())
	if want.distance_squared_to(have) < 0.000001:
		return
	_reach_arm(upper, fore, hand, palm_local, hand_pose * palm_local + (want - have), weight)


## Which way the long axis of the carried ball points, in world space: along the
## forearm when it is tucked, otherwise the way it lies in the hand that has it.
func ball_axis() -> Vector3:
	var dir: Vector3 = player.facing
	if not player.is_down():
		dir = dir + Vector3(0.0, 0.45, 0.0)
	dir = dir.normalized()
	if _bone[B.HAND_L] < 0 or _bone[B.HAND_R] < 0:
		return dir
	var share: float = smoothstep(0.0, 1.0, _hand_now)
	var left: Vector3 = _held_axis(false, dir) if share < 1.0 else dir
	var right: Vector3 = _held_axis(true, dir) if share > 0.0 else dir
	if share <= 0.0:
		return left
	if share >= 1.0:
		return right
	return left.slerp(right, share).normalized()


## The same for a ball in one hand. `ahead` is the way it points with nothing
## to go by.
func _held_axis(right: bool, ahead: Vector3) -> Vector3:
	var fore_idx: int = _bone[B.FORE_R if right else B.FORE_L]
	var hand: Transform3D = skeleton.get_bone_global_pose(_bone[B.HAND_R if right else B.HAND_L])
	var dir: Vector3 = ahead
	var across: Vector3 = _across_r if right else _across_l
	if across != Vector3.ZERO:
		# Across the palm, whichever end of it is the one more nearly ahead.
		dir = (skeleton.global_basis * (hand.basis.orthonormalized() * across)).normalized()
		if dir.dot(ahead) < 0.0:
			dir = -dir
	if _tuck_now <= 0.0 or fore_idx < 0:
		return dir
	var elbow: Vector3 = skeleton.get_bone_global_pose(fore_idx).origin
	var palm: Vector3 = hand * (_palm_r if right else _palm_l)
	var fore: Vector3 = skeleton.global_basis * (palm - elbow)
	if fore.length_squared() < 0.000001:
		return dir
	return dir.slerp(fore.normalized(), _tuck_now).normalized()


## In an online match's picture the person has let go of a pass: the arm goes
## now, and the ball when the server says.
func net_throw() -> void:
	_throw_timer = THROW_TIME
	_toss = false
	_threw_ahead = 1.0


## Shows him `share` of the way from the pose of the tick before to the pose
## of the last one (as Engine.get_physics_interpolation_fraction() has it).
## For the picture only: restore() puts the last tick's pose back.
func present(share: float) -> void:
	if _shown_was.size() != _shown.size() or _shown.is_empty():
		return
	share = clampf(share, 0.0, 1.0)
	for i: int in _shown.size():
		skeleton.set_bone_pose_rotation(_shown[i], _shown_was[i].slerp(_shown_now[i], share))
	if _bone[B.HIPS] >= 0:
		skeleton.set_bone_pose_position(_bone[B.HIPS], _hips_was.lerp(_hips_now, share))
	_presented = true


## Puts the pose of the last tick back on the skeleton after present(), so
## that whatever reads his bones in the game reads where they really are.
func restore() -> void:
	if not _presented:
		return
	_presented = false
	for i: int in _shown.size():
		skeleton.set_bone_pose_rotation(_shown[i], _shown_now[i])
	if _bone[B.HIPS] >= 0:
		skeleton.set_bone_pose_position(_bone[B.HIPS], _hips_now)


## Notes the pose this tick ended in. `instant`: he was put here, not moved
## here, so there is nothing to blend from.
func _keep_pose(instant: bool) -> void:
	if _shown.is_empty():
		for i: int in B.COUNT:
			if _bone[i] >= 0:
				_shown.append(_bone[i])
		_shown.append_array(_finger_l)
		_shown.append_array(_finger_r)
		_shown_now.resize(_shown.size())
		instant = true
	if not instant:
		_shown_was = _shown_now.duplicate()
		_hips_was = _hips_now
	for i: int in _shown.size():
		_shown_now[i] = skeleton.get_bone_pose_rotation(_shown[i])
	if _bone[B.HIPS] >= 0:
		_hips_now = skeleton.get_bone_pose_position(_bone[B.HIPS])
	if instant:
		_shown_was = _shown_now.duplicate()
		_hips_was = _hips_now


func update(delta: float, instant: bool) -> void:
	restore()
	_clock += delta
	_throw_timer = maxf(_throw_timer - delta, 0.0)
	_threw_ahead = maxf(_threw_ahead - delta, 0.0)
	_spike_timer = maxf(_spike_timer - delta, 0.0)
	_plant_timer = maxf(_plant_timer - delta, 0.0)
	_kick_timer = maxf(_kick_timer - delta, 0.0)
	_call_timer = maxf(_call_timer - delta, 0.0)
	_taunt_timer = maxf(_taunt_timer - delta, 0.0)
	_talk_timer = maxf(_talk_timer - delta, 0.0)
	_juke_timer = maxf(_juke_timer - delta, 0.0)
	_faked_timer = maxf(_faked_timer - delta, 0.0)
	_ground = 1.0
	_rate = 14.0
	_cycle_rate = 0.0
	_stride_prev = _stride
	_stride = false
	_stride_rate = 0.0
	_hop = 0.0
	_flop_stiffness = 160.0
	_flop_damping = 15.0
	_hands_weight = 0.0
	_off_hand_weight = 0.0
	_grip = false
	_support = false
	_tuck = false
	_hip_l = 0.0
	_hip_r = 0.0
	_rest = REST_NONE
	_rest_weight = 0.0
	_down_hand = 0.0
	_idle_used = false
	_grab_l = 0.0
	_grab_r = 0.0
	if instant:
		_reset_dynamics()
	_track_momentum(delta)
	_watch_ball(delta)
	_turned = false
	_build_pose(delta)
	if not _idle_used:
		_idle_now = 0.0
		_still = 0.0
	# Over his stance, or over his walk to a new spot.
	if _call_timer > 0.0:
		_audible_call()
	# A taunt is for a player on his feet with his hands free.
	if _taunt_timer > 0.0:
		var carrying: bool = player.has_ball and player.play != null and not player.play.ball_dead
		if player.state == Player.State.DOWN or player.state == Player.State.DIVING or carrying:
			_taunt_timer = 0.0
		else:
			_taunt()
	if _talk_timer > 0.0:
		_talking()
	# Flying off the wall he comes down like one who jumped.
	var jumping: bool = player.state == Player.State.JUMPING or player.state == Player.State.WALL_KICK
	if _was_jumping and not jumping and not instant:
		_land_timer = LAND_TIME
	_was_jumping = jumping
	if _land_timer > 0.0:
		_land_timer = maxf(_land_timer - delta, 0.0)
		if player.state == Player.State.DOWN or player.state == Player.State.DIVING or jumping or instant:
			_land_timer = 0.0
		else:
			_landing()
	if not _turned:
		_twist_side = 0.0
	_update_flop(delta)

	# The stride must not be smoothed away, but a change of pose still eases in.
	if _mode != _mode_prev:
		_mode_prev = _mode
		_settle = 0.0
	_settle = minf(_settle + delta / 0.2, 1.0)
	var rate: float = _rate
	if _cycle_rate > rate:
		rate = lerpf(rate, _cycle_rate, _settle)

	var blend: float = 1.0 if instant else 1.0 - exp(-rate * delta)
	# A change of what his arms are doing does not shorten his stride: legs
	# that were striding and still are keep up with it.
	var blend_legs: float = blend
	if _stride and _stride_prev and _stride_rate > rate and not instant:
		blend_legs = 1.0 - exp(-_stride_rate * delta)
	_grip_now = lerpf(_grip_now, 1.0 if _grip else 0.0, blend)
	_tuck_now = lerpf(_tuck_now, 1.0 if _tuck else 0.0, blend)
	var hand_to: float = 1.0 if _ball_hand == B.HAND_R else 0.0
	_hand_now = hand_to if instant or not player.has_ball else move_toward(_hand_now, hand_to, delta / HAND_SWITCH_TIME)
	_ground_current = lerpf(_ground_current, _ground, blend)
	_hop_current = lerpf(_hop_current, _hop, blend_legs)
	for i: int in B.COUNT:
		var idx: int = _bone[i]
		if idx < 0:
			continue
		var e: Vector3 = _pose[i]
		if i == B.THIGH_L or i == B.THIGH_R:
			# No closer together than his thighs have room for.
			e.z = maxf(e.z, _leg_splay)
		if i == B.ARM_R or i == B.FORE_R or i == B.HAND_R or i == B.THIGH_R or i == B.SHIN_R or i == B.FOOT_R:
			e.y = -e.y
			e.z = -e.z
		var target: Quaternion = Quaternion(Vector3.RIGHT, deg_to_rad(e.x)) \
			* Quaternion(Vector3.UP, deg_to_rad(e.y)) \
			* Quaternion(Vector3.BACK, deg_to_rad(e.z))
		_current[i] = _current[i].slerp(target, blend_legs if i >= B.THIGH_L and i <= B.FOOT_R else blend).normalized()
		var g: Quaternion = _rest_global[i]
		skeleton.set_bone_pose_rotation(idx, _rest_local[i] * (g.inverse() * _current[i] * g))
	_plant_feet()
	# The hand the ball is in closes round it; the other one too while it is on it.
	var holds: float = 1.0 if player.has_ball else 0.0
	var other: float = holds * (0.7 if _support else 0.0)
	var in_right: float = smoothstep(0.0, 1.0, _hand_now)
	_curl_l = lerpf(_curl_l, lerpf(holds, other, in_right), blend)
	_curl_r = lerpf(_curl_r, lerpf(other, holds, in_right), blend)
	_curl_fingers(_curl_l if _curl_l > 0.01 else 0.0, _curl_r if _curl_r > 0.01 else 0.0)
	if player.has_ball:
		_pose_body()
		var to_right: float = smoothstep(0.0, 1.0, _hand_now)
		_fit_tuck(false, _tuck_now * (1.0 - to_right))
		_fit_tuck(true, _tuck_now * to_right)
		_fit_grip(false, (1.0 - _tuck_now) * (1.0 - to_right))
		_fit_grip(true, (1.0 - _tuck_now) * to_right)
	if _hands_weight > 0.0:
		_anchor_rest = _palm_world()
		var pc: PlayController = player.play
		if player.has_ball and pc != null:
			# Exactly where the ball will put itself this tick.
			_hands_target = pc.ball.settle_position(_anchor_rest, pc.ball.settle_share(delta))
		_reach_hands()
	if _hip_l > 0.0 or _hip_r > 0.0:
		_hands_to_hips()
	if _rest != REST_NONE and _rest_weight > 0.0:
		_rest_hands()
	if _down_hand > 0.0:
		_hand_to_turf()
	# The off hand comes off the ball quicker than a pose eases, as he throws.
	_support_now = 1.0 if instant and _support else move_toward(_support_now, 1.0 if _support else 0.0, delta / 0.1)
	if _support_now > 0.0 and _hands_weight <= 0.0:
		_support_ball()
	# A hand takes hold, and lets go for a swim or a rip, quicker than a pose eases.
	_grab_l_now = move_toward(_grab_l_now, _grab_l, delta / 0.09)
	_grab_r_now = move_toward(_grab_r_now, _grab_r, delta / 0.09)
	if _grab_l_now > 0.0 or _grab_r_now > 0.0:
		_grab_partner()
	# Whatever the pose and the reaching have done with them, his arms are not
	# inside him: the same pose puts a lean man's hand on his hip and a wide
	# man's in his belly.
	_clear_now = 1.0
	_pose_body()
	_clear_arm(B.ARM_L, B.FORE_L, B.HAND_L, _palm_l)
	_clear_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r)
	_keep_pose(instant)


# --- Hands on another player -----------------------------------------------------

## The two places on him that a man he is locked up with puts his hands, in
## world space as he is posed now: either side of the front of his chest, or on
## top of his shoulders.
func grab_points(chest: bool) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	if _bone[B.ARM_L] < 0 or _bone[B.ARM_R] < 0 or _bone[B.CHEST] < 0:
		var middle: Vector3 = player.global_position + Vector3(0.0, 1.2, 0.0)
		points.append(middle)
		points.append(middle)
		return points
	var left: Vector3 = skeleton.get_bone_global_pose(_bone[B.ARM_L]).origin
	var right: Vector3 = skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin
	var chest_pose: Transform3D = skeleton.get_bone_global_pose(_bone[B.CHEST])
	var forward: Vector3 = (chest_pose.basis.orthonormalized() * _chest_forward).normalized()
	var to_world: Transform3D = skeleton.global_transform
	if chest:
		var across: Vector3 = (left - right).normalized()
		var plate: Vector3 = ((left + right) * 0.5).lerp(chest_pose.origin, GRAB_CHEST_DOWN) + forward * TORSO_RADIUS
		points.append(to_world * (plate + across * GRAB_CHEST_APART))
		points.append(to_world * (plate - across * GRAB_CHEST_APART))
	else:
		var lift: Vector3 = Vector3(0.0, GRAB_SHOULDER_UP, 0.0) + forward * GRAB_SHOULDER_FRONT
		points.append(to_world * (left + lift))
		points.append(to_world * (right + lift))
	return points


## Which way the man being blocked is trying to get round, in world space: no
## length when he is going straight at his blocker (or is not being blocked).
func fight_lean() -> Vector3:
	if _mode != MODE_BLOCK_FIGHT:
		return Vector3.ZERO
	return skeleton.global_basis.x.normalized() * _fight_now


## Where each palm is to go on the man he has hold of (left, then right), in
## his own skeleton space: each hand takes the place on its own side.
func _grab_targets() -> PackedVector3Array:
	var points: PackedVector3Array = _grab_with.animator.grab_points(_grab_chest)
	var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
	var a: Vector3 = to_skeleton * points[0]
	var b: Vector3 = to_skeleton * points[1]
	return PackedVector3Array([a, b] if a.x >= b.x else [b, a])


## Puts the palms on the man he is locked up with. Runs after the pose has been
## written to the skeleton and works on the bones directly.
func _grab_partner() -> void:
	if _grab_with == null or not is_instance_valid(_grab_with) or _grab_with.animator == null or _hands_weight > 0.0:
		_grab_l_now = 0.0
		_grab_r_now = 0.0
		return
	var targets: PackedVector3Array = _grab_targets()
	_reach_arm(B.ARM_L, B.FORE_L, B.HAND_L, _palm_l, targets[0], _grab_l_now)
	_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, targets[1], _grab_r_now)


## How far each palm is from where it has hold of the other man (left, right),
## in metres, or -1 for a hand that has let go. For tests.
func grab_gaps() -> Vector2:
	var gaps: Vector2 = Vector2(-1.0, -1.0)
	if _grab_with == null or not is_instance_valid(_grab_with) or _grab_with.animator == null:
		return gaps
	var targets: PackedVector3Array = _grab_targets()
	var scale: float = skeleton.global_basis.get_scale().x
	if _grab_l_now >= 1.0:
		gaps.x = (skeleton.get_bone_global_pose(_bone[B.HAND_L]) * _palm_l).distance_to(targets[0]) * scale
	if _grab_r_now >= 1.0:
		gaps.y = (skeleton.get_bone_global_pose(_bone[B.HAND_R]) * _palm_r).distance_to(targets[1]) * scale
	return gaps


# --- Arms out of the body --------------------------------------------------------

## Where his hands rest while he stands about (see _rest): on his hips, on his
## knees. Each palm is put there and turned to
## lie on what it rests on.
func _rest_hands() -> void:
	if _bone[B.HIPS] < 0 or _bone[B.CHEST] < 0 or _bone[B.SHIN_L] < 0 or _bone[B.SHIN_R] < 0:
		return
	_pose_body()
	for right: bool in [false, true]:
		var side: float = -1.0 if right else 1.0
		var upper: int = B.ARM_R if right else B.ARM_L
		var fore: int = B.FORE_R if right else B.FORE_L
		var hand: int = B.HAND_R if right else B.HAND_L
		var palm: Vector3 = _palm_r if right else _palm_l
		var out: Vector3 = _palm_out_r if right else _palm_out_l
		var to: Vector3 = Vector3.ZERO
		var onto: Vector3 = Vector3.ZERO
		match _rest:
			REST_HIPS:
				# On the side of his waist, as wide as he is there.
				var middle: Vector3 = _trunk_middle(0.2)
				to = _outside_trunk(middle + Vector3(0.03 * side, 0.0, 0.006), _forearm_radius + 0.005)
				onto = middle - to
			_:
				# On top of the thigh, above the knee.
				var knee: Vector3 = skeleton.get_bone_global_pose(_bone[B.SHIN_R if right else B.SHIN_L]).origin
				var hip: Vector3 = skeleton.get_bone_global_pose(_bone[B.THIGH_R if right else B.THIGH_L]).origin
				var on_bone: Vector3 = knee.lerp(hip, 0.42)
				to = on_bone + Vector3(0.0, 0.05, 0.03)
				onto = on_bone - to
		_reach_arm(upper, fore, hand, palm, to, _rest_weight)
		_face_palm(hand, out, onto, _rest_weight)
		_reach_arm(upper, fore, hand, palm, to, _rest_weight)


## A lineman's hand on the turf: his right hand goes down in front of that
## shoulder, a little in toward the middle of him, fingers to the grass.
func _hand_to_turf() -> void:
	if _bone[B.ARM_R] < 0 or _bone[B.HAND_R] < 0:
		return
	var shoulder: Vector3 = skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin
	var elbow: Vector3 = skeleton.get_bone_global_pose(_bone[B.FORE_R]).origin
	var palm: Vector3 = skeleton.get_bone_global_pose(_bone[B.HAND_R]) * _palm_r
	# The turf is where the skeleton stands; his fingers are on it, so his
	# palm is a little above.
	var to: Vector3 = Vector3(shoulder.x * 0.6, 0.15 * _leg_length, shoulder.z + _down_hand_ahead * _leg_length)
	# Too far for his arm: he sits lower next tick, until it reaches with
	# the elbow a little bent.
	var arm: float = (elbow - shoulder).length() + (palm - elbow).length()
	_stance_sink = clampf(_stance_sink + ((to - shoulder).length() - arm * 0.97) * 0.3, 0.0, 0.3 * _leg_length)
	_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, to, _down_hand)
	_face_palm(B.HAND_R, _palm_out_r, Vector3.DOWN, _down_hand * 0.6)
	_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, to, _down_hand)


## Turns a hand at the wrist so that its palm faces along `onto`, as far as a
## wrist goes. Skeleton space.
func _face_palm(hand: int, out_local: Vector3, onto: Vector3, weight: float) -> void:
	var idx: int = _bone[hand]
	if idx < 0 or onto.length_squared() < 0.000001 or out_local.length_squared() < 0.000001:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(idx)
	var now: Vector3 = (pose.basis.orthonormalized() * out_local).normalized()
	var turn: Quaternion = Quaternion(now, onto.normalized())
	if turn.get_angle() > deg_to_rad(75.0):
		turn = Quaternion(turn.get_axis(), deg_to_rad(75.0))
	var turned: Basis = (Basis(turn) * pose.basis).orthonormalized()
	var parent_idx: int = skeleton.get_bone_parent(idx)
	var parent_basis: Basis = Basis.IDENTITY
	if parent_idx >= 0:
		parent_basis = skeleton.get_bone_global_pose(parent_idx).basis.orthonormalized()
	var local: Quaternion = (parent_basis.inverse() * turned).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(idx, skeleton.get_bone_pose_rotation(idx).slerp(local, weight))


## Rests the palms on the hips, wherever the dance has put the hips.
func _hands_to_hips() -> void:
	if _bone[B.HIPS] < 0:
		return
	var hips: Transform3D = skeleton.get_bone_global_pose(_bone[B.HIPS])
	var frame: Basis = hips.basis.orthonormalized() * Basis(_rest_global[B.HIPS].inverse())
	_reach_arm(B.ARM_L, B.FORE_L, B.HAND_L, _palm_l, hips.origin + frame * HIP_HAND, _hip_l)
	_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, hips.origin + frame * Vector3(-HIP_HAND.x, HIP_HAND.y, HIP_HAND.z), _hip_r)


## Where `point` has to be for an arm there to be outside his head and trunk
## (itself, if it already is). In skeleton space, as he was posed when
## _pose_body() last ran.
func _outside_body(point: Vector3) -> Vector3:
	var result: Vector3 = _outside_trunk(point, _forearm_radius)
	var head: Vector3 = skeleton.get_bone_global_pose(_bone[B.HEAD]) * _head_centre
	var off: Vector3 = result - head
	if off.length() < HEAD_RADIUS + _forearm_radius:
		result = head + (off.normalized() if off.length_squared() > 0.000001 else Vector3.BACK) * (HEAD_RADIUS + _forearm_radius)
	return result


## How far into his own head or trunk his arms are, in skeleton units: 0 when
## they are clear of it. For tests.
func arm_overlap() -> float:
	_pose_body()
	var worst: float = 0.0
	for arm: Array in [[B.ARM_L, B.FORE_L, B.HAND_L, _palm_l], [B.ARM_R, B.FORE_R, B.HAND_R, _palm_r]]:
		var fore_idx: int = _bone[arm[1]]
		var hand_idx: int = _bone[arm[2]]
		if fore_idx < 0 or hand_idx < 0:
			continue
		var elbow: Vector3 = skeleton.get_bone_global_pose(fore_idx).origin
		var hand: Transform3D = skeleton.get_bone_global_pose(hand_idx)
		var palm_local: Vector3 = arm[3]
		for point: Vector3 in [elbow, elbow.lerp(hand.origin, 0.5), hand.origin, hand * palm_local]:
			worst = maxf(worst, point.distance_to(_outside_body(point)))
	return worst


## Swings one arm clear of his head and trunk: the upper arm until the elbow is
## out, then the forearm until the wrist and palm are. Runs after the pose has
## been written to the skeleton and works on the bones directly.
func _clear_arm(upper: int, fore: int, hand: int, palm_local: Vector3) -> void:
	var upper_idx: int = _bone[upper]
	var fore_idx: int = _bone[fore]
	var hand_idx: int = _bone[hand]
	if upper_idx < 0 or fore_idx < 0 or hand_idx < 0 or _bone[B.HEAD] < 0 or _bone[B.HIPS] < 0 or _bone[B.CHEST] < 0:
		return
	# Moving the forearm out can bring it back in somewhere else, so a few times.
	for i: int in 4:
		var elbow: Vector3 = skeleton.get_bone_global_pose(fore_idx).origin
		var elbow_to: Vector3 = _outside_body(elbow)
		var moved: bool = elbow_to.distance_squared_to(elbow) > 0.0000001
		if moved:
			_swing_bone(upper_idx, elbow, elbow_to)
		elbow = skeleton.get_bone_global_pose(fore_idx).origin
		var wrist: Transform3D = skeleton.get_bone_global_pose(hand_idx)
		# Whichever part of the forearm and hand is deepest in leads it out.
		var deepest: Vector3 = wrist.origin
		var deepest_to: Vector3 = deepest
		var depth: float = 0.0
		for point: Vector3 in [elbow.lerp(wrist.origin, 0.5), wrist.origin, wrist * palm_local]:
			var to: Vector3 = _outside_body(point)
			if point.distance_to(to) > depth:
				depth = point.distance_to(to)
				deepest = point
				deepest_to = to
		if depth > 0.0:
			_swing_bone(fore_idx, deepest, deepest_to)
		elif not moved:
			# All of it is clear of him.
			return


## Turns a bone about its own joint so that `from`, a point that moves with it,
## comes onto the line to `to`. Skeleton space.
func _swing_bone(idx: int, from: Vector3, to: Vector3) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(idx)
	var a: Vector3 = from - pose.origin
	var b: Vector3 = to - pose.origin
	if a.length_squared() < 0.000001 or b.length_squared() < 0.000001 or a.normalized().dot(b.normalized()) > 0.99999:
		return
	var turned: Basis = (Basis(Quaternion(a.normalized(), b.normalized())) * pose.basis).orthonormalized()
	var parent_idx: int = skeleton.get_bone_parent(idx)
	var parent_basis: Basis = Basis.IDENTITY
	if parent_idx >= 0:
		parent_basis = skeleton.get_bone_global_pose(parent_idx).basis.orthonormalized()
	var local: Quaternion = (parent_basis.inverse() * turned).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(idx, skeleton.get_bone_pose_rotation(idx).slerp(local, _clear_now))


# --- Hands on the ball -----------------------------------------------------------

## Decides whether the hands follow the ball this tick: a pass he is about to
## make a play on, or one he has just caught and is bringing in.
func _watch_ball(delta: float) -> void:
	var pc: PlayController = player.play
	if pc == null or pc.ball == null:
		return
	var ball: Ball = pc.ball
	if player.has_ball:
		if player.catch_timer > 0.0:
			# The ball eases from where it was caught to where it is carried,
			# with the carrying hand on it all the way.
			_hands_target = ball.global_position
			_hands_weight = 1.0
			_off_hand_weight = smoothstep(0.0, 1.0, player.catch_timer / maxf(player.tuning.catch_blend_time, 0.01))
		return
	var tipped: bool = pc.phase == PlayController.Phase.TIPPED
	if not pc.ball_dead and (tipped or pc.phase == PlayController.Phase.LOOSE):
		# A fumble: anyone who has seen it and is nearly on it goes down for it.
		# A tipped pass: anyone near it reaches for it.
		if (player.is_down() and player.dive_reach_timer <= 0.0) or not (tipped or pc.sees_loose_ball(player)):
			return
		var to_ball: Vector3 = ball.global_position - player.position
		to_ball.y = 0.0
		var near: float = 1.0 - to_ball.length() / LOOSE_REACH
		if near > 0.0:
			_hands_target = ball.global_position
			_hands_weight = smoothstep(0.0, 1.0, near)
			_off_hand_weight = _hands_weight
		return
	if pc.ball_dead or ball.state != Ball.State.FLIGHT or ball.thrower == player:
		return
	# Flat on the turf he only reaches if he has just dived for it.
	if player.is_down() and player.dive_reach_timer <= 0.0:
		return
	var remaining: float = ball.flight_time - ball.flight_elapsed
	if remaining > HANDS_TIME:
		return
	var to_spot: Vector3 = ball.target_point - player.position
	to_spot.y = 0.0
	var off_feet: bool = player.state == Player.State.JUMPING or player.dive_reach_timer > 0.0
	if to_spot.length() > (5.0 if off_feet or ball.intended == player else 3.0):
		return
	# The ball moves once more before this pose is drawn.
	_hands_target = ball.next_flight_position(delta)
	_hands_weight = smoothstep(0.0, 1.0, 1.0 - remaining / HANDS_TIME)
	_off_hand_weight = _hands_weight


## Turns and leans the upper body toward the ball the hands are following.
func _turn_to_ball(amount: float) -> void:
	if _hands_weight > 0.0:
		_turn_toward(_hands_target, _hands_weight * amount)


## Twists him from the hips up to face `point` (world space), so that what his
## hands are doing happens in front of his chest and not behind his back. The
## feet keep going the way they were.
func _turn_toward(point: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	_turned = true
	var local: Vector3 = skeleton.global_transform.affine_inverse() * point
	if local.x * local.x + local.z * local.z < 0.0004:
		return
	var angle: float = rad_to_deg(atan2(local.x, local.z))
	# Straight behind him either shoulder would do: he stays with the one he
	# has already turned over instead of whipping round to the other.
	if _twist_side != 0.0 and absf(angle) > 110.0 and signf(angle) != _twist_side:
		angle += 360.0 * _twist_side
	elif absf(angle) > 8.0:
		_twist_side = signf(angle)
	var turn: float = clampf(angle, -150.0, 150.0) * weight
	_pose[B.HIPS].y += turn * 0.1
	_pose[B.SPINE].y += turn * 0.27
	_pose[B.SPINE].z -= clampf(turn, -70.0, 70.0) * 0.2
	_pose[B.CHEST].y += turn * 0.3
	_pose[B.NECK].y += turn * 0.1
	_pose[B.HEAD].y += turn * 0.23


## Puts both palms on the ball, one either side of it. Runs after the pose has
## been written to the skeleton and works on the bones directly.
func _reach_hands() -> void:
	var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
	var target: Vector3 = to_skeleton * _hands_target
	# Half the gap between the hands, in skeleton units. +X is his left.
	var apart: float = HANDS_APART * to_skeleton.basis.get_scale().x
	# Nobody's arms go back through his own body: a ball behind the line of his
	# shoulders is waited for just in front of it, until he has turned to it.
	if _bone[B.CHEST] >= 0 and _bone[B.ARM_L] >= 0 and _bone[B.ARM_R] >= 0:
		var forward: Vector3 = (skeleton.get_bone_global_pose(_bone[B.CHEST]).basis.orthonormalized() * _chest_forward).normalized()
		var mid: Vector3 = (skeleton.get_bone_global_pose(_bone[B.ARM_L]).origin + skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin) * 0.5
		var ahead: float = (target - mid).dot(forward)
		var least: float = CHEST_CLEAR * to_skeleton.basis.get_scale().x
		if ahead < least:
			target += forward * (least - ahead)
	var carries_left: bool = _ball_hand == B.HAND_L
	_reach_arm(B.ARM_L, B.FORE_L, B.HAND_L, _palm_l, target + Vector3(apart, 0.0, 0.0), _hands_weight if carries_left else _off_hand_weight)
	_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, target - Vector3(apart, 0.0, 0.0), _off_hand_weight if carries_left else _hands_weight)


## Puts the palm of the off hand on the far side of the ball from the hand that
## holds it. Runs after the pose has been written to the skeleton.
func _support_ball() -> void:
	if _bone[B.ARM_L] < 0 or _bone[B.ARM_R] < 0:
		return
	var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
	var ball: Vector3 = to_skeleton * _palm_world()
	var across: Vector3 = (skeleton.get_bone_global_pose(_bone[B.ARM_L]).origin - skeleton.get_bone_global_pose(_bone[B.ARM_R]).origin).normalized()
	var apart: float = HANDS_APART * to_skeleton.basis.get_scale().x
	if _ball_hand == B.HAND_R:
		_reach_arm(B.ARM_L, B.FORE_L, B.HAND_L, _palm_l, ball + across * apart, _support_now)
	else:
		_reach_arm(B.ARM_R, B.FORE_R, B.HAND_R, _palm_r, ball - across * apart, _support_now)


## Two-bone reach for one arm: bends the elbow until the palm is the right
## distance from the shoulder, then swings the whole arm onto the line to the
## target. Which way the elbow points is left to the pose underneath.
func _reach_arm(upper: int, fore: int, hand: int, palm_local: Vector3, target: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var upper_idx: int = _bone[upper]
	var fore_idx: int = _bone[fore]
	var hand_idx: int = _bone[hand]
	if upper_idx < 0 or fore_idx < 0 or hand_idx < 0:
		return
	var upper_pose: Transform3D = skeleton.get_bone_global_pose(upper_idx)
	var fore_pose: Transform3D = skeleton.get_bone_global_pose(fore_idx)
	var shoulder: Vector3 = upper_pose.origin
	var elbow: Vector3 = fore_pose.origin
	var palm: Vector3 = skeleton.get_bone_global_pose(hand_idx) * palm_local
	var upper_len: float = (elbow - shoulder).length()
	var fore_len: float = (palm - elbow).length()
	var to: Vector3 = target - shoulder
	if upper_len < 0.001 or fore_len < 0.001 or to.length_squared() < 0.000001:
		return
	# Never quite straight, so the elbow keeps a side to bend to.
	var dist: float = clampf(to.length(), absf(upper_len - fore_len) + 0.001, (upper_len + fore_len) * 0.98)

	var a: Vector3 = (shoulder - elbow) / upper_len
	var b: Vector3 = (palm - elbow) / fore_len
	var axis: Vector3 = a.cross(b)
	if axis.length_squared() < 0.0001:
		axis = a.cross(Vector3.UP)
	if axis.length_squared() < 0.0001:
		axis = a.cross(Vector3.RIGHT)
	axis = axis.normalized()
	var bend: float = acos(clampf((upper_len * upper_len + fore_len * fore_len - dist * dist) / (2.0 * upper_len * fore_len), -1.0, 1.0))
	var bend_turn: Basis = Basis(axis, bend - a.angle_to(b))
	var palm_bent: Vector3 = elbow + bend_turn * (palm - elbow)
	var swing: Basis = Basis(Quaternion((palm_bent - shoulder).normalized(), to.normalized()))

	var upper_basis: Basis = (swing * upper_pose.basis).orthonormalized()
	var fore_basis: Basis = (swing * bend_turn * fore_pose.basis).orthonormalized()
	var parent_idx: int = skeleton.get_bone_parent(upper_idx)
	var parent_basis: Basis = Basis.IDENTITY
	if parent_idx >= 0:
		parent_basis = skeleton.get_bone_global_pose(parent_idx).basis.orthonormalized()
	var upper_local: Quaternion = (parent_basis.inverse() * upper_basis).get_rotation_quaternion()
	var fore_local: Quaternion = (upper_basis.inverse() * fore_basis).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(upper_idx, skeleton.get_bone_pose_rotation(upper_idx).slerp(upper_local, weight))
	skeleton.set_bone_pose_rotation(fore_idx, skeleton.get_bone_pose_rotation(fore_idx).slerp(fore_local, weight))


## Moves the hips so the lower foot rests on the turf: this is what makes a
## crouch sink and a run bob without any per-pose height numbers. The hop on
## top of it is the moment in a running stride when both feet are in the air.
func _plant_feet() -> void:
	var hips: int = _bone[B.HIPS]
	var foot_l: int = _bone[B.FOOT_L]
	var foot_r: int = _bone[B.FOOT_R]
	if hips < 0 or foot_l < 0 or foot_r < 0:
		return
	skeleton.set_bone_pose_position(hips, _hips_rest)
	var lowest: float = minf(skeleton.get_bone_global_pose(foot_l).origin.y, skeleton.get_bone_global_pose(foot_r).origin.y)
	var lift: float = (_ankle_rest_y - lowest) * _ground_current + _hop_current * _leg_length
	skeleton.set_bone_pose_position(hips, _hips_rest + _hips_up * lift)


# --- Momentum and loose limbs --------------------------------------------------------

func _reset_dynamics() -> void:
	_vel_prev = Vector3(player.velocity.x, 0.0, player.velocity.z)
	_acc_fwd = 0.0
	_acc_left = 0.0
	_turbo = 0.0
	_punch = 0.0
	_punch_wait = 0.0
	_grab_l_now = 0.0
	_grab_r_now = 0.0
	_grab_with = null
	_support_now = 0.0
	_fight_now = 0.0
	_move = MOVE_NONE
	_move_timer = 0.0
	_wave = 0.0
	_hop_current = 0.0
	_settle = 1.0
	for i: int in B.COUNT:
		_flop[i] = Vector3.ZERO
		_flop_vel[i] = Vector3.ZERO


## Smoothed acceleration along and across the way the player faces. It leans
## him into a start, sits him back on a stop and banks him through a cut.
func _track_momentum(delta: float) -> void:
	if delta <= 0.0:
		return
	var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	var acc: Vector3 = (flat - _vel_prev) / delta
	_vel_prev = flat
	var forward: Vector3 = Vector3(player.facing.x, 0.0, player.facing.z)
	var left: Vector3 = Vector3.UP.cross(forward)
	var blend: float = 1.0 - exp(-9.0 * delta)
	_acc_fwd = lerpf(_acc_fwd, clampf(acc.dot(forward), -60.0, 60.0), blend)
	_acc_left = lerpf(_acc_left, clampf(acc.dot(left), -60.0, 60.0), blend)


## A hit along `world_dir` that the body has to absorb: the torso is shoved and
## the head and limbs lag behind, then swing back.
func jolt(world_dir: Vector3, strength: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"jolt", [world_dir, strength])
	var local: Vector3 = skeleton.global_basis.inverse() * world_dir
	local.y = 0.0
	if local.length_squared() < 0.000001:
		return
	local = local.normalized()
	var kick: float = 700.0 * strength
	var torso: Vector3 = Vector3(-local.z, 0.0, local.x)
	_flop_vel[B.SPINE] += torso * kick * 0.35
	_flop_vel[B.CHEST] += torso * kick * 0.35
	_flop_vel[B.HEAD] += torso * kick * 0.6
	_flop_vel[B.ARM_L] += Vector3(local.z, 0.0, -local.x * 0.5) * kick
	_flop_vel[B.ARM_R] += Vector3(local.z, 0.0, local.x * 0.5) * kick
	_flop_vel[B.FORE_L].y += kick * 0.3 * absf(local.z)
	_flop_vel[B.FORE_R].y += kick * 0.3 * absf(local.z)
	_flop_vel[B.THIGH_L].x += local.z * kick * 0.3
	_flop_vel[B.THIGH_R].x += local.z * kick * 0.3


## Slamming into the turf throws every limb somewhere slightly different.
func _splat(strength: float) -> void:
	var kick: float = 420.0 * strength
	for i: int in [B.ARM_L, B.ARM_R, B.THIGH_L, B.THIGH_R]:
		_flop_vel[i] += Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1.0, 1.0)) * kick
	for i: int in [B.FORE_L, B.FORE_R]:
		_flop_vel[i].y += _rng.randf_range(-1.0, 0.4) * kick
	for i: int in [B.SHIN_L, B.SHIN_R]:
		_flop_vel[i].x += _rng.randf_range(0.0, 1.0) * kick
	_flop_vel[B.HEAD] += Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * kick * 0.5
	_flop_vel[B.SPINE].x += _rng.randf_range(-1.0, 1.0) * kick * 0.3


func _update_flop(delta: float) -> void:
	for i: int in B.COUNT:
		var offset: Vector3 = _flop[i]
		var vel: Vector3 = _flop_vel[i]
		vel += (-_flop_stiffness * offset - _flop_damping * vel) * delta
		offset = (offset + vel * delta).limit_length(75.0)
		_flop[i] = offset
		_flop_vel[i] = vel
		var weight: float = 1.0
		if player.has_ball and (i == B.ARM_L or i == B.FORE_L or i == B.ARM_R or i == B.FORE_R):
			# Whatever happens, he hangs on to the ball.
			weight = 0.15
		_pose[i] += offset * weight
	# Knees and elbows only bend one way.
	_pose[B.SHIN_L].x = clampf(_pose[B.SHIN_L].x, 0.0, KNEE_MOST)
	_pose[B.SHIN_R].x = clampf(_pose[B.SHIN_R].x, 0.0, KNEE_MOST)
	_pose[B.FORE_L].y = clampf(_pose[B.FORE_L].y, -ELBOW_MOST, 0.0)
	_pose[B.FORE_R].y = clampf(_pose[B.FORE_R].y, -ELBOW_MOST, 0.0)


func _stash() -> void:
	for i: int in B.COUNT:
		_scratch[i] = _pose[i]
		_pose[i] = Vector3.ZERO


## Mixes the stashed pose (weight 0) with the one built since (weight 1).
func _blend_from_stash(weight: float) -> void:
	for i: int in B.COUNT:
		_pose[i] = _scratch[i].lerp(_pose[i], weight)


## Swaps left and right.
func _mirror() -> void:
	for pair: Array in [[B.ARM_L, B.ARM_R], [B.FORE_L, B.FORE_R], [B.HAND_L, B.HAND_R], [B.THIGH_L, B.THIGH_R], [B.SHIN_L, B.SHIN_R], [B.FOOT_L, B.FOOT_R]]:
		var left: Vector3 = _pose[pair[0]]
		_pose[pair[0]] = _pose[pair[1]]
		_pose[pair[1]] = left
	for i: int in [B.HIPS, B.SPINE, B.CHEST, B.NECK, B.HEAD]:
		_pose[i] = Vector3(_pose[i].x, -_pose[i].y, -_pose[i].z)


# --- Pose building ----------------------------------------------------------------

func _build_pose(delta: float) -> void:
	for i: int in B.COUNT:
		_pose[i] = Vector3.ZERO
	var pc: PlayController = player.play
	var ball: Ball = pc.ball if pc != null else null
	_ball_hand = B.HAND_L

	if player.frozen and player.at_ease:
		_mode = 22
		_locomotion(delta)
		_idle(delta, false)
		return
	if player.frozen:
		_mode = 20
		_stance()
		if _kick_timer > 0.0:
			_motion_kick()
		return

	match player.state:
		Player.State.DIVING:
			_mode = 11
			_dive()
			return
		Player.State.DOWN:
			_mode = 12
			_down()
			return
		Player.State.JUMPING:
			_mode = 13
			_jump()
			return
		Player.State.SHOVING:
			_mode = 14
			_shove()
			return
		Player.State.SPINNING:
			_mode = 18
			_locomotion(delta)
			_spin()
			return
		Player.State.STIFF_ARM:
			_mode = 19
			_locomotion(delta)
			_stiff_arm()
			return
		Player.State.WALL_KICK:
			_mode = 23
			_wall_kick()
			return
		Player.State.DRAGGING:
			# Head down, driving the legs with a tackler on his back.
			_mode = 16
			_locomotion(delta)
			_tuck_ball()
			_pose[B.SPINE].x += 20.0
			_pose[B.HEAD].x -= 10.0
			if player.is_securing():
				_cover_ball()
			return
		Player.State.HOLDING:
			_mode = 17
			_hold_on()
			return

	_mode = 0
	_locomotion(delta)
	if pc == null:
		_idle(delta, false)
		return
	var waving: bool = false
	# Nothing else for his arms to do: a juke or a fake-out can show.
	var plain: bool = false

	# The throw is noticed here, on the tick the ball leaves the hand.
	var is_thrower: bool = ball.state == Ball.State.FLIGHT and ball.thrower == player
	if is_thrower and not _was_thrower:
		if _threw_ahead > 0.0:
			# His arm went when the person let go (net_throw): not again.
			_threw_ahead = 0.0
		else:
			_throw_timer = THROW_TIME
			_toss = false
	_was_thrower = is_thrower

	if pc.ball_dead and pc.result == PlayController.Result.TOUCHDOWN and pc.final_team != null:
		_wave = 0.0
		_after_score(pc)
		return
	# A dance picked after a first down or a long gain: the scorer's, by himself.
	if pc.ball_dead and pc.gain_dance and pc.celebrant == player:
		_wave = 0.0
		var drift: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
		_scorer_dance(pc, 1.0 - smoothstep(0.8, 2.6, drift.length()))
		return

	if player.has_ball:
		# A quarterback sprinting on turbo tucks it until his feet are set again.
		if player == pc.qb and pc.faking() and not pc.flick_returning() and not pc.ball_dead and not player.is_tucked():
			_mode = 4
			_fake_handoff()
		elif player == pc.qb and player.pump_timer > 0.0 and not pc.ball_dead:
			_mode = MODE_PUMP
			_qb_cocked()
			_pump_fake()
		elif player == pc.qb and pc.phase == PlayController.Phase.POCKET and not pc.ball_dead and not pc.flick_returning() and player.feet_set >= 1.0 and not player.is_tucked():
			_mode = 2
			_qb_cocked()
		elif player.is_securing() and not pc.ball_dead:
			_mode = 21
			_secure_ball()
		else:
			_mode = 1
			_tuck_ball()
	elif player.flair_timer > 0.0 and player.flair != Player.Flair.NONE:
		_mode = MODE_FLAIR
		_flair_throw()
	elif _throw_timer > 0.0:
		_mode = 3
		if _toss:
			_toss_follow_through()
		else:
			_throw_pass()
	elif player == pc.runner and pc.selling_run():
		_mode = 5
		_fake_carry()
	elif pc.ball_dead:
		plain = true
	elif _awaits_handoff(pc, ball):
		_mode = 7
		_ready_for_handoff(pc, ball)
	elif ball.state == Ball.State.FLIGHT and _reach_for_pass(ball):
		pass
	elif player.is_blocking or player.block_slow_timer > 0.0:
		var partner: Player = player.block_partner
		if partner == null or partner.animator == null:
			_mode = MODE_BLOCK_READY
			_block_ready()
		elif player.is_blocking:
			_mode = MODE_BLOCK_HOLD
			_block_hold(delta, partner)
		else:
			_mode = MODE_BLOCK_FIGHT
			_block_fight(delta, partner)
	elif ball.carrier != null and ball.carrier.team != player.team:
		_close_in(ball.carrier)
		plain = true
	else:
		waving = player.calling_for_ball
		plain = true
	# The arms go up and come down over a moment; anything else he has to do
	# with them drops the wave at once.
	_wave = move_toward(_wave, 1.0, delta * 5.0) if waving else (move_toward(_wave, 0.0, delta * 5.0) if _mode == 0 else 0.0)
	if _wave > 0.0 and _mode == 0:
		_call_for_ball(pc)
	if plain and _mode == 0 and _wave <= 0.0:
		if pc.ball_dead:
			# In the middle of a taunt he only stands easy: his hands are busy.
			_idle(delta, _taunt_timer > 0.0)
		elif _faked_timer > 0.0:
			_faked_out()
		elif _juke_timer > 0.0:
			_route_juke()
		else:
			_idle(delta, true)
	if not _turned:
		_turn_to_ball(1.0)


func _ease_to(bone: int, to: Vector3, weight: float) -> void:
	_pose[bone] = _pose[bone].lerp(to, weight)


## Standing with nothing to do: after a moment he settles into one of a few
## ways of standing about, and every so often changes to another. Over the
## pose _locomotion has made; gone as soon as he moves. `live`: the play is
## on, and he only stands easy, ready to go.
func _idle(delta: float, live: bool) -> void:
	_idle_used = true
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_still = _still + delta if speed < 0.4 else 0.0
	var wanted: bool = _still > 0.3
	_idle_now = move_toward(_idle_now, 1.0 if wanted else 0.0, delta / (0.5 if wanted else 0.15))
	if _idle_now <= 0.0:
		return
	_idle_left -= delta
	if _idle_left <= 0.0:
		_idle_kind = (_idle_kind + 1 + _rng.randi() % (IDLES - 1)) % IDLES
		_idle_left = _rng.randf_range(4.0, 9.0)
		_idle_side = 1.0 if _rng.randf() < 0.5 else -1.0
	var kind: int = _idle_kind if idle_pick < 0 else idle_pick
	if live and idle_pick < 0:
		kind = 0
	# A man with a belly cannot get his hands to his knees round it: his go on his hips.
	if kind == 2 and _belly > _thigh_len * BELLY_IN_THE_WAY:
		kind = 1
	var w: float = smoothstep(0.0, 1.0, _idle_now)
	var t: float = _clock + _wave_offset
	var breath: float = sin(t * 2.1)
	# One way of standing gives way to the next slowly.
	_rate = lerpf(_rate, 6.0, w)
	# He looks about him, whatever else he does.
	var look: float = 16.0 * sin(t * 0.45) + 7.0 * sin(t * 1.13)
	match kind:
		0:
			# Easy, his weight on one leg and the other knee loose, arms hanging.
			var side: float = _idle_side
			_ease_to(B.HIPS, Vector3(0.0, 0.0, 5.0 * side), w)
			_ease_to(B.SPINE, Vector3(3.0, 0.0, -4.0 * side), w)
			_ease_to(B.CHEST, Vector3(2.0 + 1.5 * breath, 0.0, -2.0 * side), w)
			_ease_to(B.HEAD, Vector3(-4.0, look, 0.0), w)
			var free_thigh: int = B.THIGH_R if side > 0.0 else B.THIGH_L
			var free_shin: int = B.SHIN_R if side > 0.0 else B.SHIN_L
			var free_foot: int = B.FOOT_R if side > 0.0 else B.FOOT_L
			_ease_to(free_thigh, Vector3(-12.0, 0.0, 3.0), w)
			_ease_to(free_shin, Vector3(22.0, 0.0, 0.0), w)
			_ease_to(free_foot, Vector3(-4.0, 0.0, 0.0), w)
			_ease_to(B.ARM_L, Vector3(3.0 + breath, 0.0, -86.0), w)
			_ease_to(B.ARM_R, Vector3(3.0 - breath, 0.0, -86.0), w)
			_ease_to(B.FORE_L, Vector3(0.0, -18.0, 0.0), w)
			_ease_to(B.FORE_R, Vector3(0.0, -18.0, 0.0), w)
		1:
			# Hands on his hips.
			_ease_to(B.HIPS, Vector3(0.0, 0.0, 2.5 * _idle_side), w)
			_ease_to(B.SPINE, Vector3(5.0, 0.0, -2.0 * _idle_side), w)
			_ease_to(B.CHEST, Vector3(3.0 + 2.0 * breath, 0.0, 0.0), w)
			_ease_to(B.HEAD, Vector3(-3.0, look, 0.0), w)
			# Elbows out to the side, forearms coming in to his waist.
			_ease_to(B.ARM_L, Vector3(90.0, -45.0, 0.0), w)
			_ease_to(B.ARM_R, Vector3(90.0, -45.0, 0.0), w)
			_ease_to(B.FORE_L, Vector3(0.0, -85.0, 0.0), w)
			_ease_to(B.FORE_R, Vector3(0.0, -85.0, 0.0), w)
			_rest = REST_HIPS
			_rest_weight = w
		2:
			# Bent over with his hands on his knees, getting his breath.
			var heave: float = sin(t * 3.4)
			_ease_to(B.THIGH_L, Vector3(-52.0, 0.0, 9.0), w)
			_ease_to(B.THIGH_R, Vector3(-52.0, 0.0, 9.0), w)
			_ease_to(B.SHIN_L, Vector3(60.0, 0.0, 0.0), w)
			_ease_to(B.SHIN_R, Vector3(60.0, 0.0, 0.0), w)
			_ease_to(B.FOOT_L, Vector3(-8.0, 0.0, 0.0), w)
			_ease_to(B.FOOT_R, Vector3(-8.0, 0.0, 0.0), w)
			_ease_to(B.SPINE, Vector3(44.0 + 1.5 * heave, 0.0, 0.0), w)
			_ease_to(B.CHEST, Vector3(26.0 + 3.0 * heave, 0.0, 0.0), w)
			_ease_to(B.HEAD, Vector3(-34.0, look * 0.6, 0.0), w)
			_ease_to(B.ARM_L, Vector3(-38.0, 0.0, -80.0), w)
			_ease_to(B.ARM_R, Vector3(-38.0, 0.0, -80.0), w)
			_ease_to(B.FORE_L, Vector3(0.0, -14.0, 0.0), w)
			_ease_to(B.FORE_R, Vector3(0.0, -14.0, 0.0), w)
			_rest = REST_KNEES
			_rest_weight = w
		_:
			# Staying loose: up and down on his toes, shaking his arms out.
			var bounce: float = sin(t * 7.0)
			var up: float = maxf(bounce, 0.0)
			var knee: float = 14.0 - 8.0 * bounce
			_ease_to(B.THIGH_L, Vector3(-knee * 0.5, 0.0, 3.0), w)
			_ease_to(B.THIGH_R, Vector3(-knee * 0.5, 0.0, 3.0), w)
			_ease_to(B.SHIN_L, Vector3(knee, 0.0, 0.0), w)
			_ease_to(B.SHIN_R, Vector3(knee, 0.0, 0.0), w)
			_ease_to(B.FOOT_L, Vector3(-knee * 0.5 + 16.0 * up, 0.0, 0.0), w)
			_ease_to(B.FOOT_R, Vector3(-knee * 0.5 + 16.0 * up, 0.0, 0.0), w)
			_hop += 0.035 * up * w
			_ease_to(B.SPINE, Vector3(6.0, 0.0, 0.0), w)
			_ease_to(B.CHEST, Vector3(4.0, 5.0 * sin(t * 3.5), 0.0), w)
			_ease_to(B.HEAD, Vector3(-5.0, look, 4.0 * sin(t * 1.7)), w)
			_ease_to(B.ARM_L, Vector3(-6.0 + 5.0 * sin(t * 12.0), 0.0, -80.0), w)
			_ease_to(B.ARM_R, Vector3(-6.0 - 5.0 * sin(t * 12.0), 0.0, -80.0), w)
			_ease_to(B.FORE_L, Vector3(0.0, -34.0 + 14.0 * sin(t * 12.0), 0.0), w)
			_ease_to(B.FORE_R, Vector3(0.0, -34.0 - 14.0 * sin(t * 12.0), 0.0), w)
			_rate = lerpf(_rate, 16.0, w)


func _set_arms(arm: Vector3, fore: Vector3) -> void:
	_pose[B.ARM_L] = arm
	_pose[B.ARM_R] = arm
	_pose[B.FORE_L] = fore
	_pose[B.FORE_R] = fore


func _set_legs(thigh: float, shin: float) -> void:
	_pose[B.THIGH_L] = Vector3(thigh, 0.0, 0.0)
	_pose[B.THIGH_R] = Vector3(thigh, 0.0, 0.0)
	_pose[B.SHIN_L] = Vector3(shin, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(shin, 0.0, 0.0)
	# Keep the soles flat whatever the legs do.
	_pose[B.FOOT_L] = Vector3(-(thigh + shin), 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(-(thigh + shin), 0.0, 0.0)


## A number that differs between walking, running and sprinting.
func _gait(walk: float, run: float, sprint: float) -> float:
	return lerpf(lerpf(walk, run, _run), sprint, _sprint)


## Where one foot is at `u` of its stride (0 as it comes down, `duty` as it
## leaves the turf, 1 as it comes down again). x: how far along the ground it
## covers while planted, from `lead` in front of the hip to `lead` - 1 behind.
## y: how high the ankle is over where it stands. z: how far the sole is
## tipped, toes down, in degrees.
func _foot_path(u: float, duty: float, lead: float, heel: float, lift: float, toe: float, strike: float, trail: float) -> Vector3:
	if u < duty:
		# Planted: the turf goes by under him at the speed he runs, and he
		# comes up onto his toes at the end of it.
		var p: float = u / duty
		var up: float = smoothstep(0.55, 1.0, p)
		return Vector3(lead - p, heel * up, strike * (1.0 - smoothstep(0.0, 0.25, p)) + toe * up)
	# Through the air: it leaves going backward and lands going backward, so
	# neither end of it is a jerk, the heel comes up behind and the knee
	# brings it through.
	var w: float = (u - duty) / (1.0 - duty)
	var w2: float = w * w
	var w3: float = w2 * w
	var slope: float = -minf(0.3 * (1.0 - duty) / duty, 1.2)
	var along: float = (2.0 * w3 - 3.0 * w2 + 1.0) * (lead - 1.0) + (w3 - 2.0 * w2 + w) * slope \
		+ (3.0 * w2 - 2.0 * w3) * lead + (w3 - w2) * slope
	var high: float = heel * (1.0 - w) * (1.0 - w) + lift * pow(sin(PI * pow(w, 0.7)), 1.3)
	var tip: float = lerpf(toe + trail * sin(PI * clampf(w * 2.0, 0.0, 1.0)), strike, smoothstep(0.3, 0.9, w))
	return Vector3(along, high, tip)


## The thigh and knee angles (as the pose has them, in degrees) that put the
## ankle `ahead` in front of and `below` under its hip.
func _leg_angles(ahead: float, below: float) -> Vector2:
	var reach: float = clampf(sqrt(ahead * ahead + below * below), absf(_thigh_len - _shin_len) + 0.02, (_thigh_len + _shin_len) * 0.998)
	var knee: float = acos(clampf((reach * reach - _thigh_len * _thigh_len - _shin_len * _shin_len) / (2.0 * _thigh_len * _shin_len), -1.0, 1.0))
	var fold: float = atan2(_shin_len * sin(knee), _thigh_len + _shin_len * cos(knee))
	return Vector2(-rad_to_deg(atan2(ahead, below) + fold), rad_to_deg(knee))


## Standing, walking, running and sprinting. Each foot follows a path over the
## turf: planted while it bears his weight, with the ground going by under it
## at the speed he moves, then lifted through to the next step. The steps are
## as long as his legs make them, so a tall man takes fewer than a short one,
## and they go the way he is moving, whichever way he faces.
func _locomotion(delta: float) -> void:
	var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	var speed: float = flat.length()
	var run_speed: float = maxf(player.tuning.run_speed, 0.1)
	var move: float = clampf(speed / 1.2, 0.0, 1.0)
	# Which way he is going, against the way he faces.
	var fwd_now: float = 1.0
	var side_now: float = 0.0
	if speed > 0.3:
		var facing: Vector3 = Vector3(player.facing.x, 0.0, player.facing.z)
		fwd_now = flat.dot(facing) / speed
		side_now = flat.dot(Vector3.UP.cross(facing)) / speed
	var turn: float = 1.0 - exp(-12.0 * delta)
	_go_fwd = lerpf(_go_fwd, fwd_now, turn)
	_go_side = lerpf(_go_side, side_now, turn)
	var backward: float = clampf(-_go_fwd, 0.0, 1.0)
	var sideways: float = absf(_go_side)

	_turbo = lerpf(_turbo, 1.0 if player.turbo_active else 0.0, 1.0 - exp(-10.0 * delta))
	_run = smoothstep(1.8, run_speed * 0.8, speed) * (1.0 - 0.45 * backward)
	_sprint = maxf(smoothstep(run_speed * 0.98, run_speed * 1.3, speed), _turbo * 0.7) * _run * (1.0 - backward)

	# A step is so many leg lengths: shorter going backward or sideways, and
	# as he starts and stops.
	var leg: float = _thigh_len + _shin_len
	var unit: float = maxf(skeleton.global_basis.get_scale().x, 0.01)
	var step: float = leg * _gait(0.78, 2.2, 2.7) * lerpf(0.5, 1.0, move) * (1.0 - 0.3 * backward) * (1.0 - 0.45 * sideways)
	_phase = fposmod(_phase + speed / unit * delta / step * PI, TAU)
	var u_l: float = _phase / TAU
	var u_r: float = fposmod(u_l + 0.5, 1.0)
	# The share of a stride a foot is planted for: all a leg can reach, which
	# at a walk has both feet down between steps and at a run neither.
	var duty: float = clampf(STRIDE_REACH * leg / (2.0 * step), 0.18, 0.62)
	var travel: float = 2.0 * step * duty * move
	var travel_fwd: float = travel * _go_fwd
	var travel_side: float = clampf(travel * _go_side, -0.55 * leg, 0.55 * leg)
	# How much of a shuffle it is: going across the way he faces.
	var shuffle: float = sideways * move
	# +1 with the left leg furthest in front, -1 with the right.
	var s: float = cos(TAU * (u_l - (duty + 0.75 * (1.0 - duty))))
	var breath: float = sin(_clock * 2.1)
	_cycle_rate = lerpf(14.0, 46.0, move)
	_stride = true
	_stride_rate = lerpf(14.0, 90.0, move)

	# Lean: into the run, further into a start, back on a stop, sideways in a cut.
	var lean: float = _gait(5.0, 19.0, 31.0) * move * (1.0 - 1.3 * backward) + clampf(_acc_fwd * 0.4, -16.0, 14.0)
	var bank: float = -clampf(_acc_left * 0.55, -22.0, 22.0) * move
	var brake: float = clampf(-_acc_fwd / 40.0, 0.0, 1.0) * (1.0 - backward)

	# The hip over the leg he stands on drops the other side of his pelvis a
	# little, and his spine takes it back out.
	var drop: float = _gait(2.5, 4.0, 3.0) * move * cos(TAU * (u_l - duty * 0.5))
	_pose[B.HIPS] = Vector3(0.0, -_gait(4.0, 8.0, 11.0) * move * s * _go_fwd, bank * 0.5 + drop)
	# Shuffling he sits down into it, chest over his knees, tipped the way he goes.
	_pose[B.SPINE] = Vector3(3.0 + lean * 0.6 + 14.0 * shuffle, 0.0, bank * 0.5 - drop * 0.6 - 5.0 * _go_side * move)
	_pose[B.CHEST] = Vector3(2.0 + lean * 0.4 + 1.5 * breath * (1.0 - move), _gait(6.0, 12.0, 16.0) * move * s * _go_fwd, 0.0)
	_pose[B.HEAD] = Vector3(-(4.0 + lean * _gait(0.8, 0.7, 0.5)), -_gait(3.0, 5.0, 6.0) * move * s * _go_fwd, -bank * 0.6)

	# How high his hips ride. Walking he vaults over the leg he stands on;
	# running he sinks onto it and comes off it into the air.
	var base: float = leg * (lerpf(0.992, _gait(0.965, 0.93, 0.915), move) - 0.05 * brake - 0.09 * shuffle)
	var vault: float = leg * _gait(0.012, -0.035, -0.03) * move
	var hip: float = base
	if u_l < duty or u_r < duty:
		hip = INF
		if u_l < duty:
			hip = minf(hip, base + vault * sin(PI * u_l / duty))
		if u_r < duty:
			hip = minf(hip, base + vault * sin(PI * u_r / duty))
	else:
		var flight: float = minf(u_l - duty, u_r - duty) / maxf(0.5 - duty, 0.01)
		hip = base + leg * 0.03 * _run * move * sin(PI * flight)

	var lead: float = _gait(0.45, 0.38, 0.34)
	var heel: float = leg * _gait(0.07, 0.11, 0.12) * move
	var lift: float = leg * _gait(0.13, 0.36, 0.5) * move * (1.0 - 0.4 * backward)
	var toe: float = _gait(18.0, 28.0, 32.0) * move
	var strike: float = _gait(-14.0, -5.0, 0.0) * move * _go_fwd
	var trail: float = _gait(8.0, 30.0, 38.0) * move
	var foot_l: Vector3 = _foot_path(u_l, duty, lead, heel, lift, toe, strike, trail)
	var foot_r: Vector3 = _foot_path(u_r, duty, lead, heel, lift, toe, strike, trail)
	# Stopping, his feet get out in front of him.
	var set_ahead: float = 0.1 * leg * brake
	# Going sideways his feet are apart, and come together and go apart again.
	var apart: float = -2.0 + 17.0 * shuffle
	var below_l: float = hip - foot_l.y
	var below_r: float = hip - foot_r.y
	var out_l: float = foot_l.x * travel_side
	var out_r: float = foot_r.x * travel_side
	var leg_l: Vector2 = _leg_angles(foot_l.x * travel_fwd + set_ahead, sqrt(below_l * below_l + out_l * out_l))
	var leg_r: Vector2 = _leg_angles(foot_r.x * travel_fwd + set_ahead, sqrt(below_r * below_r + out_r * out_r))
	_pose[B.THIGH_L] = Vector3(leg_l.x, 0.0, apart + rad_to_deg(atan2(out_l, below_l)))
	_pose[B.THIGH_R] = Vector3(leg_r.x, 0.0, apart - rad_to_deg(atan2(out_r, below_r)))
	_pose[B.SHIN_L] = Vector3(leg_l.y, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(leg_r.y, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(clampf(foot_l.z - leg_l.x - leg_l.y, -35.0, 50.0), 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(clampf(foot_r.z - leg_r.x - leg_r.y, -35.0, 50.0), 0.0, 0.0)
	# With neither foot down he is as far off the turf as the lower of them.
	_hop = minf(foot_l.y, foot_r.y) / _leg_length

	# Arms pump against the legs, a beat behind them: the elbow near a right
	# angle, opening as the hand goes back and closing as it comes up in front.
	var swing: float = cos(TAU * (u_l - (duty + 0.75 * (1.0 - duty)) - 0.04)) * _go_fwd
	var pump: float = _gait(16.0, 46.0, 64.0) * move
	var elbow: float = -(14.0 + _gait(14.0, 76.0, 86.0) * move)
	var reach: float = -8.0 * _sprint
	var open: float = _gait(4.0, 18.0, 24.0) * move
	_pose[B.ARM_L] = Vector3(reach + pump * swing, 0.0, ARM_DOWN + 2.0 * breath * (1.0 - move))
	_pose[B.ARM_R] = Vector3(reach - pump * swing, 0.0, ARM_DOWN + 2.0 * breath * (1.0 - move))
	_pose[B.FORE_L] = Vector3(0.0, elbow + open * swing, 0.0)
	_pose[B.FORE_R] = Vector3(0.0, elbow - open * swing, 0.0)
	if shuffle > 0.0:
		# Hands up in front of him and ready, giving a little with each step.
		var give: float = 5.0 * sin(_phase * 2.0)
		_ease_to(B.ARM_L, Vector3(-24.0 + give, 0.0, -60.0), shuffle)
		_ease_to(B.ARM_R, Vector3(-24.0 + give, 0.0, -60.0), shuffle)
		_ease_to(B.FORE_L, Vector3(0.0, -78.0, 0.0), shuffle)
		_ease_to(B.FORE_R, Vector3(0.0, -78.0, 0.0), shuffle)
		_pose[B.HEAD].x -= 12.0 * shuffle


## Lined up before the snap.
func _stance() -> void:
	_rate = 9.0
	var brain: PlayerBrain = player.brain
	var sway: float = sin(_clock * 1.8)
	var lineman: bool = false
	var quarterback: bool = false
	var defender: bool = false
	# A lineman of the defence, who lines up to come forward.
	var rusher: bool = false
	if stance_pick >= 0:
		lineman = true
		rusher = stance_pick == 1
	elif brain != null and brain.off_assign != null:
		lineman = brain.off_assign.job == OffenseAssignment.Job.BLOCK or brain.off_assign.block_time > 0.0
		quarterback = brain.off_assign.job == OffenseAssignment.Job.QB
	elif brain != null and brain.def_assign != null:
		lineman = brain.def_assign.job == DefenseAssignment.Job.RUSH
		rusher = lineman
		defender = not lineman
	else:
		# No play called yet: just stand there.
		_locomotion(0.0)
		return

	if lineman:
		# Three-point stance: feet wide, back flat, one hand on the turf, eyes
		# up. The pelvis tips forward with the back, so the thighs and shins
		# are given from it and the soles stay flat.
		var tip: float = 60.0 if rusher else 58.0
		_pose[B.HIPS] = Vector3(tip, 0.0, 0.0)
		# His hips are as low as it takes for his hand to reach the turf (see
		# _hand_to_turf): a man with short arms sits lower.
		var below: float = 0.82 * _leg_length - _stance_sink
		var leg_l: Vector2 = _leg_angles(0.0, below)
		var leg_r: Vector2 = leg_l
		var apart: float = 21.0
		if rusher:
			# Weight forward on the hand, the foot on the hand's side back:
			# set to come off the ball.
			leg_l = _leg_angles(0.08 * _leg_length, below)
			leg_r = _leg_angles(-0.3 * _leg_length, below)
			apart = 18.0
			_pose[B.ARM_L] = Vector3(24.0, 0.0, -72.0)
			_pose[B.FORE_L] = Vector3(0.0, -92.0, 0.0)
			_down_hand_ahead = 0.3
		else:
			# Square, the free hand on his thigh.
			_pose[B.ARM_L] = Vector3(-42.0, 0.0, -70.0)
			_pose[B.FORE_L] = Vector3(0.0, -78.0, 0.0)
			_rest = REST_KNEES
			_rest_weight = 1.0
			_down_hand_ahead = 0.14
		_pose[B.THIGH_L] = Vector3(leg_l.x - tip, 0.0, apart)
		_pose[B.SHIN_L] = Vector3(leg_l.y, 0.0, 0.0)
		_pose[B.THIGH_R] = Vector3(leg_r.x - tip, 0.0, apart)
		_pose[B.SHIN_R] = Vector3(leg_r.y, 0.0, 0.0)
		_pose[B.FOOT_L] = Vector3(-(leg_l.x + leg_l.y), 0.0, 0.0)
		_pose[B.FOOT_R] = Vector3(-(leg_r.x + leg_r.y), 0.0, 0.0)
		_pose[B.SPINE] = Vector3(24.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(18.0 + sway, 0.0, 0.0)
		_pose[B.NECK] = Vector3(-42.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-52.0, 0.0, 0.0)
		_pose[B.ARM_R] = Vector3(-80.0, 0.0, -84.0)
		_pose[B.FORE_R] = Vector3(0.0, -10.0, 0.0)
		_down_hand = 1.0
	elif quarterback:
		# Under centre, hands out for the snap.
		_set_legs(-42.0, 62.0)
		_pose[B.SPINE] = Vector3(22.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(12.0 + sway, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-22.0, 12.0 * sin(_clock * 0.9), 0.0)
		_set_arms(Vector3(-38.0, 0.0, -84.0), Vector3(0.0, -35.0, 0.0))
	elif defender:
		# Balanced, hands ready.
		_set_legs(-36.0, 56.0)
		_pose[B.THIGH_L].z = 8.0
		_pose[B.THIGH_R].z = 8.0
		_pose[B.SPINE] = Vector3(18.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(10.0 + sway, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-18.0, 0.0, 0.0)
		_set_arms(Vector3(-22.0, 0.0, -62.0), Vector3(0.0, -75.0, 0.0))
	else:
		# Receiver / back: staggered two-point stance.
		_pose[B.THIGH_L] = Vector3(-44.0, 0.0, 0.0)
		_pose[B.SHIN_L] = Vector3(58.0, 0.0, 0.0)
		_pose[B.FOOT_L] = Vector3(-14.0, 0.0, 0.0)
		_pose[B.THIGH_R] = Vector3(4.0, 0.0, 0.0)
		_pose[B.SHIN_R] = Vector3(36.0, 0.0, 0.0)
		_pose[B.FOOT_R] = Vector3(-10.0, 0.0, 0.0)
		_pose[B.SPINE] = Vector3(24.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(12.0 + sway, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-26.0, 0.0, 0.0)
		_pose[B.ARM_L] = Vector3(20.0, 0.0, ARM_DOWN)
		_pose[B.ARM_R] = Vector3(-25.0, 0.0, ARM_DOWN)
		_pose[B.FORE_L] = Vector3(0.0, -70.0, 0.0)
		_pose[B.FORE_R] = Vector3(0.0, -80.0, 0.0)


## Ball carrier: the ball is clamped in the left arm, the right arm keeps pumping.
func _tuck_ball() -> void:
	_ball_hand = B.HAND_L
	_tuck = true
	_pose[B.ARM_L] = Vector3(-18.0, -35.0, -72.0)
	_pose[B.FORE_L] = Vector3(0.0, -112.0, 0.0)
	# Wrist turned in so the fingers come over the front end of the ball.
	_pose[B.HAND_L] = Vector3(0.0, 0.0, -25.0)
	_pose[B.CHEST].y *= 0.4


## Play action, the quarterback: the ball held out low in front of him for the
## back to run over.
func _fake_handoff() -> void:
	_ball_hand = B.HAND_R
	_pose[B.SPINE].x = 14.0
	_pose[B.HEAD].x = -8.0
	_set_arms(Vector3(-42.0, 0.0, -78.0), Vector3(0.0, -38.0, 0.0))


## Play action, the back: both arms folded over a ball that is not there, head
## down for the hole.
func _fake_carry() -> void:
	_set_arms(Vector3(-18.0, -35.0, -72.0), Vector3(0.0, -112.0, 0.0))
	_pose[B.SPINE].x += 14.0
	_pose[B.HEAD].x -= 8.0
	_pose[B.CHEST].y *= 0.4


## The back on a run play, in the moment before the ball is his.
func _awaits_handoff(pc: PlayController, ball: Ball) -> bool:
	return player == pc.runner and pc.off_play != null and pc.off_play.is_run and not pc.handoff_done 			and pc.qb != null and ball.carrier == pc.qb 			and pc.live_time > pc.off_play.handoff_delay - HANDOFF_READY_TIME


## He looks round at the quarterback, shoulders turned to him, and makes a
## pocket for the ball with his arms: one forearm over, one under.
func _ready_for_handoff(pc: PlayController, ball: Ball) -> void:
	var w: float = smoothstep(0.0, 1.0, 1.0 - (pc.off_play.handoff_delay - pc.live_time) / HANDOFF_READY_TIME)
	_rate = 18.0
	_pose[B.ARM_L] = _pose[B.ARM_L].lerp(Vector3(-30.0, -20.0, -68.0), w)
	_pose[B.FORE_L] = _pose[B.FORE_L].lerp(Vector3(0.0, -85.0, 0.0), w)
	_pose[B.ARM_R] = _pose[B.ARM_R].lerp(Vector3(-48.0, -20.0, -60.0), w)
	_pose[B.FORE_R] = _pose[B.FORE_R].lerp(Vector3(0.0, -95.0, 0.0), w)
	_pose[B.CHEST].y *= 1.0 - 0.6 * w
	_turn_toward(ball.global_position, w)


## How much he is standing his ground (1) and not on the move (0).
func _planted() -> float:
	return 1.0 - smoothstep(0.5, 2.2, Vector2(player.velocity.x, player.velocity.z).length())


## Quarterback in the pocket with his feet set, measured off Mixamo's
## "Quarterback Pass": side-on with his front shoulder downfield and his head
## turned to look there, both hands on the ball in front of his chest, on a
## wide base with the knees bent. On the move the legs go on running the way
## he is going and only his trunk is turned.
func _qb_cocked() -> void:
	var still: float = _planted()
	_ball_hand = B.HAND_R
	_grip = true
	_support = true
	var trunk: float = HOLD_TURN * (1.0 - still) * 0.5
	_pose[B.HIPS].y += HOLD_TURN * still
	_pose[B.SPINE] = Vector3(4.0, trunk, -2.0)
	_pose[B.CHEST] = Vector3(4.0, trunk, -2.0)
	_pose[B.NECK] = Vector3(0.0, -HOLD_TURN * 0.35, 0.0)
	_pose[B.HEAD] = Vector3(5.0, -HOLD_TURN * 0.65, -4.0)
	_pose[B.ARM_R] = Vector3(30.0, -12.0, -55.0)
	_pose[B.FORE_R] = Vector3(0.0, -120.0, 0.0)
	# The off hand is put on the ball itself (see `_support_ball`).
	_pose[B.ARM_L] = Vector3(30.0, -42.0, -48.0)
	_pose[B.FORE_L] = Vector3(0.0, -112.0, 0.0)
	# On the move: the stride he has, a little lower and wider.
	for thigh: int in [B.THIGH_L, B.THIGH_R]:
		_pose[thigh].x -= 10.0
		_pose[thigh].z += 9.0
	for shin: int in [B.SHIN_L, B.SHIN_R]:
		_pose[shin].x += 18.0
	# Standing: feet well apart along the line to his target, soles flat.
	_pose[B.THIGH_L] = _pose[B.THIGH_L].lerp(Vector3(-27.0, 4.0, 22.0), still)
	_pose[B.SHIN_L] = _pose[B.SHIN_L].lerp(Vector3(54.0, 0.0, 0.0), still)
	_pose[B.FOOT_L] = _pose[B.FOOT_L].lerp(Vector3(-24.0, 2.0, -20.0), still)
	_pose[B.THIGH_R] = _pose[B.THIGH_R].lerp(Vector3(-14.0, 6.0, 26.0), still)
	_pose[B.SHIN_R] = _pose[B.SHIN_R].lerp(Vector3(64.0, 0.0, 0.0), still)
	_pose[B.FOOT_R] = _pose[B.FOOT_R].lerp(Vector3(-38.0, 8.0, -22.0), still)
	# Stamped into as his feet come set.
	var stamp: float = sin(clampf(1.0 - _plant_timer / PLANT_TIME, 0.0, 1.0) * PI) if _plant_timer > 0.0 else 0.0
	for thigh: int in [B.THIGH_L, B.THIGH_R]:
		_pose[thigh].x -= 22.0 * stamp
	for shin: int in [B.SHIN_L, B.SHIN_R]:
		_pose[shin].x += 40.0 * stamp
	_pose[B.SPINE].x += 7.0 * stamp


## His feet have just come set: plays the stamp down into the stance.
func plant() -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"plant", [])
	_plant_timer = PLANT_TIME


## Pump fake, over the cocked pose: the arm whips forward as if the ball were
## leaving and snaps back, the ball in his hand all the way.
func _pump_fake() -> void:
	var tuning: Tuning = player.tuning
	var t: float = clampf(1.0 - player.pump_timer / maxf(tuning.pump_time, 0.01), 0.0, 1.0)
	# Out fast, back a little slower.
	var out: float = sin(pow(t, 0.7) * PI)
	_rate = 34.0
	_stash()
	_ball_hand = B.HAND_R
	_grip = true
	# The same release as a real pass, off the feet he is standing on.
	_support = false
	_throw_key(THROW_KEY_RELEASE)
	_keep_legs(1.0)
	_blend_from_stash(out)


## A throw on the run, as the ball leaves and after: over the top of whatever
## his legs are doing. The spinning throw has the arm flung right across him
## and the off arm out wide as he goes round (Player turns the whole of him);
## the leap has him off the ground and laid over sideways, slinging it side
## arm; the fade has him off his back foot, leaning away with a knee up.
func _flair_throw() -> void:
	var tuning: Tuning = player.tuning
	var t: float = clampf(1.0 - player.flair_timer / maxf(tuning.flair_time, 0.01), 0.0, 1.0)
	var power: float = player.flair_power
	# Up at once, held, and let go over the last third.
	var weight: float = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.68, 1.0, t))
	var air: float = sin(clampf(t / 0.8, 0.0, 1.0) * PI)
	var side: float = player.flair_side
	_rate = 30.0
	_stash()
	match player.flair:
		Player.Flair.SPIN:
			_pose[B.SPINE] = Vector3(14.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(12.0, 48.0, 0.0)
			_pose[B.HEAD] = Vector3(-10.0, -30.0, 0.0)
			_pose[B.ARM_R] = Vector3(-40.0, 30.0, -80.0)
			_pose[B.FORE_R] = Vector3(0.0, -8.0, 0.0)
			_pose[B.ARM_L] = Vector3(-10.0, -30.0, -8.0)
			_pose[B.FORE_L] = Vector3(0.0, -20.0, 0.0)
			_pose[B.THIGH_L] = Vector3(-62.0 * power, 0.0, 8.0)
			_pose[B.SHIN_L] = Vector3(95.0 * power, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.SHIN_R] = Vector3(14.0, 0.0, 0.0)
			_ground = 1.0 - 0.6 * air
			_hop = 0.22 * air * power
		Player.Flair.LEAP:
			_pose[B.HIPS] = Vector3(0.0, 0.0, -34.0 * power * side)
			_pose[B.SPINE] = Vector3(6.0, 0.0, -10.0 * side)
			_pose[B.CHEST] = Vector3(4.0, 36.0, 0.0)
			_pose[B.HEAD] = Vector3(-6.0, -20.0, 20.0 * side)
			_pose[B.ARM_R] = Vector3(-30.0, 40.0, -12.0)
			_pose[B.FORE_R] = Vector3(0.0, -14.0, 0.0)
			_pose[B.ARM_L] = Vector3(-120.0, 0.0, -50.0)
			_pose[B.FORE_L] = Vector3(0.0, -30.0, 0.0)
			_pose[B.THIGH_L] = Vector3(-50.0, 0.0, 16.0)
			_pose[B.SHIN_L] = Vector3(88.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(18.0, 0.0, 16.0)
			_pose[B.SHIN_R] = Vector3(60.0, 0.0, 0.0)
			_pose[B.FOOT_L] = Vector3(30.0, 0.0, 0.0)
			_pose[B.FOOT_R] = Vector3(30.0, 0.0, 0.0)
			_ground = 1.0 - air
			_hop = 0.55 * air * power
		Player.Flair.FADE:
			_pose[B.HIPS] = Vector3(-16.0 * power, 0.0, 0.0)
			_pose[B.SPINE] = Vector3(-18.0 * power, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(0.0, 34.0, 0.0)
			_pose[B.HEAD] = Vector3(12.0, -12.0, 0.0)
			_pose[B.ARM_R] = Vector3(-110.0, 0.0, -40.0)
			_pose[B.FORE_R] = Vector3(0.0, -10.0, 0.0)
			_pose[B.ARM_L] = Vector3(-60.0, 0.0, -20.0)
			_pose[B.FORE_L] = Vector3(0.0, -40.0, 0.0)
			_pose[B.THIGH_L] = Vector3(-84.0, 0.0, 0.0)
			_pose[B.SHIN_L] = Vector3(100.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(10.0, 0.0, 0.0)
			_pose[B.SHIN_R] = Vector3(8.0, 0.0, 0.0)
			_pose[B.FOOT_R] = Vector3(34.0, 0.0, 0.0)
			_ground = 1.0 - 0.8 * air
			_hop = 0.3 * air * power
	_blend_from_stash(weight)


## The quarterback sends a receiver in motion: a leg kick toward `side` (+1 his
## right, -1 his left), far bigger than the heel tap it is on a real field.
func motion_kick(side: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"motion_kick", [side])
	_kick_timer = MOTION_KICK_TIME
	_kick_side = 1.0 if side >= 0.0 else -1.0


## Out of his stance: the leg goes back for the wind-up, then up past his
## waist and stays there for a moment while he leans away from it, one arm
## pointing where the man is to go and the other flailing over his head.
func _motion_kick() -> void:
	var t: float = 1.0 - _kick_timer / MOTION_KICK_TIME
	var weight: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.78, 1.0, t))
	var wind: float = sin(clampf(t / 0.22, 0.0, 1.0) * PI)
	var swing: float = smoothstep(0.12, 0.42, t)
	_rate = 30.0
	_stash()
	# Built for a kick to his right; mirrored for one to his left.
	_pose[B.THIGH_L] = Vector3(lerpf(32.0 * wind, -118.0, swing), 0.0, 0.0)
	_pose[B.SHIN_L] = Vector3(lerpf(80.0 * wind, 6.0, swing), 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(-28.0 * swing, 0.0, 0.0)
	_pose[B.THIGH_R] = Vector3(-6.0, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(12.0, 0.0, 0.0)
	_pose[B.SPINE] = Vector3(12.0 * wind - 22.0 * swing, 0.0, 0.0)
	_pose[B.CHEST] = Vector3(-8.0 * swing, -16.0 * swing, 0.0)
	_pose[B.HEAD] = Vector3(8.0 * swing, -28.0 * swing, 0.0)
	_pose[B.ARM_R] = Vector3(-12.0, 0.0, -6.0)
	_pose[B.FORE_R] = Vector3.ZERO
	_pose[B.ARM_L] = Vector3(-150.0 + 28.0 * sin(t * TAU * 3.0), 0.0, -32.0)
	_pose[B.FORE_L] = Vector3(0.0, -30.0, 0.0)
	if _kick_side < 0.0:
		_mirror()
	_blend_from_stash(weight)


## The quarterback changes the play at the line (`side` 0) or gives a receiver
## on his right (+1) or his left (-1) a hot route: he makes sure nobody misses it.
func audible_call(side: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"audible_call", [side])
	_call_timer = AUDIBLE_CALL_TIME
	_call_side = signf(side)


## An audible: up out of his stance, both hands hammering the sides of his
## helmet while his hips swing from side to side and his head shakes "no".
## A hot route: one hand slaps the top of his helmet and the other jabs again
## and again at the receiver, the whole of him leaning that way. His legs stay
## as they were, so it goes over a stance and over a walk alike.
func _audible_call() -> void:
	var t: float = 1.0 - _call_timer / AUDIBLE_CALL_TIME
	var weight: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.8, 1.0, t))
	var beat: float = sin(t * TAU * 5.0)
	var sway: float = sin(t * TAU * 2.5)
	_rate = 30.0
	_stash()
	if _call_side == 0.0:
		_pose[B.HIPS] = Vector3(0.0, 0.0, 14.0 * sway)
		_pose[B.SPINE] = Vector3(-4.0, 0.0, -9.0 * sway)
		_pose[B.CHEST] = Vector3(-6.0, 0.0, -7.0 * sway)
		_pose[B.HEAD] = Vector3(-6.0, 26.0 * beat, 0.0)
		# Elbows out wide, fists to the ear holes and off again.
		_pose[B.ARM_L] = Vector3(-112.0 + 10.0 * beat, 0.0, -34.0)
		_pose[B.FORE_L] = Vector3(0.0, -118.0 - 16.0 * beat, 0.0)
		_pose[B.ARM_R] = Vector3(-112.0 - 10.0 * beat, 0.0, -34.0)
		_pose[B.FORE_R] = Vector3(0.0, -118.0 + 16.0 * beat, 0.0)
	else:
		# Built for a man on his right; mirrored for one on his left.
		var jab: float = 0.5 + 0.5 * beat
		_pose[B.HIPS] = Vector3(0.0, 0.0, -8.0)
		_pose[B.SPINE] = Vector3(-2.0, -14.0, -10.0)
		_pose[B.CHEST] = Vector3(-4.0, -18.0, -8.0)
		_pose[B.HEAD] = Vector3(-4.0, -34.0, 0.0)
		# The right arm out at him, stabbing; the left hand patting his helmet.
		_pose[B.ARM_R] = Vector3(-78.0, 0.0, -8.0 - 10.0 * jab)
		_pose[B.FORE_R] = Vector3(0.0, -64.0 * (1.0 - jab), 0.0)
		_pose[B.ARM_L] = Vector3(-150.0, 0.0, -30.0)
		_pose[B.FORE_L] = Vector3(0.0, -96.0 - 22.0 * beat, 0.0)
		if _call_side < 0.0:
			_mirror()
	for i: int in [B.THIGH_L, B.THIGH_R, B.SHIN_L, B.SHIN_R, B.FOOT_L, B.FOOT_R]:
		_pose[i] = _scratch[i]
	_blend_from_stash(weight)


## Does one of TAUNTS at whoever he has just got the better of, bent over him
## if `lean`. Over whatever his legs are doing.
func taunt(kind: StringName, lean: bool = false) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"taunt", [kind, lean])
	_taunt_lean = lean
	_taunt_timer = TAUNT_TIME
	_taunt_kind = kind if TAUNTS.has(kind) else TAUNTS[0]


## Whether he is in the middle of a taunt.
func taunting() -> bool:
	return _taunt_timer > 0.0


## Forces a taunt at a point of its course, for pictures (tests).
func taunt_pick(kind: StringName, at: float, lean: bool = false) -> void:
	_taunt_kind = kind
	_taunt_lean = lean
	_taunt_timer = TAUNT_TIME * (1.0 - clampf(at, 0.0, 0.99))


func _taunt() -> void:
	var t: float = 1.0 - _taunt_timer / TAUNT_TIME
	var weight: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t))
	var beat: float = sin(t * TAU * 5.0)
	var slow: float = sin(t * TAU * 2.0)
	var arc: float = sin(t * PI)
	_rate = 26.0
	_stash()
	# Arms are written from the T they are modelled in: z about -76 hangs one at
	# his side, and with it there x swings it forward and up. Whatever a taunt
	# does not use hangs.
	_set_arms(TAUNT_HANG, Vector3(0.0, -12.0, 0.0))
	match _taunt_kind:
		&"point_laugh":
			# One arm out at them, the other hand on his belly, shaking with it.
			_pose[B.SPINE] = Vector3(6.0 + 5.0 * beat, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(4.0 + 4.0 * beat, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-14.0 - 8.0 * beat, 0.0, 0.0)
			_pose[B.ARM_R] = Vector3(-86.0, 0.0, -76.0)
			_pose[B.FORE_R] = Vector3(0.0, -8.0, 0.0)
			_pose[B.ARM_L] = Vector3(-24.0, 0.0, -70.0)
			_pose[B.FORE_L] = Vector3(0.0, -100.0, 0.0)
		&"flex":
			# Both arms out and bent up, pumping; chest out.
			_pose[B.SPINE] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(-10.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-8.0, 12.0 * slow, 0.0)
			_set_arms(Vector3(-90.0, 0.0, -10.0), Vector3(0.0, -108.0 - 16.0 * beat, 0.0))
		&"finger_wag":
			# One finger up and going from side to side, the other hand on his hip.
			_pose[B.CHEST] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(0.0, 14.0 * beat, 0.0)
			_pose[B.ARM_R] = Vector3(-56.0, 0.0, -72.0 + 9.0 * beat)
			_pose[B.FORE_R] = Vector3(0.0, -96.0, 0.0)
			_pose[B.ARM_L] = HIP_ARM
			_pose[B.FORE_L] = HIP_FORE
			_hip_l = weight
		&"dust_off":
			# Brushes one shoulder, then the other, looking away.
			var brush: Vector3 = Vector3(-70.0, 0.0, -96.0)
			var bent: Vector3 = Vector3(0.0, -126.0 + 12.0 * beat, 0.0)
			_pose[B.CHEST] = Vector3(-6.0, 0.0, 0.0)
			if t < 0.5:
				_pose[B.HEAD] = Vector3(-10.0, 22.0, 0.0)
				_pose[B.ARM_R] = brush
				_pose[B.FORE_R] = bent
			else:
				_pose[B.HEAD] = Vector3(-10.0, -22.0, 0.0)
				_pose[B.ARM_L] = brush
				_pose[B.FORE_L] = bent
		&"wave_off":
			# Turns half away and flaps a hand at them.
			var flap: float = 0.5 + 0.5 * slow
			_pose[B.CHEST] = Vector3(0.0, 16.0, 0.0)
			_pose[B.HEAD] = Vector3(-4.0, 30.0, 0.0)
			_pose[B.ARM_R] = Vector3(-68.0 - 22.0 * flap, 0.0, -70.0)
			_pose[B.FORE_R] = Vector3(0.0, -84.0 + 56.0 * flap, 0.0)
		&"tap_wrist":
			# Holds up a wrist and taps where the watch would be.
			_pose[B.HEAD] = Vector3(12.0 * (1.0 - smoothstep(0.5, 0.7, t)), 0.0, 0.0)
			_pose[B.ARM_L] = Vector3(-14.0, 0.0, -86.0)
			_pose[B.FORE_L] = Vector3(0.0, -96.0, 0.0)
			_pose[B.ARM_R] = Vector3(-20.0, 0.0, -90.0)
			_pose[B.FORE_R] = Vector3(0.0, -100.0 - 12.0 * beat, 0.0)
		&"yawn":
			# A big stretch, arms up and out, head back.
			_pose[B.SPINE] = Vector3(-8.0 * arc, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(-12.0 * arc, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-26.0 * arc, 0.0, 0.0)
			_set_arms(Vector3(-150.0 * arc, 0.0, -76.0 + 22.0 * arc), Vector3(0.0, -12.0 - 22.0 * arc, 0.0))
		&"bow":
			# One arm across his middle, the other out behind, and down he goes.
			_pose[B.SPINE] = Vector3(38.0 * arc, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(24.0 * arc, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(10.0 * arc, 0.0, 0.0)
			_pose[B.ARM_R] = Vector3(-40.0, 0.0, -90.0)
			_pose[B.FORE_R] = Vector3(0.0, -100.0, 0.0)
			_pose[B.ARM_L] = Vector3(34.0 * arc, 0.0, -58.0)
		&"arms_crossed":
			# Arms folded, leaning back, a slow shake of the head.
			_pose[B.SPINE] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-8.0, 10.0 * slow, 0.0)
			_set_arms(Vector3(-18.0, 0.0, -92.0), Vector3(0.0, -100.0, 0.0))
		&"pat_belly":
			# Belly out, both hands patting it.
			_pose[B.SPINE] = Vector3(-8.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-6.0, 0.0, 6.0 * slow)
			_set_arms(Vector3(-2.0, 0.0, -80.0), Vector3(0.0, -78.0 - 9.0 * beat, 0.0))
		&"push_glasses":
			# A finger to the bridge of his nose and a small nod.
			_pose[B.HEAD] = Vector3(6.0 + 4.0 * slow, 0.0, 0.0)
			_pose[B.ARM_R] = TAUNT_TO_FACE
			_pose[B.FORE_R] = Vector3(0.0, -140.0, 0.0)
		&"blow_kiss":
			# Hand to her lips, then out to them; the other on her hip.
			var out: float = smoothstep(0.35, 0.6, t)
			_pose[B.CHEST] = Vector3(-4.0 + 8.0 * out, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-8.0, 0.0, 0.0)
			_pose[B.ARM_R] = TAUNT_TO_FACE.lerp(Vector3(-86.0, 0.0, -70.0), out)
			_pose[B.FORE_R] = Vector3(0.0, -140.0 + 116.0 * out, 0.0)
			_pose[B.ARM_L] = HIP_ARM
			_pose[B.FORE_L] = HIP_FORE
			_hip_l = weight
		&"shush":
			# Leans in with a finger to her lips.
			_pose[B.SPINE] = Vector3(12.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.ARM_R] = TAUNT_TO_FACE
			_pose[B.FORE_R] = Vector3(0.0, -140.0, 0.0)
		&"shake_fist":
			# A fist over his head, shaking, the rest of him leaning in.
			_pose[B.SPINE] = Vector3(10.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-10.0, 0.0, 0.0)
			_pose[B.ARM_R] = Vector3(-150.0, 0.0, -76.0)
			_pose[B.FORE_R] = Vector3(0.0, -60.0 - 22.0 * beat, 0.0)
			_pose[B.FORE_L] = Vector3(0.0, -50.0, 0.0)
		&"peace_sign":
			# Two fingers up, swaying.
			_pose[B.HIPS] = Vector3(0.0, 0.0, 6.0 * slow)
			_pose[B.SPINE] = Vector3(0.0, 0.0, -5.0 * slow)
			_pose[B.HEAD] = Vector3(-4.0, 0.0, 8.0 * slow)
			_pose[B.ARM_R] = Vector3(-140.0, 0.0, -70.0)
			_pose[B.FORE_R] = Vector3(0.0, -40.0, 0.0)
		&"slow_clap":
			# Slouched, head on one side, hands coming together now and then.
			var apart: float = 0.5 + 0.5 * sin(t * TAU * 2.5)
			_pose[B.SPINE] = Vector3(6.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(0.0, 0.0, 9.0)
			_set_arms(Vector3(-22.0, 0.0, -90.0 + 14.0 * apart), Vector3(0.0, -86.0, 0.0))
		&"blow_whistle":
			# One hand at her mouth, the other jabbing at the ground in front of them.
			_pose[B.CHEST] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.ARM_L] = TAUNT_TO_FACE
			_pose[B.FORE_L] = Vector3(0.0, -140.0, 0.0)
			_pose[B.ARM_R] = Vector3(-52.0 + 12.0 * beat, 0.0, -76.0)
			_pose[B.FORE_R] = Vector3(0.0, -8.0, 0.0)
		&"salute":
			# Bolt upright, hand to his brow.
			_pose[B.SPINE] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(-8.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.ARM_R] = Vector3(-108.0, 0.0, -34.0)
			_pose[B.FORE_R] = Vector3(0.0, -124.0, 0.0)
	# All of it bigger than life: he bounces on his toes and rocks with it, and
	# over a man on the ground he bends down into his face.
	_pose[B.HIPS] += Vector3(0.0, 0.0, 7.0 * slow)
	_pose[B.SPINE] += Vector3(0.0, 0.0, -5.0 * slow)
	_hop = maxf(_hop, 0.07 * absf(sin(t * TAU * 3.0)) * weight)
	if _taunt_lean:
		_pose[B.SPINE] += Vector3(26.0, 0.0, 0.0)
		_pose[B.CHEST] += Vector3(16.0, 0.0, 0.0)
		_pose[B.HEAD] += Vector3(10.0 + 6.0 * beat, 0.0, 0.0)
	for i: int in [B.THIGH_L, B.THIGH_R, B.SHIN_L, B.SHIN_R, B.FOOT_L, B.FOOT_R]:
		_pose[i] = _scratch[i]
	_blend_from_stash(weight)


## He is saying something for `seconds`: his head goes with the words (the
## models have no mouth to move).
func talk(seconds: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"talk", [seconds])
	_talk_timer = clampf(seconds, 0.0, 6.0)


## Whether he is saying something just now.
func talking() -> bool:
	return _talk_timer > 0.0


func _talking() -> void:
	var weight: float = smoothstep(0.0, 0.15, _talk_timer)
	_pose[B.HEAD] += Vector3(7.0 * sin(_clock * TAU * 4.6), 6.0 * sin(_clock * TAU * 1.9), 0.0) * weight
	_pose[B.CHEST] += Vector3(2.5 * sin(_clock * TAU * 2.3), 0.0, 0.0) * weight
	# A hand goes with the words when it has nothing else to do.
	var busy: bool = player.has_ball or player.is_blocking or _taunt_timer > 0.0 or _throw_timer > 0.0 \
			or player.state != Player.State.NORMAL or _mode != 0
	if not busy:
		var wave: float = sin(_clock * TAU * 2.2)
		_pose[B.ARM_R] = _pose[B.ARM_R].lerp(Vector3(-46.0 + 10.0 * wave, 0.0, -72.0), weight)
		_pose[B.FORE_R] = _pose[B.FORE_R].lerp(Vector3(0.0, -90.0 + 24.0 * wave, 0.0), weight)


## A receiver sells a cut in his route: `side` is the way he is about to go
## (+1 his right, -1 his left).
func route_juke(side: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"route_juke", [side])
	_juke_timer = ROUTE_JUKE_TIME
	_juke_side = 1.0 if side >= 0.0 else -1.0


## Head and shoulders go the wrong way and he sinks over the foot on that side,
## then everything snaps round into the cut. Laid over his run: the legs keep
## their stride.
func _route_juke() -> void:
	var t: float = 1.0 - _juke_timer / ROUTE_JUKE_TIME
	var weight: float = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
	# -1 selling the fake, +1 leaning into the way he really goes.
	var way: float = lerpf(-1.0, 1.0, smoothstep(0.4, 0.7, t)) * _juke_side
	var sink: float = 1.0 - smoothstep(0.45, 0.85, t)
	_rate = 30.0
	_pose[B.HIPS].z += 8.0 * way * weight
	_pose[B.SPINE] += Vector3(8.0 * sink, 0.0, 14.0 * way) * weight
	_pose[B.CHEST] += Vector3(0.0, 26.0 * way, 6.0 * way) * weight
	_pose[B.HEAD] += Vector3(0.0, 34.0 * way, 0.0) * weight
	_pose[B.THIGH_L].x -= 14.0 * sink * weight
	_pose[B.THIGH_R].x -= 14.0 * sink * weight
	_pose[B.SHIN_L].x += 30.0 * sink * weight
	_pose[B.SHIN_R].x += 30.0 * sink * weight
	# The arm on the side of the fake comes out wide with it.
	var out: int = B.ARM_L if way < 0.0 else B.ARM_R
	_pose[out] = _pose[out].lerp(Vector3(-10.0, 0.0, -38.0), weight * 0.8)


## A coverage defender has bitten on a receiver's cut: he lunges to `side` (+1
## his right, -1 his left), the way his man is not going.
func faked_out(side: float) -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"faked_out", [side])
	_faked_timer = FAKED_OUT_TIME
	_faked_side = 1.0 if side >= 0.0 else -1.0


## His weight goes over the wrong foot, arms out wide and wheeling to stay up,
## and his head comes round the other way to find where the man went.
func _faked_out() -> void:
	var t: float = 1.0 - _faked_timer / FAKED_OUT_TIME
	var weight: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.7, 1.0, t))
	var d: float = _faked_side
	var look: float = lerpf(18.0, -48.0, smoothstep(0.25, 0.5, t)) * d
	var wheel: float = sin(t * TAU * 2.0)
	_rate = 28.0
	_pose[B.HIPS].z += 8.0 * d * weight
	_pose[B.SPINE] += Vector3(16.0, 0.0, 24.0 * d) * weight
	_pose[B.CHEST] += Vector3(6.0, 12.0 * d, 10.0 * d) * weight
	_pose[B.HEAD] += Vector3(-8.0, look, -14.0 * d) * weight
	_pose[B.THIGH_L].x -= 16.0 * weight
	_pose[B.THIGH_R].x -= 16.0 * weight
	_pose[B.SHIN_L].x += 34.0 * weight
	_pose[B.SHIN_R].x += 34.0 * weight
	_pose[B.ARM_L] = _pose[B.ARM_L].lerp(Vector3(-25.0 + 40.0 * wheel, 0.0, -14.0), weight)
	_pose[B.ARM_R] = _pose[B.ARM_R].lerp(Vector3(-25.0 - 40.0 * wheel, 0.0, -14.0), weight)
	_pose[B.FORE_L] = _pose[B.FORE_L].lerp(Vector3(0.0, -24.0, 0.0), weight)
	_pose[B.FORE_R] = _pose[B.FORE_R].lerp(Vector3(0.0, -24.0, 0.0), weight)


## Plays the arm coming down as the scorer spikes the ball.
func spike() -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"spike", [])
	_spike_timer = SPIKE_TIME


## Plays the throwing motion for a toss to the running back.
func toss() -> void:
	if NetEvents.recording:
		NetEvents.note(player, NetEvents.Part.ANIMATOR, &"toss", [])
	_throw_timer = TOSS_TIME
	_toss = true


## A pass, after the ball has left (it leaves on the press): the arm is up at
## the release at once, comes down across his body, and he stands up out of it
## at the end. On the move he throws off the legs he is running on.
func _throw_pass() -> void:
	var t: float = THROW_TIME - _throw_timer
	_rate = 48.0
	_stash()
	_throw_key(minf(t / THROW_RELEASE, 1.0) + 2.0 * smoothstep(THROW_RELEASE, THROW_SWING_TO, t))
	_keep_legs(1.0 - _planted())
	_blend_from_stash(1.0 - smoothstep(THROW_TIME - 0.14, THROW_TIME, t))


## Writes the pass at `at`, counted in the keys of `THROW_KEYS`: 0 the arm up,
## 1 the release, 3 the end of the follow through.
func _throw_key(at: float) -> void:
	at = clampf(at, 0.0, 3.0)
	var key: int = mini(int(at), 2)
	var between: float = at - float(key)
	for row: Array in THROW_KEYS:
		var from: Vector3 = row[1 + key]
		var to: Vector3 = row[2 + key]
		_pose[row[0]] = from.lerp(to, between)


## Gives the hips and legs back to the stashed pose by `share`, and has the
## trunk make the turn the hips then do not, so his shoulders end up the same.
func _keep_legs(share: float) -> void:
	if share <= 0.0:
		return
	var turn: float = _pose[B.HIPS].y
	for i: int in [B.HIPS, B.THIGH_L, B.THIGH_R, B.SHIN_L, B.SHIN_R, B.FOOT_L, B.FOOT_R]:
		_pose[i] = _pose[i].lerp(_scratch[i], share)
	var owed: float = (turn - _pose[B.HIPS].y) * 0.5
	_pose[B.SPINE].y += owed
	_pose[B.CHEST].y += owed


func _toss_follow_through() -> void:
	_rate = 26.0
	_pose[B.SPINE].x = 20.0
	_pose[B.CHEST] = Vector3(10.0, 30.0, 0.0)
	_pose[B.ARM_R] = Vector3(-62.0, 0.0, -66.0)
	_pose[B.FORE_R] = Vector3(0.0, -12.0, 0.0)
	_pose[B.ARM_L] = Vector3(25.0, 0.0, -66.0)
	_pose[B.FORE_L] = Vector3(0.0, -80.0, 0.0)


## Anyone near where a pass comes down turns to it and puts his hands up.
func _reach_for_pass(ball: Ball) -> bool:
	var remaining: float = ball.flight_time - ball.flight_elapsed
	var reach_time: float = 0.7 if ball.intended == player else 0.45
	if remaining > reach_time:
		return false
	var to_spot: Vector3 = ball.target_point - player.position
	to_spot.y = 0.0
	if ball.intended != player and to_spot.length() > 3.0:
		return false
	var weight: float = clampf(1.0 - remaining / reach_time, 0.0, 1.0)
	_rate = 18.0
	_pose[B.CHEST].y *= 1.0 - weight
	_pose[B.HEAD] = Vector3(-22.0 * weight, 0.0, 0.0)
	_turn_toward(ball.global_position, weight)
	var arm: Vector3 = Vector3(-135.0, 0.0, -80.0)
	var fore: Vector3 = Vector3(0.0, -28.0, 0.0)
	_pose[B.ARM_L] = _pose[B.ARM_L].lerp(arm, weight)
	_pose[B.ARM_R] = _pose[B.ARM_R].lerp(arm, weight)
	_pose[B.FORE_L] = _pose[B.FORE_L].lerp(fore, weight)
	_pose[B.FORE_R] = _pose[B.FORE_R].lerp(fore, weight)
	return true


## Open and wanting the ball: he looks back at the quarterback and waves. Both
## arms overhead when he is standing or drifting; at a run only one hand goes
## up and the other arm keeps pumping.
func _call_for_ball(pc: PlayController) -> void:
	var w: float = smoothstep(0.0, 1.0, _wave)
	var both: float = 1.0 - _run
	_rate = 20.0
	var swing: float = sin(_clock * 9.0 + _wave_offset)
	var local: Vector3 = skeleton.global_transform.affine_inverse() * pc.qb.global_position
	var yaw: float = clampf(rad_to_deg(atan2(local.x, local.z)), -80.0, 80.0) * w
	_pose[B.SPINE].y += yaw * 0.25 * both
	_pose[B.CHEST].y += yaw * 0.35 * both
	_pose[B.HEAD].y += yaw * 0.4
	_pose[B.HEAD].x -= 8.0 * w * both
	var sweep: float = lerpf(10.0, 20.0, both)
	# Arms out to the side and up into a V; the two swing the same way together.
	var up: float = lerpf(70.0, 62.0, both)
	var arm_l: Vector3 = Vector3(-15.0, 0.0, up + sweep * swing)
	var arm_r: Vector3 = Vector3(-15.0, 0.0, up - sweep * swing)
	var fore_l: Vector3 = Vector3(0.0, -22.0 + 15.0 * swing, 0.0)
	var fore_r: Vector3 = Vector3(0.0, -22.0 - 15.0 * swing, 0.0)
	_pose[B.ARM_L] = _pose[B.ARM_L].lerp(arm_l, w)
	_pose[B.FORE_L] = _pose[B.FORE_L].lerp(fore_l, w)
	_pose[B.ARM_R] = _pose[B.ARM_R].lerp(arm_r, w * both)
	_pose[B.FORE_R] = _pose[B.FORE_R].lerp(fore_r, w * both)


## Looking for someone to block: low base, hands up in front of the chest, and
## out to meet a man who is nearly on him.
func _block_ready() -> void:
	_pose[B.SPINE].x = 20.0
	_pose[B.CHEST].x = 8.0
	_pose[B.HEAD].x = -22.0
	_block_legs(22.0, 36.0, 9.0, 0.0, 0.0, 0.0)
	if _opponent_within(1.7):
		_set_arms(Vector3(-52.0, 0.0, -76.0), Vector3(0.0, -75.0, 0.0))
	else:
		_set_arms(Vector3(-35.0, 0.0, -72.0), Vector3(0.0, -95.0, 0.0))


## The legs of a man in a block, on top of whatever stride he has: sunk by
## `thigh` and `shin`, feet `spread` apart and wider still on the `side` he is
## working to (+1 his left), with short choppy steps of `chop` degrees at
## `speed`. `pitch` is how far the hips are tipped forward, for the feet.
func _block_legs(thigh: float, shin: float, spread: float, side: float, chop: float, speed: float, pitch: float = 0.0) -> void:
	var beat: float = sin(_clock * speed + float(player.index) * 1.3)
	var up_l: float = maxf(beat, 0.0)
	var up_r: float = maxf(-beat, 0.0)
	var thigh_l: float = _pose[B.THIGH_L].x - thigh - chop * up_l
	var thigh_r: float = _pose[B.THIGH_R].x - thigh - chop * up_r
	var shin_l: float = _pose[B.SHIN_L].x + shin + chop * 1.8 * up_l
	var shin_r: float = _pose[B.SHIN_R].x + shin + chop * 1.8 * up_r
	_pose[B.THIGH_L] = Vector3(thigh_l, 0.0, spread + 9.0 * maxf(side, 0.0))
	_pose[B.THIGH_R] = Vector3(thigh_r, 0.0, spread + 9.0 * maxf(-side, 0.0))
	_pose[B.SHIN_L].x = shin_l
	_pose[B.SHIN_R].x = shin_r
	# Soles flat on the turf, toes down a little on the foot that is in the air.
	_pose[B.FOOT_L] = Vector3(clampf(-(thigh_l + shin_l) - pitch, -40.0, 35.0) + 12.0 * up_l, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(clampf(-(thigh_r + shin_r) - pitch, -40.0, 35.0) + 12.0 * up_r, 0.0, 0.0)


## How much of a hold two men this far apart have on each other (0..1).
func _grab_weight(partner: Player) -> float:
	var gap: Vector3 = partner.position - player.position
	gap.y = 0.0
	return 1.0 - smoothstep(GRAB_NEAR, GRAB_FAR, gap.length())


## The blocker with a man in his hands: sat down low on a wide base, hands
## inside on the man's chest, sliding to whichever side he tries to get round.
func _block_hold(delta: float, partner: Player) -> void:
	_rate = 16.0
	var left: Vector3 = skeleton.global_basis.x.normalized()
	var forward: Vector3 = skeleton.global_basis.z.normalized()
	# He sees which way the man is going and follows a moment after.
	var want: float = clampf(partner.animator.fight_lean().dot(left), -1.0, 1.0)
	_fight_now = lerpf(_fight_now, want, 1.0 - exp(-8.0 * delta))
	var side: float = _fight_now
	# Every so often he resets his hands and jolts the man back.
	_punch = maxf(_punch - delta * 4.0, 0.0)
	_punch_wait -= delta
	if _punch_wait <= 0.0:
		_punch = 1.0
		_punch_wait = _rng.randf_range(0.7, 1.3)
		jolt(-forward, _rng.randf_range(0.1, 0.2))
		partner.animator.jolt(forward, _rng.randf_range(0.2, 0.35))
	_pose[B.SPINE].x = 17.0 - 7.0 * _punch
	_pose[B.SPINE].z -= 8.0 * side
	_pose[B.CHEST].x = 3.0
	_pose[B.NECK].x = -6.0
	_pose[B.HEAD].x = -8.0
	# His head goes to the other side of the man's from the way they lean.
	_pose[B.HEAD].z += 10.0 * side
	_block_legs(32.0, 56.0, 14.0, side, 9.0, 11.0)
	# Elbows in tight under the other man's arms.
	_set_arms(Vector3(-46.0, 0.0, -72.0), Vector3(0.0, -90.0, 0.0))
	_turn_toward(partner.global_position + Vector3(0.0, 1.2, 0.0), 0.8)
	var hold: float = _grab_weight(partner)
	_grab_with = partner
	_grab_chest = true
	_grab_l = hold
	_grab_r = hold


## The man being blocked: leaning in with his legs driving, hands on the
## blocker's shoulders, working to one side of him and then the other. Each
## change of side comes with a swim or a rip of the arm away from that side.
func _block_fight(delta: float, partner: Player) -> void:
	_rate = 16.0
	if _mode_prev != MODE_BLOCK_FIGHT:
		# Just locked up: a moment of pushing before the first move.
		_fight_wait = _rng.randf_range(0.25, 0.5)
		_move_timer = 0.0
	_fight_wait -= delta
	if _fight_wait <= 0.0:
		_fight_wait = _rng.randf_range(0.55, 0.95)
		_fight_side = -_fight_side
		_move = MOVE_SWIM if _rng.randf() < 0.5 else MOVE_RIP
		_move_timer = MOVE_TIME
		partner.animator.jolt(skeleton.global_basis.z.normalized() - skeleton.global_basis.x.normalized() * _fight_side, _rng.randf_range(0.12, 0.22))
	_move_timer = maxf(_move_timer - delta, 0.0)
	_fight_now = lerpf(_fight_now, _fight_side, 1.0 - exp(-7.0 * delta))
	var side: float = _fight_now

	# The whole body tipped into him, shoulder dipped to the side he is going.
	var pitch: float = 6.0
	_pose[B.HIPS].x = pitch
	_pose[B.SPINE].x = 12.0
	_pose[B.SPINE].z -= 13.0 * side
	_pose[B.CHEST].x = 4.0
	_pose[B.CHEST].y += 12.0 * side
	_pose[B.NECK].x = -6.0
	_pose[B.HEAD].x = -8.0
	_pose[B.HEAD].z -= 8.0 * side
	_block_legs(20.0, 34.0, 7.0, side, 16.0, 14.0, pitch)
	_set_arms(Vector3(-70.0, 0.0, -58.0), Vector3(0.0, -62.0, 0.0))
	_turn_toward(partner.global_position + Vector3(0.0, 1.2, 0.0), 0.8)
	# Eyes past the blocker, on where he wants to get to.
	_pose[B.HEAD].y += 20.0 * side

	var hold: float = _grab_weight(partner)
	_grab_with = partner
	_grab_chest = false
	_grab_l = hold
	_grab_r = hold
	if _move_timer <= 0.0:
		return
	# The arm away from the side he is going lets go and does the work.
	var u: float = 1.0 - _move_timer / MOVE_TIME
	var arc: float = sin(PI * u)
	var arm: Vector3
	var fore: Vector3
	if _move == MOVE_SWIM:
		# Up, over the top of the shoulder and down the far side of it.
		arm = Vector3(lerpf(-45.0, -100.0, u), 0.0, -35.0 + 85.0 * arc)
		fore = Vector3(0.0, -80.0 + 50.0 * arc, 0.0)
	else:
		# From low behind his own hip, up through under the blocker's arm.
		arm = Vector3(lerpf(30.0, -95.0, smoothstep(0.0, 1.0, u)), 0.0, -76.0)
		fore = Vector3(0.0, -105.0 + 25.0 * arc, 0.0)
	_rate = 26.0
	if _fight_side > 0.0:
		_pose[B.ARM_R] = arm
		_pose[B.FORE_R] = fore
		_grab_r = 0.0
	else:
		_pose[B.ARM_L] = arm
		_pose[B.FORE_L] = fore
		_grab_l = 0.0


## Defender bearing down on the ball carrier: arms come out for the tackle.
func _close_in(carrier: Player) -> void:
	var gap: Vector3 = carrier.position - player.position
	gap.y = 0.0
	var weight: float = clampf(1.0 - (gap.length() - 1.2) / 2.3, 0.0, 1.0)
	if weight <= 0.0:
		return
	_pose[B.SPINE].x += 16.0 * weight
	var arm: Vector3 = Vector3(-70.0, 0.0, -58.0)
	var fore: Vector3 = Vector3(0.0, -35.0, 0.0)
	_pose[B.ARM_L] = _pose[B.ARM_L].lerp(arm, weight)
	_pose[B.ARM_R] = _pose[B.ARM_R].lerp(arm, weight)
	_pose[B.FORE_L] = _pose[B.FORE_L].lerp(fore, weight)
	_pose[B.FORE_R] = _pose[B.FORE_R].lerp(fore, weight)


## Spinning out of a tackle: ball wrapped up, free arm in tight, shoulders low.
func _spin() -> void:
	_rate = 24.0
	_tuck_ball()
	_pose[B.SPINE].x += 16.0
	_pose[B.HEAD].x -= 8.0
	_pose[B.ARM_R] = Vector3(-20.0, 30.0, -70.0)
	_pose[B.FORE_R] = Vector3(0.0, -105.0, 0.0)


## Off the wall, in the air all the way. First the kick: the leg on the wall's
## side is out to it and straightens, the other knee is up and across, and he
## leans away from the wall with the ball wrapped up. Then the flight: laid
## out along his line, the kicking leg trailing straight behind him and the
## knee still up in front. Last, both legs come under him for the turf. Built
## for the wall on his right and mirrored for one on his left.
func _wall_kick() -> void:
	_rate = 30.0
	_ground = 0.0
	# 0 with his foot on the wall, 1 as he lands.
	var t: float = clampf(1.0 - player.state_timer / maxf(player.tuning.wall_kick_time, 0.01), 0.0, 1.0)
	var fly: float = smoothstep(0.08, 0.32, t)
	var land: float = smoothstep(0.7, 1.0, t)
	# The kicking leg: bent against the wall, out to the side; then straight
	# back behind him; then down under him.
	var thigh_r: Vector3 = Vector3(-30.0, 0.0, 44.0).lerp(Vector3(34.0, 0.0, 12.0), fly).lerp(Vector3(-10.0, 0.0, 0.0), land)
	var shin_r: float = lerpf(lerpf(70.0, 8.0, fly), 18.0, land)
	# The other knee: up in front of him, then reaching for the turf.
	var thigh_l: float = lerpf(lerpf(-50.0, -72.0, fly), -22.0, land)
	var shin_l: float = lerpf(lerpf(80.0, 96.0, fly), 26.0, land)
	_pose[B.THIGH_R] = thigh_r
	_pose[B.SHIN_R] = Vector3(shin_r, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(lerpf(lerpf(-10.0, 44.0, fly), 6.0, land), 0.0, 0.0)
	_pose[B.THIGH_L] = Vector3(thigh_l, 0.0, 0.0)
	_pose[B.SHIN_L] = Vector3(shin_l, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(lerpf(30.0, 4.0, land), 0.0, 0.0)
	# Leaning away from the wall off the kick, then forward along his flight.
	var away: float = (1.0 - fly) * 26.0 + fly * (1.0 - land) * 8.0
	var forward: float = lerpf(lerpf(6.0, 34.0, fly), 10.0, land)
	_pose[B.SPINE] = Vector3(forward, 0.0, -away)
	_pose[B.CHEST] = Vector3(forward * 0.4, 0.0, -away * 0.5)
	_pose[B.HEAD] = Vector3(-forward * 0.9, 0.0, away * 0.6)
	# The free arm (the wall's side): off the wall with the foot, then thrown
	# back along his body.
	_pose[B.ARM_R] = Vector3(-40.0, 0.0, -30.0).lerp(Vector3(46.0, 0.0, -68.0), fly).lerp(Vector3(-10.0, 0.0, -70.0), land)
	_pose[B.FORE_R] = Vector3(0.0, lerpf(-50.0, -14.0, fly), 0.0)
	_tuck_ball()
	if player.move_side > 0.0:
		_mirror()
		_ball_hand = B.HAND_R


## Securing the ball: shoulders down and forward into the run, head up enough
## to see, both arms round the ball.
func _secure_ball() -> void:
	_rate = 22.0
	_tuck_ball()
	_pose[B.SPINE].x += 22.0
	_pose[B.CHEST].x += 10.0
	_pose[B.HEAD].x -= 14.0
	_cover_ball()


## The free arm (the right: the ball is tucked in the left) comes across the
## chest, forearm over the ball.
func _cover_ball() -> void:
	_pose[B.ARM_R] = Vector3(-30.0, -45.0, -72.0)
	_pose[B.FORE_R] = Vector3(0.0, -118.0, 0.0)


## Free arm straight out to the side, ball tucked in the other. Built for the
## right arm (ball in the left) and mirrored for the left.
func _stiff_arm() -> void:
	_rate = 26.0
	_tuck_ball()
	_pose[B.SPINE].z += 8.0
	_pose[B.CHEST].y += 18.0
	_pose[B.HEAD].y += 22.0
	_pose[B.ARM_R] = Vector3(-20.0, 0.0, -8.0)
	_pose[B.FORE_R] = Vector3(0.0, -4.0, 0.0)
	if player.move_side > 0.0:
		_mirror()
		_ball_hand = B.HAND_R


## Hanging on to a ball carrier who will not go down: arms wrapped around him,
## legs trailing behind.
func _hold_on() -> void:
	_rate = 24.0
	_pose[B.SPINE] = Vector3(40.0, 0.0, 0.0)
	_pose[B.CHEST] = Vector3(16.0, 0.0, 0.0)
	_pose[B.NECK] = Vector3(-20.0, 0.0, 0.0)
	_pose[B.HEAD] = Vector3(-26.0, 18.0, 0.0)
	_set_arms(Vector3(-84.0, 0.0, -62.0), Vector3(0.0, -55.0, 0.0))
	_pose[B.THIGH_L] = Vector3(22.0, 0.0, 4.0)
	_pose[B.THIGH_R] = Vector3(34.0, 0.0, 4.0)
	_pose[B.SHIN_L] = Vector3(30.0, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(44.0, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(35.0, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(35.0, 0.0, 0.0)


func _shove() -> void:
	_rate = 30.0
	_pose[B.SPINE] = Vector3(22.0, 0.0, 0.0)
	_pose[B.CHEST] = Vector3(10.0, 0.0, 0.0)
	_pose[B.HEAD] = Vector3(-24.0, 0.0, 0.0)
	_set_arms(Vector3(-86.0, 0.0, -82.0), Vector3(0.0, -6.0, 0.0))
	_pose[B.THIGH_L] = Vector3(-46.0, 0.0, 0.0)
	_pose[B.SHIN_L] = Vector3(50.0, 0.0, 0.0)
	_pose[B.THIGH_R] = Vector3(26.0, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(22.0, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(30.0, 0.0, 0.0)


func _jump() -> void:
	_rate = 26.0
	_ground = 0.0
	# 0 as he leaves the turf, 1 as he comes back to it.
	var t: float = clampf(1.0 - player.state_timer / maxf(player.tuning.jump_time, 0.01), 0.0, 1.0)
	# Off one foot: the knee drives up and the other leg pushes away straight
	# behind it, toes last. At the top both hang, gathered under him, and on
	# the way down they open and reach for the turf.
	var rise: float = smoothstep(0.0, 0.35, t)
	var fall: float = smoothstep(0.55, 1.0, t)
	var thigh_l: float = lerpf(lerpf(-62.0, -40.0, rise), -14.0, fall)
	var shin_l: float = lerpf(lerpf(88.0, 74.0, rise), 20.0, fall)
	var thigh_r: float = lerpf(lerpf(16.0, -12.0, rise), -6.0, fall)
	var shin_r: float = lerpf(lerpf(6.0, 52.0, rise), 14.0, fall)
	var toes: float = lerpf(48.0, 8.0, fall)
	_pose[B.THIGH_L] = Vector3(thigh_l, 0.0, 0.0)
	_pose[B.SHIN_L] = Vector3(shin_l, 0.0, 0.0)
	_pose[B.THIGH_R] = Vector3(thigh_r, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(shin_r, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(-(thigh_l + shin_l) + toes, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(-(thigh_r + shin_r) + toes, 0.0, 0.0)
	# He goes up stretched out and a little arched, and folds a little to land.
	_pose[B.SPINE] = Vector3(lerpf(lerpf(8.0, -9.0, rise), 6.0, fall), 0.0, 0.0)
	_pose[B.CHEST] = Vector3(lerpf(lerpf(4.0, -6.0, rise), 2.0, fall), 0.0, 0.0)
	_pose[B.HEAD] = Vector3(lerpf(-24.0, -8.0, fall), 0.0, 0.0)
	# The arms are thrown up with him and start down again as he drops (when
	# he is going for a ball his hands are on it instead: see _reach_hands).
	var up: float = lerpf(lerpf(-95.0, -168.0, rise), -128.0, fall)
	var elbow: float = lerpf(lerpf(-55.0, -12.0, rise), -40.0, fall)
	_set_arms(Vector3(up, 0.0, -82.0), Vector3(0.0, elbow, 0.0))
	_turn_to_ball(1.0)
	if player.has_ball:
		var pc: PlayController = player.play
		if pc != null and player == pc.qb and pc.phase == PlayController.Phase.POCKET:
			# Jump pass: ball up in the throwing hand.
			_ball_hand = B.HAND_R
			_grip = true
			_pose[B.ARM_R] = Vector3(-168.0, 0.0, -82.0)
			_pose[B.FORE_R] = Vector3(0.0, -12.0, 0.0)
			_pose[B.ARM_L] = Vector3(-60.0, 0.0, -60.0)
			_pose[B.FORE_L] = Vector3(0.0, -60.0, 0.0)
		else:
			_tuck_ball()


## Back on the turf after a jump: his knees and hips give under him and come
## up again, over whatever he does next.
func _landing() -> void:
	var done: float = 1.0 - _land_timer / LAND_TIME
	# Down quickly, up slowly.
	var give: float = sin(PI * pow(done, 0.6))
	for thigh: int in [B.THIGH_L, B.THIGH_R]:
		_pose[thigh].x -= 26.0 * give
	for shin: int in [B.SHIN_L, B.SHIN_R]:
		_pose[shin].x += 46.0 * give
	for foot: int in [B.FOOT_L, B.FOOT_R]:
		_pose[foot].x -= 20.0 * give
	_pose[B.SPINE].x += 12.0 * give
	_pose[B.HEAD].x -= 6.0 * give


func _dive() -> void:
	_rate = 28.0
	_ground = 0.0
	_pose[B.SPINE] = Vector3(-8.0, 0.0, 0.0)
	_pose[B.NECK] = Vector3(-25.0, 0.0, 0.0)
	_pose[B.HEAD] = Vector3(-35.0, 0.0, 0.0)
	_set_arms(Vector3(-165.0, 0.0, -80.0), Vector3(0.0, -8.0, 0.0))
	_pose[B.THIGH_L] = Vector3(12.0, 0.0, 6.0)
	_pose[B.THIGH_R] = Vector3(4.0, 0.0, 6.0)
	_pose[B.SHIN_L] = Vector3(26.0, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(8.0, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(40.0, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(40.0, 0.0, 0.0)
	# TODO(jump-dive): shelved 2026-11-19. Re-enable or delete once we decide whether to keep it.
#	if player.jump_dive:
#		# Out of a jump: flat out, legs straight behind him.
#		_pose[B.SPINE] = Vector3(-14.0, 0.0, 0.0)
#		_pose[B.HEAD] = Vector3(-45.0, 0.0, 0.0)
#		_pose[B.THIGH_L] = Vector3(20.0, 0.0, 10.0)
#		_pose[B.THIGH_R] = Vector3(14.0, 0.0, 10.0)
#		_pose[B.SHIN_L] = Vector3(6.0, 0.0, 0.0)
#		_pose[B.SHIN_R] = Vector3(2.0, 0.0, 0.0)
	_turn_to_ball(0.6)
	if player.has_ball:
		_pose[B.ARM_L] = Vector3(-150.0, -20.0, -80.0)


## Knocked down: limbs flung by the hit while the body tumbles, a sprawl once it
## lands, then gathering the arms and legs to get back up.
func _down() -> void:
	var fall: PlayerFall = player.fall
	_ground = fall.rise * fall.rise
	_rate = lerpf(18.0, 11.0, fall.settle)
	# Limp while falling, a little firmer on the turf, normal again when rising.
	_flop_stiffness = lerpf(lerpf(45.0, 100.0, fall.settle), 160.0, fall.rise)
	_flop_damping = lerpf(lerpf(5.0, 13.0, fall.settle), 15.0, fall.rise)
	if player.stains != null:
		# Before the impact is cleared below: the turf comes off on his kit.
		player.stains.follow(fall, player.position)
	if fall.impact > 0.0:
		_splat(fall.impact)
		if player.play != null:
			player.play.on_body_landed(player, fall.impact)
		fall.impact = 0.0

	_tumble(fall)
	if fall.settle > 0.0:
		_stash()
		_sprawl(fall.on_back, fall.variant)
		if fall.mirror:
			_mirror()
		_blend_from_stash(fall.settle)
	if fall.rise > 0.0:
		_stash()
		_set_arms(Vector3(0.0, 0.0, ARM_DOWN), Vector3(0.0, -14.0, 0.0))
		_blend_from_stash(fall.rise)
		_stash()
		_gather(fall.on_back)
		_blend_from_stash(sin(PI * fall.rise))
	if fall.kind == PlayerFall.Kind.SPLAT and fall.stick > 0.0:
		# Flat against the wall: arms and legs out, cheek to it.
		_stash()
		_set_arms(Vector3(0.0, 0.0, 32.0), Vector3(0.0, -8.0, 0.0))
		_pose[B.THIGH_L] = Vector3(0.0, 0.0, 26.0)
		_pose[B.THIGH_R] = Vector3(0.0, 0.0, 26.0)
		_pose[B.SHIN_L] = Vector3(4.0, 0.0, 0.0)
		_pose[B.SHIN_R] = Vector3(4.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(0.0, 65.0 if fall.on_back else 0.0, 0.0)
		_blend_from_stash(fall.stick)
	if player.is_dazed():
		# Seeing stars: the head lolls round and round.
		var woozy: float = player.dazed_timer * 5.0
		_pose[B.HEAD] += Vector3(sin(woozy) * 16.0, cos(woozy * 0.7) * 10.0, cos(woozy) * 20.0)
		_pose[B.NECK] += Vector3(0.0, 0.0, sin(woozy * 0.5) * 8.0)
	if player.has_ball:
		_pose[B.ARM_L] = Vector3(-30.0, -35.0, -70.0)
		_pose[B.FORE_L] = Vector3(0.0, -112.0, 0.0)


## In the air after the hit. The body is thrown one way, so the head, arms and
## legs trail the other way.
func _tumble(fall: PlayerFall) -> void:
	# Hit direction in skeleton space: +Z forward, +X left.
	var push_fwd: float = fall.dir.x
	var push_left: float = -fall.dir.z
	var back: float = clampf(-push_fwd, 0.0, 1.0)
	var fwd: float = clampf(push_fwd, 0.0, 1.0)
	var asym: float = 1.0 if fall.variant % 2 == 0 else -1.0
	var hard: float = 0.5 + 0.5 * fall.power

	_pose[B.SPINE] = Vector3(28.0 * back - 18.0 * fwd, 0.0, 22.0 * push_left)
	_pose[B.CHEST] = Vector3(14.0 * back - 10.0 * fwd, 0.0, 0.0)
	_pose[B.HEAD] = Vector3(25.0 * back - 28.0 * fwd, 0.0, 15.0 * push_left)
	var arm_yaw: float = -15.0 - 55.0 * back * hard + 40.0 * fwd
	_pose[B.ARM_L] = Vector3(0.0, arm_yaw, -30.0 - 30.0 * push_left)
	_pose[B.ARM_R] = Vector3(0.0, arm_yaw, -30.0 + 30.0 * push_left)
	_pose[B.FORE_L] = Vector3(0.0, -25.0 - 30.0 * back, 0.0)
	_pose[B.FORE_R] = Vector3(0.0, -25.0 - 30.0 * back, 0.0)
	var thigh: float = -55.0 * back * hard + 18.0 * fwd
	var spread: float = 10.0 + 15.0 * absf(push_left)
	_pose[B.THIGH_L] = Vector3(thigh + 14.0 * asym, 0.0, spread)
	_pose[B.THIGH_R] = Vector3(thigh - 14.0 * asym, 0.0, spread)
	_pose[B.SHIN_L] = Vector3(25.0 + 45.0 * fwd, 0.0, 0.0)
	_pose[B.SHIN_R] = Vector3(25.0 + 45.0 * fwd + 20.0 * asym, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(30.0, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(30.0, 0.0, 0.0)

	# Spinning throws the arms and legs outward.
	var fling: float = clampf(absf(fall.spin_speed) / 9.0, 0.0, 1.0)
	if fling > 0.0:
		_pose[B.ARM_L] = _pose[B.ARM_L].lerp(Vector3(0.0, 0.0, -5.0), fling)
		_pose[B.ARM_R] = _pose[B.ARM_R].lerp(Vector3(0.0, 0.0, -5.0), fling)
		_pose[B.THIGH_L].z += 22.0 * fling
		_pose[B.THIGH_R].z += 22.0 * fling

	if fall.flip:
		# Somersault: tucked into a ball.
		_pose[B.SPINE] = Vector3(40.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(20.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(30.0, 0.0, 0.0)
		_pose[B.THIGH_L] = Vector3(-100.0, 0.0, 8.0)
		_pose[B.THIGH_R] = Vector3(-80.0, 0.0, 8.0)
		_pose[B.SHIN_L] = Vector3(115.0, 0.0, 0.0)
		_pose[B.SHIN_R] = Vector3(95.0, 0.0, 0.0)
		_set_arms(Vector3(0.0, -50.0, -35.0), Vector3(0.0, -60.0, 0.0))
	elif fall.kind == PlayerFall.Kind.PANCAKE:
		# Going over backwards, arms windmilling for balance.
		var wheel: float = fall.elapsed * 16.0
		_pose[B.THIGH_L] = Vector3(-62.0, 0.0, 10.0)
		_pose[B.THIGH_R] = Vector3(-40.0, 0.0, 10.0)
		_pose[B.SHIN_L] = Vector3(70.0, 0.0, 0.0)
		_pose[B.SHIN_R] = Vector3(45.0, 0.0, 0.0)
		_pose[B.ARM_L] = Vector3(0.0, -30.0 + 45.0 * sin(wheel), -25.0 + 35.0 * cos(wheel))
		_pose[B.ARM_R] = Vector3(0.0, -30.0 - 45.0 * sin(wheel), -25.0 - 35.0 * cos(wheel))


## One of several ways to lie on the turf, written for one side; the caller
## mirrors it half the time.
func _sprawl(on_back: bool, variant: int) -> void:
	if on_back:
		match variant:
			0:
				# Starfish.
				_pose[B.HEAD] = Vector3(10.0, 25.0, 0.0)
				_pose[B.ARM_L] = Vector3(0.0, 0.0, -25.0)
				_pose[B.FORE_L] = Vector3(0.0, -15.0, 0.0)
				_pose[B.ARM_R] = Vector3(0.0, 0.0, -40.0)
				_pose[B.FORE_R] = Vector3(0.0, -30.0, 0.0)
				_pose[B.THIGH_L] = Vector3(-8.0, 0.0, 20.0)
				_pose[B.SHIN_L] = Vector3(12.0, 0.0, 0.0)
				_pose[B.THIGH_R] = Vector3(-20.0, 0.0, 14.0)
				_pose[B.SHIN_R] = Vector3(40.0, 0.0, 0.0)
			1:
				# One hand up by the helmet, one knee up.
				_pose[B.HEAD] = Vector3(5.0, -30.0, 0.0)
				_pose[B.ARM_L] = Vector3(-90.0, 0.0, -8.0)
				_pose[B.FORE_L] = Vector3(0.0, -85.0, 0.0)
				_pose[B.ARM_R] = Vector3(0.0, 0.0, -60.0)
				_pose[B.FORE_R] = Vector3(0.0, -20.0, 0.0)
				_pose[B.THIGH_L] = Vector3(-58.0, 0.0, 8.0)
				_pose[B.SHIN_L] = Vector3(100.0, 0.0, 0.0)
				_pose[B.THIGH_R] = Vector3(-4.0, 0.0, 16.0)
				_pose[B.SHIN_R] = Vector3(8.0, 0.0, 0.0)
			2:
				# Out cold: arms by the sides, head rolled over.
				_pose[B.SPINE] = Vector3(0.0, 12.0, 0.0)
				_pose[B.HEAD] = Vector3(20.0, 40.0, 0.0)
				_set_arms(Vector3(0.0, 0.0, -62.0), Vector3(0.0, -10.0, 0.0))
				_pose[B.THIGH_L] = Vector3(-6.0, 0.0, 10.0)
				_pose[B.SHIN_L] = Vector3(6.0, 0.0, 0.0)
				_pose[B.THIGH_R] = Vector3(-12.0, 0.0, 24.0)
				_pose[B.SHIN_R] = Vector3(30.0, 0.0, 0.0)
			_:
				# Curled up, one arm across the chest.
				_pose[B.CHEST] = Vector3(8.0, 10.0, 0.0)
				_pose[B.HEAD] = Vector3(22.0, 0.0, 0.0)
				_pose[B.ARM_L] = Vector3(-30.0, -40.0, -70.0)
				_pose[B.FORE_L] = Vector3(0.0, -110.0, 0.0)
				_pose[B.ARM_R] = Vector3(-90.0, 0.0, -20.0)
				_pose[B.FORE_R] = Vector3(0.0, -60.0, 0.0)
				_pose[B.THIGH_L] = Vector3(-50.0, 0.0, 5.0)
				_pose[B.SHIN_L] = Vector3(85.0, 0.0, 0.0)
				_pose[B.THIGH_R] = Vector3(-35.0, 0.0, 18.0)
				_pose[B.SHIN_R] = Vector3(70.0, 0.0, 0.0)
		return

	_pose[B.NECK] = Vector3(-12.0, 0.0, 0.0)
	_pose[B.FOOT_L] = Vector3(40.0, 0.0, 0.0)
	_pose[B.FOOT_R] = Vector3(40.0, 0.0, 0.0)
	match variant:
		0:
			# Hands up either side of the helmet.
			_pose[B.HEAD] = Vector3(-15.0, 50.0, 0.0)
			_pose[B.ARM_L] = Vector3(-90.0, 0.0, -12.0)
			_pose[B.FORE_L] = Vector3(0.0, -80.0, 0.0)
			_pose[B.ARM_R] = Vector3(-90.0, 0.0, -25.0)
			_pose[B.FORE_R] = Vector3(0.0, -60.0, 0.0)
			_pose[B.THIGH_L] = Vector3(4.0, 0.0, 12.0)
			_pose[B.SHIN_L] = Vector3(10.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(6.0, 0.0, 20.0)
			_pose[B.SHIN_R] = Vector3(35.0, 0.0, 0.0)
		1:
			# One arm stretched out ahead, one leg kicked out wide.
			_pose[B.HEAD] = Vector3(-20.0, -40.0, 0.0)
			_pose[B.ARM_L] = Vector3(0.0, 0.0, 55.0)
			_pose[B.FORE_L] = Vector3(0.0, -10.0, 0.0)
			_pose[B.ARM_R] = Vector3(0.0, 0.0, -55.0)
			_pose[B.FORE_R] = Vector3(0.0, -15.0, 0.0)
			_pose[B.THIGH_L] = Vector3(8.0, 0.0, 6.0)
			_pose[B.SHIN_L] = Vector3(5.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(0.0, 0.0, 35.0)
			_pose[B.SHIN_R] = Vector3(20.0, 0.0, 0.0)
		2:
			# Flat out, arms by the sides.
			_pose[B.HEAD] = Vector3(-10.0, -55.0, 0.0)
			_set_arms(Vector3(10.0, 0.0, -65.0), Vector3(0.0, -20.0, 0.0))
			_pose[B.THIGH_L] = Vector3(5.0, 0.0, 18.0)
			_pose[B.SHIN_L] = Vector3(8.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(5.0, 0.0, 8.0)
			_pose[B.SHIN_R] = Vector3(22.0, 0.0, 0.0)
		_:
			# Twisted, one heel in the air.
			_pose[B.SPINE] = Vector3(0.0, -10.0, 0.0)
			_pose[B.HEAD] = Vector3(-20.0, 35.0, 0.0)
			_pose[B.ARM_L] = Vector3(-90.0, 0.0, -5.0)
			_pose[B.FORE_L] = Vector3(0.0, -95.0, 0.0)
			_pose[B.ARM_R] = Vector3(0.0, 0.0, -15.0)
			_pose[B.FORE_R] = Vector3(0.0, -10.0, 0.0)
			_pose[B.THIGH_L] = Vector3(6.0, 0.0, 5.0)
			_pose[B.SHIN_L] = Vector3(45.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(4.0, 0.0, 22.0)
			_pose[B.SHIN_R] = Vector3(5.0, 0.0, 0.0)


## Halfway back to his feet: curled up from his back, or pushing up off his chest.
func _gather(on_back: bool) -> void:
	if on_back:
		_pose[B.SPINE] = Vector3(38.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(16.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(10.0, 0.0, 0.0)
		_set_legs(-95.0, 120.0)
		_set_arms(Vector3(-40.0, 0.0, -70.0), Vector3(0.0, -40.0, 0.0))
	else:
		_pose[B.SPINE] = Vector3(20.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-30.0, 0.0, 0.0)
		_pose[B.THIGH_L] = Vector3(-90.0, 0.0, 6.0)
		_pose[B.SHIN_L] = Vector3(115.0, 0.0, 0.0)
		_pose[B.THIGH_R] = Vector3(-55.0, 0.0, 6.0)
		_pose[B.SHIN_R] = Vector3(95.0, 0.0, 0.0)
		_set_arms(Vector3(-60.0, 0.0, -70.0), Vector3(0.0, -55.0, 0.0))


## After a score: the scorer dances, his team celebrates round him, the other
## side takes it badly.
func _after_score(pc: PlayController) -> void:
	var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	# All of it is done standing: on the move it gives way to the run.
	var still: float = 1.0 - smoothstep(0.8, 2.6, flat.length())
	if player.team != pc.final_team:
		_sulk(pc, still)
	elif player == pc.scorer:
		_scorer_dance(pc, still)
	else:
		_cheer(pc, still)


## The scorer: the ball held up, slammed down, then his dance.
func _scorer_dance(pc: PlayController, still: float) -> void:
	if player.has_ball:
		_mode = 30
		_tuck_ball()
		_stash()
		_rate = 16.0
		_pose[B.SPINE] = Vector3(-8.0, 0.0, 0.0)
		_pose[B.HEAD] = Vector3(-20.0, 0.0, 0.0)
		_pose[B.ARM_L] = Vector3(-168.0, 0.0, -80.0)
		_pose[B.FORE_L] = Vector3(0.0, -8.0, 0.0)
		_pose[B.ARM_R] = Vector3(-150.0, 0.0, -66.0)
		_pose[B.FORE_R] = Vector3(0.0, -70.0, 0.0)
		_blend_from_stash(still)
		# Up there it is in his hand, not under his arm.
		_tuck = still < 0.5
		return
	if _spike_timer > 0.0:
		# The arm that had the ball comes through hard, the body after it.
		_mode = 31
		_rate = 30.0
		_pose[B.SPINE] = Vector3(34.0, 0.0, 0.0)
		_pose[B.CHEST] = Vector3(14.0, 20.0, 0.0)
		_pose[B.HEAD] = Vector3(10.0, 0.0, 0.0)
		_pose[B.ARM_L] = Vector3(-28.0, 0.0, -76.0)
		_pose[B.FORE_L] = Vector3(0.0, -6.0, 0.0)
		_pose[B.ARM_R] = Vector3(40.0, 0.0, -60.0)
		_pose[B.FORE_R] = Vector3(0.0, -50.0, 0.0)
		_pose[B.THIGH_L] = Vector3(-40.0, 0.0, 0.0)
		_pose[B.SHIN_L] = Vector3(50.0, 0.0, 0.0)
		_pose[B.THIGH_R] = Vector3(10.0, 0.0, 0.0)
		_pose[B.SHIN_R] = Vector3(24.0, 0.0, 0.0)
		return

	var style: int = posmod(pc.celebration_style, DANCES)
	_mode = 32 + style
	_stash()
	_rate = 18.0
	var t: float = _clock
	match style:
		0:
			# Fists pumping overhead one after the other, hips going with them.
			var s: float = sin(t * 10.0)
			var bob: float = absf(s)
			_pose[B.HIPS] = Vector3(0.0, 10.0 * s, 5.0 * s)
			_pose[B.SPINE] = Vector3(-4.0, 0.0, -9.0 * s)
			_pose[B.HEAD] = Vector3(-14.0, 0.0, 6.0 * s)
			_pose[B.ARM_L] = Vector3(-150.0 + 30.0 * s, 0.0, -70.0)
			_pose[B.FORE_L] = Vector3(0.0, -45.0 - 30.0 * s, 0.0)
			_pose[B.ARM_R] = Vector3(-150.0 - 30.0 * s, 0.0, -70.0)
			_pose[B.FORE_R] = Vector3(0.0, -45.0 + 30.0 * s, 0.0)
			_set_legs(-20.0 * bob, 40.0 * bob)
			_hop = 0.05 * (1.0 - bob)
		1:
			# The chicken: hands in the armpits, elbows flapping, knees going
			# in and out, head pecking.
			var flap: float = sin(t * 14.0)
			var peck: float = sin(t * 7.0)
			_pose[B.SPINE] = Vector3(16.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-12.0 + 16.0 * peck, 0.0, 0.0)
			_set_arms(Vector3(10.0, -90.0, -30.0 + 24.0 * flap), Vector3(0.0, -140.0, 0.0))
			_set_legs(-38.0 - 8.0 * peck, 64.0 + 16.0 * peck)
			_pose[B.THIGH_L].z = 12.0 + 12.0 * flap
			_pose[B.THIGH_R].z = 12.0 + 12.0 * flap
		2:
			# Flexing both arms at the crowd and stamping from foot to foot.
			var s: float = sin(t * 8.0)
			_pose[B.SPINE] = Vector3(-8.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(-4.0, 22.0 * sin(t * 4.0), 0.0)
			_pose[B.HEAD] = Vector3(-16.0, 0.0, 0.0)
			_set_arms(Vector3(-90.0, 0.0, -12.0), Vector3(0.0, -65.0 - 30.0 * absf(s), 0.0))
			var up_l: float = maxf(s, 0.0)
			var up_r: float = maxf(-s, 0.0)
			_pose[B.THIGH_L] = Vector3(-46.0 * up_l, 0.0, 8.0)
			_pose[B.SHIN_L] = Vector3(66.0 * up_l, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(-46.0 * up_r, 0.0, 8.0)
			_pose[B.SHIN_R] = Vector3(66.0 * up_r, 0.0, 0.0)
		_:
			# One hand on the hip, the other pointing at the sky, swapping
			# sides on the beat.
			var p: float = clampf(sin(t * 5.0) * 3.0, -1.0, 1.0)
			var left: float = (p + 1.0) * 0.5
			var bob: float = absf(sin(t * 10.0))
			var sky: Vector3 = Vector3(-20.0, 0.0, 56.0)
			var sky_fore: Vector3 = Vector3(0.0, -6.0, 0.0)
			_pose[B.HIPS] = Vector3(0.0, 0.0, 8.0 * p)
			_pose[B.SPINE] = Vector3(-2.0, 12.0 * p, -7.0 * p)
			_pose[B.HEAD] = Vector3(-10.0, 20.0 * p, 0.0)
			_pose[B.ARM_L] = HIP_ARM.lerp(sky, left)
			_pose[B.FORE_L] = HIP_FORE.lerp(sky_fore, left)
			_pose[B.ARM_R] = HIP_ARM.lerp(sky, 1.0 - left)
			_pose[B.FORE_R] = HIP_FORE.lerp(sky_fore, 1.0 - left)
			_hip_l = (1.0 - left) * still
			_hip_r = left * still
			_set_legs(-16.0 * bob, 32.0 * bob)
	_cycle_rate = 40.0
	_blend_from_stash(still)


## The scorer's teammates, once they have got to him.
func _cheer(pc: PlayController, still: float) -> void:
	var variant: int = pc.celebration_variant(player, CHEERS)
	_mode = 40 + variant
	_stash()
	_rate = 18.0
	var pump: float = sin(_clock * 9.0 + float(player.index) * 1.7)
	var up: float = maxf(pump, 0.0)
	match variant:
		0:
			# Jumping up and down with both arms in the air.
			_pose[B.SPINE] = Vector3(-6.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(-18.0, 0.0, 0.0)
			_set_arms(Vector3(-150.0 + 14.0 * pump, 0.0, -70.0), Vector3(0.0, -30.0 - 20.0 * pump, 0.0))
			_set_legs(-22.0 * (1.0 - up), 44.0 * (1.0 - up))
			_hop = 0.2 * up
		1:
			# Punching the air with one fist.
			_pose[B.SPINE] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(0.0, 14.0 * up, 0.0)
			_pose[B.HEAD] = Vector3(-14.0, 0.0, 0.0)
			_pose[B.ARM_L] = Vector3(-165.0, 0.0, -80.0)
			_pose[B.FORE_L] = Vector3(0.0, -80.0 + 70.0 * up, 0.0)
			_pose[B.ARM_R] = Vector3(-20.0, 0.0, -70.0)
			_pose[B.FORE_R] = Vector3(0.0, -95.0, 0.0)
			_set_legs(-14.0 * up, 28.0 * up)
			if player.index % 2 == 1:
				_mirror()
		_:
			# Pushing both palms at the sky.
			_pose[B.SPINE] = Vector3(-5.0, 0.0, 6.0 * pump)
			_pose[B.HEAD] = Vector3(-16.0, 0.0, 0.0)
			_set_arms(Vector3(-90.0 - 24.0 * up, 0.0, -12.0), Vector3(0.0, -90.0 + 45.0 * up, 0.0))
			_set_legs(-18.0 * (1.0 - up), 36.0 * (1.0 - up))
			_hop = 0.06 * up
	_cycle_rate = 36.0
	_blend_from_stash(still)


## The team that has just been scored on.
func _sulk(pc: PlayController, still: float) -> void:
	var variant: int = pc.celebration_variant(player, SULKS)
	_mode = 50 + variant
	var t: float = _clock + float(player.index) * 0.9
	if variant == SULK_TRUDGE:
		# Walking off, shoulders down, arms hanging: this one goes on top of
		# the walk, not in place of it.
		_pose[B.SPINE].x += 14.0
		_pose[B.CHEST].x += 8.0
		_pose[B.HEAD] = Vector3(28.0, 6.0 * sin(t * 1.3), 0.0)
		_pose[B.ARM_L] = Vector3(_pose[B.ARM_L].x * 0.3, 0.0, ARM_DOWN)
		_pose[B.ARM_R] = Vector3(_pose[B.ARM_R].x * 0.3, 0.0, ARM_DOWN)
		_pose[B.FORE_L] = Vector3(0.0, -8.0, 0.0)
		_pose[B.FORE_R] = Vector3(0.0, -8.0, 0.0)
		return
	_stash()
	_rate = 7.0
	match variant:
		0:
			# Hands on hips, shaking his head at the turf.
			_pose[B.SPINE] = Vector3(12.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(8.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(26.0, 22.0 * sin(t * 3.2), 0.0)
			_set_arms(HIP_ARM, HIP_FORE)
			_hip_l = still
			_hip_r = still
		1:
			# Hands on his helmet, staring at the sky.
			_pose[B.SPINE] = Vector3(-10.0, 0.0, 3.0 * sin(t * 1.1))
			_pose[B.HEAD] = Vector3(-24.0, 0.0, 0.0)
			_set_arms(Vector3(-96.0, 0.0, -4.0), Vector3(0.0, -118.0, 0.0))
		2:
			# Down on one knee, head bowed, a hand on the other knee.
			_pose[B.SPINE] = Vector3(22.0, 0.0, 0.0)
			_pose[B.CHEST] = Vector3(10.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(30.0, 0.0, 0.0)
			_pose[B.THIGH_L] = Vector3(-88.0, 0.0, 0.0)
			_pose[B.SHIN_L] = Vector3(92.0, 0.0, 0.0)
			_pose[B.FOOT_L] = Vector3(-4.0, 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(8.0, 0.0, 0.0)
			_pose[B.SHIN_R] = Vector3(96.0, 0.0, 0.0)
			_pose[B.FOOT_R] = Vector3(45.0, 0.0, 0.0)
			_pose[B.ARM_L] = Vector3(-50.0, 0.0, -70.0)
			_pose[B.FORE_L] = Vector3(0.0, -30.0, 0.0)
			_pose[B.ARM_R] = Vector3(0.0, 0.0, ARM_DOWN)
			_pose[B.FORE_R] = Vector3(0.0, -10.0, 0.0)
			if player.index % 2 == 1:
				_mirror()
		_:
			# A tantrum: stamping his feet and throwing his arms down.
			_rate = 20.0
			_cycle_rate = 36.0
			var u: float = sin(t * 11.0)
			var slam: float = absf(u)
			_pose[B.SPINE] = Vector3(16.0, 0.0, 0.0)
			_pose[B.HEAD] = Vector3(18.0, 16.0 * sin(t * 5.0), 0.0)
			_set_arms(Vector3(-55.0 + 75.0 * slam, 0.0, -62.0), Vector3(0.0, -75.0 + 60.0 * slam, 0.0))
			_pose[B.THIGH_L] = Vector3(-55.0 * maxf(u, 0.0), 0.0, 0.0)
			_pose[B.SHIN_L] = Vector3(80.0 * maxf(u, 0.0), 0.0, 0.0)
			_pose[B.THIGH_R] = Vector3(-55.0 * maxf(-u, 0.0), 0.0, 0.0)
			_pose[B.SHIN_R] = Vector3(80.0 * maxf(-u, 0.0), 0.0, 0.0)
	_blend_from_stash(still)


func _opponent_within(radius: float) -> bool:
	if player.team == null or player.team.opponent == null:
		return false
	for other: Player in player.team.opponent.players:
		if other.is_down():
			continue
		var gap: Vector3 = other.position - player.position
		gap.y = 0.0
		if gap.length_squared() < radius * radius:
			return true
	return false
