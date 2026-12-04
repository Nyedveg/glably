class_name EffectRunner
extends Node
## Runs the [ItemEffect]s of everything a player wears, the buff of a complete set, and those of
## statuses. The same item worn twice counts once.

signal started(effect: ItemEffect)
signal ended(effect: ItemEffect)

@export var player: Player

## By where they come from: the id of an item, or "set " or "status " and the id of one.
var _running: Dictionary[StringName, ItemEffect] = {}


## Starts and ends effects after the equipment or statuses changed. Those that stay keep their state.
func refresh(inventory: Inventory, statuses: Statuses) -> void:
	var items: Dictionary[StringName, ItemInstance] = {}
	var wanted: Dictionary[StringName, ItemEffect] = {}
	var qualities: Dictionary[StringName, ItemQuality] = {}
	for item: ItemInstance in inventory.equipment.items():
		if item.data.effect != null and not items.has(item.data.id):
			items[item.data.id] = item
			wanted[item.data.id] = item.data.effect
			qualities[item.data.id] = item.quality
	var complete: ItemSet = inventory.complete_set()
	if complete != null and complete.buff != null:
		var key: StringName = StringName("set " + complete.id)
		wanted[key] = complete.buff
		qualities[key] = inventory.set_quality(complete)
	for entry: Statuses.Running in statuses.all():
		if entry.status.effect != null:
			var key: StringName = StringName("status " + entry.status.id)
			wanted[key] = entry.status.effect
			qualities[key] = entry.quality
	for key: StringName in _running.keys():
		if not wanted.has(key):
			var old: ItemEffect = _running[key]
			_running.erase(key)
			old.leave()
			ended.emit(old)
	for key: StringName in wanted:
		if _running.has(key):
			_running[key].item = items.get(key)
			_running[key].quality = qualities[key]
			continue
		_running[key] = wanted[key].duplicate() as ItemEffect
		_running[key].enter(player, items.get(key), qualities[key])
		started.emit(_running[key])


## Processes one tick.
func step(frame: InputFrame, delta: float) -> void:
	for effect: ItemEffect in _running.values():
		effect.step(frame, delta)


## Moves what follows the player (pets, helpers) and nothing else: for a player shown from another machine.
func follow(delta: float) -> void:
	for effect: ItemEffect in _running.values():
		effect.follow(delta)


## Stops everything, e.g. on respawn.
func reset() -> void:
	for effect: ItemEffect in _running.values():
		effect.reset()


## Returns the buffs of complete sets.
func buffs() -> Array[ItemEffect]:
	return all().filter(func(effect: ItemEffect) -> bool: return effect.item == null and not effect.display_name.is_empty())


## Returns the running effects.
func all() -> Array[ItemEffect]:
	return _running.values()


## Factor for the damage of an attack.
func damage_factor(attack: AttackData) -> float:
	var factor: float = 1.0
	for effect: ItemEffect in _running.values():
		factor *= effect.damage_factor(attack)
	return factor


## What is left of a hit after every effect took its part, see [method ItemEffect.taken].
func taken(hit: Hit, amount: float) -> float:
	for effect: ItemEffect in _running.values():
		amount = effect.taken(hit, amount)
	return amount


## The status the wearer gives instead of [param status], after every effect had its say.
func upgraded(status: StatusData) -> StatusData:
	for effect: ItemEffect in _running.values():
		status = effect.upgraded(status)
	return status


## Returns the effect that replaces punches, or null.
func summoner() -> ItemEffect:
	for effect: ItemEffect in _running.values():
		if effect.unarmed_attack() != null:
			return effect
	return null


## Lets the effects change a shot before it is made.
func shot(weapon: ItemInstance, hit: Hit) -> void:
	for effect: ItemEffect in _running.values():
		effect.shot(weapon, hit)


## Lets the effects change a critical hit of an attack before it lands.
func critical(hit: Hit) -> void:
	for effect: ItemEffect in _running.values():
		effect.critical(hit)


## Tells the effects that an attack has shot something.
func fired(attack: AttackData, weapon: ItemInstance, look: Vector3) -> void:
	for effect: ItemEffect in _running.values():
		effect.fired(attack, weapon, look)


## Factor for every push the player gets. Never below 1.
func push_factor() -> float:
	var factor: float = 1.0
	for effect: ItemEffect in _running.values():
		factor *= maxf(effect.push_factor(), 1.0)
	return factor
