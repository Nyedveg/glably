class_name SpecialData
extends ItemData
## Decides which special moves a character has. Usually for one class, never visible.
## Commands are shown as arrows, see [CommandArrows]. Its effect is its primary line, so below C it only
## does its thing; its bonuses are the secondary and tertiary lines.

const MAX_MOVES: int = 3

@export_group("Special")
## The subclass it makes of its class while worn, like "Warlock" for the Pact. Empty for none.
@export var subclass: String = ""
## One to three moves. None for things that only have an effect.
@export var moves: Array[Spell] = []
## While worn, scrolls cast from the hotbar are not used up (Arcane Focus).
@export var keeps_scrolls: bool = false

