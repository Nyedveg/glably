class_name Familiar
extends Enemy
## A painted creature that fights beside its owner (the Artist's, see [PaintSpell]): a body of its own with
## health, which enemies go for. It moves as [Enemy] does, so it finds its way in a dungeon's rooms, jumps and
## can be thrown and stunned, but it is on the players' side: it keeps near its owner, and goes for enemies
## only while the owner is in combat or down. It mends out of combat. It stays until it falls, unless its owner takes
## the brush off, is gone or leaves it too far behind. Those of one owner keep a little apart.
##
## The plain one, the spider, is this as it is; others change the hooks of [Enemy].

## Looks for what it fights this near its owner.
@export var guard_range: float = 14.0
## Keeps this near its owner, and is gone when further off than [member lost_range].
@export var heel_range: float = 2.6
@export var lost_range: float = 35.0
## Keeps this far from the other familiars of its owner.
@export var spacing: float = 1.4
## Its health grows by this much per point of the owner's Viscosity, its damage by [member damage_scaling]; both
## then with the tier of the brush.
@export var health_per_viscosity: float = 1.5
@export var damage_scaling: float = 0.2
@export var damage_type: DamageType.Kind = DamageType.Kind.ARCANE
## Only looks: the paint it bursts into.
@export var paint_colors: PackedColorArray = PackedColorArray([Color(1.0, 0.95, 0.9), Color(0.95, 0.45, 0.6), Color(0.3, 0.25, 0.65)])

const GROUP: StringName = &"familiars"

var keeper: Player
## Whose it is, for a machine that shows it and does not have that player yet.
var keeper_id: int = 0
## The brush it came from.
var source: ItemInstance
var quality: ItemQuality = ItemQuality.lowest()

var _room_wait: float = 0.0
var _is_leaving: bool = false


## Called before it enters the tree.
func set_up(new_keeper: Player, new_source: ItemInstance) -> void:
	keeper = new_keeper
	source = new_source
	quality = source.quality if source != null else ItemQuality.lowest()
	var stats: Stats = Stats.find_in(self)
	stats.team = keeper.stats.team
	stats.max_health = health_for(stats.max_health, quality, keeper.attributes.total)
	var tag: Ally = get_node("Ally") as Ally
	tag.keeper = keeper
	tag.quality = quality


## Health of one of a tier with the owner's attributes.
func health_for(base: float, for_quality: ItemQuality, attributes: AttributeValues) -> float:
	return (base + attributes.viscosity * health_per_viscosity) * for_quality.multiplier


## Damage of one hit of a tier with the owner's attributes.
func damage_for(for_quality: ItemQuality, attributes: AttributeValues) -> float:
	return (damage + attributes.viscosity * damage_scaling) * for_quality.multiplier


## Returns the familiars of a player, oldest first.
static func all_of(player: Player) -> Array[Familiar]:
	var found: Array[Familiar] = []
	for node: Node in player.get_tree().get_nodes_in_group(GROUP):
		var familiar: Familiar = node as Familiar
		if familiar.keeper == player and not familiar._is_leaving:
			found.append(familiar)
	return found


func _ready() -> void:
	super()
	remove_from_group(MapView.TARGET_GROUP)
	add_to_group(GROUP)
	add_to_group(PREY)
	respawns = false


func _physics_process(delta: float) -> void:
	if not is_down() and not _may_stay():
		leave()
		return
	if is_instance_valid(keeper):
		# It comes back to its owner, as others to their post.
		_post = keeper.global_position
		if global_position.distance_to(_post) > lost_range and not is_down():
			keeper.inventory.message.emit("%s was left behind" % record_name)
			leave()
			return
	_room_wait -= delta
	if _room_wait <= 0.0:
		_room_wait = 0.5
		room = DungeonRoom.room_at(get_tree(), global_position)
	super(delta)


## Gone in a splash of paint.
func leave() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	WorldLink.explode(get_parent(), HitQuery.center_of(self), 0.8, paint_colors)
	queue_free()


func _may_stay() -> bool:
	return (is_instance_valid(keeper) and keeper.is_inside_tree() and not keeper.is_gone
		and (source == null or keeper.inventory.equipment.slot_of(source) >= 0))


## Those it may fight: everything that is no friend and no thing, near its owner while they are in combat or
## down.
func _prey() -> Array[Node3D]:
	var found: Array[Node3D] = []
	if not is_instance_valid(keeper) or not (keeper.stats.is_in_combat() or keeper.is_downed()):
		return found
	for node: Node in get_tree().get_nodes_in_group(MapView.TARGET_GROUP):
		var body: Node3D = node as Node3D
		var stats: Stats = Stats.find_in(body)
		if stats == null or stats.is_dead() or stats.is_ally(_stats.team) or body is Breakable or not body.can_process():
			continue
		var enemy: Enemy = body as Enemy
		if (enemy == null or not enemy.is_rising()) and body.global_position.distance_to(keeper.global_position) <= guard_range:
			found.append(body)
	return found


## It sees for itself.
func _knows_players() -> bool:
	return false


func _wish(target: Node3D) -> Vector2:
	var way: Vector2 = super(target) if target != null else Vector2.ZERO
	if target == null and _flat_distance(_post) > heel_range:
		way = _way_to(_post)
	return (way + _apart()).limit_length(1.0)


## Away from the owner's other familiars that stand too near, more the nearer they are.
func _apart() -> Vector2:
	var away: Vector2 = Vector2.ZERO
	var others: Array[Familiar] = all_of(keeper) if is_instance_valid(keeper) else ([] as Array[Familiar])
	for other: Familiar in others:
		var gap: Vector2 = -_flat_to(other)
		if other == self or gap.length() >= spacing:
			continue
		# Two on one spot go opposite ways.
		var way: Vector2 = gap.normalized() if gap.length() > 0.05 else Vector2.RIGHT.rotated(others.find(self) * 2.0)
		away += way * (1.0 - gap.length() / spacing)
	return away


## The blow is its owner's: experience, records and lifesteal are theirs.
func _strike(target: Node3D) -> void:
	var critical: float = keeper.combat.roll_critical()
	var hit: Hit = Hit.make(damage_for(quality, keeper.attributes.total) * critical, damage_type, HitQuery.center_of(self), keeper, critical > 1.0)
	if status != null:
		hit.status = status
		hit.status_power = quality.multiplier
	Stats.find_in(target).take_hit(hit)
	if knockback > 0.0:
		var away: Vector3 = (target.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
		Knockback.push(target, away.normalized() * knockback + Vector3.UP * knockback * 0.45)


func _on_died() -> void:
	super()
	if NetSession.decides(self):
		leave()


func net_birth() -> Dictionary:
	var data: Dictionary = super()
	data["keeper"] = NetSession.current.id_of(keeper) if is_instance_valid(keeper) else 0
	data["rank"] = quality.rank
	return data


func take_net_birth(data: Dictionary) -> void:
	super(data)
	keeper_id = data["keeper"] if data.get("keeper") is int else 0
	quality = ItemQuality.all()[clampi(data["rank"] if data.get("rank") is int else 0, 0, ItemQuality.all().size() - 1)]
	(get_node("Ally") as Ally).quality = quality


func follow(_delta: float) -> void:
	if keeper == null and keeper_id != 0:
		keeper = NetSession.current.player_of(keeper_id)
		(get_node("Ally") as Ally).keeper = keeper
