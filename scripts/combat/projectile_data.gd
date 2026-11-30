class_name ProjectileData
extends Resource
## Definition of something that is shot or thrown.

@export var damage: float = 20.0
@export var damage_type: DamageType.Kind = DamageType.Kind.PHYSICAL
@export var speed: float = 40.0
## Downward acceleration.
@export var gravity: float = 0.0
@export var radius: float = 0.1
## Seconds until it disappears (or explodes).
@export var lifetime: float = 4.0
@export var model: PackedScene
## Colour of the fading trail behind it. Transparent for none. Only looks.
@export var trail_color: Color = Color(0.0, 0.0, 0.0, 0.0)
## How many targets it passes through, hitting each once. The world always stops it.
@export_range(0, 9) var pierce: int = 0

## Optional. What it leaves on the ground.
@export var zone: ZoneData
## A line back to the shooter while it flies, like a chain or a rope. It stays while a hook pulls.
@export var tether: bool = false

@export_group("Hitscan")
## Hits at once along a straight line, like a bullet; speed and gravity do not matter then.
@export var hitscan: bool = false
## How far a hitscan shot reaches, in metres.
@export var reach: float = 60.0

@export_group("Hook")
## Seconds in which what it hits directly is thrown to the shooter's feet. 0 for none.
@export var pull_time: float = 0.0
## Speed at which the shooter is thrown to where it lands. 0 for none.
@export var hook_speed: float = 0.0
## Optional. What the shooter gets when thrown there.
@export var hook_status: StatusData

@export_group("Explosion")
## 0 for none.
@export var explosion_radius: float = 0.0
## Share of the damage left at the edge of the explosion.
@export_range(0.0, 1.0, 0.05) var edge_damage: float = 0.3
## Speed given to players and physics objects at the centre of the explosion.
@export var knockback: float = 0.0
