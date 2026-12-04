class_name VaultChest
extends Interactable
## One chest of the estate's vault. The interact key opens the inventory with this chest beside it (the
## [GameShell] listens), and every player finds their own things in it: the first chests are the character's
## own, the others are shared by every character of the machine ([method Inventory.chests]).

## Which of the player's chests it is.
@export var chest: int = 0
