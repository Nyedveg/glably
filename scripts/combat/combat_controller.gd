class_name CombatController
extends Node
## Attacks, special attacks and zoom of one character.
##
## Runs in the tick, from the frame [CastController] lets through. Hits are tested at the
## simulated position; hands and weapons are only looks.

signal attack_started(hand: Hand, attack: AttackData)
## The windup is over: a melee attack starts to hit, a ranged one shoots.
signal attack_struck(hand: Hand, attack: AttackData)
signal attack_hit(victims: Array[Node3D], damage: float)
signal projectile_launched(projectile: Projectile)
## The next attack was replaced, or no longer is (null).
signal primed_changed(attack: AttackData)
## There was not enough gloop for an attack.
signal starved

enum Hand { RIGHT, LEFT }

## Height of the body centre above the feet.
const CENTER_HEIGHT: float = 0.6
## Where the right hand holds a ranged weapon, from the body centre (right, up, forward), at normal
## size; the left hand mirrors it. Shots leave there, see [method muzzle_position].
const HOLD: Vector3 = Vector3(0.55, 0.08, 0.4)
const HOLD_ZOOMED: Vector3 = Vector3(0.36, 0.28, 0.55)
## Damage gloves add to a physical attack's hit that comes as a second hit, and its type.
const RIDERS: Dictionary[StringName, DamageType.Kind] = {
	&"added_fire": DamageType.Kind.FIRE,
	&"added_poison": DamageType.Kind.POISON,
}

## How much faster attacks run with an attacking weapon in each hand: the hands still take turns,
## each starting while the other recovers.
@export var dual_wield_speed: float = 1.5
@export var input_buffer: InputBuffer
@export var movement: MovementMachine
@export var inventory: Inventory
@export var block: BlockController
@export var stats: Stats
@export var attributes: Attributes
@export var effects: EffectRunner
@export var statuses: Statuses
## The class action may make attacks hit harder, like the Ranger's in the air. Optional.
@export var action: ClassActionRunner
## Used without a weapon.
@export var unarmed: AttackData
## How early an attack may be pressed before the last one is over.
@export var buffer_time: float = 0.15
## Seed for critical hits. Same seed and same inputs give the same rolls on every machine.
@export var random_seed: int = 1

var is_zooming: bool = false
## Replaces the next attack.
var primed: AttackData
## The special the primed attack comes from, or null.
var primed_source: ItemInstance
## The attack being performed, or null.
var current: AttackData
var current_hand: Hand = Hand.RIGHT
## What the attack is made with: a weapon, or the special a spell comes from. Null for punches.
var current_weapon: ItemInstance
## Seconds since the current attack started, at normal attack speed.
var elapsed: float = 0.0

## Seconds since the current or last attack started.
var _age: float = 0.0
var _frame: InputFrame = InputFrame.new()
var _has_fired: bool = false
## Targets of the current attack, and the last strike of a flurry that hit each.
var _hit: Dictionary[Node3D, int] = {}
## The strike of a flurry the last tick of the current attack was in, -1 before the first.
var _strike_seen: int = -1
## Seconds until an attack can start again, by attack.
var _cooldowns: Dictionary[AttackData, float] = {}
var _next_hand: Hand = Hand.RIGHT
## Set by a press that started an attack, until the button is let go. Presses that belong to
## something else (casting, bashing, menus) never set it.
var _repeats: bool = false
## The current attack is a critical hit for sure.
var _is_sure_critical: bool = false
## The current attack is held and still going, see [member AttackData.channel_interval].
var _is_channelling: bool = false
## Attack time until everyone in reach of a held attack can be hit again.
var _channel_wait: float = 0.0
## The current attack started zoomed, so its shots leave from the zoomed hand.
var _is_zoomed_attack: bool = false
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## Where scattered shots go. Its own, so the critical hits roll as before.
var _spread_random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = random_seed
	_spread_random.seed = hash([random_seed, &"spread"])


