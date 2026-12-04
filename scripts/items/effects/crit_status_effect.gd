class_name CritStatusEffect
extends ItemEffect
## Every critical hit of an attack of the wearer, whatever it is made with, also gives a status, as strong
## as the item's tier (the Barbed, Ember and Venom Gloves). What the attack itself gives stays.

@export var status: StatusData


func critical(hit: Hit) -> void:
	hit.critical_status = status
	hit.critical_power = quality.multiplier
