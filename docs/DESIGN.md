# Design
Game data as it stands: classes, attributes, items, maps. The numbers live in resources; this is the overview. Read when working on balance, items, classes or maps.

## Classes
Attributes are the maximum at level 20 without gear; every class has 160 points and starts with a quarter.

| Class | Shape | Starts with | Action | Hard | Visc | Dex | Might | Luck | Elast |
|---|---|---|---|---|---|---|---|---|---|
| Wizard | octahedron | Fire Staff, Arcane Focus; Scroll of Fireball in hotbar slot 1 | double jump, 12 gloop | 16 | 50 | 38 | 10 | 18 | 28 |
| Rogue | sphere | Dagger | dash (one in the air), 20 gloop | 16 | 18 | 46 | 12 | 38 | 30 |
| Knight | cube | Short Sword (right), Round Shield (left) | shield bash, all gloop | 48 | 26 | 14 | 40 | 12 | 20 |
| Brute | torus, upright | Maul | charged jump, up to 25 gloop | 28 | 14 | 14 | 50 | 30 | 24 |
| Marksman | cone | Twig Bow, Quiver | long stride, always on: 12% faster, slides 60% longer (more with Elasticity), keeps all speed in slide jumps | 16 | 14 | 50 | 12 | 24 | 44 |

Per point:
- **Hardness:** +3 health and +0.04 health/s (base 60 and 0.4), +2% damage taken by each point of armor, +0.5% physical resistance before the curve.
- **Viscosity:** +2 gloop and +0.12 gloop/s (base 50 and 2).
- **Dexterity:** +0.6% move speed, +1% attack speed, +0.5% dodge before the curve.
- **Might:** size and melee reach with diminishing returns (from 90%: 1.35 times at 50 Might, 2 at 200, never 3), and 0.05 flat reduction (a hit keeps at least 20%).
- **Luck:** +0.4% critical chance, +0.5% more and better drops.
- **Elasticity:** +0.8% jump and wall jump height, +1.2% class action, +0.5% magic resistance before the curve.

No hard caps. Dodge, magic and physical resistance and damage reduction follow `raw / (raw + 1)` (`Stats.soft`): 200 Dexterity give 50% dodge, 200 Elasticity 50% magic resistance, 200 Hardness 50% physical resistance (50 give 20%, 400 give 67%). At class maximum the Knight has 19% physical resistance, the Brute 12%, the others 7%. Gear adds to the raw share. Critical chance stops at 100%. **200 is the magic number** for attributes: hard to reach, but possible.

Armor comes from gear only. It takes damage before health, and grows by 15% of its maximum per second after 5 s without taking or dealing a hit.

Slide jumps: a jump out of a slide, or within 0.3 s after one, keeps 60% of the speed above walking speed (`MovementConfig.slide_jump_keep`, `slide_jump_window`). Only the Marksman keeps all of it.

Wall jumps: 8 gloop times the price from gear, times one more for every wall jump since the floor was last touched.

## Tiers
From worst to best: F, E (white), D, C (green), B, A (blue), S, SS (gold), ▲, ▲+ (teal), ■, ■+ (red), Void, Void+ (purple). Each tier is worth 17% more than the one below (`value` from 1 to 8; Void is 6.8 times F). Each tier is half as likely to drop as the one below, which is a placeholder. Starting items are F.

| Tier | F | E | D | C | B | A | S | SS | ▲ | ▲+ | ■ | ■+ | Void | Void+ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| value | 1.00 | 1.17 | 1.38 | 1.62 | 1.90 | 2.23 | 2.61 | 3.06 | 3.59 | 4.22 | 4.95 | 5.81 | 6.82 | 8.00 |
| primary (`multiplier`) | 1.00 | 1.17 | 1.38 | 1.48 | 1.60 | 1.73 | 1.86 | 2.05 | 2.25 | 2.50 | 2.80 | 3.15 | 3.55 | 4.00 |
| `secondary` | | | | 0.14 | 0.30 | 0.50 | 0.50 | 0.62 | 0.80 | 1.00 | 1.25 | 1.50 | 1.80 | 2.20 |
| `tertiary` | | | | | | | 0.25 | 0.39 | 0.54 | 0.72 | 0.90 | 1.16 | 1.47 | 1.80 |
| percentages at most (`share_multiplier`) | 1.00 | 1.05 | 1.11 | 1.17 | 1.24 | 1.31 | 1.38 | 1.45 | 1.53 | 1.62 | 1.70 | 1.80 | 1.90 | 2.00 |