## Where shots leave the body: at the hand of [param hand], where it holds a ranged weapon, for a body
## of [param size]. [HandMotion] draws the hand there.
static func muzzle_position(feet: Vector3, aim: Vector2, size: float = 1.0, hand: Hand = Hand.RIGHT, is_zoomed: bool = false) -> Vector3:
	var hold: Vector3 = HOLD_ZOOMED if is_zoomed else HOLD
	var side: float = 1.0 if hand == Hand.RIGHT else -1.0
	var forward: Vector3 = Vector3(aim.x, 0.0, aim.y)
	var right: Vector3 = Vector3(-aim.y, 0.0, aim.x)
	return feet + (Vector3.UP * (CENTER_HEIGHT + hold.y) + right * hold.x * side + forward * hold.z) * size


## Where the next shot of this character leaves: from the hand of the current attack, zoomed if it
## started so, else from the hand of the next one. The input source measures the look direction from
## here too, so shots go to the crosshair.
func muzzle_at(feet: Vector3, aim: Vector2) -> Vector3:
	var hand: Hand = current_hand if current != null else next_hand()
	var is_zoomed: bool = _is_zoomed_attack if current != null else is_zooming
	return muzzle_position(feet, aim, stats.total_size(), hand, is_zoomed)


## Returns the hand the next attack is made with, without taking a turn.
func next_hand() -> Hand:
	var turn: Hand = _next_hand
	var hand: Hand = _choose_hand()
	_next_hand = turn
	return hand


## Processes one tick. Call before movement.
func step(frame: InputFrame, delta: float) -> void:
	_frame = frame
	_repeats = _repeats and frame.is_held(InputActions.ATTACK)
	_age += delta
	is_zooming = frame.is_held(InputActions.ATTACK_ALT) and can_zoom()
	for attack: AttackData in _cooldowns.keys():
		_cooldowns[attack] -= delta
		if _cooldowns[attack] <= 0.0:
			_cooldowns.erase(attack)
	if current != null:
		_advance(delta)
	if current == null:
		_try_start()


## Replaces the next attack. [param source] is the special it comes from; its tier counts.
func prime(attack: AttackData, source: ItemInstance = null) -> void:
	primed = attack
	primed_source = source
	primed_changed.emit(primed)


## Drops a replaced attack.
func clear_primed() -> void:
	if primed != null:
		prime(null)


## Stops everything, e.g. on respawn.
func reset() -> void:
	current = null
	is_zooming = false
	_repeats = false
	_next_hand = Hand.RIGHT
	_cooldowns = {}
	clear_primed()


## Returns the item a hand holds, or null.
func item_in(hand: Hand) -> ItemInstance:
	var slot: Equipment.Slot = Equipment.Slot.WEAPON_RIGHT if hand == Hand.RIGHT else Equipment.Slot.WEAPON_LEFT
	return inventory.equipment.get_item(slot)


## Returns the weapon a hand holds, or null.
func weapon_in(hand: Hand) -> WeaponData:
	var item: ItemInstance = item_in(hand)
	return item.data as WeaponData if item != null else null


## Returns the damage of an attack before attributes. [param weapon] is what it is made with, see
## [member current_weapon].
func base_damage(attack: AttackData, weapon: ItemInstance) -> float:
	var damage: float = attack.total_damage() * (weapon.quality.multiplier if weapon != null else 1.0) * damage_factor_of(weapon)
	var weapon_data: WeaponData = weapon.data as WeaponData if weapon != null else null
	var is_unarmed: bool = attack == unarmed or (weapon_data != null and weapon_data.is_unarmed())
	return damage + stats.total_unarmed_damage() if is_unarmed else damage


## Returns the damage attributes add to an attack.
func scaling_damage(attack: AttackData, weapon: ItemInstance) -> float:
	if weapon == null:
		return attack.scaling_damage(null, attributes.total)
	var weapon_data: WeaponData = weapon.data as WeaponData
	var mix: AttributeValues = weapon_data.scaling if weapon_data != null else null
	return attack.scaling_damage(mix, attributes.total) * weapon.quality.multiplier * damage_factor_of(weapon)


