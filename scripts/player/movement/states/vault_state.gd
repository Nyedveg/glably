class_name VaultState
extends MovementState
## Pulls the body up onto a ledge and over its edge. Started by [method MovementMotor.try_vault].


func next_state(motor: MovementMotor) -> StringName:
	if motor.vault == null:
		return AIRBORNE
	if motor.vault_progress < 1.0:
		return VAULT
	motor.finish_vault()
	return AIRBORNE


func update(motor: MovementMotor) -> void:
	motor.advance_vault()
