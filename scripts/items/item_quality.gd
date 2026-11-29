class_name ItemQuality
extends Resource
## Tier of an item, from F to Void+. Multiplies everything the item gives.

## What stands for the tier. See [TierMark].
enum Symbol { LETTER, TRIANGLE, SQUARE, VOID }

## From worst to best. A new tier is one file here.
const PATHS: Array[String] = [
	"res://resources/qualities/f.tres",
	"res://resources/qualities/e.tres",
	"res://resources/qualities/d.tres",
	"res://resources/qualities/c.tres",
	"res://resources/qualities/b.tres",
	"res://resources/qualities/a.tres",
	"res://resources/qualities/s.tres",
	"res://resources/qualities/ss.tres",
	"res://resources/qualities/triangle.tres",
	"res://resources/qualities/triangle_plus.tres",
	"res://resources/qualities/square.tres",
	"res://resources/qualities/square_plus.tres",
	"res://resources/qualities/void.tres",
	"res://resources/qualities/void_plus.tres",
]

static var _all: Array[ItemQuality] = []

## Name for logs and, for letters, what is drawn.
@export var label: String = ""
@export var symbol: Symbol = Symbol.LETTER
## A plus behind the symbol.
@export var has_plus: bool = false
## The only thing colours of items stand for.
@export var color: Color = Color.WHITE
## Higher is better. The position in [constant PATHS].
@export var rank: int = 0
## What an item of this tier is worth, F being 1: the sum of [member multiplier], [member secondary]
## and [member tertiary]. Every tier is worth about 17% more than the one below; Void+ is 8.
@export var value: float = 1.0
## For the primary line of an item, its damage and its attribute scaling.
@export var multiplier: float = 1.0
## For the secondary line of an item; 0 below C.
@export var secondary: float = 0.0
## For the tertiary line of an item; 0 below S.
@export var tertiary: float = 0.0
## The most percentages may grow, so nothing reaches its limit too early.
@export var share_multiplier: float = 1.0

@export_group("Loot")
## How often it drops, relative to the others.
@export var weight: float = 1.0
## How much luck adds to [member weight]: +100% better drops add the weight this many times.
@export var luck_factor: float = 0.0


## Returns the weight for loot with this much luck. See [method Stats.total_drop_quality].
func weight_with(drop_quality: float) -> float:
	return weight * (1.0 + drop_quality * luck_factor)


## Returns every tier, from worst to best.
static func all() -> Array[ItemQuality]:
	if _all.is_empty():
		for path: String in PATHS:
			_all.append(load(path) as ItemQuality)
	return _all


## Returns the tier of things that were not dropped.
static func lowest() -> ItemQuality:
	return all()[0]