## Item value
Every item has up to three lines: a primary from F, a secondary from C and a tertiary from S. Each line is written as what the item's whole F value would buy of it, and the tier says how much of each there is.

Points per stat (`resources/item_values.tres`):
- Health, gloop and armor: 1.
- Health or gloop per second: 25.
- An attribute point: 5.
- Unarmed damage: 3.
- Critical chance: 6 per %.
- Move speed, dodge, magic and physical resistance: 2.5 per %.
- Attack speed, jump height, class action and size: 2 per %.
- Critical damage and armor strength: 1 per %.
- Physical and magic damage: 1.5 per %.
- Damage reduction: 10 per %.

Budgets at F:
- Hats 25, accessories 22, hands 20.
- Armor 30 (2x2) or 40 (2x3).
- The two extra lines of one-handed weapons 30, of two-handed weapons and specials 45.
- Pets: three lines of 30.

A line may mix stats.

Percentages grow no faster than `share_multiplier`, and what they miss goes into the item's flat stats. Below C, an item whose primary is a percentage has no flat line for that, and loses up to 19%. The primary also multiplies weapon damage and its attribute scaling, spells, statuses, builds, helpers and set bonuses. Durations and reach never grow.

**Slot rules for regular items** (not sets, artifacts or boss items):
- **Body armor:** always has armor in its primary. Pure armors keep armor in every line; light ones trade it for other stats.
- **Hats:** every hat has some armor in its primary (15 of 25; the Dented Bucket has all 25), then a secondary and a tertiary stat.
- **Hands:** mostly damage or speed (unarmed, physical or magic damage, attack speed).
- **Accessories:** may give anything, attributes too. So three of one accessory plus a matching hat and hands can pile up one attribute.

Damage reduction and drop bonuses (`StatBonuses.RESERVED`) are only on complete sets and artifacts, and low.

**Pace:** how many normal attacks a weapon makes per second, before attack speed: sluggish 0.5, slow 1, normal 2, fast 3, very fast 4. All of its attacks (special and fallback too) run as much faster or slower as the normal one needs; the timings in its `AttackData` only give their shape. With two weapons, each hand swings at its own pace.

History:
- In round 16, every weapon's damage, scaling and gloop cost was multiplied so that it kept its damage and spending per second.
- In round 18, the base damage of every weapon attack was halved. Attribute scaling, spells, pets, punches and the shield bash were not.
- Projectiles fly 1.5 times as fast as before round 14, with gravity times 2.25, so arcs are the same. Hooks keep their reach (Grapnel 16 m, Chain 7 m).
- Guns (`WeaponData.Ammo.BULLET`) shoot hitscan.
- In round 22, weapon shots lost their gravity: they fly straight to the crosshair with a trail (arrows, bolts, the fireball). Guns show a muzzle flash and an impact instead of a streak.

## Items
Lines as written (primary; secondary; tertiary). Weapons have their damage as the primary.

