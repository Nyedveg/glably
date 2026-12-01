class_name CharacterClass
extends Resource
## A class: its shape and what it begins with. All classes share the same collider, so the
## shape is only looks.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var starting_items: Array[StartingItem] = []
## Specials a new character chooses one of before it starts (the class selection's second step), worn
## from the start. Only those the class can use with its starting weapons.
@export var starting_specials: Array[SpecialData] = []
## Attributes at the highest level, without gear.
@export var max_attributes: AttributeValues
## The default ability.
@export var action: ClassAction

@export_group("Looks")
## Scene with a [MeshInstance3D] called "Body". The feet are at 0 and +Z is forward.
@export var body: PackedScene
@export var hat_height: float = 1.0
## Points inside the body for the three accessory slots, in the same space.
@export var accessory_points: Array[Vector3] = [
	Vector3(-0.2, 0.42, 0.14), Vector3(0.21, 0.68, 0.04), Vector3(0.02, 0.5, -0.24),
]
## How far accessories may drift from their points without leaving the body.
@export var accessory_room: float = 0.1
@export var accessory_scale: float = 1.0
