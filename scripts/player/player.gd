class_name Player
extends CharacterBody3D
## The player's simulation root. Takes one [InputFrame] per tick, plus queued inventory
## commands, and nothing else.
##
## Visuals listen to signals and read state; they never write back.

signal respawned
signal class_changed(character_class: CharacterClass)
## Health ran out: down until revived or until the time is over.
signal downed
signal revived
## The character is about to be gone for good, still as it was: a last look before it is reset.
signal perishing
## The character is gone for good; what is left of it stays where it died.
signal perished
## Performs a small gesture, which is only seen (see [Emote]).
signal emoted(kind: Emote.Kind)
## Wants to go to another map, like with a warp stone. Whoever runs the map takes it there, see
## [GameShell].
signal warp_requested(scene_path: String)

## All players are in this group.
const GROUP: StringName = &"players"
## More commands than this in one tick are dropped.
const MAX_COMMANDS: int = 16
## Seconds that help from another machine lasts, and ticks between two times it is told.
const HELP_TIME: float = 0.35
const HELP_TICKS: int = 6
## Seconds what is left of a character that is gone may still fall.
const GONE_FALL: float = 1.5

## Where frames come from. Swap it for a network or test source. If empty, nothing happens
## until someone calls [method simulate].
@export var input_source: InputSource
## Shape until a class is chosen. Starting items are only given by [method queue_class].
@export var character_class: CharacterClass
## What others call this player.
@export var username: String = "Player"
## Played by someone else. Only changes how it is shown.
@export var is_remote: bool = false

@export_group("Down")
## Seconds a downed player waits for an ally before the character is gone: the first time in a map, the
## second, and every time after that.
@export var down_times: PackedFloat32Array = [30.0, 15.0, 8.0]
## Seconds an ally has to hold interact.
@export var revive_time: float = 3.0
## While an ally holds interact on a downed player, the enemies this near turn on the helper: this status,
## from the helper, for this long, given again now and then.
@export var revive_draw_reach: float = 15.0
@export var revive_draw_time: float = 2.0
@export var revive_draw: StatusData
## Share of the maximum health a revived player gets up with.
@export_range(0.05, 1.0, 0.05) var revive_share: float = 0.3
## While down and holding interact, the time runs out this many times faster: giving up.
@export var give_up_speed: float = 5.0

var tick: int = 0
## Seconds left while down, else 0.
var down_left: float = 0.0
## Times this character went down in this map. Every map has its own player, so it starts over there.
var downs: int = 0
## Seconds an ally has held interact on this downed player.
var revive_progress: float = 0.0
## True while down and holding interact, so the time runs out faster.
var is_giving_up: bool = false
## Where the player looks and faces, for visuals. From the last frame.
var look: Vector3 = InputFrame.DEFAULT_LOOK
var view: Vector3 = InputFrame.DEFAULT_LOOK
var aim: Vector2 = InputFrame.DEFAULT_AIM

var _spawn_transform: Transform3D
var _respawn_queued: bool = false
var _commands: Array[InventoryCommand] = []
var _merchant_commands: Array[MerchantCommand] = []
var _queued_class: CharacterClass
var _queued_special: SpecialData
var _queued_save: CharacterSave
var _perish_queued: bool = false
var _is_helped: bool = false
## The same from an ally on another machine, who tells it only now and then.
var _help_left: float = 0.0
## Interact counts for giving up only once it was let go after going down, so a hold from before
## (helping someone up) does not give up by accident.
var _may_give_up: bool = false
## Set while someone else plays it on another machine: then it is only shown here, never simulated.
var mirror: PlayerMirror
## Gone for good: it lies where it died, as a puddle, and nothing hurts it or goes for it any more.
var is_gone: bool = false
var _gone_for: float = 0.0

