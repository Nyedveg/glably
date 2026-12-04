class_name SpellDetails
extends RefCounted
## The long form of the abilities of a special, a scroll or a cantrip, as parts of its [ItemCard] shown
## while the cast button is held: damage and what a point of each attribute adds to it, ranges and radii,
## times, and at the end what it grows with; everything else always stays the same. Ranges and radii are those
## of this character: all of them grow with its ability range ([method Stats.total_effect_range]). Only
## reads.


## Returns a part for each ability of an item, none for items without any. [param moves] are the card's lines
## for them, in the same order.
static func of(item: ItemInstance, player: Player, moves: Array[ItemCard.Move]) -> Array[ItemCard.Section]:
	var made: Array[ItemCard.Section] = []
	var special: SpecialData = item.data as SpecialData
	var consumable: ConsumableData = item.data as ConsumableData
	if special != null:
		for i: int in special.moves.size():
			made.append(_of_spell(special.moves[i], item, player, moves[i]))
		if special.effect is MarkEffect:
			var marks: MarkEffect = special.effect as MarkEffect
			var each: ItemCard.Section = ItemCard.make_section("Each mark")
			_add_damage(each, DamageType.Kind.ARCANE, marks.damage, marks.scaling, item, player)
			_seconds(each, "Lasts", marks.mark.duration)
			each.rows.append(ItemCard.make_row(&"attack_speed", "While out", "+%d%% attack speed" % roundi(marks.streak.bonuses.attack_speed * 100.0)))
			_add_growth(each, true, true)
			made.append(each)
		if special.effect is PactEffect:
			for attack: AttackData in (special.effect as PactEffect).attacks:
				var section: ItemCard.Section = ItemCard.make_section(attack.display_name)
				_add_attack(section, attack, item, player, false)
				made.append(section)
			_add_growth(made.back(), true, true)
	elif consumable != null and consumable.spell != null:
		made.append(_of_spell(consumable.spell, item, player, moves[0]))
	return made


## How far something shot flies: its own reach, its furthest throw on level ground, or all its time straight on.
static func range_of(projectile: ProjectileData) -> float:
	if projectile.hitscan:
		return projectile.reach
	var straight: float = projectile.speed * projectile.lifetime
	return minf(projectile.speed * projectile.speed / projectile.gravity, straight) if projectile.gravity > 0.0 else straight


static func _of_spell(spell: Spell, item: ItemInstance, player: Player, move: ItemCard.Move) -> ItemCard.Section:
	var section: ItemCard.Section = ItemCard.make_section(spell.display_name)
	section.move = move
	if spell is PrimeAttackSpell:
		var attack: AttackData = (spell as PrimeAttackSpell).attack
		_add_attack(section, attack, item, player)
		_add_growth(section, true, attack.total_damage() > 0.0 or attack.status != null or (attack.projectile != null and attack.projectile.zone != null))
	elif spell is StatusSpell:
		_add_status_spell(section, spell as StatusSpell, item, player)
	elif spell is ZapSpell:
		var zap: ZapSpell = spell as ZapSpell
		_add_damage(section, zap.damage_type, zap.damage, zap.scaling, item, player)
		_metres(section, "Range", zap.reach * player.stats.total_effect_range())
		var targets: ItemCard.Row = ItemCard.make_row(&"person", "Enemies hit", str(zap.target_count(player)))
		targets.note = "%d + %d" % [zap.targets, zap.target_count(player) - zap.targets]
		section.rows.append(targets)
		section.rows.append(ItemCard.make_row(&"viscosity", "Per %d Viscosity" % roundi(zap.viscosity_per_target), "+1 enemy"))
		_add_growth(section, true, true)
	elif spell is MarkSpell:
		section.rows.append(ItemCard.make_row(&"size", "Range", "any"))
	elif spell is PaintSpell:
		_add_familiar(section, spell as PaintSpell, item, player)
	elif spell is BuildSpell:
		_add_build(section, spell as BuildSpell, item, player)
	return section


