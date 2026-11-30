class_name Stats
extends Node
## Health, armor and gloop (mana) for any actor. Emits signals; knows nothing about UI or items.

signal health_changed(current: float, maximum: float)
signal armor_changed(current: float, maximum: float)
signal gloop_changed(current: float, maximum: float)
## Emitted after damage was taken, with the damage of the hit after resistances and the guard, as armor
## and health took it, but not cut to what health was left: a killing blow tells its whole damage.
signal damaged(amount: float, type: DamageType.Kind, is_critical: bool)
## A hit from somewhere landed, right after [signal damaged]: where it came from, for looks.
signal struck(source: Vector3, type: DamageType.Kind, is_critical: bool)
## The last armor was lost.
signal armor_broken
signal dodged
signal died

## Damage that comes from nowhere in particular, e.g. from the ground. Cannot be blocked.
const NO_SOURCE: Vector3 = Vector3.INF

## Members of the same team do not hurt each other. Empty for none.
@export var team: StringName = &""
## Before bonuses.
@export_range(1.0, 1000.0, 1.0) var max_health: float = 100.0
## Before bonuses.
@export_range(0.0, 1000.0, 1.0) var max_gloop: float = 100.0
## Health gained per second, before bonuses. A flat rate for now.
@export_range(0.0, 100.0, 0.1) var health_regen: float = 1.0
## Gloop gained per second, before bonuses. A flat rate for now.
@export_range(0.0, 100.0, 0.1) var gloop_regen: float = 4.0
## Share of the maximum armor gained per second outside of combat.
@export_range(0.0, 2.0, 0.01) var armor_regen_share: float = 0.15
## Seconds without taking or dealing a hit until combat is over.
@export_range(0.0, 60.0, 0.5) var combat_time: float = 5.0
## Chance of a critical hit, before bonuses.
@export_range(0.0, 1.0, 0.01) var critical_chance: float = 0.05
## Damage of a critical hit relative to a normal one, before bonuses.
@export_range(1.0, 5.0, 0.05) var critical_damage: float = 1.5
## Seed for dodges. Same seed and same hits give the same rolls on every machine.
@export var random_seed: int = 1

@export_group("Limits")
## Damage reduction, dodge and the resistances have no hard limit: each gives less the more there is
## of it (see [method soft]). These are the totals of bonuses that give 50%. 0 for no curve.
@export_range(0.0, 10.0, 0.01) var damage_reduction_half: float = 1.0
@export_range(0.0, 10.0, 0.01) var dodge_half: float = 1.0
@export_range(0.0, 10.0, 0.01) var physical_resistance_half: float = 1.0
@export_range(0.0, 10.0, 0.01) var magic_resistance_half: float = 1.0
## Share of a hit that flat reduction always leaves.
@export_range(0.0, 1.0, 0.01) var min_hit_share: float = 0.2

var health: float = 0.0
## Takes damage before health does. One point takes [method total_armor_strength] damage.
var armor: float = 0.0
var gloop: float = 0.0
## Seconds until combat is over.
var combat_left: float = 0.0
## May take damage on itself before health is lost.
var guard: BlockController
## Set while blocking.
var gloop_regen_paused: bool = false

var _bonuses: StatBonuses = StatBonuses.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_attacker: Node3D


func _ready() -> void:
	_random.seed = random_seed
	reset()


func _physics_process(delta: float) -> void:
	if is_dead():
		return
	heal(health_regen_rate() * delta)
	combat_left = maxf(combat_left - delta, 0.0)
	if not is_in_combat():
		_set_armor(armor + armor_regen_rate() * delta)
	if not gloop_regen_paused:
		add_gloop(gloop_regen_rate() * delta)


## Health gained per second.
func health_regen_rate() -> float:
	return maxf(health_regen + _bonuses.health_regen, 0.0)


## Armor gained per second outside of combat.
func armor_regen_rate() -> float:
	return total_max_armor() * armor_regen_share


## Gloop gained per second.
func gloop_regen_rate() -> float:
	return maxf(gloop_regen + _bonuses.gloop_regen, 0.0)


## Returns the chance of a critical hit including bonuses.
func total_critical_chance() -> float:
	return clampf(critical_chance + _bonuses.critical_chance, 0.0, 1.0)


## Returns the damage of a critical hit relative to a normal one, including bonuses.
func total_critical_damage() -> float:
	return maxf(critical_damage + _bonuses.critical_damage, 1.0)


## Returns a share with diminishing returns: [code]raw / (raw + half)[/code]. Never reaches 1, and
## [param half] of it gives 0.5. A half of 0 gives the raw share as it is, at most 1.
static func soft(raw: float, half: float) -> float:
	if raw <= 0.0:
		return 0.0
	return raw / (raw + half) if half > 0.0 else minf(raw, 1.0)


## Returns the share of damage that is ignored.
func total_damage_reduction() -> float:
	return soft(_bonuses.damage_reduction, damage_reduction_half)


