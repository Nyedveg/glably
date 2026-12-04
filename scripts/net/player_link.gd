class_name PlayerLink
extends Node
## Tells the other machines about the own player: its [PlayerMotion] 30 times a second, what just
## happened (jumps, attacks, hits: the signals that looks and sounds listen to), what it wears and is,
## and its statuses. Only reads. The other end is a [PlayerMirror].

## Ticks between two motions.
const MOTION_TICKS: int = 2
## Seconds after which running statuses are told again, since their time may have started anew.
const STATUS_INTERVAL: float = 1.0

var player: Player
var session: NetSession

## What was told last, see [method CharacterSave.look_of].
var look: Dictionary = {}

var _look_changed: bool = true
var _statuses_changed: bool = false
var _since_statuses: float = 0.0
var _ticks: int = 0


func _ready() -> void:
	# After the player's own tick, so that it tells how that ended.
	process_physics_priority = 2
	look = CharacterSave.look_of(player)
	_listen_to_movement()
	_listen_to_hands()
	_listen_to_hits()
	for effect: ItemEffect in player.effects.all():
		_listen_to_helper(effect)
	player.effects.started.connect(_listen_to_helper)
	for changes_look: Signal in [player.attributes.changed, player.inventory.changed]:
		changes_look.connect(func() -> void: _look_changed = true)
	player.class_changed.connect(func(_class: CharacterClass) -> void: _look_changed = true)
	player.inventory.equipment_changed.connect(func(_slot: Equipment.Slot, _item: ItemInstance) -> void: _look_changed = true)
	player.progression.level_changed.connect(func(_level: int) -> void: _look_changed = true)
	for changes: Signal in [player.statuses.started, player.statuses.ended, player.statuses.restacked]:
		changes.connect(func(_status: StatusData) -> void: _statuses_changed = true)


func _physics_process(delta: float) -> void:
	_tell_look()
	_tell_statuses(delta)
	_ticks += 1
	if _ticks % MOTION_TICKS == 0:
		session.tell_motion(PlayerMotion.of(player, session.time).pack())


## The running statuses as they are told.
func statuses() -> Array:
	return told(player.statuses, session)


## Statuses as they are told: id, seconds left, whole time, stacks, rank of the tier, and the id of the player
## who gave it (0 for nobody's), of each. [method PlayerMirror.statuses_from] reads them.
static func told(from: Statuses, by_session: NetSession) -> Array:
	var all: Array = []
	for entry: Statuses.Running in from.all():
		var giver: Player = entry.attacker as Player if is_instance_valid(entry.attacker) else null
		all.append([String(entry.status.id), entry.time_left, entry.duration, entry.stacks, entry.quality.rank, by_session.id_of(giver) if giver != null else 0])
	return all


func _listen_to_movement() -> void:
	var motor: MovementMotor = player.movement.motor
	motor.jumped.connect(func() -> void: _tell(&"jumped", [player.touches_floor()]))
	motor.wall_jumped.connect(func(normal: Vector3) -> void: _tell(&"wall_jumped", [normal]))
	motor.landed.connect(func(speed: float) -> void: _tell(&"landed", [speed]))
	motor.dashed.connect(func(direction: Vector2) -> void: _tell(&"dashed", [direction]))
	player.action.used.connect(func() -> void: _tell(&"action_used", []))
	player.respawned.connect(func() -> void: _tell(&"respawned", []))
	player.revived.connect(func() -> void: _tell(&"revived", []))
	player.emoted.connect(func(kind: Emote.Kind) -> void: _tell(&"emoted", [kind]))


func _listen_to_hands() -> void:
	var combat: CombatController = player.combat
	combat.attack_started.connect(_on_attack_started)
	combat.attack_struck.connect(func(hand: CombatController.Hand, _attack: AttackData) -> void: _tell(&"attack_struck", [hand]))
	combat.primed_changed.connect(func(attack: AttackData) -> void: _tell(&"primed", [NetSession.name_of(attack)]))
	combat.starved.connect(func() -> void: _tell(&"starved", []))
	player.block.blocked.connect(func(amount: float) -> void: _tell(&"blocked", [amount]))
	player.block.broken.connect(func() -> void: _tell(&"broken", []))
	player.casting.tokens_changed.connect(func(tokens: Array[InputRecord]) -> void: _tell(&"tokens", [tokens.size()]))
	player.casting.spell_cast.connect(func(_spell: Spell) -> void: _tell(&"spell_cast", []))
	player.casting.cast_failed.connect(func(_spell: Spell) -> void: _tell(&"cast_failed", []))
	player.interactor.took.connect(func(_item: ItemInstance) -> void: _tell(&"took", []))
	player.interactor.poked.connect(func(other: Player) -> void: _tell(&"poked", [session.id_of(other)]))
	player.hotbar.used.connect(func(index: int) -> void: _tell(&"consumed", [index]))


func _listen_to_hits() -> void:
	var stats: Stats = player.stats
	stats.damaged.connect(func(amount: float, type: DamageType.Kind, critical: bool) -> void: _tell(&"damaged", [amount, type, critical]))
	stats.struck.connect(func(source: Vector3, type: DamageType.Kind, critical: bool) -> void: _tell(&"struck", [source, type, critical]))
	stats.dodged.connect(func() -> void: _tell(&"dodged", []))
	stats.swallowed.connect(func() -> void: _tell(&"swallowed", []))
	stats.armor_broken.connect(func() -> void: _tell(&"armor_broken", []))
	stats.died.connect(func() -> void: _tell(&"died", []))


## What pets and other helpers do: they follow on their own everywhere, but strike on this machine only.
func _listen_to_helper(effect: ItemEffect) -> void:
	var helper: MinionEffect = effect as MinionEffect
	if helper == null or helper.item == null:
		return
	helper.struck.connect(func(index: int, target: Vector3) -> void: _tell_help(helper, index, target, false))
	if helper is PetEffect:
		(helper as PetEffect).gifted.connect(func() -> void: _tell_help(helper, 0, Vector3.ZERO, true))


func _tell_help(helper: MinionEffect, index: int, target: Vector3, is_gift: bool) -> void:
	var is_special: bool = helper is PetEffect and (helper as PetEffect).last_was_special
	_tell(&"helped", [String(helper.item.data.id), index, target, is_special, is_gift])


func _on_attack_started(hand: CombatController.Hand, attack: AttackData) -> void:
	var weapon: ItemInstance = player.combat.current_weapon
	_tell(&"attack_started", [hand, NetSession.name_of(attack), player.inventory.equipment.slot_of(weapon) if weapon != null else -1])


func _tell(kind: StringName, args: Array) -> void:
	session.tell_event(kind, args)


func _tell_look() -> void:
	if not _look_changed:
		return
	_look_changed = false
	var now: Dictionary = CharacterSave.look_of(player)
	if now != look:
		look = now
		session.tell_look(look)


func _tell_statuses(delta: float) -> void:
	_since_statuses += delta
	if _statuses_changed or (_since_statuses >= STATUS_INTERVAL and not player.statuses.all().is_empty()):
		_statuses_changed = false
		_since_statuses = 0.0
		session.tell_statuses(statuses())
