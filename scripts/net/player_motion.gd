class_name PlayerMotion
extends RefCounted
## A player at one moment, as other machines see it: where it is, how it moves, what its body and hands
## do, and its health. About 50 bytes, sent 30 times a second (see [PlayerLink]) and shown by a
## [PlayerMirror]. [method unpack] checks everything, since the data comes from another machine.

## Movement states by their number on the way. A wire format: append only.
const STATES: Array[StringName] = [
	MovementState.IDLE, MovementState.WALK, MovementState.AIRBORNE, MovementState.CROUCH, MovementState.SLIDE,
	MovementState.WALL_SLIDE, MovementState.DASH, MovementState.VAULT,
]
## Bytes of a motion: without a wall, a ledge or lying down, and with everything.
const SMALLEST: int = 46
const LARGEST: int = 66
## Farther from the origin than this nothing can be.
const FARTHEST: float = 20000.0

enum Flag {
	ON_FLOOR = 1, CROUCHED = 2, ZOOMING = 4, BLOCKING = 8, CASTING = 16, ATTACKING = 32, CHANNELLING = 64,
	DOWN = 128, GONE = 256, FIGHTING = 512, AT_WALL = 1024, AT_LEDGE = 2048,
}

## Seconds on the sender's clock.
var time: float = 0.0
var position: Vector3 = Vector3.ZERO
var velocity: Vector3 = Vector3.ZERO
var look: Vector3 = InputFrame.DEFAULT_LOOK
var view: Vector3 = InputFrame.DEFAULT_LOOK
var facing: Vector2 = InputFrame.DEFAULT_AIM
var state: StringName = MovementState.AIRBORNE
var flags: int = 0
var floor_normal: Vector3 = Vector3.UP
## Of the class action, 0 to 1.
var charge: float = 0.0
var health: float = 0.0
var armor: float = 0.0
var gloop: float = 0.0
## The wall slid down, or the ledge held: a point on it and its normal.
var contact: Vector3 = Vector3.ZERO
var contact_normal: Vector3 = Vector3.BACK
## While down.
var down_left: float = 0.0
var revive_progress: float = 0.0


func has(flag: Flag) -> bool:
	return (flags & flag) != 0


## Writes down a player as it is after its tick. Changes nothing.
static func of(player: Player, at: float) -> PlayerMotion:
	var motion: PlayerMotion = PlayerMotion.new()
	var motor: MovementMotor = player.movement.motor
	motion.time = at
	motion.position = player.global_position
	motion.velocity = player.velocity
	motion.look = player.look
	motion.view = player.view
	motion.facing = motor.facing
	motion.state = player.movement.current
	motion.floor_normal = motor.floor_normal
	motion.charge = player.action.charge()
	motion.health = player.stats.health
	motion.armor = player.stats.armor
	motion.gloop = player.stats.gloop
	motion.down_left = player.down_left
	motion.revive_progress = player.revive_progress
	if motor.vault != null:
		motion.contact = motor.vault.edge
		motion.contact_normal = motor.vault.normal
	elif player.movement.current == MovementState.WALL_SLIDE:
		motion.contact = motor.wall.point
		motion.contact_normal = motor.wall.normal
	var is_set: Dictionary[Flag, bool] = {
		Flag.ON_FLOOR: motor.on_floor,
		Flag.CROUCHED: motor.crouch.crouched,
		Flag.ZOOMING: player.combat.is_zooming,
		Flag.BLOCKING: player.block.is_blocking,
		Flag.CASTING: player.casting.is_casting,
		Flag.ATTACKING: player.combat.current != null,
		Flag.CHANNELLING: player.combat.is_channelling(),
		Flag.DOWN: player.is_downed() and not player.is_gone,
		Flag.GONE: player.is_gone,
		Flag.FIGHTING: player.stats.is_in_combat(),
		Flag.AT_WALL: motor.vault == null and player.movement.current == MovementState.WALL_SLIDE,
		Flag.AT_LEDGE: motor.vault != null,
	}
	for flag: Flag in is_set:
		motion.flags |= flag if is_set[flag] else 0
	return motion


