class_name Statuses
extends Node
## The buffs and debuffs of one actor. Put it next to its [Stats]. Players add the bonuses themselves,
## see [method Player.refresh_stats].

signal started(status: StatusData)
signal ended(status: StatusData)
## Its stacks changed while it went on.
signal restacked(status: StatusData)

## Seconds between two portions of damage over time.
const DAMAGE_INTERVAL: float = 0.5


## One running status.
class Running extends RefCounted:
	var status: StatusData
	var time_left: float = 0.0
	## Who caused it, and factor for its damage. May be freed by now.
	var attacker: Node3D
	var power: float = 1.0
	var quality: ItemQuality
	var until_damage: float = DAMAGE_INTERVAL
	## Its whole time, for showing how much is left.
	var duration: float = 0.0
	## See [member StatusData.max_stacks].
	var stacks: int = 1


@export var stats: Stats

## By id.
var _running: Dictionary[StringName, Running] = {}


func _ready() -> void:
	stats.died.connect(clear)


func _physics_process(delta: float) -> void:
	if _running.is_empty():
		return
	if stats.mirrored:
		for entry: Running in all():
			entry.time_left = maxf(entry.time_left - delta, 0.0)
		return
	for id: StringName in _running.keys():
		# Damage may end everything.
		if _running.has(id):
			_advance(_running[id], delta)


## Starts a status or starts its time anew. [param attacker] and [param quality] may be null.
## [param duration_scale] makes it last longer, e.g. for a larger jelly, and so does the attacker's
## [member StatBonuses.status_duration]; the carrier's [member StatBonuses.status_resistance] makes harmful
## ones shorter. A player's effects may give a stronger status instead (see [method ItemEffect.upgraded]).
func apply(status: StatusData, attacker: Node3D = null, power: float = 1.0, quality: ItemQuality = null, duration_scale: float = 1.0) -> void:
	if stats.is_dead():
		return
	if stats.mirrored:
		WorldLink.send_status(stats, status, attacker, power, quality, duration_scale)
		return
	if is_instance_valid(attacker) and attacker is Player:
		status = (attacker as Player).effects.upgraded(status)
	var is_new: bool = not _running.has(status.id)
	var entry: Running = Running.new() if is_new else _running[status.id]
	entry.status = status
	if not is_new and entry.stacks < status.max_stacks:
		entry.stacks += 1
		_restack(status)
	var giver: Stats = Stats.find_in(attacker) if is_instance_valid(attacker) else null
	entry.duration = status.duration * duration_scale * (1.0 + (giver.bonus(&"status_duration") if giver != null else 0.0))
	if not status.is_good and not status.is_rest:
		entry.duration /= 1.0 + maxf(stats.bonus(&"status_resistance"), 0.0)
	entry.time_left = entry.duration
	entry.attacker = attacker
	entry.power = power
	entry.quality = quality if quality != null else ItemQuality.lowest()
	_running[status.id] = entry
	if is_new:
		_update_bonuses()
		started.emit(status)


## The same for a status several may give at once, whose strength grows with the tier it comes from, like an
## aura's: the best one counts. [param status] is already as [param quality] makes it.
func apply_best(status: StatusData, attacker: Node3D, quality: ItemQuality) -> void:
	for entry: Running in all():
		if not stats.mirrored and entry.status.id == status.id and entry.quality != quality:
			if entry.quality.rank > quality.rank:
				return
			remove(status.id)
	apply(status, attacker, 1.0, quality)


## Carries exactly these, without running them: for someone shown from another machine.
func show_all(entries: Array[Running]) -> void:
	var told: Dictionary[StringName, Running] = {}
	for entry: Running in entries:
		told[entry.status.id] = entry
	for id: StringName in _running.keys():
		if not told.has(id):
			remove(id)
	for id: StringName in told:
		var old: Running = _running.get(id)
		_running[id] = told[id]
		if old == null:
			_update_bonuses()
			started.emit(told[id].status)
		elif old.stacks != told[id].stacks:
			_restack(told[id].status)


## Gives exactly [param count] stacks of a status of its own, anew, or ends it with 0.
func set_stacks(status: StatusData, count: int) -> void:
	if count <= 0:
		remove(status.id)
		return
	if not _running.has(status.id):
		apply(status, get_parent() as Node3D)
	if not _running.has(status.id):
		return
	var entry: Running = _running[status.id]
	entry.time_left = entry.duration
	if entry.stacks != count:
		entry.stacks = count
		_restack(status)


## Takes away stacks of a status, and ends it with the last one.
func use_up(id: StringName, count: int = 1) -> void:
	if not _running.has(id):
		return
	if stats.mirrored:
		# There too; here at once, so that they are not counted twice.
		WorldLink.ask(get_parent(), &"use_up", [String(id), count])
	var entry: Running = _running[id]
	entry.stacks -= count
	if entry.stacks <= 0:
		remove(id)
	else:
		_restack(entry.status)


