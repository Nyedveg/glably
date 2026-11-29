class_name Ambience
extends Node
## A looping sound without a place, heard for as long as this is in the tree, like wind over a map.
## Quitting must stop it first (see [method ChipSound.stop_all]).

@export var sound: ChipSound
@export var volume_db: float = 0.0


func _ready() -> void:
	if sound != null:
		sound.play_flat(self, 1.0, volume_db)
