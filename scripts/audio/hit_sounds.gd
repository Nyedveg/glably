class_name HitSounds
extends Node
## Sounds of its sibling [Stats]: a hit, a critical hit, a dodge, broken armor, being knocked out.
## Where a hit from somewhere lands it also shows an [Impact]. Put it next to the Stats of anything
## that can be hit, like [DamageNumbers].

@export var hit: ChipSound = preload("res://resources/sounds/hit.tres")
@export var critical: ChipSound = preload("res://resources/sounds/critical.tres")
@export var dodge: ChipSound = preload("res://resources/sounds/dodge.tres")
@export var armor_break: ChipSound = preload("res://resources/sounds/break.tres")
@export var death: ChipSound = preload("res://resources/sounds/death.tres")
## Smaller hits, like most damage over time, make no sound.
@export var least: float = 1.0


func _ready() -> void:
	var stats: Stats = Stats.find_in(get_parent())
	stats.damaged.connect(_on_damaged)
	stats.dodged.connect(func() -> void: _play(dodge))
	stats.swallowed.connect(func() -> void: _play(dodge))
	stats.armor_broken.connect(func() -> void: _play(armor_break))
	stats.died.connect(func() -> void: _play(death))
	stats.struck.connect(_on_struck)


func _on_damaged(amount: float, _type: DamageType.Kind, is_critical: bool) -> void:
	if is_critical:
		_play(critical)
	elif amount >= least:
		_play(hit)


func _on_struck(source: Vector3, type: DamageType.Kind, is_critical: bool) -> void:
	var body: Node3D = get_parent() as Node3D
	Impact.spawn(body.get_parent(), Impact.point_on(body, source), source, DamageType.COLORS[type], is_critical)


## Plays beside the body rather than in it, so it is still heard when the body is freed, like a
## build that falls.
func _play(sound: ChipSound) -> void:
	var body: Node3D = get_parent() as Node3D
	sound.play_at(body.get_parent(), body.global_position)
