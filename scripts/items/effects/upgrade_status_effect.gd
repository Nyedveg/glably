class_name UpgradeStatusEffect
extends ItemEffect
## Every [member from] the wearer gives becomes [member to]: Burning becomes Hellfire (Brimstone),
## Poisoned becomes Infected (Plague Bell), Bleeding becomes Bloodletting (Bloodstone).

@export var from: StatusData
@export var to: StatusData


func upgraded(status: StatusData) -> StatusData:
	return to if status != null and status.id == from.id else status