| Item | Slot, size | Effect |
|---|---|---|
| Mushroom Cap | hat 2x2 | +15 armor, +10 health; +5 Elasticity; +12.5% jump height |
| Dented Bucket | hat 2x2, all armor | +25 armor; +5 Hardness; +25% armor strength |
| Flower Pot | hat 2x2 | +15 armor, +0.4 health/s; +5 Viscosity; +25 health |
| Borrowed Shell | hat 2x2 | +15 armor, +10% armor strength; +5 Hardness; +1 health/s |
| Bird's Nest | hat 2x2 | +15 armor, +1.67% critical chance; +5 Luck; +25% critical damage |
| Frying Pan | hat 2x2 | +15 armor, +3.33 unarmed damage; +5 Might; +8.33 unarmed damage |
| Candle Stub | hat 2x2 | +15 armor, +4% magic resistance; +5 Viscosity; +1 gloop/s |
| Weather Vane | hat 2x2 | +15 armor, +4% move speed; +5 Dexterity; +12.5% attack speed |
| Paper Boat | hat 2x2 | +15 armor, +0.4 gloop/s; +5 Elasticity; +25 gloop |
| Bed Spring | hat 2x2 | +15 armor, +5% jump height; +5 Elasticity; +12.5% class action |
| Stump and Axe | hat 2x2 | +15 armor, +10% critical damage; +5 Might; +4.17% critical chance |
| Bark Vest | armor 2x3, balanced | +30 armor, +10 health; +8 Hardness; +1.6 health/s |
| Tin Barrel | armor 2x3, pure armor | +40 armor; +30 armor, +2 Hardness; +40% armor strength |
| Moss Shawl | armor 2x2, light | +15 armor, +6% move speed; +6 Dexterity; +12% dodge |
| Leaf Pin | accessory 1x1 | +4.4 Dexterity; +8.8% move speed; +11% jump height |
| Brass Bell | accessory 1x1 | +22 gloop; +4.4 Viscosity; +0.88 gloop/s |
| Glow Bead | accessory 1x1 | +4.4 Luck; +3.67% critical chance; +0.88 gloop/s |
| Rubber Band | accessory 1x1 | +4.4 Elasticity; +11% jump height; +11% class action |
| Short Sword | one-handed 1x2, normal | 8.0 damage; spin slash 11.4, 16 gloop. Might 0.45, Hardness 0.11. Lines: +6 Might; +30 health |
| Dagger | one-handed 1x1, very fast | 3.8 damage; lunge 7.7, 10 gloop. Dexterity 0.24, Luck 0.1. Lines: +6 Dexterity; +5% critical chance |
| Round Shield | one-handed 2x2 | right click blocks the front half; break cooldown 4 s; bash 1 damage per gloop. Lines: +12% magic resistance; +6 Hardness; +30 armor |
| Crossbow | two-handed 2x2, slow | bolt 15.7; zoom. Dexterity 0.71. Lines: +9 Dexterity; +7.5% critical chance |
| Fire Staff | two-handed 1x3, slow | fireball 10.4, 1.8 m, knockback 10, 9 gloop; zoom. Viscosity 0.52. Without gloop a hit for 3. Lines: +9 Viscosity; +1.8 gloop/s |
| Greathammer (id `maul`) | two-handed 1x3, slow | 13.3 damage; ground slam 15.6, 2.8 m, knockback 13, 24 gloop, heard when it strikes. Might 0.67, Luck 0.17. Lines: +9 Might; +45 health |
| Twig Bow | two-handed 1x3, normal | arrow 6.5, flies 63 m/s, straight; zoom. Dexterity 0.34. Arrows. Lines: +9 Dexterity; +18% move speed |
| Flintlock | one-handed 1x2 pistol, slow; two can be held | bullet 14.9, hitscan up to 60 m; zoom. Dexterity 0.5, Luck 0.2. Bullets. Lines: +6 Luck; +5% critical chance |
| Blunderbuss | two-handed 1x3 shotgun, sluggish | 7 pellets of 5.1 in a 12° cone, each hitscan up to 22 m, 2 s a shot; zoom. Dexterity 0.12, Luck 0.06 per pellet. Bullets. Lines: +9 Luck; +45% critical damage |
| Red Jelly, Green Jelly, Fizzy Jelly | consumable 1x1, one per cell (no stacks) | Small: 40 health / 40 gloop / +20% move speed for 10 s. Sizes instead of tiers: Small (F, E), regular (D, C), Large (B, A), XL (S, SS), XXL (▲), Refined (■), Pure (Void), each from the lower tier of its pair: 40, 55, 76, 104, 144, 198, 273. Fizzy lasts that many times longer. Drop only as F, D, B, S, ▲, ■ or Void |
| Ooze of Hardness, Viscosity, Dexterity, Might, Luck, Elasticity | consumable 1x1, one per cell | Sizes like jellies: Small 1 point of that attribute for good, regular 2, Large 3, XL 4, XXL 5, Refined 6, Pure 7, on top of levels, up to the class maximum (so at most double). What does not fit is lost. Gone with the character. Drop only from bosses, their tier rolled with luck; oozes of one attribute dropped together become one larger one |
| Stone Fists | hands 1x1 | hand models, unarmed damage 5 without. Might 0.3. Lines: +6.67 unarmed damage; +4 Might; +10% attack speed |
| Spiked Mitts | hands 1x1 | +13.3% physical damage; +4 Dexterity; +3.33% critical chance |
| Oven Mitts | hands 1x1 | +13.3% magic damage (fire, frost, lightning, arcane); +4 Viscosity; +0.8 gloop/s |

