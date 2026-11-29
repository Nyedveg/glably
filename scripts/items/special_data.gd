class_name SpecialData
extends ItemData
## Decides which special moves a character has. Usually for one class, never visible.
## Commands are shown as arrows, see [CommandArrows]. Its effect is its primary line, so below C it only
## does its thing; its bonuses are the secondary and tertiary lines.

const MAX_MOVES: int = 3

@export_group("Special")
## One to three moves. None for tomes and for things that only have an effect.
@export var moves: Array[Spell] = []
## Can be written into a [TomeData].
@export var is_scroll: bool = false