@onready var movement: MovementMachine = $Movement
@onready var input_buffer: InputBuffer = $InputBuffer
@onready var casting: CastController = $Casting
@onready var action: ClassActionRunner = $Action
@onready var effects: EffectRunner = $Effects
@onready var block: BlockController = $Block
@onready var combat: CombatController = $Combat
@onready var inventory: Inventory = $Inventory
@onready var interactor: Interactor = $Interactor
@onready var hotbar: Hotbar = $Hotbar
@onready var trading: Trading = $Trading
@onready var stats: Stats = $Stats
@onready var statuses: Statuses = $Statuses
@onready var attributes: Attributes = $Attributes
@onready var progression: Progression = $Progression
@onready var records: Records = $Records


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Enemy.PREY)
	_spawn_transform = global_transform
	inventory.character_class = character_class.id
	stats.died.connect(_on_died)
	stats.protect = effects.taken
	inventory.equipment_changed.connect(_on_equipment_changed)
	progression.level_changed.connect(_on_level_changed)
	statuses.started.connect(_on_statuses_changed)
	statuses.ended.connect(_on_statuses_changed)
	statuses.restacked.connect(_on_statuses_changed)
	action.set_action(character_class.action)
	refresh_stats()
	stats.reset()


func _physics_process(delta: float) -> void:
	if input_source != null:
		simulate(input_source.sample(tick), delta)


## Advances the player by one tick. A server can call this with received frames.
func simulate(frame: InputFrame, delta: float) -> void:
	trading.listen(delta)
	if _respawn_queued:
		_respawn()
		# Unless another one was chosen, which comes next.
		if is_gone and _queued_class == null and _queued_save == null:
			_become(character_class)
	if _perish_queued:
		_perish()
	if _queued_class != null:
		if is_gone:
			_respawn()
		_become(_queued_class)
	if _queued_save != null:
		_play(_queued_save)
	progression.step()
	_apply_commands()
	_apply_merchant_commands()
	look = frame.look
	view = frame.view
	aim = frame.aim
	if is_downed():
		_advance_downed(frame, delta)
		return
	input_buffer.record_frame(frame, delta)
	var allowed: InputFrame = _stunned_frame(frame) if statuses.is_stunned() else casting.step(frame)
	interactor.step(allowed, delta)
	trading.step(allowed, delta)
	hotbar.step(allowed, delta)
	block.step(allowed, delta)
	action.step(allowed, delta)
	effects.step(allowed, delta)
	combat.step(allowed, delta)
	movement.step(allowed, delta)
	records.step(movement.motor.on_floor)
	tick += 1


## Asks for an inventory change. Applied at the start of the next tick.
func queue_command(command: InventoryCommand) -> void:
	if command != null and _commands.size() < MAX_COMMANDS:
		_commands.append(command)


## Asks a merchant for a swap. Applied at the start of the next tick.
func queue_merchant(command: MerchantCommand) -> void:
	if command != null and command.merchant != null and _merchant_commands.size() < MAX_COMMANDS:
		_merchant_commands.append(command)


## Asks for a change of the trade. Applied in the next tick.
func queue_trade(command: TradeCommand) -> void:
	trading.queue(command)


## Asks to become another class. Applied at the start of the next tick: a new character, with the
## starting items of the class and the [param special] chosen from its
## [member CharacterClass.starting_specials] (empty for none), at level 1, without oozes, records or
## builds. Returns false for an unknown class or a special it cannot start with.
func queue_class(id: StringName, special: StringName = &"") -> bool:
	var found: CharacterClass = ClassRegistry.find(id)
	if found == null:
		return false
	var chosen: SpecialData = null
	for offered: SpecialData in found.starting_specials:
		if offered.id == special:
			chosen = offered
	if chosen == null and not special.is_empty():
		return false
	_queued_class = found
	_queued_special = chosen
	return true


## Asks to play a saved character instead. Applied at the start of the next tick: at the spawn, with
## its level, oozes, records and items.
func queue_character(save: CharacterSave) -> void:
	_queued_save = save


## Returns true while down and waiting for an ally.
func is_downed() -> bool:
	return down_left > 0.0 or is_gone


## Called by an ally holding interact on this downed player, once per tick. From another machine it comes less
## often and lasts for [param lasting] seconds.
func help_up(lasting: float = 0.0) -> void:
	if mirror != null:
		if Engine.get_physics_frames() % HELP_TICKS == 0:
			WorldLink.ask(self, &"help")
	elif is_downed():
		_is_helped = true
		_help_left = lasting


## Ends the character for good at the start of the next tick, e.g. after falling off the map.
func queue_perish() -> void:
	_perish_queued = true


## Sets the place to respawn at.
func set_spawn(spawn: Transform3D) -> void:
	_spawn_transform = spawn


