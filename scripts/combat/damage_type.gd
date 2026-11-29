class_name DamageType
extends RefCounted
## Kinds of damage and how their numbers look. A new type is one line in each table.

enum Kind { PHYSICAL, FIRE, ENVIRONMENT, LIGHTNING, ARCANE, POISON, FROST }

const NAMES: Dictionary[Kind, String] = {
	Kind.PHYSICAL: "physical",
	Kind.FIRE: "fire",
	Kind.ENVIRONMENT: "environment",
	Kind.LIGHTNING: "lightning",
	Kind.ARCANE: "arcane",
	Kind.POISON: "poison",
	Kind.FROST: "frost",
}
const COLORS: Dictionary[Kind, Color] = {
	Kind.PHYSICAL: Color(0.97, 0.97, 1.0),
	Kind.FIRE: Color(1.0, 0.70, 0.22),
	Kind.ENVIRONMENT: Color(0.78, 0.52, 1.0),
	Kind.LIGHTNING: Color(1.0, 0.95, 0.45),
	Kind.ARCANE: Color(0.95, 0.55, 1.0),
	Kind.POISON: Color(0.62, 0.90, 0.25),
	Kind.FROST: Color(0.62, 0.90, 1.0),
}
## Weakened by magic resistance.
const MAGIC: Array[Kind] = [Kind.FIRE, Kind.LIGHTNING, Kind.ARCANE, Kind.FROST]
const OUTLINE: Color = Color(0.10, 0.09, 0.20)
const CRITICAL_OUTLINE: Color = Color(0.64, 0.0, 0.16)


## Returns true for damage that comes as a hit, as opposed to that of the ground or of poison. Only
## that can be dodged or reduced by a flat amount.
static func is_hit(kind: Kind) -> bool:
	return kind != Kind.ENVIRONMENT and kind != Kind.POISON


## Returns true for damage that magic resistance weakens.
static func is_magic(kind: Kind) -> bool:
	return kind in MAGIC