## Pets
3x3 in the bag, one pet slot, three lines of 30 points.

**Following.** A pet follows its wearer on a spring that is nearly still, so it swings past by about 2 cm when the wearer stops. On the ground it stands on the first ground beside or behind where the wearer goes (not where the camera looks) that it could step to, never over a drop or behind a wall, and it never sinks into the ground. In the air it floats beside the wearer.

**Attacking.**
- It attacks the nearest enemy in reach that the wearer sees. Pots, sentries and other helpers are not attacked.
- Normal attacks come at its rate times the wearer's attack speed. Each is replaced by its special with a chance of `soft(Viscosity x 0.005)` (50% at 200).
- Both scale with the wearer's attributes and the tier (primary), may be critical hits, and stop while the wearer is down.

**Size.** A third of a new rogue at F, as large as one at Void+.

| Pet | Lines | Normal | Special |
|---|---|---|---|
| Pill Bug (scurries on the ground) | +4 Might, +6.67% physical damage; +6 Hardness; +15% armor strength, +7.5% attack speed | Nip: 4 physical, 1 a second, 3.5 m, Might 0.25, Dexterity 0.1 | Roll: 12 physical, knockback 9, Might 0.6 |
| Lantern Moth (hovers) | +4 Viscosity, +6.67% magic damage; +30 gloop; +1.2 gloop/s | Glimmer: 4 arcane, 0.8 a second, 8 m, Viscosity 0.3 | Dust Burst: 8 arcane in 2.5 m around the target, Viscosity 0.5 |

A pet's card shows each attack in a part of its own: damage (base + from attributes), rate (its own times the wearer's attack speed), reach, the chance of the special (from Viscosity), knockback, and what each attribute adds per point at its tier.

## Gobšas
The merchant of the estate takes no coins. His swaps (`resources/offers/`) take all of what they want from the bag and the hotbar, the smallest first:

| Wants | Gives |
|---|---|
| 3 Red Jellies, any size | Leaf Pin, C |
| 3 Green Jellies, any size | Brass Bell, C |
| a Strawman Trophy | Pill Bug, B |
| 2 Oozes of Viscosity, any size | Lantern Moth, B |

He also trades up: three items of one tier from the bag (no consumables, nothing at Void+) for one random item of the next tier, drawn from the dummies' loot (`dummy_loot.tres`) with his own seeded generator.

## Specials
1x1, one class each. Their effect is the primary, so up to D they only do their thing; from C and S they give the two lines listed. Damage grows with the tier, durations and reach do not. Commands are entered while Shift is held.

