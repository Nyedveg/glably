class_name MarkEffect
extends ItemEffect
## The marks of the Marked Deck. Cards put them on enemies, where they stack; every weapon hit of the wearer
## on a marked enemy sets off one of them for arcane damage, and [MarkSpell] sets off all of them, wherever
## they are. While they are out, each gives its wearer a stack of [member streak].

@export var mark: StatusData
## What the wearer has meanwhile, a stack for every mark out.
@export var streak: StatusData
## Damage of one mark, before tier and attributes.
@export var damage: float = 8.0
@export var scaling: AttributeValues
## Only looks: the burst of a mark.
@export var colors: PackedColorArray = PackedColorArray([Color(0.96, 0.9, 1.0), Color(0.78, 0.5, 1.0), Color(0.3, 0.16, 0.45)])

## Everyone who may carry a mark of the wearer.
var _marked: Array[Statuses] = []


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	player.records.hit_one.connect(_on_hit)


func leave() -> void:
	player.records.hit_one.disconnect(_on_hit)
	_marked.clear()
	player.statuses.remove(streak.id)


func reset() -> void:
	_marked.clear()


func step(_frame: InputFrame, _delta: float) -> void:
	var count: int = 0
	for i: int in range(_marked.size() - 1, -1, -1):
		var here: int = _marks_on(_marked[i]) if is_instance_valid(_marked[i]) else 0
		count += here
		if here == 0:
			_marked.remove_at(i)
	if count > 0 or player.statuses.has(streak.id):
		player.statuses.set_stacks(streak, count)


func _on_hit(hit: Hit, victim: Stats) -> void:
	var statuses: Statuses = Statuses.find_in(victim.get_parent())
	if statuses == null:
		return
	if hit.status != null and hit.status.id == mark.id:
		if not statuses in _marked:
			_marked.append(statuses)
	elif hit.is_weapon and _marks_on(statuses) > 0:
		_set_off(statuses, 1)


## Damage of one mark. [param attributes] may be null.
func damage_for(for_quality: ItemQuality, attributes: AttributeValues) -> float:
	return (damage + (scaling.dot(attributes) if scaling != null and attributes != null else 0.0)) * for_quality.multiplier


## Sets off every mark of the wearer, wherever it is. Returns how many there were.
func set_off_all() -> int:
	var count: int = 0
	for statuses: Statuses in _marked.duplicate():
		if is_instance_valid(statuses) and _marks_on(statuses) > 0:
			count += _marks_on(statuses)
			_set_off(statuses, _marks_on(statuses))
	return count


func _marks_on(statuses: Statuses) -> int:
	return statuses.stacks_of(mark.id, player)


## Several marks at once are one hit, as strong as all of them.
func _set_off(statuses: Statuses, count: int) -> void:
	statuses.use_up(mark.id, count)
	var body: Node3D = statuses.get_parent() as Node3D
	var center: Vector3 = HitQuery.center_of(body)
	var factor: float = player.combat.roll_critical()
	WorldLink.explode(player.get_parent(), center, 0.35 + 0.08 * count, colors)
	statuses.stats.take_hit(Hit.make(damage_for(quality, player.attributes.total) * count * factor, DamageType.Kind.ARCANE, center, player, factor > 1.0))