## Returns the damage of a normal direct hit.
func total_damage(attack: AttackData, weapon: ItemInstance) -> float:
	return base_damage(attack, weapon) + scaling_damage(attack, weapon)


## Returns the damage of a normal direct hit with the wearer's lasting damage bonuses (physical or
## magic, and all damage), as cards and the character sheet show it.
func shown_damage(attack: AttackData, weapon: ItemInstance) -> float:
	return total_damage(attack, weapon) * stats.lasting_factor(attack.total_type())


## Rolls for a critical hit. Returns the factor for the damage, 1 for a normal hit.
func roll_critical() -> float:
	var is_sure: bool = _is_sure_critical and current != null
	return stats.total_critical_damage() if is_sure or _random.randf() < stats.total_critical_chance() else 1.0


## Returns the pace factor of what an attack is made with. Punches, and attacks of specials (spells,
## spectral weapons), run at normal pace.
static func pace_of(item: ItemInstance) -> float:
	var weapon: WeaponData = item.data as WeaponData if item != null else null
	return weapon.pace_factor() if weapon != null else 1.0


## Returns true if what an attack is made with is no weapon: a special, a scroll or a cantrip.
static func is_ability(item: ItemInstance) -> bool:
	return item != null and not item.data is WeaponData


## Returns what a primed attack throws, as far as this character throws it.
func ability_projectile(attack: AttackData) -> ProjectileData:
	return attack.projectile.ranged(stats.total_effect_range())


## Returns the damage factor of what an attack is made with, see [member WeaponData.damage_factor]. 1
## for punches and specials.
static func damage_factor_of(item: ItemInstance) -> float:
	var weapon: WeaponData = item.data as WeaponData if item != null else null
	return weapon.damage_factor if weapon != null else 1.0


## Returns the reach factor of what an attack is made with, see [member WeaponData.reach_factor].
static func reach_factor_of(item: ItemInstance) -> float:
	var weapon: WeaponData = item.data as WeaponData if item != null else null
	return weapon.reach_factor if weapon != null else 1.0


## Returns the seconds until an attack can start again, 0 if it can.
func cooldown_left(attack: AttackData) -> float:
	return _cooldowns.get(attack, 0.0)


## Returns true if a hand holds something to attack with. Shields do not count.
func is_armed(hand: Hand) -> bool:
	var weapon: WeaponData = weapon_in(hand)
	return weapon != null and weapon.primary != null


## Returns true with an attacking weapon in each hand (a shield does not attack).
func is_dual_wielding() -> bool:
	return is_armed(Hand.RIGHT) and is_armed(Hand.LEFT)


## How fast the current attack runs: attack speed, the pace of its weapon, and with two weapons
## [member dual_wield_speed], since each hand starts while the other recovers.
func attack_rate() -> float:
	return stats.total_attack_speed() * pace_of(current_weapon) * (dual_wield_speed if is_dual_wielding() else 1.0)


## Returns the hand with the main weapon.
func main_hand() -> Hand:
	return Hand.LEFT if not is_armed(Hand.RIGHT) and is_armed(Hand.LEFT) else Hand.RIGHT


## Returns true if the right button zooms: while an attack is primed (to aim the throw), with a ranged
## main weapon, or unarmed. Otherwise a shield takes the right button for blocking.
func can_zoom() -> bool:
	if primed != null:
		return true
	if block.find_shield() != null:
		return false
	var hand: Hand = main_hand()
	return not is_armed(hand) or weapon_in(hand).style == WeaponData.Style.RANGED


## No attack starts while blocking, vaulting, casting or sliding down a wall.
func _try_start() -> void:
	if block.is_blocking or movement.current in [MovementState.VAULT, MovementState.WALL_SLIDE] or _frame.is_casting:
		return
	if input_buffer.consume_press(InputActions.ATTACK, buffer_time):
		_repeats = _frame.is_held(InputActions.ATTACK)
		_start_primary()
	elif block.find_shield() == null and not can_zoom() and input_buffer.consume_press(InputActions.ATTACK_ALT, _special_buffer_time()):
		var hand: Hand = main_hand()
		_start_weapon(hand, weapon_in(hand).special, null)
	elif _repeats and not block.is_wanted:
		_start_primary()


