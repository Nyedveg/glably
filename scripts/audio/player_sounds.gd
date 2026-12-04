class_name PlayerSounds
extends Node
## The sounds of one player: moving, charging, attacking, blocking, casting, items and levels. Only listens to
## signals and reads state, like every other look. Hits on the player are [HitSounds].

@export var player: Player
@export var jump: ChipSound = preload("res://resources/sounds/jump.tres")
## A jump in the air (a double or wall jump) is this much higher, and each further one before landing
## this much higher again, without end (a whole tone).
@export var air_jump_pitch: float = 1.25
@export var air_jump_step: float = 1.1225
## While a class action charges (the Tank's high jump) a hum rises from the low to the high pitch; a
## charged jump launches with its own sound instead of the jump.
@export var charge: ChipSound = preload("res://resources/sounds/charge.tres")
@export var charge_low_pitch: float = 0.7
@export var charge_high_pitch: float = 1.6
@export var charged_jump: ChipSound = preload("res://resources/sounds/charged_jump.tres")
## Landings: softer ones are quieter and higher, harder ones louder and lower, the hardest also thud.
@export var land: ChipSound = preload("res://resources/sounds/land.tres")
@export var land_heavy: ChipSound = preload("res://resources/sounds/land_heavy.tres")
## Landings slower than this make no sound, in m/s; from the full speed on they are as loud and low
## as they get. Hard ones ([member MovementConfig.hard_landing_speed]) also thud.
@export var land_speed: float = 3.0
@export var land_full_speed: float = 20.0
## Volume added to the softest and the hardest landing, in dB.
@export var land_soft_db: float = -12.0
@export var land_hard_db: float = -4.0
## Pitch of the softest and the hardest landing.
@export var land_soft_pitch: float = 1.25
@export var land_hard_pitch: float = 0.75
@export var dash: ChipSound = preload("res://resources/sounds/dash.tres")
## A loop heard for as long as a slide lasts, on the ground or down a wall.
@export var slide: ChipSound = preload("res://resources/sounds/slide.tres")
## Pitch of a slide at rest and from this speed on, in m/s. Down a wall it has its own.
@export var slide_slow_pitch: float = 0.85
@export var slide_fast_pitch: float = 1.25
@export var slide_full_speed: float = 18.0
@export var wall_slide_pitch: float = 0.8
## Seconds a slide takes to fall silent once it ends.
@export var slide_fade: float = 0.12
## Heard where the other player is when they are poked.
@export var poke: ChipSound = preload("res://resources/sounds/poke.tres")
## Attacks without a sound of their own: melee ones and ranged ones.
@export var swing: ChipSound = preload("res://resources/sounds/swing.tres")
@export var shot: ChipSound = preload("res://resources/sounds/shot.tres")
@export var block: ChipSound = preload("res://resources/sounds/block.tres")
@export var shield_break: ChipSound = preload("res://resources/sounds/break.tres")
@export var token: ChipSound = preload("res://resources/sounds/token.tres")
## Each further token of a command is this much higher.
@export var token_step: float = 0.08
@export var spell: ChipSound = preload("res://resources/sounds/spell.tres")
## A spell or an attack without the gloop for it.
@export var fizzle: ChipSound = preload("res://resources/sounds/fizzle.tres")
## Something refused, like a spell's key in the hotbar, which only says how to cast it.
@export var deny: ChipSound = preload("res://resources/sounds/deny.tres")
## A loop for as long as a held attack streams (a tome's), higher for some damage types.
@export var stream: ChipSound = preload("res://resources/sounds/stream.tres")
@export var stream_pitches: Dictionary[DamageType.Kind, float] = {
	DamageType.Kind.FROST: 1.25, DamageType.Kind.LIGHTNING: 1.5, DamageType.Kind.ARCANE: 0.8,
}
@export var stream_fade: float = 0.1
@export var pick_up: ChipSound = preload("res://resources/sounds/pick_up.tres")
@export var equip: ChipSound = preload("res://resources/sounds/equip.tres")
@export var drop: ChipSound = preload("res://resources/sounds/drop.tres")
@export var gulp: ChipSound = preload("res://resources/sounds/gulp.tres")
@export var level_up: ChipSound = preload("res://resources/sounds/level_up.tres")
@export var revive: ChipSound = preload("res://resources/sounds/spell.tres")
## An emote, each at its pitch.
@export var emote: ChipSound = preload("res://resources/sounds/poke.tres")
@export var emote_pitches: Dictionary[Emote.Kind, float] = {
	Emote.Kind.WAVE: 1.3, Emote.Kind.HOP: 1.6, Emote.Kind.SAD: 0.6, Emote.Kind.DANCE: 1.0,
}