static func _add_attack(section: ItemCard.Section, attack: AttackData, item: ItemInstance, player: Player, is_thrown: bool = true) -> void:
	var projectile: ProjectileData = player.combat.ability_projectile(attack) if is_thrown and attack.projectile != null else attack.projectile
	if attack.total_damage() > 0.0:
		_add_damage(section, attack.total_type(), attack.total_damage(), attack.scaling, item, player, attack.scaling_share)
	if projectile == null:
		# The hit sphere is as large and as far out as the body is large.
		_metres(section, "Reach", (attack.radius if attack.shape == AttackData.Shape.AROUND else attack.reach + attack.radius) * player.stats.total_size())
	else:
		if attack.projectile_count > 1:
			section.rows.append(ItemCard.make_row(&"damage", "Shots", str(attack.projectile_count)))
		_metres(section, "Range", range_of(projectile))
		if projectile.homing > 0.0:
			_metres(section, "Finds enemies in", projectile.homing_range)
		if projectile.explosion_radius > 0.0:
			_metres(section, "Explosion", projectile.explosion_radius)
			section.rows.append(ItemCard.make_row(&"damage", "At its edge", "%d%%" % roundi(projectile.edge_damage * 100.0)))
		if projectile.knockback > 0.0:
			section.rows.append(ItemCard.make_row(&"move_speed", "Throws", "%s m/s" % AttributeValues.number(projectile.knockback, 1)))
		if projectile.zone != null:
			_metres(section, "Puddle", projectile.zone.radius)
			_seconds(section, "Puddle lasts", projectile.zone.duration)
			_add_status(section, projectile.zone.status, item, player, 1.0, 1.0 + attack.status_per_viscosity * player.attributes.total.viscosity)
			if attack.status_per_viscosity > 0.0:
				section.rows.append(ItemCard.make_row(&"viscosity", "Per Viscosity", "+%d%%" % roundi(attack.status_per_viscosity * 100.0)))
		_add_status(section, projectile.hook_status, item, player)
	_add_status(section, attack.status, item, player)


static func _add_status_spell(section: ItemCard.Section, spell: StatusSpell, item: ItemInstance, player: Player) -> void:
	var who: Dictionary[StatusSpell.Target, String] = {StatusSpell.Target.SELF: "you", StatusSpell.Target.ALLIES: "you, allies", StatusSpell.Target.ENEMIES: "enemies"}
	section.rows.append(ItemCard.make_row(&"person", "On", who[spell.target]))
	if spell.target != StatusSpell.Target.SELF:
		_metres(section, "Range", spell.reach_of(player))
	_add_status(section, spell.status, item, player, spell.duration_scale(item.quality))
	# A status's bonuses stay the same at every tier.
	_add_growth(section, spell.target != StatusSpell.Target.SELF, spell.lasts_by_tier or spell.status.damage > 0.0 or spell.status.healing > 0.0)


## The creature this brush paints, read from its scene.
static func _add_familiar(section: ItemCard.Section, spell: PaintSpell, item: ItemInstance, player: Player) -> void:
	var made: Familiar = spell.familiar_of(item.quality).instantiate() as Familiar
	var attributes: AttributeValues = player.attributes.total
	section.rows.append(ItemCard.make_row(&"pet", "Paints", made.record_name.trim_prefix("Painted ")))
	section.rows.append(ItemCard.make_row(&"max_health", "Its health", str(roundi(made.health_for(Stats.find_in(made).max_health, item.quality, attributes)))))
	var amount: ItemCard.Row = ItemCard.make_row(StatIcon.of_damage(made.damage_type), "%s a hit" % DamageType.NAMES[made.damage_type].capitalize(),
		str(roundi(made.damage_for(item.quality, attributes) * player.stats.lasting_factor(made.damage_type))))
	section.rows.append(amount)
	section.rows.append(ItemCard.make_row(&"viscosity", "Per Viscosity", "+%s, +%s health" % [AttributeValues.number(made.damage_scaling * item.quality.multiplier, 2),
		AttributeValues.number(made.health_per_viscosity * item.quality.multiplier, 1)]))
	if made.status != null:
		section.rows.append(ItemCard.make_row(made.status.icon, "Applies", made.status.display_name))
	_add_growth(section, true, true)
	made.free()