| Special | Class | Command, gloop | Effect | Lines from C; from S |
|---|---|---|---|---|
| Arcane Focus | wizard | none | scrolls cast from the hotbar are not used up | +9 Viscosity; +1.8 gloop/s |
| Pact | wizard | none | with both hands empty: spectral sword 18, spear 16, hammer 26 in turn, arcane, 6 gloop each, Viscosity 0.7. Without gloop a normal punch | +9 Viscosity; +9 Might |
| Chalice | wizard | down, up, up, 25 | Mended: 6 health per second for 5 s, for you and allies within 8 m | +9 Viscosity; +9 Hardness |
| Cloak | rogue | down, down, 20 | Cloaked 4 s: invisible, enemies lose you; the next attack ends it and is a critical hit. Being hit does not end it | +9 Luck; +9 Dexterity |
| Poison Flask | rogue | left, down, right, 18 | the next attack throws it: a 3 m puddle for 5 s; enemies in it are poisoned, 5 damage per second, until 3 s after they leave | +9 Luck; +9 Viscosity |
| Marked Deck | rogue | Card: right, up, 6. Fan: left, up, right, 12. Call: right, left, right, 20 | Card: the next attack throws a card, 10 arcane, Viscosity and Luck 0.2. Fan: three cards over 16°, 8 each, 0.15. Both mark: +15% damage taken for 6 s. Call: every marked enemy in sight within 15 m takes 22 arcane (Viscosity and Luck 0.3) and loses the mark | +9 Luck; +9 Viscosity |
| Horn | knight | up, up, 20 | Taunted: enemies within 10 m go after you for 6 s (strawman, turret, sentries) | +9 Hardness; +9 Might |
| Reliquary | knight | down, right, down, 25 | Sealed: enemies within 8 m deal 25% less for 8 s. Was Knight's Seal | +9 Hardness; +45 armor |
| Banner | knight | up, down, down, 30 | plants a banner (build, 60 health, 45 s): allies within 6 m are Rallied, +25% attack speed, until 2 s after they leave | +9 Might; +9 Hardness |
| Chain | brute | right, right, down, 18 | the next attack throws a chain 7 m: 12 damage, Might 0.2; what it hits (enemy, ally, crate) is thrown to the Brute's feet in 0.45 s. Allies are not hurt | +9 Might; +9 Elasticity |
| Totem of Giants | brute | up, down, up, 25 | Giant: +20 Might for 10 s, so much larger | +9 Might; +45 health |
| Strawman Trophy | brute | left, left, up, 30 | its spirit for 20 s, hits enemies within 3 m for 9 every 0.9 s, Might 0.12. Drops only from the strawman | +9 Luck; +9 Might |
| Turret Trophy | brute | left, left, up, 30 | its spirit for 20 s, shoots enemies within 10 m for 8 every 1.3 s, Might 0.12. Drops only from the turret | +9 Luck; +9 Might |
| Grapnel | marksman | up, up, 15 | the next shot is a hook (16 m): the Marksman is thrown to where it lands, then Aloft for 3 s: falls with 35% of gravity and at most 35% of the fall speed | +9 Elasticity; +9 Dexterity |
| Quiver | marksman | right, right, 12 | bows and crossbows +15%; loads the next arrow (20 s): it slows by 25% for 4 s | +9 Dexterity; +7.5% critical chance |
| Ammo Pouch | marksman | right, right, 12 | guns +15%; loads the next bullet (20 s): vulnerable, +25% damage taken for 5 s | +9 Dexterity; +9 Luck |
| Manual of Bolts | marksman | down, up, down, 30 | builds a sentry in front: 60 health, bolts of 8 within 10 m every 1.2 s, Dexterity 0.2; 45 s | +9 Elasticity; +9 Dexterity |
| Manual of Mending | marksman | down, up, down, 30 | builds a post: heals allies within 6 m for 3 every second; 60 health, 45 s | +9 Elasticity; +9 Viscosity |

**Builds:** two per player, of all kinds together (sentry, mending post, banner); a third replaces the oldest. They belong to their owner's team and vanish with the owner.

