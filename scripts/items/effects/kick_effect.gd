class_name KickEffect
extends ItemEffect
## Shots of the weapon throw the shooter the other way. Every further shot before touching the
## ground kicks less, so nobody stays up forever.

## Speed of the first kick.
@export var speed: float = 11.0
## Share of the kick that is left for each further shot in the air.
@export_range(0.0, 1.0, 0.05) var air_share: float = 0.5

var _strength: float = 1.0


## Put on in the air, it starts weakened. Otherwise taking it off and on would renew the kick.
func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	if not player.movement.motor.on_floor:
		_strength = air_share


func step(_frame: InputFrame, _delta: float) -> void:
	if player.movement.motor.on_floor:
		_strength = 1.0


func reset() -> void:
	_strength = 1.0


func fired(_attack: AttackData, weapon: ItemInstance, look: Vector3) -> void:
	if weapon == null or weapon.data != item.data:
		return
	Knockback.push(player, -look * speed * _strength)
	_strength *= air_share
