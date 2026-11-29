class_name AmmoEffect
extends ItemEffect
## Makes weapons that shoot a kind of ammunition stronger, and can load the next shot with a status.

@export var ammo: WeaponData.Ammo = WeaponData.Ammo.ARROW
## Factor for the damage of such weapons.
@export var factor: float = 1.0
## Optional. The next shot gives this, and ends the status this effect comes from.
@export var status: StatusData
## Only with [member status]: the id of the status this effect comes from.
@export var loaded_by: StringName = &""


func damage_factor(_attack: AttackData) -> float:
	return factor if _fits(player.combat.current_weapon) else 1.0


func shot(weapon: ItemInstance, hit: Hit) -> void:
	if status == null or not _fits(weapon):
		return
	hit.status = status
	hit.status_power = quality.multiplier
	player.statuses.remove(loaded_by)


func _fits(weapon: ItemInstance) -> bool:
	return weapon != null and weapon.data is WeaponData and (weapon.data as WeaponData).ammo == ammo