## Hotbar, scrolls and cantrips
Nine slots, keys 1 to 9 (a gamepad's d-pad has 1 to 4), for jellies, oozes, scrolls and cantrips. Items there give no stat bonuses.

Scrolls and cantrips are consumables (1x1, any class) cast with their command while Shift is held; their key only says so. They keep their tier, which scales damage and healing (Feather's time grows with the percentage factor), and have no lines. A scroll is used up when cast, unless Arcane Focus is worn; a cantrip never is. The same spell twice in the hotbar is listed once.

| Item | Kind | Command, gloop | Effect |
|---|---|---|---|
| Scroll of Fireball | scroll | left, right, left, 25 | fireball 35, 3 m, knockback 18. Viscosity 0.9 |
| Scroll of Frost | scroll | down, left, right, 16 | frostbolt 22, frost, slows by 25% for 4 s |
| Scroll of Sparks | scroll | up, up, right, 20 | fast spark 28, lightning |
| Mote | cantrip | left, left, right, 6 | the next attack is an arcane bolt: 10, 70 m/s, Viscosity 0.3 |
| Salve | cantrip | down, down, up, 8 | Salved: 3 health per second for 4 s |
| Feather | cantrip | up, up, down, 6 | Feathered: falls with 35% of gravity for 1.5 s |

## Weapon primitives
A weapon is made from a primitive (`resources/weapons/`): its attacks, how they move and what they hit. The weapon sets its own model, grip, pace, scaling and lines, and may scale its damage (`damage_factor`) and reach (`reach_factor`) or replace an attack. A log, for example, would be the Greathammer with reach x1.4, sluggish, and its own damage.

| Primitive | Attacks | Weapons |
|---|---|---|
| Shortsword | swing; spin slash | Short Sword |
| Dagger | stab; lunge | Dagger |
| Greathammer | swing; ground slam | Greathammer (Maul) |
| Staff | fireball; a bonk without gloop | Fire Staff |
| Bow | arrow | Twig Bow |
| Crossbow | bolt | Crossbow; Kicking Crossbow with its own bolt |
| Flintlock | bullet | Flintlock |
| Blunderbuss | 7 pellets | Blunderbuss |

Planned, not built yet: Greatsword, Battle-axe, Morning Star, Spear, Club (heavy: two-handed, slow, Might); Rapier, Handaxe, Mace (medium: one-handed, Might and Dexterity); Claws (counts as unarmed), Throwing Knives (light: fast, Dexterity); Tome (a held cone that drains gloop per second), Staff (slow, a burst) and Wand (fast, piercing) in Fire (burns), Frost (slows), Storm (chains) and Arcane (more damage); Musket (two-handed, hitscan, sluggish).

**Traits** an attack may have: a chance to give its status, lightning that jumps to nearby enemies for a share of the damage, several strikes in one attack, a cooldown, a held cone, shots that pierce.

| Status | Effect |
|---|---|
| Bleeding | 3 physical per second for 4 s |
| Burning | 4 fire per second for 3 s |
| Stunned | 1 s: no moving, jumping or attacking; still thrown as usual |

Damage over time is never dodged and skips flat reduction; resistances apply.

**Air attacks.** The first melee attack of each jump holds the attacker up for 0.35 s, and every hit that lands holds them 0.6 s more. Meanwhile gravity is 10% and they fall at most 1 m/s; rising is not slowed. Any push ends it at full strength, and until landing only a hit brings it back.

**Damage numbers:** physical white, every magic type pale blue, poison and environment in their own colours.

## Sets
The lowest worn piece gives the tier of the bonus.

| Set | Pieces | Bonus |
|---|---|---|
| Rain | Rain Hood (hat: +25 health; +5 Viscosity; +1 gloop/s), Rain Coat (armor 2x3: +40 armor; +8 Hardness; +40 gloop), Rain Gloves (hands: +6.67 unarmed damage; +4 Dexterity; +8% move speed), Rain Drop (accessory: +22 gloop; +4.4 Elasticity; +0.88 gloop/s) | 2: +15 max gloop. 3: +2 gloop/s. 4: leaves drops while moving, and the buff Rainman: three clouds, each zaps for 3 lightning every 1.5 s within 6 m, Viscosity 0.04 |
| Trophy | Trophy Cup (hat: +25 health; +5 Luck; +4.17% critical chance), Trophy Plaque (armor 2x3: +40 armor; +8 Might; +40 health), Trophy Handles (hands: +6.67 unarmed damage; +4 Might; +3.33% critical chance), Trophy Ribbon (accessory: +3.67% critical chance; +4.4 Luck; +22% critical damage) | 2: +20 max health. 3: +5% critical chance. 4: +10% better drops, golden opaque body |

## Artifacts
The tier never changes the effect. There is no limit, but the same artifact twice counts once.

| Artifact | Slot, size | Effect | Rare versions |
|---|---|---|---|
| Kicking Crossbow | two-handed 2x2, slow, 22.9 damage, Dexterity 0.5. Lines: +9 Dexterity; +22.5% jump height | shots throw the shooter back at 11 m/s, each further one in the air half as hard | Dapple 7%, Nightmare 1% |
| Downhill Stone | accessory: +8.8% move speed; +4.4 Dexterity; +11% jump height | melee damage x (0.6 + 0.07 per m/s), at most 2.2 | Agate 7%, Landslide 1% |
| Baggy Skin | armor 2x2: +30 armor; +6 Elasticity; +3% damage reduction (reserved) | pushes are twice as strong | Koi 7%, Northern Lights 1% |

## Drops
Nothing lies in the test map; the creative menu (F9) gives any item at any tier. Everything dropped vanishes after 300 s and blinks for the last 20.

| Source | Drops | Rate |
|---|---|---|
| Dummies (`dummy_loot.tres`) | all regular items, specials, scrolls and cantrips, and rarely the two pets | half an item per kill without luck |
| Pots (`pot_loot.tres`) | mostly jellies, sometimes an accessory | 0.8 items a break |
| Strawman, turret | their trophy, and jellies; nothing else drops trophies | 0.7 items per kill |
| Big ooze (`ooze_drops.tres`) | 1 or 2 oozes; those of one attribute become one larger ooze | |

Sets and artifacts drop nowhere yet.

## Glably's Estate (metres, north is -Z)
A blockout of stone bricks, laid out like a cathedral, with a flat slate roof at 10 m. The game starts here.

| Area | Position | Notes |
|---|---|---|
| Nave and aisles | x -10 to 10, z 0 to -32 | pillars every 4 m at x ±6, tall windows in the side walls, a red runner, warm lights |
| Transept | x -20 to 20, z -32 to -40 | the crossing in front of the apse |
| Apse | x -8 to 8, z -40 to -49 | a dais of two steps; three pedestals at x -3, 0 and 3, z -45 (top 1.6 m); "Glably's Estate" on the back wall; coloured lights. The view of the pedestals stands at 0, 2.4, -38.6 |
| Slide hall (west arm) | x -20 to -15, top 6 m | stairs of 35° up, a slide of 22° down into the crossing |
| Parkour (east arm) | x 10 to 20 | blocks of 0.8, 1.6, 2.4, 3.2 and 4 m, a beam at 3.2 m, a gallery at 6.5 m (a vault from the last block) with a pot |
| Courtyard | x -14 to 14, z 1 to 25, walls 5 m | arcades east and west, a fountain at 0, 11, grass, two trees, a half-pipe of two 30° ramps (2.5 m) along the south wall |
| Gobšas | 9.8, 10, behind his stall | |
| Pudding | -4, 7 | the second player, Knight |
| Door to the testing grounds | -13.6, 11, in the west wall | E; travellers arrive at -10.5, 11 |
| Pots, crates | 11 pots (courtyard, aisles, tower, gallery), 5 crates | |
| Spawn | 0, -24 | where the player waits before a character is chosen |
| Kill plane | y -25 | |

## Test map (metres, north is -Z, the starting view direction)
The ground is one 100 x 100 collider. Floor patches have no collider, so there are no seams to trip on. Keep patch edges on even coordinates (see DECISIONS).

| Area | Position | Colour |
|---|---|---|
| Spawn, 20 x 20 | 0, 0 (player at z 4) | pale lime |
| Pots: 40 health, loot, back after 20 s, two rows of four | x -6, -3, 3, 6, z -3 and -5.5 | clay |
| Wind: no place, all over the map | | |
| Training dummies: 100 health, 25 xp, loot | x -3, 0, 3, z -9 | |
| Second player "Pudding", Knight, level 7 | 3.5, 1 | |
| Crates, balls | 7.5, -7 and 6 to 7.5, 0 to 1.5 | brown, red |
| Practice turret: 120 health, 60 xp, down for 8 s | -42, 38 | grey |
| Strawman: 80 health, 35 xp, hits for 8, sees 12 m, back after 6 s | 2, -38 | |
| Big ooze (boss): 600 health, 200 xp, hits for 16 and throws (14), sees 10 m, back after 25 s | -44, -46 | green |
| Ramps of 15/25/35/45°, 5 m high, foot at z -12 | x -36, -29, -22, -15 | apricot |
| Long ramp of 20°, 10 m high, foot at z -10, run-out to z 40 | x 42 | coral, pink |
| 60° slope, foot at z 14 | x -42 | purple |
| Chimney, 3.2 m gap, ledge at 8.5 m | 16, -23 | light blue, yellow ledge |
| Single wall and a 3.4 m platform | 28 and 34, -23 | blue, yellow |
| Platforms of 1 / 2 / 3.5 / 5 m | x 15 to 27, z 6 to 12 | yellow |
| House: a room (a `MapFloor`) with a door to the south, a walkable roof at 3.4 m, a ramp to it | 28, -40 | blue walls, yellow roof |
| Damage pad, gloop pool, 6 x 6 | -13, 15 and -21, 15 | red, green |
| Kill plane (the character is gone at once) | y -20 and below | |
| Door to Glably's Estate (E) | -6, 9.5, facing the spawn | purple |