## While the attack button is held there is no gap to press in, so a special attack may be asked
## for during the whole attack before it.
func _special_buffer_time() -> float:
	return maxf(buffer_time, _age) if _repeats else buffer_time


func _start_primary() -> void:
	var hand: Hand = _choose_hand()
	if primed != null:
		var attack: AttackData = primed
		var source: ItemInstance = primed_source
		clear_primed()
		_start(hand, attack, source)
	elif is_armed(hand):
		_start_weapon(hand, weapon_in(hand).primary, weapon_in(hand).fallback)
	else:
		_start_unarmed(hand)


## With empty hands an effect may strike with something else, if there is enough gloop.
func _start_unarmed(hand: Hand) -> void:
	var summoner: ItemEffect = effects.summoner()
	if summoner != null and weapon_in(Hand.RIGHT) == null and weapon_in(Hand.LEFT) == null:
		var attack: AttackData = summoner.unarmed_attack()
		if stats.spend_gloop(attack.gloop_cost):
			summoner.used_unarmed()
			_start(hand, attack, summoner.item)
			return
		starved.emit()
	_start(hand, unarmed, null)


## Starts an attack of a weapon if there is enough gloop for it, otherwise [param fallback], which
## may be null.
func _start_weapon(hand: Hand, attack: AttackData, fallback: AttackData) -> void:
	if attack != null and cooldown_left(attack) > 0.0:
		return
	if attack != null and ((attack.gloop_per_second > 0.0 and stats.gloop <= 0.0) or not stats.spend_gloop(attack.gloop_cost)):
		attack = fallback
		starved.emit()
	_start(hand, attack, item_in(hand))


## Alternates with two weapons or none, otherwise uses the hand with the weapon. Without a
## weapon, the hand with the shield does not punch.
func _choose_hand() -> Hand:
	var has_right: bool = is_armed(Hand.RIGHT)
	var has_left: bool = is_armed(Hand.LEFT)
	if not has_right and not has_left:
		has_right = weapon_in(Hand.RIGHT) == null
		has_left = weapon_in(Hand.LEFT) == null
	if has_right != has_left:
		return Hand.RIGHT if has_right else Hand.LEFT
	var hand: Hand = _next_hand
	_next_hand = Hand.LEFT if hand == Hand.RIGHT else Hand.RIGHT
	return hand


func _start(hand: Hand, attack: AttackData, weapon: ItemInstance) -> void:
	if attack == null:
		return
	current = attack
	current_weapon = weapon
	current_hand = hand
	elapsed = 0.0
	_age = 0.0
	_has_fired = false
	_hit = {}
	_strike_seen = -1
	_is_channelling = attack.channel_interval > 0.0
	_channel_wait = attack.channel_interval
	_is_zoomed_attack = is_zooming
	_is_sure_critical = statuses.note_attack()
	if attack.cooldown > 0.0:
		_cooldowns[attack] = attack.cooldown
	attack_started.emit(hand, attack)


func _advance(delta: float) -> void:
	var before: float = elapsed
	elapsed += delta * attack_rate()
	var attack: AttackData = current
	if _is_channelling:
		_channel(attack, delta)
		if current == null:
			return
	if elapsed >= attack.windup:
		var is_first: bool = not _has_fired
		if is_first:
			_has_fired = true
			_fire(attack)
			attack_struck.emit(current_hand, attack)
		# However fast the attack is, it hits at least once, and a flurry reaches its last strike.
		var window_end: float = attack.windup + attack.active
		var is_open: bool = elapsed <= window_end or (attack.hits > 1 and before <= window_end)
		if attack.projectile == null and (is_first or is_open):
			_hit_around(attack)
	if elapsed >= attack.duration():
		current = null


