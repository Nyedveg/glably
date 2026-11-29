class_name DebugControls
extends Node
## Debug keys for testing stats, levels, oozes and items. Not part of the simulation.

@export var player: Player
## Opened and closed with F9.
@export var creative: CreativeMenu
@export var damage: float = 10.0
@export var gloop_cost: float = 20.0

var _fill_oozes: bool = false


func _physics_process(_delta: float) -> void:
	if _fill_oozes:
		_fill_oozes = false
		player.attributes.fill_oozes()
		player.refresh_stats()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_damage"):
		player.stats.take_damage(damage, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
	elif event.is_action_pressed(&"debug_spend_gloop"):
		player.stats.spend_gloop(gloop_cost)
	elif event.is_action_pressed(&"debug_reset"):
		player.queue_respawn()
	elif event.is_action_pressed(&"debug_level_up"):
		player.progression.queue_level(player.progression.level + 1)
	elif event.is_action_pressed(&"debug_highest_level"):
		player.progression.queue_level(player.progression.config.max_level)
	elif event.is_action_pressed(&"debug_max_oozes"):
		_fill_oozes = true
	elif event.is_action_pressed(&"debug_creative") and creative != null:
		creative.set_open(not creative.is_open)
