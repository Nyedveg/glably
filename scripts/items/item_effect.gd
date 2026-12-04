class_name ItemEffect
extends Resource
## Something an item or a complete set changes while it is worn, beyond numbers. Every player runs an
## own copy, which may hold state. Override what is needed; [method enter] and [method leave] mirror
## each other.

## Only for effects of sets, which are shown as a buff.
@export var display_name: String = ""
## Shown on the item card.
@export_multiline var description: String = ""
## Optional scene that shows the effect while it runs. Its root is an [EffectVisual].
@export var visual: PackedScene

var player: Player
## The item it comes from. Null if it comes from a set.
var item: ItemInstance
## Tier of the item, or of the set.
var quality: ItemQuality


## Called once when the item is put on, or the set becomes complete.
func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	player = new_player
	item = new_item
	quality = new_quality


## Returns what the item card says about it. [param _attributes] may be null.
func describe(_for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return [description]


## Called when it is taken off. Must undo everything [method enter] did.
func leave() -> void:
	pass


## Processes one tick. Runs before attacks and movement.
func step(_frame: InputFrame, _delta: float) -> void:
	pass


## Moves what follows the wearer and nothing else, see [method EffectRunner.follow].
func follow(_delta: float) -> void:
	pass


## Stops everything, e.g. on respawn.
func reset() -> void:
	pass


## Factor for the damage of an attack.
func damage_factor(_attack: AttackData) -> float:
	return 1.0


## Returns what punches are replaced by while the hands are empty, or null.
func unarmed_attack() -> AttackData:
	return null


## Called when an attack of [method unarmed_attack] has started.
func used_unarmed() -> void:
	pass


## Called before an attack shoots something. May change the [param _hit].
func shot(_weapon: ItemInstance, _hit: Hit) -> void:
	pass


## Called when an attack has shot something.
func fired(_attack: AttackData, _weapon: ItemInstance, _look: Vector3) -> void:
	pass


## Called when an attack has made a critical hit, before it lands. May change the [param _hit].
func critical(_hit: Hit) -> void:
	pass


## Called when a hit lands on the wearer, with what is left of it after resistances and the shield. Returns
## what armor and health still have to take.
func taken(_hit: Hit, amount: float) -> float:
	return amount


## The status to give instead of [param status] when the wearer gives one, e.g. Hellfire for Burning.
func upgraded(status: StatusData) -> StatusData:
	return status


## Factor for every push the player gets. Values below 1 count as 1: nothing weakens knockback.
func push_factor() -> float:
	return 1.0