## A held attack drains gloop from its start. While the button is held and the gloop lasts, it stays at
## the end of its active time, and everyone in reach can be hit again every interval. Let go (or out of
## gloop) in the windup, it ends without a hit; after the windup, it recovers.
func _channel(attack: AttackData, delta: float) -> void:
	var is_held: bool = _frame.is_held(InputActions.ATTACK)
	if not is_held or not stats.spend_gloop(attack.gloop_per_second * delta):
		_is_channelling = false
		if is_held:
			# Out of gloop: holding on does not start it again.
			_repeats = false
			starved.emit()
		if not _has_fired:
			current = null
		return
	if not _has_fired:
		return
	elapsed = minf(elapsed, attack.windup + attack.active)
	_channel_wait -= delta * attack_rate()
	if _channel_wait <= 0.0:
		_channel_wait += attack.channel_interval
		_hit.clear()


## The attack of a player shown from another machine goes on by itself and hits nothing.
func show_attack(delta: float, channels: bool) -> void:
	_is_channelling = channels
	_has_fired = channels
	if current == null:
		return
	elapsed += delta * attack_rate()
	if channels:
		elapsed = minf(elapsed, current.windup + current.active)
	if elapsed >= current.duration():
		current = null


## Returns true while a held attack hits, after its windup.
func is_channelling() -> bool:
	return current != null and _is_channelling and _has_fired


## Returns true if [param victim] is within the cone of an attack, or the attack has none. The cone
## follows the view, not the crosshair, which a wall or an enemy close by would turn upwards.
func _in_cone(attack: AttackData, origin: Vector3, victim: Node3D) -> bool:
	return attack.cone_angle <= 0.0 or (HitQuery.center_of(victim) - origin).angle_to(_frame.view) <= deg_to_rad(attack.cone_angle) * 0.5


func _fire(attack: AttackData) -> void:
	var body: CharacterBody3D = movement.motor.body
	if attack.lunge_speed > 0.0:
		movement.motor.request_dash(_frame.aim, attack.lunge_speed, attack.lunge_time, 0.0)
	if attack.projectile != null:
		var start: Vector3 = body.global_position + Vector3.UP * CENTER_HEIGHT
		var muzzle: Vector3 = muzzle_at(body.global_position, _frame.aim)
		var damage: float = total_damage(attack, current_weapon) * effects.damage_factor(attack) * (action.damage_factor() if action != null else 1.0)
		var shot: ProjectileData = ability_projectile(attack) if is_ability(current_weapon) else attack.projectile
		for i: int in attack.projectile_count:
			var critical: float = roll_critical()
			var hit: Hit = Hit.make(damage * critical, attack.total_type(), start, body, critical > 1.0)
			_add_status(hit, attack)
			effects.shot(current_weapon, hit)
			var projectile: Projectile = Projectile.launch(body.get_parent(), shot, start, muzzle, shot_direction(attack, _frame.look, i, _spread_random), body, hit)
			projectile_launched.emit(projectile)
		effects.fired(attack, current_weapon, _frame.look)
	elif attack.knockback > 0.0:
		var radius: float = attack.radius * stats.total_size() * reach_factor_of(current_weapon)
		Knockback.explode(body.get_world_3d(), body.global_position + Vector3.UP * CENTER_HEIGHT, radius, attack.knockback, [body.get_rid()])


## Direction of shot [param index] of an attack that shoots several at once. With [param random], the
## outer ones of a cone scatter inside it (see [member AttackData.scatter]).
static func shot_direction(attack: AttackData, look: Vector3, index: int, random: RandomNumberGenerator = null) -> Vector3:
	var count: int = attack.projectile_count
	if count == 1:
		return look
	if not attack.cone:
		return look.rotated(Vector3.UP, deg_to_rad(attack.spread) * (float(index) / (count - 1) - 0.5))
	if index == 0:
		return look
	# The others on a ring around the middle one, evenly, or scattered inside it.
	var turn: float = TAU * (index - 1) / (count - 1)
	var out: float = 1.0
	if random != null and attack.scatter > 0.0:
		turn = random.randf() * TAU
		out = random.randf_range(1.0 - attack.scatter, 1.0)
	var side: Vector3 = look.cross(Vector3.UP if absf(look.normalized().y) < 0.99 else Vector3.RIGHT).normalized()
	return look.rotated(side.rotated(look.normalized(), turn), deg_to_rad(attack.spread) * 0.5 * out)


