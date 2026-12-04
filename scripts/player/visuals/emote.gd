class_name Emote
extends RefCounted
## Small performances of a player: wave, hop, sad, dance. Only looks: what the body and the hands add to how they are,
## as a function of the time since it began. [BlobVisual] plays them when [signal Player.emoted] says so.

enum Kind { WAVE, HOP, SAD, DANCE }

const NAMES: Dictionary[Kind, String] = {Kind.WAVE: "Wave", Kind.HOP: "Hop", Kind.SAD: "Sad", Kind.DANCE: "Dance"}
const LENGTHS: Dictionary[Kind, float] = {Kind.WAVE: 1.8, Kind.HOP: 1.5, Kind.SAD: 2.8, Kind.DANCE: 4.0}
## Seconds to get into it and out again.
const EASE: float = 0.18
## Seconds of a hop, and of a beat of the dance.
const HOP_TIME: float = 0.5
const BEAT: float = 0.5
## The dance turns round once in each half, in so many seconds at its end.
const TURN_TIME: float = 0.5

## Metres over the ground.
var lift: float = 0.0
## Height of the body, 1 as it is.
var stretch: float = 1.0
## Leaning to the right and forward, as slopes.
var lean: Vector2 = Vector2.ZERO
## Turned to the left, in radians.
var turn: float = 0.0
## Added to where the hands are (right, up, forward), the right hand first, and how the weapon or hand rolls.
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var rolls: Array[float] = [0.0, 0.0]


## The pose [param time] seconds after the start. With [param left_handed] the left hand waves.
static func at(kind: Kind, time: float, left_handed: bool = false) -> Emote:
	var pose: Emote = Emote.new()
	if time < 0.0 or time >= LENGTHS[kind]:
		return pose
	match kind:
		Kind.WAVE:
			pose._wave(time, left_handed)
		Kind.HOP:
			pose._hop(time)
		Kind.SAD:
			pose._sad(time)
		Kind.DANCE:
			pose._dance(time)
	var share: float = minf(minf(time, LENGTHS[kind] - time) / EASE, 1.0)
	pose.stretch = lerpf(1.0, pose.stretch, share)
	pose.lean *= share
	for hand: int in 2:
		pose.hands[hand] *= share
		pose.rolls[hand] *= share
	return pose


func _wave(time: float, left_handed: bool) -> void:
	var swing: float = sin(time * TAU * 2.0)
	var hand: int = 1 if left_handed else 0
	var side: float = -1.0 if left_handed else 1.0
	hands[hand] = Vector3(0.05 * side + swing * 0.2, 0.75, 0.0)
	rolls[hand] = swing * 25.0
	lean = Vector2(-0.12 * side, 0.0)


func _hop(time: float) -> void:
	var share: float = fmod(time, HOP_TIME) / HOP_TIME
	var arc: float = sin(share * PI)
	lift = arc * 0.6
	# Flat on the ground, long in the air.
	stretch = lerpf(0.8, 1.12, arc)
	hands = [Vector3(0.05, arc * 0.55, 0.0), Vector3(-0.05, arc * 0.55, 0.0)]


func _sad(time: float) -> void:
	# Sobs, and shakes its head.
	stretch = 0.74 + 0.04 * sin(time * TAU * 2.5)
	lean = Vector2(0.0, 0.3)
	turn = sin(time * TAU * 0.6) * 0.3 * minf(minf(time, LENGTHS[Kind.SAD] - time) / EASE, 1.0)
	hands = [Vector3(-0.1, -0.22, 0.1), Vector3(0.1, -0.22, 0.1)]


func _dance(time: float) -> void:
	var beat: float = time / BEAT
	var sway: float = sin(beat * PI)
	lean = Vector2(sway * 0.28, 0.0)
	stretch = 1.0 + 0.14 * cos(beat * TAU)
	lift = absf(sway) * 0.14
	var half: float = LENGTHS[Kind.DANCE] * 0.5
	turn = TAU * smoothstep(half - TURN_TIME, half, fmod(time, half))
	# One hand up, then the other.
	hands = [Vector3(0.0, 0.3 + sway * 0.4, 0.1), Vector3(0.0, 0.3 - sway * 0.4, 0.1)]
	rolls = [sway * 20.0, sway * 20.0]