## Returns the stacks of a status that [param by] gave, 0 for none.
func stacks_of(id: StringName, by: Node3D) -> int:
	return _running[id].stacks if _running.has(id) and is_instance_valid(_running[id].attacker) and _running[id].attacker == by else 0


## Ends a status early.
func remove(id: StringName) -> void:
	if _running.has(id):
		var status: StatusData = _running[id].status
		_running.erase(id)
		_update_bonuses()
		ended.emit(status)


## Ends all of them, e.g. on death.
func clear() -> void:
	for id: StringName in _running.keys():
		remove(id)


func has(id: StringName) -> bool:
	return _running.has(id)


## Returns the running ones.
func all() -> Array[Running]:
	return _running.values()


## Returns everything they add together.
func bonuses() -> StatBonuses:
	var total: StatBonuses = StatBonuses.new()
	for entry: Running in _running.values():
		if entry.status.bonuses != null:
			total.add(entry.status.bonuses if entry.stacks == 1 else entry.status.bonuses.scaled(entry.stacks, entry.stacks))
	return total


## Returns true while enemies cannot see the actor.
func is_invisible() -> bool:
	return all().any(func(entry: Running) -> bool: return entry.status.is_invisible)


## Returns whoever taunted this, or null.
func taunter() -> Node3D:
	for entry: Running in all():
		var by: Node3D = entry.attacker if is_instance_valid(entry.attacker) else null
		if entry.status.is_taunt and by != null and not Stats.find_in(by).is_dead():
			return by
	return null


## Returns true while no gloop can be spent.
func is_silenced() -> bool:
	return all().any(func(entry: Running) -> bool: return entry.status.is_silence)


## Returns true while it can neither move nor attack. Being thrown still works.
func is_stunned() -> bool:
	return all().any(func(entry: Running) -> bool: return entry.status.is_stun)


## Returns the lowest fall scale of all of them.
func fall_scale() -> float:
	var lowest: float = 1.0
	for entry: Running in all():
		lowest = minf(lowest, entry.status.fall_scale)
	return lowest


## Called when an attack starts: ends hiding. Returns true if the attack is a critical hit for sure.
func note_attack() -> bool:
	var is_critical: bool = false
	for entry: Running in all():
		is_critical = is_critical or entry.status.sure_critical
		if entry.status.is_invisible or entry.status.sure_critical:
			remove(entry.status.id)
	return is_critical


## Returns the Statuses that are a direct child of [param node], or null.
static func find_in(node: Node) -> Statuses:
	var usual: Statuses = node.get_node_or_null(^"Statuses") as Statuses
	if usual != null:
		return usual
	for child: Node in node.get_children():
		if child is Statuses:
			return child as Statuses
	return null


func _advance(entry: Running, delta: float) -> void:
	entry.time_left -= delta
	if entry.status.healing > 0.0:
		stats.heal(entry.status.healing * entry.power * delta)
	if entry.status.damage > 0.0:
		entry.until_damage -= delta
		if entry.until_damage <= 0.0:
			entry.until_damage += DAMAGE_INTERVAL
			var by: Node3D = entry.attacker if is_instance_valid(entry.attacker) else null
			var per_second: float = maxf(entry.status.damage * entry.power, entry.status.health_share * stats.health)
			var portion: Hit = Hit.make(per_second * DAMAGE_INTERVAL, entry.status.damage_type, Stats.NO_SOURCE, by)
			portion.over_time = true
			if entry.status.spread_radius > 0.0:
				_spread(entry, by)
			stats.take_hit(portion)
	if entry.time_left <= 0.0:
		remove(entry.status.id)


## Gives a spreading status to the carrier's living allies in reach and in sight, anew.
func _spread(entry: Running, by: Node3D) -> void:
	var carrier: Node3D = get_parent() as Node3D
	var center: Vector3 = HitQuery.center_of(carrier)
	var exclude: Array[RID] = []
	if carrier is CollisionObject3D:
		exclude.append((carrier as CollisionObject3D).get_rid())
	for body: Node3D in HitQuery.find(carrier.get_world_3d(), center, entry.status.spread_radius, center, exclude):
		var other_stats: Stats = Stats.find_in(body)
		var other: Statuses = Statuses.find_in(body)
		if other != null and not other_stats.is_dead() and other_stats.is_ally(stats.team) and not body is Breakable:
			other.apply(entry.status, by, entry.power, entry.quality)


func _restack(status: StatusData) -> void:
	_update_bonuses()
	restacked.emit(status)


## Also tells the [Stats] whether they are silenced.
func _update_bonuses() -> void:
	stats.silenced = is_silenced()
	if not get_parent() is Player:
		var total: StatBonuses = bonuses()
		if stats.innate != null:
			total.add(stats.innate)
		stats.set_bonuses(total)
