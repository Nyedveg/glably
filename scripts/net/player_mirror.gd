class_name PlayerMirror
extends Node
## Makes its [Player] show someone who plays on another machine. Nothing is simulated here: the body
## goes where that machine said it was a tenth of a second ago ([NetClock]), so that there is always a later
## motion to glide to, and what happened there happens here at the same moment of that player's time.
## Bodies, hands, sounds and nameplates read the same state and hear the same signals as ever.

## Seconds a body goes on by itself when no motion comes.
const COASTING: float = 0.1
## Two motions further apart than this are a jump to another place, not a way.
const JUMP_DISTANCE: float = 6.0
const MAX_WAITING: int = 256
const MAX_STATUSES: int = 64


## Something that happened to the player, see [method hear].
class Event extends RefCounted:
	var time: float = 0.0
	var kind: StringName
	var args: Array = []


@export var player: Player

var session: NetSession

## The last motion told that is shown now or was passed.
var shown: PlayerMotion
## Whether the last jump heard of left the floor, see [method Player.touches_floor].
var jumped_off_floor: bool = false

var _clock: NetClock = NetClock.new()
var _motions: Array[PlayerMotion] = []
var _events: Array[Event] = []
## When the attack shown began, on the sender's clock.
var _attacked_at: float = 0.0


func _ready() -> void:
	process_physics_priority = 2
	player.mirror = self
	player.is_remote = true
	# Never the devices of this machine.
	player.input_source = null
	await player.ready
	# The machine it is played on decides; here everything is only shown.
	player.stats.mirrored = true
	player.stats.set_physics_process(false)


func _physics_process(delta: float) -> void:
	_clock.advance(delta)
	if _motions.is_empty():
		return
	var now: float = moment()
	while _motions.size() > 1 and _motions[1].time <= now:
		_motions.pop_front()
	_show(_at(now))
	while not _events.is_empty() and _events[0].time <= now:
		_play(_events.pop_front())
	player.combat.show_attack(delta, shown.has(PlayerMotion.Flag.CHANNELLING))
	player.effects.follow(delta)


## The moment of the other player's time that is shown now.
func moment() -> float:
	return _clock.moment()


## A motion arrived. It may come late, twice or in the wrong order.
func receive(motion: PlayerMotion) -> void:
	_clock.hear(motion.time)
	var index: int = _motions.size()
	while index > 0 and _motions[index - 1].time > motion.time:
		index -= 1
	# What is older than the one shown is of no use any more.
	if (index == 0 and not _motions.is_empty()) or (index > 0 and _motions[index - 1].time == motion.time):
		return
	_motions.insert(index, motion)
	if _motions.size() > MAX_WAITING:
		_motions.pop_front()


## Something happened at [param time] on the sender's clock. Its arguments are checked when it plays.
func hear(time: float, kind: StringName, args: Array) -> void:
	if not is_finite(time) or _events.size() >= MAX_WAITING:
		return
	var event: Event = Event.new()
	event.time = time
	event.kind = kind
	event.args = args
	_events.append(event)


## Takes on class, level, oozes and gear.
func wear(look: Dictionary) -> void:
	var save: CharacterSave = CharacterSave.from_dict(look)
	if save != null:
		player.show_character(save)


## Carries these statuses, as [method PlayerLink.told] tells them, and no others.
func carry(told: Array) -> void:
	player.statuses.show_all(statuses_from(told, session))


## Reads statuses back. Unknown ones and nonsense are left out.
static func statuses_from(told: Array, in_session: NetSession) -> Array[Statuses.Running]:
	var entries: Array[Statuses.Running] = []
	for value: Variant in told.slice(0, MAX_STATUSES):
		if not value is Array or not NetCheck.fits(value as Array, [TYPE_STRING, TYPE_FLOAT, TYPE_FLOAT, TYPE_INT, TYPE_INT, TYPE_INT]):
			continue
		var parts: Array = value
		var status: StatusData = NetCheck.resource_of(NetCheck.STATUSES, parts[0]) as StatusData
		if status == null:
			continue
		var entry: Statuses.Running = Statuses.Running.new()
		entry.status = status
		entry.time_left = maxf(parts[1], 0.0)
		entry.duration = maxf(parts[2], 0.01)
		entry.stacks = clampi(parts[3], 1, 999)
		entry.quality = ItemQuality.all()[clampi(parts[4], 0, ItemQuality.all().size() - 1)]
		entry.attacker = in_session.player_of(parts[5]) if in_session != null and parts[5] != 0 else null
		entries.append(entry)
	return entries


