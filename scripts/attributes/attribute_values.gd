class_name AttributeValues
extends Resource
## One number per attribute. Used for what a character has, what a class can reach, what gear
## adds, and how strongly a weapon scales with each.

enum Kind { HARDNESS, VISCOSITY, DEXTERITY, MIGHT, LUCK, ELASTICITY }

const NAMES: Dictionary[Kind, String] = {
	Kind.HARDNESS: "Hardness",
	Kind.VISCOSITY: "Viscosity",
	Kind.DEXTERITY: "Dexterity",
	Kind.MIGHT: "Might",
	Kind.LUCK: "Luck",
	Kind.ELASTICITY: "Elasticity",
}
## What each one is about, roughly. The numbers come from [AttributeConfig].
const DESCRIPTIONS: Dictionary[Kind, String] = {
	Kind.HARDNESS: "How tough the slime is: more health, faster healing, armor that holds more, and less physical damage.",
	Kind.VISCOSITY: "How much gloop it holds and how fast it comes back. Magic weapons and the damage of magic abilities grow with it.",
	Kind.DEXTERITY: "Quickness: walking, attacking and dodging. Light weapons, bows and guns grow with it.",
	Kind.MIGHT: "Size and weight: a bigger body and longer reach, and every hit hurts a little less. Heavy weapons grow with it.",
	Kind.LUCK: "Critical hits, and more and better loot.",
	Kind.ELASTICITY: "Bounce: higher jumps, a stronger class action, abilities that reach further, and less magic damage.",
}

@export var hardness: float = 0.0
@export var viscosity: float = 0.0
@export var dexterity: float = 0.0
@export var might: float = 0.0
@export var luck: float = 0.0
@export var elasticity: float = 0.0


## Returns one attribute.
func get_value(kind: Kind) -> float:
	match kind:
		Kind.HARDNESS:
			return hardness
		Kind.VISCOSITY:
			return viscosity
		Kind.DEXTERITY:
			return dexterity
		Kind.MIGHT:
			return might
		Kind.LUCK:
			return luck
	return elasticity


## Changes one attribute.
func set_value(kind: Kind, value: float) -> void:
	match kind:
		Kind.HARDNESS:
			hardness = value
		Kind.VISCOSITY:
			viscosity = value
		Kind.DEXTERITY:
			dexterity = value
		Kind.MIGHT:
			might = value
		Kind.LUCK:
			luck = value
		Kind.ELASTICITY:
			elasticity = value


## Returns the sum of all attributes.
func sum() -> float:
	return hardness + viscosity + dexterity + might + luck + elasticity


## Returns these plus [param other], which may be null.
func plus(other: AttributeValues) -> AttributeValues:
	if other == null:
		return scaled(1.0)
	var result: AttributeValues = AttributeValues.new()
	result.hardness = hardness + other.hardness
	result.viscosity = viscosity + other.viscosity
	result.dexterity = dexterity + other.dexterity
	result.might = might + other.might
	result.luck = luck + other.luck
	result.elasticity = elasticity + other.elasticity
	return result


## Returns these multiplied by a factor.
func scaled(factor: float) -> AttributeValues:
	var result: AttributeValues = AttributeValues.new()
	result.hardness = hardness * factor
	result.viscosity = viscosity * factor
	result.dexterity = dexterity * factor
	result.might = might * factor
	result.luck = luck * factor
	result.elasticity = elasticity * factor
	return result


## Returns the sum of each attribute times its counterpart, e.g. damage from scaling.
func dot(other: AttributeValues) -> float:
	return (hardness * other.hardness + viscosity * other.viscosity + dexterity * other.dexterity
		+ might * other.might + luck * other.luck + elasticity * other.elasticity)


## Returns a number as short text, e.g. "0.25", "2.3" or "10".
static func number(value: float, decimals: int) -> String:
	return String.num(value, decimals).trim_suffix(".0")
