class_name LocalInputSource
extends InputSource
## Reads keyboard, mouse and gamepad. The only gameplay script allowed to touch [Input].

## Buttons that do nothing while a menu is open or the mouse is free.
const BLOCKABLE: Array[StringName] = [
	InputActions.CAST, InputActions.ATTACK, InputActions.ATTACK_ALT, InputActions.INTERACT, InputActions.TRADE, InputActions.EQUIP,
	InputActions.USE[0], InputActions.USE[1], InputActions.USE[2], InputActions.USE[3], InputActions.USE[4],
	InputActions.USE[5], InputActions.USE[6], InputActions.USE[7], InputActions.USE[8],
]

## Off while nothing may be controlled, e.g. during class selection.
var input_enabled: bool = true
## Off while a menu is open. Moving and jumping still work.
var actions_enabled: bool = true
## The keys are the chat's, see [ChatBox].
var is_typing: bool = false

var _was_blocked: bool = false
## Blocked buttons stay blocked until they are let go.
var _suppressed: int = 0


## Returns true if no menu, line of chat or scene is in the way of whoever plays this. Also for players without
## devices.
static func is_free(player: Player) -> bool:
	var source: LocalInputSource = player.input_source as LocalInputSource
	return source == null or (source.input_enabled and source.actions_enabled and not source.is_typing)


func sample(tick: int) -> InputFrame:
	var frame: InputFrame = super(tick)
	frame.aim = _view_direction()
	frame.look = _look_direction(frame.aim)
	frame.view = _view_forward()
	if not input_enabled or is_typing:
		_was_blocked = true
		return frame
	var stick: Vector2 = Input.get_vector(
		InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_UP, InputActions.MOVE_DOWN)
	frame.move = frame.view_to_world(stick).limit_length(1.0)
	var is_blocked: bool = not actions_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	for action: StringName in InputActions.BUTTONS:
		var is_down: bool = Input.is_action_pressed(action)
		var just_pressed: bool = Input.is_action_just_pressed(action)
		if action in BLOCKABLE and _is_suppressed(action, is_down or just_pressed, is_blocked or _was_blocked):
			continue
		frame.set_button(action, is_down, just_pressed)
	_was_blocked = is_blocked
	return frame


## The click that grabs the mouse or closes a menu must not become an attack.
func _is_suppressed(action: StringName, is_down: bool, is_blocked: bool) -> bool:
	var mask: int = InputActions.mask_of(action)
	if not is_down:
		_suppressed &= ~mask
	elif is_blocked:
		_suppressed |= mask
	return _suppressed & mask != 0


func _view_direction() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return InputFrame.DEFAULT_AIM
	# The camera's yaw, not its picture, which the inventory may turn around the character.
	var follow: FollowCamera = camera as FollowCamera
	var yaw: float = deg_to_rad(follow.yaw) if follow != null else camera.global_basis.get_euler().y
	return Vector2(-sin(yaw), -cos(yaw))


## The camera's forward from its yaw and pitch, not its picture, which the inventory may turn.
func _view_forward() -> Vector3:
	var follow: FollowCamera = get_viewport().get_camera_3d() as FollowCamera
	if follow == null:
		return InputFrame.DEFAULT_LOOK
	return Basis.from_euler(Vector3(deg_to_rad(-follow.pitch), deg_to_rad(follow.yaw), 0.0)) * Vector3.FORWARD


## Direction from the muzzle to whatever is under the crosshair.
func _look_direction(aim: Vector2) -> Vector3:
	var camera: FollowCamera = get_viewport().get_camera_3d() as FollowCamera
	var player: Player = get_parent() as Player
	if camera == null or player == null:
		return Vector3(aim.x, 0.0, aim.y)
	var muzzle: Vector3 = player.combat.muzzle_at(player.global_position, aim)
	return camera.direction_to_crosshair(muzzle, player.get_rid())
