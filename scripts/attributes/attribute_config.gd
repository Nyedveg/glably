class_name AttributeConfig
extends Resource
## What attributes and levels give. Every number of the attribute system is here or in the
## class resources. Edit the .tres in the inspector, not the code.

@export_group("Levels")
@export_range(1, 100) var max_level: int = 20
## Share of the class maximum at level 1. It grows evenly up to [member max_level].
@export_range(0.0, 1.0, 0.01) var start_share: float = 0.25
## Experience from level 1 to 2.
@export var xp_base: float = 50.0
## How steeply the experience for each level grows.
@export var xp_exponent: float = 1.4

@export_group("Hardness")
@export var base_health: float = 60.0
@export var health_per_point: float = 3.0
## Health per second.
@export var base_health_regen: float = 0.4
@export var health_regen_per_point: float = 0.04
## Share added to the damage one point of armor takes.
@export var armor_strength_per_point: float = 0.02
## Added before the curve, like dodge: 200 points give 50%.
@export var physical_resistance_per_point: float = 0.005
## Share before the curve that gives 50% physical resistance, gear included.
@export_range(0.0, 10.0, 0.01) var physical_resistance_half: float = 1.0

@export_group("Viscosity")
@export var base_gloop: float = 50.0
@export var gloop_per_point: float = 2.0
## Gloop per second.
@export var base_gloop_regen: float = 2.0
@export var gloop_regen_per_point: float = 0.12

@export_group("Dexterity")
@export var move_speed_per_point: float = 0.006
@export var attack_speed_per_point: float = 0.01
## Added before the curve: 0.005 makes 200 points give a share of 1, which the curve turns into 50%.
@export var dodge_per_point: float = 0.005
## Share before the curve that gives 50% dodge, gear included. See [method Stats.soft].
@export_range(0.0, 10.0, 0.01) var dodge_half: float = 1.0

@export_group("Might")
## Size of the body and reach of melee attacks, relative to normal. The collider stays the same.
@export var base_size: float = 0.9
## Might grows the size with diminishing returns: [code]growth * might / (might + half)[/code]. With
## these, 50 Might is 1.35 times normal, 200 is 2 times, and nothing grows past 3.
@export var size_growth: float = 2.12
@export var size_half: float = 186.0
## Damage taken off every hit.
@export var flat_reduction_per_point: float = 0.05
## Share of a hit that flat reduction always leaves.
@export_range(0.0, 1.0, 0.01) var min_hit_share: float = 0.2

@export_group("Luck")
@export var critical_chance_per_point: float = 0.004
## More drops.
@export var drop_amount_per_point: float = 0.005
## Better drops. See [member ItemQuality.luck_factor].
@export var drop_quality_per_point: float = 0.005

@export_group("Elasticity")
## Height of jumps and wall jumps.
@export var jump_height_per_point: float = 0.008
## Strength of the class action.
@export var action_strength_per_point: float = 0.012
## Reach, radius and throwing distance of abilities.
@export var effect_range_per_point: float = 0.005
## Added before the curve, like dodge: 200 points give 50%.
@export var magic_resistance_per_point: float = 0.005
## Share before the curve that gives 50% magic resistance, gear included.
@export_range(0.0, 10.0, 0.01) var magic_resistance_half: float = 1.0


@export_group("Armor")
## Share of the maximum armor gained per second outside of combat.
@export_range(0.0, 2.0, 0.01) var armor_regen_share: float = 0.15
## Seconds without taking or dealing a hit until combat is over.
@export var combat_time: float = 5.0
## Health and gloop come back this many times faster outside of combat.
@export var resting_regen: float = 6.0
## Share before the curve that gives 50% damage reduction. Reserved bonuses are small, so they barely
## bend.
@export_range(0.0, 10.0, 0.01) var damage_reduction_half: float = 1.0


## Returns the share of the class maximum at a level.
func growth(level: int) -> float:
	if max_level <= 1:
		return 1.0
	return lerpf(start_share, 1.0, clampf((level - 1.0) / (max_level - 1.0), 0.0, 1.0))


## Returns the experience needed to leave a level, or 0 at the highest.
func xp_for_level(level: int) -> float:
	return roundf(xp_base * pow(level, xp_exponent)) if level < max_level else 0.0


## Experience for one point of renown at the highest level: as much as the last level took.
func renown_cost() -> float:
	return xp_for_level(max_level - 1)


## Returns what Might adds to the size.
func size_of(might: float) -> float:
	return size_growth * might / (might + size_half) if might > 0.0 and size_half > 0.0 else 0.0


## Returns everything a set of attributes gives.
func bonuses_for(values: AttributeValues) -> StatBonuses:
	var bonuses: StatBonuses = StatBonuses.new()
	bonuses.max_health = values.hardness * health_per_point
	bonuses.health_regen = values.hardness * health_regen_per_point
	bonuses.armor_strength = values.hardness * armor_strength_per_point
	bonuses.physical_resistance = values.hardness * physical_resistance_per_point
	bonuses.max_gloop = values.viscosity * gloop_per_point
	bonuses.gloop_regen = values.viscosity * gloop_regen_per_point
	bonuses.move_speed = values.dexterity * move_speed_per_point
	bonuses.attack_speed = values.dexterity * attack_speed_per_point
	bonuses.dodge_chance = values.dexterity * dodge_per_point
	bonuses.size = base_size - 1.0 + size_of(values.might)
	bonuses.flat_reduction = values.might * flat_reduction_per_point
	bonuses.critical_chance = values.luck * critical_chance_per_point
	bonuses.drop_amount = values.luck * drop_amount_per_point
	bonuses.drop_quality = values.luck * drop_quality_per_point
	bonuses.jump_height = values.elasticity * jump_height_per_point
	bonuses.action_strength = values.elasticity * action_strength_per_point
	bonuses.effect_range = values.elasticity * effect_range_per_point
	bonuses.magic_resistance = values.elasticity * magic_resistance_per_point
	return bonuses


## Writes the base values and limits into [param stats].
func apply_base(stats: Stats) -> void:
	stats.max_health = base_health
	stats.health_regen = base_health_regen
	stats.max_gloop = base_gloop
	stats.gloop_regen = base_gloop_regen
	stats.armor_regen_share = armor_regen_share
	stats.combat_time = combat_time
	stats.resting_regen = resting_regen
	stats.damage_reduction_half = damage_reduction_half
	stats.dodge_half = dodge_half
	stats.min_hit_share = min_hit_share
	stats.magic_resistance_half = magic_resistance_half
	stats.physical_resistance_half = physical_resistance_half