## Returns the damage taken off every hit.
func total_flat_reduction() -> float:
	return maxf(_bonuses.flat_reduction, 0.0)


## Returns the share of physical damage that is ignored.
func total_physical_resistance() -> float:
	return soft(_bonuses.physical_resistance, physical_resistance_half)


## Returns the share of magic damage that is ignored.
func total_magic_resistance() -> float:
	return soft(_bonuses.magic_resistance, magic_resistance_half)


## Returns the chance to dodge a hit.
func total_dodge_chance() -> float:
	return soft(_bonuses.dodge_chance, dodge_half)


## Returns how fast attacks are, relative to normal.
func total_attack_speed() -> float:
	return maxf(1.0 + _bonuses.attack_speed, 0.1)


## Returns the walking speed relative to normal.
func total_move_speed() -> float:
	return maxf(1.0 + _bonuses.move_speed, 0.0)


## Returns the height of jumps and wall jumps relative to normal.
func total_jump_height() -> float:
	return maxf(1.0 + _bonuses.jump_height, 0.0)


## Returns the share of the cost of wall jumps that is paid.
func total_wall_jump_price() -> float:
	return clampf(1.0 - _bonuses.wall_jump_discount, 0.0, 1.0)


## Returns the strength of the class action relative to normal.
func total_action_strength() -> float:
	return maxf(1.0 + _bonuses.action_strength, 0.0)


## Returns the size of the body and the reach of melee attacks relative to normal. The collider
## never changes.
func total_size() -> float:
	return maxf(1.0 + _bonuses.size, 0.1)


## Returns the factor for all damage dealt.
func total_damage_dealt() -> float:
	return maxf(1.0 + _bonuses.damage_dealt, 0.0)


## Returns the factor for physical damage dealt.
func total_physical_damage() -> float:
	return maxf(1.0 + _bonuses.physical_damage, 0.0)


## Returns the factor for magic damage dealt.
func total_magic_damage() -> float:
	return maxf(1.0 + _bonuses.magic_damage, 0.0)


## Returns the factor for damage of a type dealt: all damage, and physical or magic damage.
func dealt_factor(type: DamageType.Kind) -> float:
	var factor: float = total_damage_dealt()
	if type == DamageType.Kind.PHYSICAL:
		factor *= total_physical_damage()
	elif DamageType.is_magic(type):
		factor *= total_magic_damage()
	return factor


## Returns the factor for all damage taken.
func total_damage_taken() -> float:
	return maxf(1.0 + _bonuses.damage_taken, 0.0)


## Returns how much more drops from things killed, 0.5 is half as much again.
func total_drop_amount() -> float:
	return maxf(_bonuses.drop_amount, 0.0)


## Returns how much better the drops are. See [member ItemQuality.luck_factor].
func total_drop_quality() -> float:
	return maxf(_bonuses.drop_quality, 0.0)


## Returns the damage added to attacks without a weapon.
func total_unarmed_damage() -> float:
	return _bonuses.unarmed_damage


## Returns the maximum health including bonuses.
func total_max_health() -> float:
	return maxf(max_health + _bonuses.max_health, 1.0)


## Returns the maximum armor. All of it comes from bonuses.
func total_max_armor() -> float:
	return maxf(_bonuses.max_armor, 0.0)


## Returns the damage one point of armor takes.
func total_armor_strength() -> float:
	return maxf(1.0 + _bonuses.armor_strength, 0.1)


## Returns the maximum gloop including bonuses.
func total_max_gloop() -> float:
	return maxf(max_gloop + _bonuses.max_gloop, 0.0)


## Replaces all bonuses. Current values stay, but never exceed the new maximum.
func set_bonuses(bonuses: StatBonuses) -> void:
	_bonuses = bonuses
	health = minf(health, total_max_health())
	armor = minf(armor, total_max_armor())
	gloop = minf(gloop, total_max_gloop())
	health_changed.emit(health, total_max_health())
	armor_changed.emit(armor, total_max_armor())
	gloop_changed.emit(gloop, total_max_gloop())


## Returns true until [member combat_time] has passed without taking or dealing a hit.
func is_in_combat() -> bool:
	return combat_left > 0.0


## Starts the time until combat is over anew.
func enter_combat() -> void:
	combat_left = combat_time


## Returns true once health has run out and until [method reset].
func is_dead() -> bool:
	return health <= 0.0


## Takes a hit that nobody in particular caused. See [method take_hit].
func take_damage(amount: float, source: Vector3 = NO_SOURCE, type: DamageType.Kind = DamageType.Kind.PHYSICAL, is_critical: bool = false) -> void:
	take_hit(Hit.make(amount, type, source, null, is_critical))