## The motion of a moment: between two told ones, or a little past the last.
func _at(now: float) -> PlayerMotion:
	var first: PlayerMotion = _motions[0]
	if _motions.size() == 1:
		var past: PlayerMotion = first.blend(first, 0.0)
		past.position += first.velocity * clampf(now - first.time, 0.0, COASTING)
		return past
	var next: PlayerMotion = _motions[1]
	var share: float = clampf((now - first.time) / maxf(next.time - first.time, 0.001), 0.0, 1.0)
	if first.position.distance_to(next.position) > JUMP_DISTANCE:
		share = 0.0
	return first.blend(next, share)


func _show(motion: PlayerMotion) -> void:
	var is_far: bool = shown == null or player.global_position.distance_to(motion.position) > JUMP_DISTANCE
	shown = motion
	player.global_position = motion.position
	player.velocity = motion.velocity
	if is_far:
		player.reset_physics_interpolation()
	player.look = motion.look
	player.view = motion.view
	player.aim = motion.facing
	player.is_gone = motion.has(PlayerMotion.Flag.GONE)
	player.down_left = maxf(motion.down_left, 0.01) if motion.has(PlayerMotion.Flag.DOWN) else 0.0
	player.revive_progress = motion.revive_progress
	player.stats.show_values(motion.health, motion.armor, motion.gloop, motion.has(PlayerMotion.Flag.FIGHTING))
	player.combat.is_zooming = motion.has(PlayerMotion.Flag.ZOOMING)
	player.block.is_blocking = motion.has(PlayerMotion.Flag.BLOCKING)
	player.casting.is_casting = motion.has(PlayerMotion.Flag.CASTING)
	player.action.shown_charge = motion.charge
	if not motion.has(PlayerMotion.Flag.ATTACKING) and motion.time > _attacked_at:
		player.combat.current = null
	_show_movement(motion)


func _show_movement(motion: PlayerMotion) -> void:
	var motor: MovementMotor = player.movement.motor
	player.movement.current = motion.state
	motor.facing = motion.facing
	motor.on_floor = motion.has(PlayerMotion.Flag.ON_FLOOR)
	motor.floor_normal = motion.floor_normal
	motor.crouch.show(motion.has(PlayerMotion.Flag.CROUCHED))
	motor.wall.normal = motion.contact_normal
	motor.wall.point = motion.contact
	motor.vault = null
	if motion.has(PlayerMotion.Flag.AT_LEDGE):
		motor.vault = Ledge.new()
		motor.vault.edge = motion.contact
		motor.vault.normal = motion.contact_normal


## Lets something happen that happened there. Nonsense does nothing.
func _play(event: Event) -> void:
	var args: Array = event.args
	match event.kind:
		&"jumped" when NetCheck.fits(args, [TYPE_BOOL]):
			jumped_off_floor = args[0]
			player.movement.motor.jumped.emit()
		&"wall_jumped" when NetCheck.fits(args, [TYPE_VECTOR3]):
			player.movement.motor.wall_jumped.emit(args[0])
		&"landed" when NetCheck.fits(args, [TYPE_FLOAT]):
			player.movement.motor.landed.emit(clampf(args[0], 0.0, 100.0))
		&"dashed" when NetCheck.fits(args, [TYPE_VECTOR2]):
			player.movement.motor.dashed.emit(args[0])
		&"action_used":
			player.action.used.emit()
		&"respawned":
			player.respawned.emit()
		&"revived":
			player.down_left = 0.0
			player.revived.emit()
		&"emoted" when NetCheck.fits(args, [TYPE_INT]) and Emote.NAMES.has(args[0]):
			player.emoted.emit(args[0] as Emote.Kind)
		&"took":
			player.interactor.took.emit(null)
		&"consumed" when NetCheck.fits(args, [TYPE_INT]):
			player.hotbar.used.emit(args[0])
		&"poked" when NetCheck.fits(args, [TYPE_INT]):
			var other: Player = session.player_of(args[0]) if session != null else null
			if other != null:
				player.interactor.poked.emit(other)
				other.interactor.got_poked.emit(player)
		_:
			_play_hands(event)


