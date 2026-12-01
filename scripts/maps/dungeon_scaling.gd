class_name DungeonScaling
extends Resource
## How a dungeon grows with the players in it: every enemy and boss gets more health and deals more
## damage, and heavier enemies (see [member Enemy.weight]) are rolled more often.

## Per player beyond the first: share of health added, and of damage.
@export var health_per_player: float = 0.5
@export var damage_per_player: float = 0.2
## Per player beyond the first: how much likelier each point of weight above 1 makes an enemy.
@export var quality_per_player: float = 0.1


## Health of an enemy for [param players], as a factor.
func health_factor(players: int) -> float:
	return 1.0 + health_per_player * maxi(players - 1, 0)


## Damage an enemy adds for [param players], as a share (0.2 is 20% more).
func damage_bonus(players: int) -> float:
	return damage_per_player * maxi(players - 1, 0)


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
