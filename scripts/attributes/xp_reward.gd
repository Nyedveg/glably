class_name XpReward
extends Node
## Gives experience to the last attacker when its sibling [Stats] dies.

@export var amount: float = 25.0


func _ready() -> void:
	var stats: Stats = Stats.find_in(get_parent())
	stats.died.connect(_on_died.bind(stats))


func _on_died(stats: Stats) -> void:
	var attacker: Node3D = stats.get_last_attacker()
	var progression: Progression = Progression.find_in(attacker) if attacker != null else null
	if progression != null:
		progression.add_xp(amount)
