class_name WeaponPrimitive
extends Resource
## What a kind of weapon does, shared by every weapon made from it: its attacks, how they move and
## hit, and where the other hand grips it. A [WeaponData] names one and only sets what is its own.
## Files live in [code]res://resources/weapons/[/code].

## The normal attack.
@export var primary: AttackData
## The special attack on the right button, for melee weapons.
@export var special: AttackData
## What [member primary] becomes without enough gloop.
@export var fallback: AttackData
## Where the other hand grips the default model of a two-handed weapon. Zero leaves it free.
@export var off_hand_point: Vector3 = Vector3.ZERO
## The weapon counts as unarmed, so bonuses to unarmed damage apply (claws).
@export var unarmed: bool = false