var _level: int = 1
## Jumps in the air since the last landing.
var _air_jumps: int = 0
## Set by a charged jump, whose launch the jump sound gives way to.
var _launched: bool = false
## The charge hum while it plays.
var _charge_player: AudioStreamPlayer3D
## The slide sound while it plays or fades, and how loud it still is, from 1 to 0.
var _slide_player: AudioStreamPlayer3D
var _slide_gain: float = 0.0
## The stream of a held attack while it plays or fades, and how loud it still is.
var _stream_player: AudioStreamPlayer3D
var _stream_gain: float = 0.0


func _ready() -> void:
	# The motor and the other parts exist once the whole player is ready.
	await player.ready
	_level = player.progression.level
	var motor: MovementMotor = player.movement.motor
	motor.jumped.connect(_on_jumped)
	motor.wall_jumped.connect(func(_normal: Vector3) -> void: _air_jump())
	motor.landed.connect(_on_landed)
	player.action.used.connect(_on_action_used)
	player.respawned.connect(func() -> void: _air_jumps = 0)
	motor.dashed.connect(func(_direction: Vector2) -> void: dash.play(player))
	player.combat.attack_started.connect(_on_attack_started)
	player.combat.attack_struck.connect(_on_attack_struck)
	player.combat.starved.connect(func() -> void: fizzle.play(player))
	player.block.blocked.connect(func(_amount: float) -> void: block.play(player))
	player.block.broken.connect(func() -> void: shield_break.play(player))
	player.casting.tokens_changed.connect(_on_tokens_changed)
	player.casting.spell_cast.connect(func(_spell: Spell) -> void: spell.play(player))
	player.casting.cast_failed.connect(func(_spell: Spell) -> void: fizzle.play(player))
	player.interactor.took.connect(func(_item: ItemInstance) -> void: pick_up.play(player))
	player.interactor.poked.connect(func(other: Player) -> void: poke.play(other))
	player.inventory.equipment_changed.connect(_on_equipment_changed)
	player.inventory.dropped.connect(func(_item: ItemInstance) -> void: drop.play(player))
	player.hotbar.used.connect(func(_index: int) -> void: gulp.play(player))
	player.hotbar.refused.connect(func() -> void: deny.play(player))
	player.progression.level_changed.connect(_on_level_changed)
	player.revived.connect(func() -> void: revive.play(player))
	player.emoted.connect(func(kind: Emote.Kind) -> void: emote.play(player, emote_pitches.get(kind, 1.0)))


func _process(delta: float) -> void:
	if player.movement == null:
		return
	_update_charge()
	_update_stream(delta)
	var state: StringName = player.movement.current
	var on_wall: bool = state == MovementState.WALL_SLIDE
	if (state == MovementState.SLIDE or on_wall) and not player.is_downed():
		if not is_instance_valid(_slide_player):
			_slide_player = slide.play(player)
		_slide_gain = 1.0
		if _slide_player != null:
			var share: float = clampf(player.movement.motor.horizontal_velocity().length() / slide_full_speed, 0.0, 1.0)
			_slide_player.pitch_scale = wall_slide_pitch if on_wall else lerpf(slide_slow_pitch, slide_fast_pitch, share)
	elif is_instance_valid(_slide_player):
		_slide_gain -= delta / slide_fade
		if _slide_gain <= 0.0:
			_slide_player.queue_free()
			_slide_player = null
			return
	if is_instance_valid(_slide_player):
		_slide_player.volume_db = slide.volume_db + linear_to_db(maxf(_slide_gain, 0.001))


