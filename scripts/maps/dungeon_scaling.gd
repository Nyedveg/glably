class_name DungeonScaling
extends Resource
## How a dungeon grows with the players in it: every enemy and boss gets more health, rests less between
## attacks and deals a little more damage, heavier enemies (see [member Enemy.weight]) are rolled more
## often, and more drops.

## Per player beyond the first: share of health added, of damage, and of attack speed (only the rests
## between attacks; windups and warnings stay).
@export var health_per_player: float = 0.5
@export var damage_per_player: float = 0.1
@export var pace_per_player: float = 0.15
## Per player beyond the first: share of a boss's health added. All fight it at once, so it grows a whole share.
@export var boss_health_per_player: float = 1.0
## Per player beyond the first: how much likelier each point of weight above 1 makes an enemy.
@export var quality_per_player: float = 0.1
## Per player beyond the first: share of drops added, since all share one pile. A guess.
@export var drops_per_player: float = 0.35


## Health of an enemy for [param players], as a factor.
func health_factor(players: int) -> float:
	return 1.0 + health_per_player * maxi(players - 1, 0)


## Health of a boss for [param players], as a factor.
func boss_health_factor(players: int) -> float:
	return 1.0 + boss_health_per_player * maxi(players - 1, 0)


## Damage an enemy adds for [param players], as a share (0.2 is 20% more).
func damage_bonus(players: int) -> float:
	return damage_per_player * maxi(players - 1, 0)


## How much faster an enemy's rests between attacks run out for [param players], as a share.
func pace_bonus(players: int) -> float:
	return pace_per_player * maxi(players - 1, 0)


## How much more drops, as a share.
func drops_bonus(players: int) -> float:
	return drops_per_player * maxi(players - 1, 0)


## How often an enemy of [param weight] is rolled against others: 1 / weight alone, and more for heavy
## ones with every player.
func chance_of(weight: int, players: int) -> float:
	return pow(1.0 + quality_per_player * maxi(players - 1, 0), maxi(weight, 1) - 1) / maxi(weight, 1)


## Rolls one of [param weights] (the weights of a pool, in order) with [param random].
func pick(weights: Array[int], players: int, random: RandomNumberGenerator) -> int:
	var chances: PackedFloat32Array = []
	for weight: int in weights:
		chances.append(chance_of(weight, players))
	return random.rand_weighted(chances)