## Takes on class, level, oozes and worn items of a character without playing it: for a [PlayerMirror]. Only
## what differs changes, and health stays as it is told.
func show_character(save: CharacterSave) -> void:
	if save.character_class != character_class:
		_start_character(save.character_class)
	progression.restore(save.level, save.xp, save.renown)
	attributes.oozes = AttributeValues.new().plus(save.oozes)
	inventory.show_worn(save.worn)
	refresh_stats()


## Returns true if the last jump or move was off the floor. For looks and sounds.
func touches_floor() -> bool:
	return mirror.jumped_off_floor if mirror != null else is_on_floor()


## Back at the spawn with full stats at the start of the next tick, the same character. For tests
## and debugging; dying works differently, see [method is_downed]. Safe to call from any callback.
func queue_respawn() -> void:
	_respawn_queued = true


## Works out everything that attributes, level and equipment give, and hands it on.
func refresh_stats() -> void:
	var worn: StatBonuses = inventory.total_bonuses()
	worn.add(statuses.bonuses())
	attributes.refresh(character_class, progression.level, worn.attributes)
	attributes.config.apply_base(stats)
	var total: StatBonuses = StatBonuses.new()
	for part: StatBonuses in bonus_sources().values():
		total.add(part)
	stats.set_bonuses(total)
	movement.motor.speed_multiplier = stats.total_move_speed()
	movement.motor.jump_multiplier = stats.total_jump_height()
	movement.motor.fall_multiplier = statuses.fall_scale() * stats.total_fall()
	movement.motor.gravity_multiplier = stats.total_gravity()
	movement.motor.wall_jump_price = stats.total_wall_jump_price()


## What adds to the stats, in order: attributes, gear (items and sets), buffs, the class action.
## The stats page lists them, so it always agrees with [method refresh_stats]. Changes nothing.
func bonus_sources() -> Dictionary[String, StatBonuses]:
	var sources: Dictionary[String, StatBonuses] = {
		"attributes": attributes.bonuses(),
		"gear": inventory.total_bonuses(),
		"buffs": statuses.bonuses(),
	}
	if action.action != null and action.action.bonuses != null:
		var strength: float = 1.0
		for part: StatBonuses in sources.values():
			strength += part.action_strength
		sources[action.action.display_name] = action.action.bonuses.scaled(strength, strength)
	return sources


func _apply_commands() -> void:
	var commands: Array[InventoryCommand] = _commands
	_commands = []
	for command: InventoryCommand in commands:
		if command.type == InventoryCommand.Type.USE:
			hotbar.use_item(command.uid)
		else:
			inventory.apply(command)


func _apply_merchant_commands() -> void:
	var commands: Array[MerchantCommand] = _merchant_commands
	_merchant_commands = []
	for command: MerchantCommand in commands:
		if is_instance_valid(command.merchant):
			command.merchant.handle(self, command)


func _on_died() -> void:
	down_left = down_times[mini(downs, down_times.size() - 1)]
	downs += 1
	revive_progress = 0.0
	_is_helped = false
	_help_left = 0.0
	_may_give_up = false
	is_giving_up = false
	trading.cancel()
	casting.cancel()
	combat.reset()
	block.reset()
	downed.emit()


## Stunned: the rest of the tick gets no direction, buttons or presses, and every press so far is used
## up, so none becomes a jump, an attack or a dash. Casting ends without a spell. Pushes still throw.
func _stunned_frame(frame: InputFrame) -> InputFrame:
	casting.cancel()
	input_buffer.consume_all()
	var still: InputFrame = InputFrame.new()
	still.tick = frame.tick
	still.aim = frame.aim
	still.look = frame.look
	still.view = frame.view
	return still


## Down: no moving, attacking or casting, only falling and waiting. An ally holding interact on this
## player in every tick gets them up; letting go starts over.
func _advance_downed(frame: InputFrame, delta: float) -> void:
	var still: InputFrame = InputFrame.new()
	still.tick = frame.tick
	still.aim = frame.aim
	still.look = frame.look
	still.view = frame.view
	if is_gone:
		# What is left of it lies there; out of the world it stops falling.
		_gone_for += delta
		if _gone_for < GONE_FALL:
			movement.step(still, delta)
		tick += 1
		return
	movement.step(still, delta)
	revive_progress = revive_progress + delta if _is_helped or _help_left > 0.0 else 0.0
	_is_helped = false
	_help_left = maxf(_help_left - delta, 0.0)
	var holds: bool = frame.is_held(InputActions.INTERACT)
	is_giving_up = holds and _may_give_up
	_may_give_up = _may_give_up or not holds
	down_left = maxf(down_left - delta * (give_up_speed if is_giving_up else 1.0), 0.0)
	if revive_progress >= revive_time:
		down_left = 0.0
		revive_progress = 0.0
		stats.revive(revive_share)
		revived.emit()
	elif down_left <= 0.0:
		_perish()
	tick += 1