## The loop of a held attack: on while it streams, fading out after.
func _update_stream(delta: float) -> void:
	var combat: CombatController = player.combat
	if combat.is_channelling() and not player.is_downed():
		if not is_instance_valid(_stream_player):
			_stream_player = stream.play(player, stream_pitches.get(combat.current.damage_type, 1.0))
		_stream_gain = 1.0
	elif is_instance_valid(_stream_player):
		_stream_gain -= delta / stream_fade
		if _stream_gain <= 0.0:
			_stream_player.queue_free()
			_stream_player = null
			return
	if is_instance_valid(_stream_player):
		_stream_player.volume_db = stream.volume_db + linear_to_db(maxf(_stream_gain, 0.001))


## Returns true while a held attack's stream is heard.
func is_stream_heard() -> bool:
	return is_instance_valid(_stream_player) and _stream_gain >= 1.0


## Returns true while the slide sound plays.
func is_sliding_heard() -> bool:
	return is_instance_valid(_slide_player) and _slide_gain >= 1.0


## Pitch of the next jump in the air.
func air_pitch() -> float:
	return air_jump_pitch * pow(air_jump_step, _air_jumps)


## Returns true while the charge hum plays.
func is_charge_heard() -> bool:
	return is_instance_valid(_charge_player)


func _on_jumped() -> void:
	if _launched:
		_launched = false
	elif player.touches_floor():
		jump.play(player)
	else:
		_air_jump()


func _air_jump() -> void:
	jump.play(player, air_pitch())
	_air_jumps += 1


func _on_action_used() -> void:
	if player.action.action is ChargedJumpAction:
		charged_jump.play(player)
		_launched = true


## The hum follows the charge and stops with it.
func _update_charge() -> void:
	var share: float = player.action.charge()
	if share > 0.0 and not player.is_downed():
		if not is_instance_valid(_charge_player):
			_charge_player = charge.play(player)
		if _charge_player != null:
			_charge_player.pitch_scale = lerpf(charge_low_pitch, charge_high_pitch, share)
	elif is_instance_valid(_charge_player):
		_charge_player.queue_free()
		_charge_player = null


func _on_landed(impact_speed: float) -> void:
	_air_jumps = 0
	if impact_speed < land_speed:
		return
	var share: float = clampf((impact_speed - land_speed) / (land_full_speed - land_speed), 0.0, 1.0)
	land.play(player, lerpf(land_soft_pitch, land_hard_pitch, share), lerpf(land_soft_db, land_hard_db, share))
	if impact_speed >= player.movement.config.hard_landing_speed:
		land_heavy.play(player)


func _on_attack_started(_hand: CombatController.Hand, attack: AttackData) -> void:
	if not attack.sound_on_strike:
		_attack_sound(attack).play(player)


func _on_attack_struck(_hand: CombatController.Hand, attack: AttackData) -> void:
	if attack.sound_on_strike:
		_attack_sound(attack).play(player)


func _attack_sound(attack: AttackData) -> ChipSound:
	if attack.sound != null:
		return attack.sound
	return shot if attack.projectile != null else swing


func _on_tokens_changed(tokens: Array[InputRecord]) -> void:
	if not tokens.is_empty():
		token.play(player, 1.0 + token_step * (tokens.size() - 1))


func _on_equipment_changed(_slot: Equipment.Slot, item: ItemInstance) -> void:
	if item != null:
		equip.play(player)


## Only a level gained by playing; loading a character or starting a new one is silent.
func _on_level_changed(level: int) -> void:
	if level == _level + 1:
		level_up.play(player)
	_level = level
