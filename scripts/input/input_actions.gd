class_name InputActions
extends RefCounted
## The one place that lists gameplay actions.
##
## Buttons are packed into bitmasks inside [InputFrame]. The index in [constant BUTTONS]
## is the bit index, so it is part of the (future) network protocol: only ever append.

const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const MOVE_UP: StringName = &"move_up"
const MOVE_DOWN: StringName = &"move_down"
const JUMP: StringName = &"jump"
const CROUCH: StringName = &"crouch"
## Held to enter casting mode. See [CastController].
const CAST: StringName = &"cast"
## Uses the main weapon.
const ATTACK: StringName = &"attack"
## Special attack of a melee weapon, zoom with anything else.
const ATTACK_ALT: StringName = &"attack_alt"
## Picks up the item in reach, or pokes the player in reach.
const INTERACT: StringName = &"interact"
## Asks the player in reach to trade.
const TRADE: StringName = &"trade"
## Puts on the item in reach.
const EQUIP: StringName = &"equip"
## Use what is in a hotbar slot.
const USE: Array[StringName] = [&"use_1", &"use_2", &"use_3", &"use_4", &"use_5", &"use_6", &"use_7", &"use_8", &"use_9"]

## Pseudo action used by [InputBuffer] to log movement direction changes.
const DIRECTION: StringName = &"direction"

const BUTTONS: Array[StringName] = [
	JUMP, CROUCH, CAST, MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN, ATTACK, ATTACK_ALT, INTERACT, TRADE, EQUIP,
	&"use_1", &"use_2", &"use_3", &"use_4", &"use_5", &"use_6", &"use_7", &"use_8", &"use_9",
]

## Buttons that become part of a spell sequence in casting mode.
const TOKENS: Array[StringName] = [
	JUMP, CROUCH, MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN, ATTACK, ATTACK_ALT,
]

## Movement keys as view-relative directions (x = right, y = back).
const DIRECTION_OF: Dictionary[StringName, Vector2] = {
	MOVE_LEFT: Vector2.LEFT,
	MOVE_RIGHT: Vector2.RIGHT,
	MOVE_UP: Vector2.UP,
	MOVE_DOWN: Vector2.DOWN,
}


## Returns the bitmask of a button action, or 0 if it is not a known button.
static func mask_of(action: StringName) -> int:
	var index: int = BUTTONS.find(action)
	return 0 if index < 0 else 1 << index
