class_name LooseEffect
extends ItemEffect
## Every push throws the wearer further.

@export_range(1.0, 5.0, 0.1) var factor: float = 2.0


func push_factor() -> float:
	return factor
