class_name StatusData
extends Resource
## A buff or debuff that lasts for a while. Getting it again starts its time anew.

@export var id: StringName = &""
@export var display_name: String = ""
## Seconds.
@export var duration: float = 5.0
## Getting it again adds a stack, up to this many; all of them run out together. 1 for none. Its bonuses count
## once per stack.
@export_range(1, 99) var max_stacks: int = 1
## Shown as a buff, not as a debuff.
@export var is_good: bool = false
## The rest of one of the carrier's own effects: [member StatBonuses.status_resistance] does not shorten it.
@export var is_rest: bool = false
## No word floats up when it starts, for those that come and go all the time.
@export var is_quiet: bool = false
## Its picture, a name from [StatIcon]. Empty for a plain mark.
@export var icon: StringName = &""
## Optional.
@export var bonuses: StatBonuses
## Optional. Runs meanwhile, on players only.
@export var effect: ItemEffect

@export_group("Damage over time")
## Per second. 0 for none.
@export var damage: float = 0.0
@export var damage_type: DamageType.Kind = DamageType.Kind.POISON
## Share of the carrier's current health taken per second instead, when that is more (Bloodletting).
@export_range(0.0, 1.0, 0.01) var health_share: float = 0.0
## Metres: with every portion of damage it passes itself on to the carrier's allies this near, so a
## crowd keeps it going (Infection). 0 for none.
@export var spread_radius: float = 0.0

@export_group("Other")
## Health per second, times the power it was given with. 0 for none.
@export var healing: float = 0.0
## Enemies with it go after whoever gave it, see [method Statuses.taunter].
@export var is_taunt: bool = false
## Gravity while falling, and the highest fall speed, relative to normal.
@export_range(0.05, 1.0, 0.05) var fall_scale: float = 1.0
## Stunned: no walking, jumping or attacking, and enemies and turrets stand still. It can still be
## thrown, as hard as ever.
@export var is_stun: bool = false
## Silenced: no gloop can be spent, so no spells, magic weapons, gloop-costing actions, wall jumps or
## blocking (see [method Stats.spend_gloop]).
@export var is_silence: bool = false

@export_group("Hiding")
## Enemies do not see it. Ends with the next attack.
@export var is_invisible: bool = false
## The next attack is a critical hit, and ends this.
@export var sure_critical: bool = false


## Returns a copy whose bonuses are as large as a tier makes them.
func at_tier(quality: ItemQuality) -> StatusData:
	var copy: StatusData = duplicate() as StatusData
	copy.bonuses = bonuses.scaled(quality.multiplier, quality.share_multiplier)
	return copy
