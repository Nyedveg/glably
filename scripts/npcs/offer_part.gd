class_name OfferPart
extends Resource
## Something a merchant wants for an offer: an item, how many of it, and the lowest tier that counts.

@export var item: ItemData
@export var count: int = 1
## Optional. Worse tiers do not count.
@export var lowest: ItemQuality
