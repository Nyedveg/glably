class_name BlockController
extends Node
## Blocking with a shield: damage from the front costs gloop instead of health. Damage beyond
## the gloop that is left breaks the block for a while.

signal block_changed(is_blocking: bool)
signal blocked(amount: float)
signal broken

@export var body: CharacterBody3D
@export var stats: Stats
@export var inventory: Inventory
@export var combat: CombatController
@export var movement: MovementMachine

var is_blocking: bool = false
## The button is held and blocking will start as soon as nothing else is going on.
var is_wanted: bool = false
## Seconds until blocking is possible again after a break.
var cooldown_left: float = 0.0

var _aim: Vector2 = InputFrame.DEFAULT_AIM


func _ready() -> void:
	stats.guard = self


## Processes one tick. Call before [CombatController].
func step(frame: InputFrame, delta: float) -> void:
	_aim = frame.aim
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	# A primed attack takes the right button for aiming.
	is_wanted = frame.is_held(InputActions.ATTACK_ALT) and find_shield() != null and cooldown_left <= 0.0 and combat.primed == null and not stats.silenced
	_set_blocking(is_wanted and combat.current == null and movement.current != MovementState.VAULT)


## Returns the equipped shield, or null.
func find_shield() -> WeaponData:
	var item: ItemInstance = find_shield_item()
	return item.data as WeaponData if item != null else null


## Returns the equipped shield with its quality, or null.
func find_shield_item() -> ItemInstance:
	for slot: Equipment.Slot in [Equipment.Slot.WEAPON_LEFT, Equipment.Slot.WEAPON_RIGHT]:
		var weapon: WeaponData = inventory.equipment.get_weapon(slot)
		if weapon != null and weapon.style == WeaponData.Style.SHIELD:
			return inventory.equipment.get_item(slot)
	return null


## Returns the damage that gets through.
func absorb(amount: float, source: Vector3) -> float:
	var shield: WeaponData = find_shield()
	if not is_blocking or shield == null or not _is_covered(source, shield.block_arc):
		return amount
	if stats.spend_gloop(amount):
		blocked.emit(amount)
		return 0.0
	var left: float = stats.gloop
	var rest: float = amount - left if stats.spend_gloop(left) else amount
	cooldown_left = shield.break_cooldown
	_set_blocking(false)
	broken.emit()
	return rest


## Stops blocking and ends the cooldown, e.g. on respawn.
func reset() -> void:
	cooldown_left = 0.0
	is_wanted = false
	_set_blocking(false)


func _is_covered(source: Vector3, arc: float) -> bool:
	if source == Stats.NO_SOURCE:
		return false
	var to_source: Vector3 = source - body.global_position
	var direction: Vector2 = Vector2(to_source.x, to_source.z)
	if direction.length() < 0.01:
		return false
	return absf(_aim.angle_to(direction)) <= deg_to_rad(arc * 0.5)


func _set_blocking(value: bool) -> void:
	stats.gloop_regen_paused = value
	if value != is_blocking:
		is_blocking = value
		if is_blocking:
			# The press must not become a special attack if the shield is taken off.
			combat.input_buffer.consume_press(InputActions.ATTACK_ALT, combat.buffer_time)
		block_changed.emit(is_blocking)
