class_name MerchantOffer
extends Resource
## One swap a merchant offers: all of what it wants, for one item of a tier.

@export var wants: Array[OfferPart] = []
@export var gives: ItemData
@export var gives_quality: ItemQuality
