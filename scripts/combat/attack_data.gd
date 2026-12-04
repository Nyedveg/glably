class_name AttackData
extends Resource
## Timing and effect of one attack. Either melee (a hit shape) or a projectile.

enum Shape {
	## Sphere in front of the body.
	FRONT,
	## Sphere around the body.
	AROUND,
}

@export var display_name: String = ""
@export var damage: float = 10.0
## Only for melee; a projectile has its own.
@export var damage_type: DamageType.Kind = DamageType.Kind.PHYSICAL
## Speed given to everything around a melee attack. 0 for none.
@export var knockback: float = 0.0
## Gloop spent when the attack starts. For attacks of weapons; spells have their own.
@export var gloop_cost: float = 0.0

## Optional. What whoever is hit gets.
@export var status: StatusData
## Chance of [member status], and of the chain, on each hit. Rolled with the seeded generator of
## critical hits.
@export_range(0.0, 1.0, 0.01) var status_chance: float = 1.0

## How much stronger the damage of [member status], or of the status of its puddle, is per point of the
## thrower's Viscosity: 0.02 makes 50 points double it.
@export var status_per_viscosity: float = 0.0

@export_group("Chain")
## On a hit, also hits up to this many other enemies near the target, in its sight. 0 for none.
## Chained hits jump no further and give no status.
@export var chain_count: int = 0
## Metres from the target.
@export var chain_radius: float = 4.0
## Share of the hit's damage each chained hit deals, of the same type.
@export var chain_share: float = 0.5

@export_group("Scaling")
## Damage added per point of each attribute, instead of the weapon's.
@export var scaling: AttributeValues
## How much of the scaling this attack uses.
@export var scaling_share: float = 1.0

@export_group("Timing")
## Seconds before the hit or shot. Attack speed shortens all three.
@export var windup: float = 0.1
## Seconds a melee attack can hit.
@export var active: float = 0.1
## Seconds before the next attack.
@export var recovery: float = 0.2
## Seconds after it starts before it can start again, whatever the attack speed. 0 for none.
@export var cooldown: float = 0.0

@export_group("Melee")
@export var shape: Shape = Shape.FRONT
## Distance of the hit sphere in front of the body.
@export var reach: float = 1.1
@export var radius: float = 0.8
## Flurry: the active time hits each target up to this many times, evenly spaced.
@export_range(1, 12) var hits: int = 1
## Speed of a step forward when the attack hits. 0 for none.
@export var lunge_speed: float = 0.0
@export var lunge_time: float = 0.12
## Only what is within this angle around the look is hit (the whole angle, in degrees); 0 for the
## whole sphere. With the shape AROUND it is a cone of [member radius] in front, as for channels.
@export_range(0.0, 360.0, 5.0) var cone_angle: float = 0.0

@export_group("Channel")
## Held attacks: after the windup they stay active while the button is held, and everyone in reach can
## be hit again after this many seconds (at normal attack speed and pace). 0 for an attack that is not
## held.
@export var channel_interval: float = 0.0
## Gloop drained per second while it is held; it stops when there is no more.
@export var gloop_per_second: float = 0.0

@export_group("Projectile")
## How many are shot at once, spread evenly over [member spread].
@export_range(1, 9) var projectile_count: int = 1
## Angle between the outermost ones, in degrees.
@export var spread: float = 0.0
## Spreads them over a cone around the aim, one in the middle, instead of a flat fan.
@export var cone: bool = false
## In a cone, how far inside it the outer ones may land at random: 0 keeps them on its edge, 1 lets them
## land anywhere in it. The middle one is always on the aim.
@export_range(0.0, 1.0, 0.05) var scatter: float = 0.0
## If set, the attack shoots this instead of hitting.
@export var projectile: ProjectileData

@export_group("Looks")
## How the hand moves. See [HandMotion].
@export var motion: StringName = &"swing"
## Optional. Something that is only in the hand during the attack.
@export var model: PackedScene
## Optional. Heard when it starts; without one, the player's sound for melee or ranged attacks.
@export var sound: ChipSound
## The sound is heard when the attack strikes, at the end of its windup, instead of when it starts:
## for attacks that wind up long, like a slam.
@export var sound_on_strike: bool = false


## Length of the whole attack.
func duration() -> float:
	return windup + active + recovery


## Type of its damage, whichever way it hits.
func total_type() -> DamageType.Kind:
	return projectile.damage_type if projectile != null else damage_type


## Damage of a direct hit, whichever way it hits, before scaling.
func total_damage() -> float:
	return projectile.damage if projectile != null else damage


## Damage added by attributes. [param weapon_scaling] and [param attributes] may be null.
func scaling_damage(weapon_scaling: AttributeValues, attributes: AttributeValues) -> float:
	var mix: AttributeValues = scaling if scaling != null else weapon_scaling
	if mix == null or attributes == null:
		return 0.0
	return mix.dot(attributes) * scaling_share


## Damage one point of an attribute adds, before the tier: its part of [method scaling_damage].
func scaling_per_point(weapon_scaling: AttributeValues, kind: AttributeValues.Kind) -> float:
	var mix: AttributeValues = scaling if scaling != null else weapon_scaling
	return mix.get_value(kind) * scaling_share if mix != null else 0.0
