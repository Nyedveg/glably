class_name SkullEffect
extends ItemEffect
## Every enemy the wearer kills lets loose a flaming skull from where it fell, at the nearest other
## enemy in sight within the skull's homing range; it homes in and bursts (the Bone Crusher). With
## nobody near, no skull. A kill by a skull sends another.

@export var skull: ProjectileData = preload("res://resources/projectiles/flaming_skull.tres")
@export var damage: float = 15.0
## How far above the middle of the fallen it starts.
@export var rise: float = 0.6


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.records.killed_one.connect(_on_killed)


func leave() -> void:
	player.records.killed_one.disconnect(_on_killed)


func _on_killed(victim: Node) -> void:
	var fallen: Enemy = victim as Enemy
	if fallen == null or not fallen.is_inside_tree():
		return
	var from: Vector3 = HitQuery.center_of(fallen) + Vector3.UP * rise
	var target: Node3D = _nearest_enemy(from, fallen)
	if target == null:
		return
	var way: Vector3 = (HitQuery.center_of(target) - from).normalized()
	Projectile.launch(player.get_parent(), skull, from, from, way, player, Hit.make(damage, DamageType.Kind.FIRE, from, player))


func _nearest_enemy(from: Vector3, fallen: Enemy) -> Node3D:
	var best: Node3D = null
	for body: Node3D in HitQuery.find(player.get_world_3d(), from, skull.homing_range, from, [player.get_rid(), fallen.get_rid()]):
		var stats: Stats = Stats.find_in(body)
		if stats.is_dead() or stats.is_ally(player.stats.team) or body is Breakable:
			continue
		if best == null or body.global_position.distance_to(from) < best.global_position.distance_to(from):
			best = body
	return best