## Removes armor and health, unless the hit comes from the own team or is dodged. Resistances come
## first, then whatever the guard blocks, then armor. Never has anything to do with knockback: a
## dodged hit still pushes. Emits [signal died] once when health reaches zero.
func take_hit(hit: Hit) -> void:
	if hit.amount <= 0.0 or is_dead() or is_ally(hit.team):
		return
	_start_fight(hit)
	if _dodges(hit):
		dodged.emit()
		return
	var remaining: float = _after_resistances(hit)
	if guard != null:
		remaining = guard.absorb(remaining, hit.source)
	if remaining <= 0.0:
		return
	if is_instance_valid(hit.attacker):
		_last_attacker = hit.attacker
	var absorbed: float = _absorb_with_armor(remaining)
	var before: float = health
	_set_health(health - (remaining - absorbed))
	var records: Records = Records.find_in(hit.attacker) if is_instance_valid(hit.attacker) else null
	if records != null:
		records.dealt(absorbed + before - health)
	damaged.emit(remaining, hit.type, hit.is_critical)
	if hit.source != NO_SOURCE:
		struck.emit(hit.source, hit.type, hit.is_critical)
	if is_dead():
		if records != null:
			records.killed(get_parent())
		died.emit()
	elif hit.status != null:
		var statuses: Statuses = Statuses.find_in(get_parent())
		if statuses != null:
			statuses.apply(hit.status, get_last_attacker(), hit.status_power)
	if hit.chain_count > 0:
		hit.chain_from(get_parent())


## Returns true if a team is the own one.
func is_ally(other_team: StringName) -> bool:
	return not team.is_empty() and team == other_team


## Returns who hurt this last, or null. Forgotten by [method reset].
func get_last_attacker() -> Node3D:
	return _last_attacker if is_instance_valid(_last_attacker) else null


## Restores health. Does not revive; use [method reset] for that.
func heal(amount: float) -> void:
	if amount > 0.0 and not is_dead():
		_set_health(health + amount)


## Spends gloop if there is enough. Returns false and changes nothing otherwise.
func spend_gloop(amount: float) -> bool:
	if amount < 0.0 or gloop < amount:
		return false
	_set_gloop(gloop - amount)
	return true


## Adds gloop, up to the maximum.
func add_gloop(amount: float) -> void:
	if amount > 0.0:
		_set_gloop(gloop + amount)


## Refills everything and ends combat.
func reset() -> void:
	_last_attacker = null
	combat_left = 0.0
	_set_health(total_max_health())
	_set_armor(total_max_armor())
	_set_gloop(total_max_gloop())


## Back from being down with a share of the maximum health and no armor.
func revive(share: float) -> void:
	_last_attacker = null
	combat_left = 0.0
	_set_health(total_max_health() * share)
	_set_armor(0.0)


## Returns the Stats component that is a direct child of [param node], or null.
static func find_in(node: Node) -> Stats:
	for child: Node in node.get_children():
		if child is Stats:
			return child as Stats
	return null


## Damage that comes from the ground or a fall, or over time, cannot be dodged.
func _dodges(hit: Hit) -> bool:
	var chance: float = total_dodge_chance()
	return chance > 0.0 and DamageType.is_hit(hit.type) and not hit.over_time and _random.randf() < chance


## Both sides are in combat, whatever becomes of the hit.
func _start_fight(hit: Hit) -> void:
	enter_combat()
	var attacker: Stats = find_in(hit.attacker) if is_instance_valid(hit.attacker) else null
	if attacker != null:
		attacker.enter_combat()


## Returns the damage that armor takes.
func _absorb_with_armor(damage: float) -> float:
	var strength: float = total_armor_strength()
	var absorbed: float = minf(damage, armor * strength)
	if absorbed <= 0.0:
		return 0.0
	_set_armor(0.0 if absorbed < damage else armor - absorbed / strength)
	if armor <= 0.0:
		armor_broken.emit()
	return absorbed


func _after_resistances(hit: Hit) -> float:
	var remaining: float = hit.amount * (1.0 - total_damage_reduction())
	if DamageType.is_magic(hit.type):
		remaining *= 1.0 - total_magic_resistance()
	elif hit.type == DamageType.Kind.PHYSICAL:
		remaining *= 1.0 - total_physical_resistance()
	if DamageType.is_hit(hit.type) and not hit.over_time:
		remaining = maxf(remaining - total_flat_reduction(), remaining * min_hit_share)
	return remaining * total_damage_taken()


func _set_health(value: float) -> void:
	var clamped: float = clampf(value, 0.0, total_max_health())
	if clamped != health:
		health = clamped
		health_changed.emit(health, total_max_health())


func _set_armor(value: float) -> void:
	var clamped: float = clampf(value, 0.0, total_max_armor())
	if clamped != armor:
		armor = clamped
		armor_changed.emit(armor, total_max_armor())


func _set_gloop(value: float) -> void:
	var clamped: float = clampf(value, 0.0, total_max_gloop())
	if clamped != gloop:
		gloop = clamped
		gloop_changed.emit(gloop, total_max_gloop())
