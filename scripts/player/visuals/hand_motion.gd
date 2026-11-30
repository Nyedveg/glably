class_name HandMotion
extends RefCounted
## Hand poses: resting, holding something, and during attacks. Looks only.
##
## [param side] is 1 for the right hand and -1 for the left.

const REST: Vector3 = Vector3(0.78, -0.05, 0.12)
## Two-handed melee weapons are held up in front of the body.
const IN_FRONT: Vector3 = Vector3(0.18, 0.0, 0.42)


## Pose without an attack.
static func idle(weapon: WeaponData, side: float, look_pitch: float, is_zooming: bool, is_blocking: bool) -> HandPose:
	if weapon == null:
		return HandPose.make(_mirrored(REST, side), Vector3.ZERO)
	if weapon.style == WeaponData.Style.SHIELD:
		var guard: Vector3 = Vector3(0.12, 0.08, 0.85) if is_blocking else Vector3(0.72, -0.02, 0.32)
		return HandPose.make(_mirrored(guard, side), Vector3(0.0, 0.0 if is_blocking else 35.0 * -side, 0.0))
	if weapon.style == WeaponData.Style.RANGED:
		# Where the simulation lets shots leave.
		var raised: Vector3 = CombatController.HOLD_ZOOMED if is_zooming else CombatController.HOLD
		return HandPose.make(_mirrored(raised, side), Vector3(look_pitch, 0.0, 0.0))
	if weapon.is_two_handed():
		return HandPose.make(_mirrored(IN_FRONT, side), Vector3(70.0, -8.0 * side, 0.0))
	return HandPose.make(_mirrored(REST, side), Vector3(55.0, -12.0 * side, 0.0))


## Pose at [param elapsed] seconds into an attack. With [param from_rest] it winds up from where it rests:
## a gun shoots from where it is held, which is where its shots leave.
static func attack(data: AttackData, elapsed: float, side: float, look_pitch: float, rest: HandPose, from_rest: bool = false) -> HandPose:
	var start: HandPose = rest if from_rest else _windup_pose(data.motion, side, look_pitch)
	if elapsed < data.windup:
		return rest.blend(start, _ease(elapsed / data.windup))
	var since: float = elapsed - data.windup
	# Attacks without an active time still need a visible movement.
	var strike_time: float = maxf(data.active, 0.1)
	if since < strike_time:
		return _strike_pose(data.motion, _ease(since / strike_time), side, look_pitch, start)
	var end: HandPose = _strike_pose(data.motion, 1.0, side, look_pitch, start)
	var recover_time: float = maxf(data.duration() - data.windup - strike_time, 0.01)
	return end.blend(rest, _ease(clampf((since - strike_time) / recover_time, 0.0, 1.0)))


static func _windup_pose(motion: StringName, side: float, look_pitch: float) -> HandPose:
	match motion:
		&"stab":
			return HandPose.make(_mirrored(Vector3(0.6, 0.05, -0.35), side), Vector3.ZERO)
		&"shoot":
			return HandPose.make(_mirrored(Vector3(0.36, 0.22, 0.55), side), Vector3(look_pitch, 0.0, 0.0))
		&"throw":
			return HandPose.make(_mirrored(Vector3(0.6, 0.75, -0.35), side), Vector3(70.0, 0.0, 0.0))
		&"slam":
			return HandPose.make(_mirrored(Vector3(0.35, 1.05, 0.0), side), Vector3(110.0, 0.0, 0.0))
	return HandPose.make(_mirrored(Vector3(0.95, 0.35, -0.15), side), Vector3(35.0, -80.0 * side, 0.0))


static func _strike_pose(motion: StringName, progress: float, side: float, look_pitch: float, start: HandPose) -> HandPose:
	match motion:
		&"stab":
			return start.blend(HandPose.make(_mirrored(Vector3(0.18, 0.08, 1.3), side), Vector3.ZERO), progress)
		&"shoot":
			# Recoil, quickly back.
			return HandPose.make(start.offset - Vector3(0.0, -0.05, 0.28) * (1.0 - progress), Vector3(look_pitch + 18.0 * (1.0 - progress), 0.0, 0.0))
		&"throw":
			return start.blend(HandPose.make(_mirrored(Vector3(0.12, 0.25, 1.2), side), Vector3(look_pitch, 0.0, 0.0)), progress)
		&"slam":
			return start.blend(HandPose.make(_mirrored(Vector3(0.1, -0.2, 0.75), side), Vector3(-25.0, 0.0, 0.0)), minf(progress * 1.4, 1.0))
		&"spin":
			var turn: float = TAU * progress
			return HandPose.make(
				Vector3(cos(turn) * side, 0.1, sin(turn)),
				Vector3(0.0, (rad_to_deg(turn) - 90.0) * side, 0.0))
	return start.blend(HandPose.make(_mirrored(Vector3(-0.55, -0.05, 0.85), side), Vector3(5.0, 80.0 * side, 0.0)), progress)


static func _mirrored(offset: Vector3, side: float) -> Vector3:
	return Vector3(offset.x * side, offset.y, offset.z)


static func _ease(value: float) -> float:
	return smoothstep(0.0, 1.0, value)