func _play_hands(event: Event) -> void:
	var args: Array = event.args
	var combat: CombatController = player.combat
	match event.kind:
		&"attack_started" when NetCheck.fits(args, [TYPE_INT, TYPE_STRING, TYPE_INT]):
			var attack: AttackData = NetSession.attack_of(args[1])
			if attack != null:
				_attacked_at = event.time
				combat.current_hand = _hand(args[0])
				combat.current_weapon = player.inventory.equipment.get_item(args[2] as Equipment.Slot) if args[2] >= 0 else null
				combat.elapsed = 0.0
				combat.current = attack
				combat.attack_started.emit(combat.current_hand, attack)
		&"attack_struck" when NetCheck.fits(args, [TYPE_INT]):
			if combat.current != null:
				combat.attack_struck.emit(_hand(args[0]), combat.current)
		&"primed" when NetCheck.fits(args, [TYPE_STRING]):
			combat.prime(NetSession.attack_of(args[0]))
		&"starved":
			combat.starved.emit()
		&"blocked" when NetCheck.fits(args, [TYPE_FLOAT]):
			player.block.blocked.emit(args[0])
		&"broken":
			player.block.broken.emit()
		&"tokens" when NetCheck.fits(args, [TYPE_INT]):
			var tokens: Array[InputRecord] = []
			tokens.resize(clampi(args[0], 0, 32))
			player.casting.tokens_changed.emit(tokens)
		&"spell_cast":
			player.casting.spell_cast.emit(null)
		&"cast_failed":
			player.casting.cast_failed.emit(null)
		_:
			_play_hits(event)


func _play_hits(event: Event) -> void:
	var args: Array = event.args
	match event.kind:
		&"died":
			player.stats.show_death(null)
		&"shot":
			if session != null and session.world != null:
				session.world.play_shot(args, player)
		&"built" when NetCheck.fits(args, [TYPE_STRING, TYPE_STRING, TYPE_VECTOR3, TYPE_INT]):
			var spell: BuildSpell = NetCheck.resource_of(NetCheck.SPELLS, args[0]) as BuildSpell
			if spell != null and (args[1] as String).is_valid_ascii_identifier():
				spell.put_up(player, ItemQuality.all()[clampi(args[3], 0, ItemQuality.all().size() - 1)], args[1], args[2])
		&"torn" when NetCheck.fits(args, [TYPE_STRING]):
			for build: Build in Build.all_of(player):
				if build.get_parent().name == StringName(args[0] as String):
					build.tear_down()
		&"helped" when NetCheck.fits(args, [TYPE_STRING, TYPE_INT, TYPE_VECTOR3, TYPE_BOOL, TYPE_BOOL]):
			for effect: ItemEffect in player.effects.all():
				var helper: MinionEffect = effect as MinionEffect
				if helper != null and helper.item != null and helper.item.data.id == StringName(args[0] as String):
					_show_help(helper, clampi(args[1], 0, helper.count - 1), args[2], args[3], args[4])
		_:
			play_on(player.stats, event.kind, args)


func _show_help(helper: MinionEffect, index: int, target: Vector3, is_special: bool, is_gift: bool) -> void:
	var pet: PetEffect = helper as PetEffect
	if pet != null:
		pet.last_was_special = is_special
	if pet != null and is_gift:
		pet.gifted.emit()
	else:
		helper.struck.emit(index, target)


## What a hit did to someone shown from another machine, for looks and sounds. Returns false for anything else.
static func play_on(stats: Stats, kind: StringName, args: Array) -> bool:
	match kind:
		&"damaged" when NetCheck.fits(args, [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]) and DamageType.NAMES.has(args[1]):
			stats.damaged.emit(clampf(args[0], 0.0, 1.0e6), args[1] as DamageType.Kind, args[2])
		&"struck" when NetCheck.fits(args, [TYPE_VECTOR3, TYPE_INT, TYPE_BOOL]) and DamageType.NAMES.has(args[1]):
			stats.struck.emit(args[0], args[1] as DamageType.Kind, args[2])
		&"dodged":
			stats.dodged.emit()
		&"swallowed":
			stats.swallowed.emit()
		&"armor_broken":
			stats.armor_broken.emit()
		_:
			return false
	return true


static func _hand(value: int) -> CombatController.Hand:
	return CombatController.Hand.LEFT if value == CombatController.Hand.LEFT else CombatController.Hand.RIGHT
