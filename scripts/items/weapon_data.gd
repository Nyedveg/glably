class_name WeaponData
extends ItemData
## Something held in a hand. Melee weapons have a special attack on the right button, ranged
## ones zoom, shields block.

enum Grip { ONE_HANDED, TWO_HANDED }
enum Style { MELEE, RANGED, SHIELD }
## What it shoots. See [AmmoEffect].
enum Ammo { NONE, ARROW, BULLET }
## How many normal attacks it makes per second, before attack speed. Each hand swings at the pace of
## its own weapon.
enum Pace { SLUGGISH, SLOW, NORMAL, FAST, VERY_FAST }

## Normal attacks per second at each pace. Normal is 2; the others are the user's shares of it
## (a quarter, half, 150%, double), so the names are definitions, not tuning.
const PACE_RATES: Dictionary[Pace, float] = {
	Pace.SLUGGISH: 0.5,
	Pace.SLOW: 1.0,
	Pace.NORMAL: 2.0,
	Pace.FAST: 3.0,
	Pace.VERY_FAST: 4.0,
}
const PACE_NAMES: Dictionary[Pace, String] = {
	Pace.SLUGGISH: "Sluggish",
	Pace.SLOW: "Slow",
	Pace.NORMAL: "Normal",
	Pace.FAST: "Fast",
	Pace.VERY_FAST: "Very fast",
}

@export_group("Weapon")
## What kind of weapon it is. Its [member primary], [member special], [member fallback] and
## [member off_hand_point] are read where the weapon's own are empty. Read, not copied while loading: an
## exported game may set this before the primitive itself is loaded.
@export var primitive: WeaponPrimitive
## Multiplies the base damage of all its attacks, and what attributes add to them.
@export var damage_factor: float = 1.0
## Multiplies the reach and the radius of its melee attacks.
@export var reach_factor: float = 1.0
@export var grip: Grip = Grip.ONE_HANDED
@export var style: Style = Style.MELEE
@export var ammo: Ammo = Ammo.NONE
## Sets how many normal attacks it makes per second. The timings of its attacks only give their shape:
## all of them, the special attack too, run as much faster or slower as the normal one needs.
@export var pace: Pace = Pace.NORMAL
## Nothing for shields.
@export var primary: AttackData:
	get:
		return primary if primary != null or primitive == null else primitive.primary
## Only used by melee weapons.
@export var special: AttackData:
	get:
		return special if special != null or primitive == null else primitive.special
## What [member primary] becomes without enough gloop. Free. Empty for nothing.
@export var fallback: AttackData:
	get:
		return fallback if fallback != null or primitive == null else primitive.fallback
## Damage added per point of each attribute. Empty for none.
@export var scaling: AttributeValues
## Where the other hand grips a two-handed weapon, in the model's space. Zero leaves it free.
@export var off_hand_point: Vector3 = Vector3.ZERO:
	get:
		return off_hand_point if off_hand_point != Vector3.ZERO or primitive == null else primitive.off_hand_point

@export_group("Shield")
## Angle in front of the body that is covered, in degrees.
@export_range(0.0, 360.0, 5.0) var block_arc: float = 180.0
## Seconds without blocking after a break.
@export var break_cooldown: float = 4.0
## Damage of a shield bash per gloop spent.
@export var bash_ratio: float = 1.0


## Returns true if the weapon needs both hands.
func is_two_handed() -> bool:
	return grip == Grip.TWO_HANDED


## Returns true if it counts as unarmed, so bonuses to unarmed damage apply.
func is_unarmed() -> bool:
	return primitive != null and primitive.unarmed


## Returns how much faster than their timings its attacks run, so that the normal one lasts exactly
## one share of a second its pace gives. 1 without a normal attack (shields).
func pace_factor() -> float:
	return primary.duration() * PACE_RATES[pace] if primary != null and primary.duration() > 0.0 else 1.0


## Returns how often its normal attack hits per second, before attack speed: its pace, or for a held
## attack one hit every interval, which the pace shortens too.
func hit_rate() -> float:
	if primary != null and primary.channel_interval > 0.0:
		return pace_factor() / primary.channel_interval
	return PACE_RATES[pace]


## Returns the damage of a shield bash per gloop.
func bash_ratio_for(quality: ItemQuality) -> float:
	return bash_ratio * quality.share_multiplier
