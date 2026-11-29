class_name SetAppearance
extends Resource
## How a complete [ItemSet] changes the character. Only looks; what it does is [member ItemSet.buff].

## Replaces the slime of body and default hands. Its "faceted" parameter follows the body. Empty to
## keep the slime.
@export var body_material: ShaderMaterial
## A [SetTrail] that follows the character. Empty for none.
@export var trail: PackedScene
