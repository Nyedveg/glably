class_name StatusData
extends Resource
## A buff or debuff that lasts for a while. Getting it again starts its time anew.

@export var id: StringName = &""
@export var display_name: String = ""
## Seconds.
@export var duration: float = 5.0
## Shown as a buff, not as a debuff.
@export var is_good: bool = false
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

@export_group("Hiding")
## Enemies do not see it. Ends with the next attack.
@export var is_invisible: bool = false
## The next attack is a critical hit, and ends this.
@export var sure_critical: bool = false
