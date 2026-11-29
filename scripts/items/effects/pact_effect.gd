class_name PactEffect
extends ItemEffect
## Empty hands strike with summoned weapons, one after the other.

@export var attacks: Array[AttackData] = []

var _next: int = 0


func reset() -> void:
	_next = 0


func unarmed_attack() -> AttackData:
	return attacks[_next]


func used_unarmed() -> void:
	_next = (_next + 1) % attacks.size()