func pack() -> PackedByteArray:
	var out: StreamPeerBuffer = StreamPeerBuffer.new()
	out.put_u32(roundi(time * 1000.0))
	_put_point(out, position)
	for axis: int in 3:
		out.put_half(velocity[axis])
	_put_direction(out, look)
	_put_direction(out, view)
	out.put_16(_packed_angle(facing.angle()))
	out.put_u8(maxi(STATES.find(state), 0))
	out.put_u16(flags)
	_put_direction(out, floor_normal)
	out.put_u8(roundi(clampf(charge, 0.0, 1.0) * 255.0))
	for value: float in [health, armor, gloop]:
		out.put_half(value)
	if has(Flag.AT_WALL) or has(Flag.AT_LEDGE):
		_put_point(out, contact)
		_put_direction(out, contact_normal)
	if has(Flag.DOWN):
		out.put_half(down_left)
		out.put_half(revive_progress)
	return out.data_array


## Reads it back, or returns null if anything about it is off.
static func unpack(bytes: PackedByteArray) -> PlayerMotion:
	if bytes.size() < SMALLEST or bytes.size() > LARGEST:
		return null
	var from: StreamPeerBuffer = StreamPeerBuffer.new()
	from.data_array = bytes
	var motion: PlayerMotion = PlayerMotion.new()
	motion.time = from.get_u32() / 1000.0
	motion.position = _get_point(from)
	motion.velocity = Vector3(from.get_half(), from.get_half(), from.get_half())
	motion.look = _get_direction(from)
	motion.view = _get_direction(from)
	motion.facing = Vector2.from_angle(_angle_of(from.get_16()))
	var number: int = from.get_u8()
	motion.flags = from.get_u16()
	motion.floor_normal = _get_direction(from)
	motion.charge = from.get_u8() / 255.0
	motion.health = from.get_half()
	motion.armor = from.get_half()
	motion.gloop = from.get_half()
	if bytes.size() != motion._size():
		return null
	if motion.has(Flag.AT_WALL) or motion.has(Flag.AT_LEDGE):
		motion.contact = _get_point(from)
		motion.contact_normal = _get_direction(from)
	if motion.has(Flag.DOWN):
		motion.down_left = from.get_half()
		motion.revive_progress = from.get_half()
	if number >= STATES.size():
		return null
	motion.state = STATES[number]
	return motion if motion._is_sane() else null


## The moment between this and a later one. What cannot be in between stays as it is here.
func blend(later: PlayerMotion, share: float) -> PlayerMotion:
	var mixed: PlayerMotion = PlayerMotion.new()
	for property: String in ["time", "state", "flags", "health", "armor", "gloop", "contact", "contact_normal", "down_left", "revive_progress"]:
		mixed.set(property, get(property))
	mixed.position = position.lerp(later.position, share)
	mixed.velocity = velocity.lerp(later.velocity, share)
	mixed.look = _between(look, later.look, share)
	mixed.view = _between(view, later.view, share)
	mixed.floor_normal = _between(floor_normal, later.floor_normal, share)
	mixed.facing = Vector2.from_angle(lerp_angle(facing.angle(), later.facing.angle(), share))
	mixed.charge = lerpf(charge, later.charge, share)
	return mixed


## Bytes it takes with what its flags say is in it.
func _size() -> int:
	return SMALLEST + (16 if has(Flag.AT_WALL) or has(Flag.AT_LEDGE) else 0) + (4 if has(Flag.DOWN) else 0)


func _is_sane() -> bool:
	for point: Vector3 in [position, velocity, contact]:
		if not point.is_finite() or point.length() > FARTHEST:
			return false
	for value: float in [health, armor, gloop, down_left, revive_progress]:
		if not is_finite(value) or value < 0.0:
			return false
	return true


static func _between(from: Vector3, to: Vector3, share: float) -> Vector3:
	var mixed: Vector3 = from.lerp(to, share)
	return mixed.normalized() if mixed.length() > 0.01 else to


static func _put_point(out: StreamPeerBuffer, point: Vector3) -> void:
	for axis: int in 3:
		out.put_float(point[axis])


static func _get_point(from: StreamPeerBuffer) -> Vector3:
	return Vector3(from.get_float(), from.get_float(), from.get_float())


## A direction as two angles, exact to a hundredth of a degree.
static func _put_direction(out: StreamPeerBuffer, direction: Vector3) -> void:
	var way: Vector3 = direction.normalized()
	out.put_16(_packed_angle(atan2(way.x, way.z)))
	out.put_16(_packed_angle(asin(clampf(way.y, -1.0, 1.0))))


static func _get_direction(from: StreamPeerBuffer) -> Vector3:
	var yaw: float = _angle_of(from.get_16())
	var pitch: float = _angle_of(from.get_16())
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))


static func _packed_angle(angle: float) -> int:
	return roundi(wrapf(angle, -PI, PI) / PI * 32767.0)


static func _angle_of(packed: int) -> float:
	return packed / 32767.0 * PI