func _hit_around(attack: AttackData) -> void:
	var body: CharacterBody3D = movement.motor.body
	var origin: Vector3 = body.global_position + Vector3.UP * CENTER_HEIGHT
	var center: Vector3 = origin
	var size: float = stats.total_size() * reach_factor_of(current_weapon)
	var near: Vector3 = Vector3.INF
	if attack.shape == AttackData.Shape.FRONT:
		var ahead: Vector3 = Vector3(_frame.aim.x, 0.0, _frame.aim.y)
		center += ahead * attack.reach * size
		# From the body on, so a long thin blade also hits who stands right in front; nobody behind.
		near = origin + ahead * minf(attack.radius, attack.reach) * size
	var exclude: Array[RID] = [body.get_rid()]
	# A flurry splits its active time into strikes, and each target is hit once per strike. What is in
	# reach now also gets the strikes that began since the last tick, however short they were.
	var strike: int = clampi(floori((elapsed - attack.windup) / maxf(attack.active, 0.0001) * attack.hits), 0, attack.hits - 1)
	var fresh: Array[Node3D] = []
	for victim: Node3D in HitQuery.find(body.get_world_3d(), center, attack.radius * size, origin, exclude, near):
		if not _in_cone(attack, origin, victim):
			continue
		var last: int = _hit.get(victim, -1)
		var times: int = strike - maxi(last, _strike_seen) if strike > _strike_seen else (1 if last < strike else 0)
		for i: int in times:
			fresh.append(victim)
		if times > 0:
			_hit[victim] = strike
	_strike_seen = strike
	if fresh.is_empty():
		return
	var damage: float = total_damage(attack, current_weapon) * effects.damage_factor(attack) * (action.damage_factor() if action != null else 1.0)
	for victim: Node3D in fresh:
		var critical: float = roll_critical()
		var hit: Hit = Hit.make(damage * critical, attack.damage_type, origin, body, critical > 1.0)
		_add_status(hit, attack)
		# A tome's held cone is no melee.
		hit.is_melee = not DamageType.is_magic(hit.type)
		Stats.find_in(victim).take_hit(hit)
	attack_hit.emit(fresh, damage)


## Gives a hit what its attack adds: the status and the chain, with the attack's chance of them,
## rolled with the generator of critical hits, and what gloves add to a critical or physical one. Every way an
## attack hits must make its hits here.
func _add_status(hit: Hit, attack: AttackData) -> void:
	hit.status_power = current_weapon.quality.multiplier if current_weapon != null else 1.0
	hit.is_weapon = not is_ability(current_weapon)
	hit.status_power *= 1.0 + attack.status_per_viscosity * attributes.total.viscosity
	if hit.is_critical:
		effects.critical(hit)
	if hit.type == DamageType.Kind.PHYSICAL:
		_add_touch(hit)
	if attack.status == null and attack.chain_count <= 0:
		return
	# A sure chance rolls nothing, so the critical hits of other attacks stay as they were.
	if attack.status_chance < 1.0 and _random.randf() >= attack.status_chance:
		return
	hit.status = attack.status
	hit.chain_count = attack.chain_count
	hit.chain_radius = attack.chain_radius
	hit.chain_share = attack.chain_share


## What gloves add to a physical hit: flat damage, and fire or poison landing with it.
func _add_touch(hit: Hit) -> void:
	hit.amount += stats.bonus(&"added_physical")
	for added: StringName in RIDERS:
		if stats.bonus(added) > 0.0:
			hit.rider = Hit.make(stats.bonus(added), RIDERS[added], hit.source, hit.attacker)
