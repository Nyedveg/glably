class_name TomeData
extends SpecialData
## Holds several scrolls in one slot. A scroll that is written in stays forever, with its tier.

@export var pages: int = 3


## Returns why a scroll cannot be written into this copy, or an empty text if it can.
func reason_against(tome: ItemInstance, scroll: ItemInstance) -> String:
	var writing: SpecialData = scroll.data as SpecialData
	if writing == null or not writing.is_scroll:
		return "Only scrolls can be written in"
	if not classes.all(func(reader: StringName) -> bool: return writing.allows_class(reader)):
		return "Not a scroll for this tome"
	if tome.written.size() >= pages:
		return "No page is left"
	for other: ItemInstance in tome.written:
		if other.data == scroll.data:
			return "Already written"
	return ""
