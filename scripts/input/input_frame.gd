class_name InputFrame
extends RefCounted
## Everything the simulation needs to know about player intent for one physics tick.
##
## The simulation consumes frames and never polls [Input]. A frame can come from a local
## player, a test script or (later) the network.

const DEFAULT_AIM: Vector2 = Vector2(0.0, -1.0)
const DEFAULT_LOOK: Vector3 = Vector3(0.0, 0.0, -1.0)

var tick: int = 0
## Desired direction on the world XZ plane (x = world X, y = world Z), length 0..1.
## Camera yaw is already applied, so the simulation does not know about the camera.
var move: Vector2 = Vector2.ZERO
## View direction on the world XZ plane, length 1. This is also the facing.
var aim: Vector2 = DEFAULT_AIM
## Where shots go: direction from the muzzle to the point under the crosshair, length 1.
var look: Vector3 = DEFAULT_LOOK
## Where the view looks, length 1: the camera's forward, tilted like the camera. Cones that come out
## of the hand (tomes) follow it, so a wall or an enemy close by does not turn them up as it turns
## [member look].
var view: Vector3 = DEFAULT_LOOK
## Bitmask of buttons that are down during this tick. See [InputActions].
var held: int = 0
## Bitmask of buttons that went down this tick. Kept apart from [member held] so a tap
## that starts and ends inside one tick is not lost.
var pressed: int = 0
## Set by [CastController] on the frames it passes to movement. Derived, so never sent.
var is_casting: bool = false


## Returns true while the action is down.
func is_held(action: StringName) -> bool:
	return held & InputActions.mask_of(action) != 0


## Returns true only on the tick the action went down.
func is_pressed(action: StringName) -> bool:
	return pressed & InputActions.mask_of(action) != 0


## Marks a button for this tick. Convenience for input sources.
func set_button(action: StringName, is_down: bool, just_pressed: bool) -> void:
	var mask: int = InputActions.mask_of(action)
	if is_down:
		held |= mask
	if just_pressed:
		pressed |= mask


## Converts a view-relative direction (x = right, y = back) to the world XZ plane.
func view_to_world(direction: Vector2) -> Vector2:
	return direction.rotated(DEFAULT_AIM.angle_to(aim))


## Returns a plain dictionary, suitable for sending over the network.
func to_dict() -> Dictionary:
	return {"tick": tick, "move": move, "aim": aim, "look": look, "view": view, "held": held, "pressed": pressed}


## Builds a frame from [method to_dict] data. Input is untrusted, so missing or malformed
## fields fall back to neutral, the move vector is clamped, aim, look and view are normalised.
static func from_dict(data: Dictionary) -> InputFrame:
	var frame: InputFrame = InputFrame.new()
	frame.tick = _int_or_zero(data.get("tick"))
	frame.held = _int_or_zero(data.get("held"))
	frame.pressed = _int_or_zero(data.get("pressed"))
	frame.move = _vector_or(data.get("move"), Vector2.ZERO).limit_length(1.0)
	var raw_aim: Vector2 = _vector_or(data.get("aim"), DEFAULT_AIM)
	frame.aim = DEFAULT_AIM if raw_aim.is_zero_approx() else raw_aim.normalized()
	frame.look = _direction_or(data.get("look"), DEFAULT_LOOK)
	frame.view = _direction_or(data.get("view"), DEFAULT_LOOK)
	return frame


## A finite direction of length 1, or [param fallback].
static func _direction_or(value: Variant, fallback: Vector3) -> Vector3:
	if value is Vector3:
		var vector: Vector3 = value
		if vector.is_finite() and not vector.is_zero_approx():
			return vector.normalized()
	return fallback


static func _int_or_zero(value: Variant) -> int:
	if value is int:
		var number: int = value
		return number
	return 0


static func _vector_or(value: Variant, fallback: Vector2) -> Vector2:
	if value is Vector2:
		var vector: Vector2 = value
		if vector.is_finite():
			return vector
	return fallback
