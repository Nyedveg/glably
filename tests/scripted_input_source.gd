class_name ScriptedInputSource
extends InputSource
## Test input. Set the fields; presses are derived from changes between ticks.

var move: Vector2 = Vector2.ZERO
var aim: Vector2 = InputFrame.DEFAULT_AIM
var look: Vector3 = InputFrame.DEFAULT_LOOK
var view: Vector3 = InputFrame.DEFAULT_LOOK
var jump: bool = false
var crouch: bool = false
var cast: bool = false
var attack: bool = false
var attack_alt: bool = false
var interact: bool = false
var trade: bool = false
var equip: bool = false
## Numbers of the consumable slots that are pressed, from 0.
var use: Array[int] = []
## Movement keys that are down, for casting and dashing. Independent of [member move].
var keys: Array[StringName] = []

var _previous: Dictionary[StringName, bool] = {}


func sample(tick: int) -> InputFrame:
	var frame: InputFrame = super(tick)
	frame.move = move
	frame.aim = aim
	frame.look = look
	frame.view = view
	_set_button(frame, InputActions.JUMP, jump)
	_set_button(frame, InputActions.CROUCH, crouch)
	_set_button(frame, InputActions.CAST, cast)
	_set_button(frame, InputActions.ATTACK, attack)
	_set_button(frame, InputActions.ATTACK_ALT, attack_alt)
	_set_button(frame, InputActions.INTERACT, interact)
	_set_button(frame, InputActions.TRADE, trade)
	_set_button(frame, InputActions.EQUIP, equip)
	for i: int in InputActions.USE.size():
		_set_button(frame, InputActions.USE[i], i in use)
	for action: StringName in InputActions.DIRECTION_OF:
		_set_button(frame, action, action in keys)
	return frame


## Lets go of everything.
func release_all() -> void:
	move = Vector2.ZERO
	aim = InputFrame.DEFAULT_AIM
	look = InputFrame.DEFAULT_LOOK
	view = InputFrame.DEFAULT_LOOK
	jump = false
	crouch = false
	cast = false
	attack = false
	attack_alt = false
	interact = false
	trade = false
	equip = false
	use = []
	keys = []


func _set_button(frame: InputFrame, action: StringName, is_down: bool) -> void:
	frame.set_button(action, is_down, is_down and not _previous.get(action, false))
	_previous[action] = is_down