## What a build is, read from its scene.
static func _add_build(section: ItemCard.Section, spell: BuildSpell, item: ItemInstance, player: Player) -> void:
	var made: Node = spell.scene.instantiate()
	var build: Build = Build.find_in(made)
	var turret: PracticeTurret = made as PracticeTurret
	var post: MendingPost = made as MendingPost
	_seconds(section, "Lasts", build.lifetime)
	section.rows.append(ItemCard.make_row(&"max_health", "Its health", str(roundi(Stats.find_in(made).max_health))))
	if turret != null:
		_add_damage(section, turret.projectile.damage_type, turret.projectile.damage, build.scaling, item, player)
		_metres(section, "Range", turret.reach * player.stats.total_effect_range())
		_seconds(section, "Shoots every", turret.interval)
	if post != null:
		_metres(section, "Range", post.reach * player.stats.total_effect_range())
		_add_status(section, post.status, item, player)
	_add_growth(section, true, turret != null or (post != null and post.status.healing > 0.0))
	made.free()


## What a status does in all, with the time an Hourglass adds; how long it lasts is on the card already.
static func _add_status(section: ItemCard.Section, status: StatusData, item: ItemInstance, player: Player, duration_scale: float = 1.0, power: float = 1.0) -> void:
	if status == null:
		return
	var seconds: float = status.duration * duration_scale * (1.0 + player.stats.bonus(&"status_duration"))
	var each: float = maxf(status.damage, status.healing) * item.quality.multiplier * power
	if each > 0.0:
		var whole: ItemCard.Row = ItemCard.make_row(StatIcon.of_damage(status.damage_type) if status.damage > 0.0 else &"max_health", "In all", str(roundi(each * seconds)))
		whole.note = "%s x %s s" % [AttributeValues.number(each, 1), AttributeValues.number(seconds, 1)]
		section.rows.append(whole)


## The damage of one hit, its type, and what each attribute adds per point and now.
static func _add_damage(section: ItemCard.Section, type: DamageType.Kind, base: float, scaling: AttributeValues, item: ItemInstance, player: Player, share: float = 1.0) -> void:
	var factor: float = item.quality.multiplier * player.stats.lasting_factor(type)
	var extra: float = scaling.dot(player.attributes.total) * share if scaling != null else 0.0
	var damage: ItemCard.Row = ItemCard.make_row(StatIcon.of_damage(type), DamageType.NAMES[type].capitalize(), str(roundi((base + extra) * factor)))
	if roundi(extra * factor) > 0:
		damage.note = "%d + %d" % [roundi((base + extra) * factor) - roundi(extra * factor), roundi(extra * factor)]
	section.rows.append(damage)
	if scaling == null:
		return
	# Attributes that add the same stand in one line: a special with three moves has little room.
	var rows: Dictionary[String, ItemCard.Row] = {}
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		if is_zero_approx(scaling.get_value(kind)):
			continue
		var added: String = "+%s" % AttributeValues.number(scaling.get_value(kind) * share * factor, 2)
		if rows.has(added):
			rows[added].label += ", " + AttributeValues.NAMES[kind]
		else:
			rows[added] = ItemCard.make_row(StatIcon.of_attribute(kind), "Per %s" % AttributeValues.NAMES[kind], added)
			section.rows.append(rows[added])


static func _has_scaling(scaling: AttributeValues) -> bool:
	return scaling != null and scaling.sum() > 0.0


## What makes the ability stronger; everything else of it always stays the same.
static func _add_growth(section: ItemCard.Section, by_attributes: bool, by_tier: bool) -> void:
	var text: String = "nothing"
	if by_attributes or by_tier:
		text = "attributes, tier" if by_attributes and by_tier else ("attributes" if by_attributes else "tier")
	section.rows.append(ItemCard.make_row(&"action_strength", "Grows with", text))


static func _metres(section: ItemCard.Section, label: String, value: float) -> void:
	section.rows.append(ItemCard.make_row(&"size", label, "%s m" % AttributeValues.number(value, 1)))


static func _seconds(section: ItemCard.Section, label: String, value: float) -> void:
	section.rows.append(ItemCard.make_row(&"attack_speed", label, "%s s" % AttributeValues.number(value, 1)))