## The character is gone for good: it stays dead where it is (see [member is_gone]) until the player goes
## on as another one: a class or saved character chosen, or a respawn, which makes a new one of the same
## class at level 1.
func _perish() -> void:
	_perish_queued = false
	if is_gone:
		return
	perishing.emit()
	down_left = 0.0
	revive_progress = 0.0
	is_giving_up = false
	statuses.clear()
	if not stats.is_dead():
		stats.die()
		down_left = 0.0
	is_gone = true
	_gone_for = 0.0
	perished.emit()


func _respawn() -> void:
	_respawn_queued = false
	down_left = 0.0
	revive_progress = 0.0
	is_giving_up = false
	global_transform = _spawn_transform
	reset_physics_interpolation()
	movement.reset()
	statuses.clear()
	trading.cancel()
	casting.cancel()
	hotbar.reset()
	action.reset()
	effects.reset()
	combat.reset()
	block.reset()
	input_buffer.clear()
	stats.reset()
	respawned.emit()


## A new character of a class: level 1 and its starting items.
func _become(new_class: CharacterClass) -> void:
	var special: SpecialData = _queued_special
	_queued_class = null
	_queued_special = null
	_start_character(new_class)
	for starting: StartingItem in new_class.starting_items:
		if starting.in_bag:
			inventory.pick_up(ItemInstance.create(starting.item))
		else:
			inventory.wear_new(ItemInstance.create(starting.item), starting.slot)
	if special != null:
		inventory.wear_new(ItemInstance.create(special), Equipment.Slot.SPECIAL)
	refresh_stats()
	stats.reset()


## A saved character, at the spawn.
func _play(save: CharacterSave) -> void:
	_queued_save = null
	_respawn()
	_start_character(save.character_class)
	progression.restore(save.level, save.xp, save.renown)
	attributes.oozes = AttributeValues.new().plus(save.oozes)
	records.damage_dealt = save.damage_dealt
	records.monsters_killed = save.monsters_killed
	records.bosses_killed = save.bosses_killed
	records.distance_walked = save.distance_walked
	records.kills = save.kills.duplicate()
	records.drops = save.drops.duplicate()
	records.consumables_dropped = save.consumables_dropped
	inventory.restore(save.worn, save.bag, save.chests)
	refresh_stats()
	stats.reset()


## Ends what belonged to the character before: items, level, oozes, records and builds go.
func _start_character(new_class: CharacterClass) -> void:
	is_gone = false
	downs = 0
	character_class = new_class
	for own: Build in Build.all_of(self):
		own.tear_down()
	trading.cancel()
	statuses.clear()
	combat.reset()
	block.reset()
	inventory.clear()
	inventory.character_class = new_class.id
	progression.reset()
	records.reset()
	attributes.clear_oozes()
	action.set_action(new_class.action)
	class_changed.emit(new_class)


func _on_equipment_changed(slot: Equipment.Slot, _item: ItemInstance) -> void:
	refresh_stats()
	effects.refresh(inventory, statuses)
	if slot == Equipment.Slot.SPECIAL or slot in Hotbar.SLOTS:
		casting.learn(inventory.equipment)
	# A scroll used up by its own cast keeps what it primed.
	if slot == Equipment.Slot.SPECIAL:
		combat.clear_primed()


func _on_statuses_changed(_status: StatusData) -> void:
	refresh_stats()
	effects.refresh(inventory, statuses)


## What a level adds to the maximum is also added to the current values.
func _on_level_changed(_level: int) -> void:
	var health_before: float = stats.total_max_health()
	var gloop_before: float = stats.total_max_gloop()
	refresh_stats()
	stats.heal(stats.total_max_health() - health_before)
	stats.add_gloop(stats.total_max_gloop() - gloop_before)
