class_name SkyFireball
extends Node3D
## A green fireball called down from the sky onto a spot (the Novice Necromancer's): a red circle marks
## the spot at once ([Telegraph]), the ball falls into it and bursts after [member delay], hurting every
## player and familiar inside hard and throwing them. Telegraphed, so it hits hard. Counted in physics ticks.

const FIRE: Material = preload("res://resources/materials/soul_fire.tres")

## Seconds from the mark to the burst.
@export var delay: float = Telegraph.TIME
@export var damage: float = 45.0
@export var radius: float = 2.6
## Speed it throws with at its middle (see [method Knockback.explode]).
@export var knockback: float = 13.0
## How high above the spot the ball starts.
@export var drop_height: float = 18.0
## Only looks: the burst.
@export var colors: PackedColorArray = PackedColorArray([Color(0.9, 1, 0.9), Color(0.35, 1, 0.45), Color(0.1, 0.3, 0.12)])

## Who called it down: its team and damage bonuses count, and it is not thrown. May be freed.
var caller: Node3D

var _left: float = 0.0
var _ball: MeshInstance3D


## Marks [param at] (on the ground) and calls a fireball down onto it.
static func call_down(parent: Node, at: Vector3, by: Node3D, settings: SkyFireball = null) -> SkyFireball:
	var fireball: SkyFireball = SkyFireball.new() if settings == null else settings
	fireball.caller = by
	parent.add_child(fireball)
	fireball.global_position = at
	Telegraph.circle(parent, at, fireball.radius, fireball.delay)
	return fireball


func _ready() -> void:
	_left = delay
	_ball = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.7
	sphere.height = 1.4
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = FIRE
	_ball.mesh = sphere
	_ball.position = Vector3.UP * drop_height
	add_child(_ball)
	var flames: SoulFlames = SoulFlames.new()
	flames.area = Vector3(0.6, 0.6, 0.6)
	_ball.add_child(flames)


func _physics_process(delta: float) -> void:
	_left -= delta
	_ball.position = Vector3.UP * (0.7 + (drop_height - 0.7) * maxf(_left / maxf(delay, 0.01), 0.0))
	if _left <= 0.0:
		_burst()


## Where the ball is: for tests and looks.
func ball_height() -> float:
	return _ball.position.y


func _burst() -> void:
	var by: Node3D = caller if is_instance_valid(caller) else null
	var center: Vector3 = global_position + Vector3.UP * 0.6
	for node: Node in get_tree().get_nodes_in_group(Enemy.PREY):
		var body: Node3D = node as Node3D
		if HitQuery.center_of(body).distance_to(center) <= radius + 0.4:
			Stats.find_in(body).take_hit(Hit.make(damage, DamageType.Kind.FIRE, center, by))
	var exclude: Array[RID] = []
	if by is CollisionObject3D:
		exclude.append((by as CollisionObject3D).get_rid())
	Knockback.explode(get_world_3d(), center, radius, knockback, exclude, false)
	Explosion.spawn(get_parent(), center, radius, colors)
	queue_free()
