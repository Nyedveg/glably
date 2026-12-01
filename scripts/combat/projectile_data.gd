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
## Seconds it stays stuck in a wall or the floor it hit, or for a hitscan shot its hole. 0 for
## neither. Only looks.
@export var stick_time: float = 0.0
## Hot, warm and dark colour of its explosion and of its cast flash; empty for fire. Only looks.
@export var colors: PackedColorArray = PackedColorArray()
## A burst in [member colors] at the hand when it is shot, like a staff's. Guns flash at the muzzle
## anyway. Only looks.
@export var flash: bool = false
## Turns towards the nearest enemy of its shooter that it can see, up to this much a second (radians);
## 0 for a straight flight. Looks again for one when its target is gone, down or invisible.
@export var homing: float = 0.0
@export var homing_range: float = 14.0

## Optional. What it leaves on the ground.
@export var zone: ZoneData
## A line back to the shooter while it flies, like a chain or a rope. It stays while a hook pulls.
@export var tether: bool = false

@export_group("Range")
## It deals all its damage up to this far from where it was shot, and less beyond, down to
## [member falloff_share] at [member falloff_end] and on: ranged attacks have to come closer to hit hard.
@export var falloff_start: float = 10.0
@export var falloff_end: float = 30.0
@export_range(0.0, 1.0, 0.05) var falloff_share: float = 0.6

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
## The explosion shows as a ring, a shockwave, instead of a ball (the Arcane Staff). Only looks.
@export var shockwave: bool = false
## Share of the damage left at the edge of the explosion.
@export_range(0.0, 1.0, 0.05) var edge_damage: float = 0.3
## Speed given to players and physics objects at the centre of the explosion.
@export var knockback: float = 0.0


## Share of its damage left at [param distance] from where it was shot.
func falloff_at(distance: float) -> float:
	var past: float = clampf((distance - falloff_start) / maxf(falloff_end - falloff_start, 0.01), 0.0, 1.0)
	return lerpf(1.0, falloff_share, past)
