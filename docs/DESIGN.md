# Design
Game data as it stands: classes, attributes, items, maps. The numbers live in resources; this is the overview. Read when working on balance, items, classes or maps.

## Classes
Attributes are the maximum at level 20 without gear; every class has 160 points and starts with a quarter.

| Class | Shape | Starts with | Action | Hard | Visc | Dex | Might | Luck | Elast |
|---|---|---|---|---|---|---|---|---|---|
| Caster | octahedron | Fire Staff; Scroll of Fireball in hotbar slot 1; a special of its choice: Arcane Focus, Pact or Paintbrush | double jump, 12 gloop each | 16 | 50 | 38 | 10 | 18 | 28 |
| Assassin | sphere | two Daggers; Cloak, Poison Flask or Marked Deck | dash (one in the air), 20 gloop | 16 | 18 | 46 | 12 | 38 | 30 |
| Tank | cube | Short Sword (right), Round Shield (left); Totem of Giants, Banner or Reliquary | high jump (crouch to charge), up to 25 gloop | 44 | 18 | 14 | 46 | 18 | 20 |
| Ranger | cone | Twig Bow; Quiver, Grapnel or Engineer's Manual (not the Ammo Pouch: it needs a gun) | long stride, always on: 12% faster, slides 60% longer (more with Elasticity), keeps all speed in slide jumps | 16 | 14 | 50 | 12 | 24 | 44 |

The special is chosen when the character is made, on a second page of the class selection (`CharacterClass.starting_specials`). The Knight and the Brute became the Tank in round 24 (the torus body is unused). Every class can shield bash (see below).

**Upgrades** (`ClassAction.upgrade_levels`, at levels 10 and 20):

| Class | Level 10 | Level 20 |
|---|---|---|
| Caster | triple jump | quadruple jump (each jump in the air paid) |
| Assassin | dash for 10 gloop, lasting 0.26 s instead of 0.18 (about 5.2 m instead of 3.6) | a dash goes through the enemies it meets (dummies and pots too) and hurts each once: 12 + 0.4 per Dexterity |
| Tank | a charged take-off: 10 + 0.4 per Might to enemies within 3 m, knockback 5 | hard landings (from 15 m/s, the same as the heavy thud; a full jump lands at about 13.3): 1 per m/s + 0.3 per Might within 3.5 m, knockback 8 |
| Ranger | gravity 0.8 (higher, longer jumps) | attacks deal 25% more in the air |

**Subclasses** are named by the worn special (`SpecialData.subclass`) and shown with the class, like "Caster: Warlock":

| Class | Subclasses |
|---|---|
| Caster | Spellslinger (Arcane Focus), Warlock (Pact), Artist (Paintbrush; round 32, the Summoner before) |
| Assassin | Rogue (Cloak), Poisoner (Poison Flask), Trickster (Marked Deck) |
| Tank | Paladin (Reliquary, Horn, Chalice), Warrior (Banner), Berserker (Totem of Giants); the Chain has none yet |
| Ranger | Engineer (Engineer's Manual), Scout (Grapnel), Hunter (Quiver, Ammo Pouch) |

Per point:
- **Levels:** level 1 to 2 takes 300 experience, and each later one 300 x level^1.4 (`AttributeConfig.xp_base`, `xp_exponent`; tripled after round 25, doubled again in round 34): 792 for level 2, 7536 for level 10, 18509 for level 19, which is also one point of renown. With friends everyone alive in the same room as the fallen enemy, or within 40 m of it, gets the full amount.
- **Hardness:** +3 health and +0.04 health/s (base 60 and 0.4), +2% damage taken by each point of armor, +0.5% physical resistance before the curve.
- **Viscosity:** +2 gloop and +0.12 gloop/s (base 50 and 2).
- **Out of combat** (5 s without taking or dealing a hit) health and gloop come back six times as fast (`AttributeConfig.resting_regen`; three until round 31).
- **Dexterity:** +0.6% move speed, +1% attack speed, +0.5% dodge before the curve.
- **Might:** size and melee reach with diminishing returns (from 90%: 1.35 times at 50 Might, 2 at 200, never 3), and 0.05 flat reduction (a hit keeps at least 20%).
- **Luck:** +0.4% critical chance, +0.5% more and better drops. A critical hit deals **200%** (round 32; 150% before) plus critical damage.
- **Elasticity:** +0.8% jump and wall jump height, +1.2% class action, **+0.5% ability range** (round 32), +0.5% magic resistance before the curve.

**Abilities (round 32):** the damage of **magic** abilities (specials, scrolls, cantrips, familiars) grows with **Viscosity** only, of physical ones with their own attribute (the Chain with Might, the sentry with Dexterity). Their **range** grows with **Elasticity** and the Spyglass (`Stats.total_effect_range()`): the reach of spells, the radius of explosions and puddles, how far something is thrown or shot, how far it finds enemies, the range of builds and the shockwaves of the Tank. Weapons have neither. The long form of a card (Shift) says what an ability grows with.

No hard caps. Dodge, magic and physical resistance and damage reduction follow `raw / (raw + 1)` (`Stats.soft`): 200 Dexterity give 50% dodge, 200 Elasticity 50% magic resistance, 200 Hardness 50% physical resistance (50 give 20%, 400 give 67%). At class maximum the Tank has 18% physical resistance, the others 7%. Gear adds to the raw share. Critical chance stops at 100%. **200 is the magic number** for attributes: hard to reach, but possible.

Armor comes from gear only. It takes damage before health, and grows by 15% of its maximum per second after 5 s without taking or dealing a hit.

Slide jumps: a jump out of a slide, or within 0.3 s after one, keeps 60% of the speed above walking speed (`MovementConfig.slide_jump_keep`, `slide_jump_window`). Only the Ranger keeps all of it.

Wall jumps: 8 gloop times the price from gear, times one more for every wall jump since the floor was last touched.

## Going down (round 34)
At 0 health a player goes down: for 30 s the first time in a map, 15 s the second, 8 s from the third on (`Player.down_times`, the last repeats; a new map starts the count again, since the player is made anew there). An ally who holds E for 3 s helps them up, and helping is loud: every 0.5 s while E is held, the enemies within 15 m of the helper are Taunted by them for 2 s (`Player.revive_draw`, `revive_draw_reach`, `revive_draw_time`; `Interactor.draw_interval`), so nobody can hold every enemy away while another revives in peace. Holding E while down gives up, 5 times as fast.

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
- Health and gloop: 1. Armor: 2.
- Health or gloop per second: 25.
- An attribute point: 5.
- Unarmed damage: 3.
- Critical chance: 6 per %.
- Move speed, dodge, magic and physical resistance: 2.5 per %.
- Status resistance (round 33): 1.5 per %. Harmful statuses on the wearer last their time divided by 1 plus it (50% makes 3 s last 2). It does not shorten good statuses or the rest of an own effect.
- Flat reduction: 20 per point.
- Attack speed, jump height, class action and size: 2 per %.
- Critical damage and armor strength: 1 per %.
- Physical and magic damage: 1.5 per %.
- Damage reduction: 10 per %.
- Lifesteal (magic or physical): 2.5 per %. Fighting damage (whole after 10 s of combat): 1.2 per %. Wounded damage (whole at no health): 0.8 per %. Guard per status on the attacker: 3 per %. Status duration: 1.5 per %. Lightness: 2 per %.
- Health and gloop a second for 5 s after a kill: 10. A glove's chance of bleeding, burning or poison: 1.5 per %. Added physical, fire or poison damage per hit: 5.
- Cheaper spells: 1.5 per % (at most 60% off). Slower falls: 1.2 per % (never below 30% of the fall).

**Tiers of gear (round 27):** gear other than accessories and consumables drops at S at most (`ItemData.top_rank()`, `GEAR_TOP_RANK`) until it gets its SS+ looks; what Gobshas makes above S is an accessory or the Paintbrush. Accessories and consumables go up to Void+, and so does gear with looks of its own beyond S (`ItemData.top_tier`: the Paintbrush). The creative menu still makes any tier.

Budgets at F:
- Hats 25, accessories 22, hands 20.
- Armor 30 (2x2) or 40 (2x3).
- The two extra lines of one-handed weapons 30, of two-handed weapons and specials 45.
- Pets: three lines of 30.

A line may mix stats.

Percentages grow no faster than `share_multiplier`, and what they miss goes into the item's flat stats. Below C, an item whose primary is a percentage has no flat line for that, and loses up to 19%. The primary also multiplies weapon damage and its attribute scaling, spells, statuses, builds, helpers and set bonuses. Durations and reach never grow.

**Accessories are worn once each:** a second copy of a worn accessory can only take the first one's place (Q or a click puts it there; dragging it into another accessory slot is refused).

**Slot rules for regular items** (not sets, relics or legendary items):
- **Body armor:** always has armor in its primary. Pure armors keep armor in every line; light ones trade it for other stats. Move speed is fine on it. **Every body armor also has one protective effect of its own** (round 33), an aura or a guard that nothing else in the game has, on top of its three lines; all have one, so none is ahead. Gloves buff attacks, accessories are for wacky effects.
- **Hats:** every hat has some armor in its primary (15 of 25; the Dented Bucket has all 25), then a secondary and a tertiary stat.
- **Hands:** mostly damage or speed (unarmed, physical or magic damage, attack speed), or a chance of a status with added damage of its kind (gloves).
- **Accessories:** may give anything, attributes too, but at least three different stats at Void (a test checks it; no one-attribute trinkets). So three of one accessory plus a matching hat and hands can pile up one attribute.
- **Effect trinkets** (round 27): a regular accessory may have an effect as its primary; then its secondary holds two stats (half the budget each) and its tertiary one, so it too gives three stats at Void.
- **Lifesteal** (round 30) is a plain stat: a row on the card, listed under Vitals on the stats page.
- **Written out:** fighting and wounded damage, guard per status, status duration, lightness, regeneration after a kill and the gloves' chances and added damage are said on item cards in a whole sentence with the tier's number, not as a stat row.

Damage reduction and drop bonuses (`StatBonuses.RESERVED`) are only on complete sets and relics, and low. **Flat reduction** (round 33) is only on body armor that exists from A (the Plate Armor).

**Pace:** how many normal attacks a weapon makes per second, before attack speed: sluggish 0.5, slow 1, normal 2, fast 3, very fast 4. All of its attacks (special and fallback too) run as much faster or slower as the normal one needs; the timings in its `AttackData` only give their shape. With two weapons, each hand swings at its own pace.

History:
- In round 16, every weapon's damage, scaling and gloop cost was multiplied so that it kept its damage and spending per second.
- In round 18, the base damage of every weapon attack was halved. Attribute scaling, spells, pets, punches and the shield bash were not.
- Projectiles fly 1.5 times as fast as before round 14, with gravity times 2.25, so arcs are the same. Hooks keep their reach (Grapnel 16 m, Chain 7 m).
- Guns (`WeaponData.Ammo.BULLET`) shoot hitscan.
- **Falloff** (round 25, for melee against ranged): every projectile, hitscan too, deals all its damage up to 10 m from where it was shot, then less, down to 60% at 30 m and beyond (`ProjectileData.falloff_start`, `falloff_end`, `falloff_share`). An explosion starts from the shot's damage after the falloff of the way it flew to the burst, and then deals less the further a victim stands from the middle; a miss never deals more than a direct hit. Enemies' and sentries' shots fall off the same way.
- In round 22, weapon shots lost their gravity: they fly straight to the crosshair with a trail (arrows, bolts, the fireball). Guns show a muzzle flash and an impact instead of a streak.

## Gear score (round 30)
How well an item, and a character, is geared: 100 is a plain F item of its slot, and since every item is made on the value budget a regular item scores 100 times its tier's value (E 117, C 162, A 222, S 261, Void+ 800). Shown at the bottom of every item card, under the description, with the mark of the tier it reaches; and on the inventory's Character page for what is worn: the mean of the ten gear slots (three accessories, hat, armor, both hands, special, hands, pet), an empty slot counting 0 and a two-handed weapon both hands. Consumables have none.
- Stats count by their points, against one of the item's own lines (each is written as the slot's budget at F).
- A weapon's primary is its damage: its normal attack's damage per second without attributes, against the mean F weapon of its hold (14.6 one-handed, 13.6 two-handed; `ItemValues.one_hand_dps`, `two_hand_dps`).
- What is no plain stat (an effect trinket's effect, a special's moves, a shield's block) counts as one line of its tier (`ItemData.effect_worth`, 1 by default).
- **A relic scores 1.25 times and a legendary item 1.5 times** a regular item of its tier (`ItemValues.relic_worth`, `legendary_worth`; round 33), since they are more than their budget buys. A judgement, not a measurement.

**Keywords** (round 30): on item cards, status words and the words for applying them (Burning, Hellfire, poison, Bleeding, stun, Silenced, Shelled...) are drawn in colour (`Keywords`): fire orange, poison green, blood red, stun yellow, slow blue, curses violet, the rest gold. Texts say statuses are applied, never given.
- **Pets count double** (round 32): they are rarer, and Gobshas never gives one. The bag's arrows (green up, red down) say what wearing an item would do to the character's score.

## Items
Lines as written (primary; secondary; tertiary). Weapons have their damage as the primary.

| Item | Slot, size | Effect |
|---|---|---|
| Mushroom Cap | hat 2x2 | +7.5 armor, +10 health; +5 Elasticity; +12.5% jump height |
| Dented Bucket | hat 2x2, all armor | +12.5 armor; +5 Hardness; +25% armor strength |
| Flower Pot | hat 2x2 | +7.5 armor, +0.4 health/s; +5 Viscosity; +25 health |
| Borrowed Shell | hat 2x2 | +7.5 armor, +10% armor strength; +5 Hardness; +1 health/s |
| Bird's Nest | hat 2x2 | +7.5 armor, +1.67% critical chance; +5 Luck; +25% critical damage |
| Frying Pan | hat 2x2 | +7.5 armor, +3.33 unarmed damage; +5 Might; +8.33 unarmed damage |
| Candle Stub | hat 2x2 | +7.5 armor, +4% magic resistance; +5 Viscosity; +1 gloop/s |
| Weather Vane | hat 2x2 | +7.5 armor, +4% move speed; +5 Dexterity; +12.5% attack speed |
| Paper Boat | hat 2x2 | +7.5 armor, +0.4 gloop/s; +5 Elasticity; +25 gloop |
| Bed Spring | hat 2x2 | +7.5 armor, +5% jump height; +5 Elasticity; +12.5% class action |
| Stump and Axe | hat 2x2 | +7.5 armor, +10% critical damage; +5 Might; +4.17% critical chance |
| Wizard Hat | hat 2x2, a purple point with a star | +7.5 armor, spells cost 6.7% less gloop; +5 Viscosity; spells cost 16.7% less |
| Propeller Hat | hat 2x2 | +7.5 armor, falls 8.3% slower; +5 Elasticity; falls 20.8% slower |
| Hardhat | hat 2x2 | +7.5 armor, +4% physical resistance; +5 Hardness; +25% armor strength |
| Cowboy Hat | hat 2x2 | +7.5 armor, +1.67% critical chance; +5 Dexterity; +10% move speed |
| Viking Helm | hat 2x2 | +7.5 armor, +5% attack speed; +5 Might; +12.5% attack speed |
| Crown | hat 2x2 | +7.5 armor, +10% critical damage; +5 Luck; +25% critical damage |
| Chef's Hat | hat 2x2 | +7.5 armor, +0.4 health/s; +41.7% healing received; +1 health/s |
| Top Hat | hat 2x2 | +7.5 armor, +1.67% critical chance; +5 Luck; +4.17% critical chance |
| Beanie | hat 2x2 | +7.5 armor, +4% magic resistance; +10% move speed; +10% magic resistance |
| Tricorn | hat 2x2 | +7.5 armor, +10% critical damage; +5 Dexterity; +25% critical damage |
| Iron Helm | hat 2x2, all armor | +12.5 armor; +5 Hardness; +12.5 armor |
| Flower Crown | hat 2x2 | +7.5 armor, +0.4 health/s; +5 Viscosity; +1 health/s |
| Jester's Cap | hat 2x2 | +7.5 armor, +4% dodge; +5 Elasticity; +10% dodge |
| Bark Vest | armor 2x3, balanced | +15 armor, +10 health; +8 Hardness; +1.6 health/s. **Regrowth:** when its wearer's armor breaks, 12% of the health over 4 s, then it rests 20 s |
| Tin Barrel | armor 2x3, pure armor | +20 armor; +15 armor, +2 Hardness; +40% armor strength. **Hunkered:** 20% less damage while crouching (not sliding) |
| Moss Shawl | armor 2x2, light | +7.5 armor, +6% move speed; +6 Dexterity; +12% dodge. **Windborne:** +15% dodge while faster over the ground than walking, and 0.5 s after |
| Chain Shirt (round 33) | armor 2x3, physical | +10 armor, +8% physical resistance; +16% physical resistance; +8 Hardness. **Aura 6 m:** you and allies +8% physical resistance |
| Quilted Robe (round 33) | armor 2x3, magic | +10 armor, +8% magic resistance; +16% magic resistance; +8 Elasticity. **Ward:** swallows a magic hit whole (no damage over time), then rests 12 s |
| Greased Coat (round 33) | armor 2x2, dodge | +7.5 armor, +6% dodge; +12% dodge; +6 Dexterity. **Slippery:** every hit that lands gives +5% dodge for 10 s, up to five times, until one is dodged |
| Plate Armor (round 33, from A) | armor 2x3, flat | +10 armor, +1 flat reduction; +2 flat reduction; +8 Hardness (2.7 off every hit at A). **Aura 6 m:** allies (not you) get about half of its flat reduction |
| Stuffed Coat (round 33) | armor 2x3, health | +10 armor, +20 health; +40 health; +0.8 health/s, +33% healing received. **Stuffing:** no single hit takes more than 40% of the whole health, on top of armor |
| Traveller's Coat (round 33) | armor 2x3, all-round | +10 armor, +4% of both resistances; +8% of both; +4 Hardness, +4 Elasticity. **Ready:** the first hit of a fight deals 35% less |
| Herbalist's Apron (round 33) | armor 2x2, cleansing | +7.5 armor, +10% status resistance; +20% status resistance; +30 health. **Aura 6 m:** allies (not you) +25% status resistance |

Armor effects (round 33): percentages grow with the tier by `share_multiplier` (the Stuffed Coat's 40% is divided by it), the Plate's flat number by the multiplier; times and the aura's 6 m do not, but auras reach further with ability range. Allies are other players and summons. Auras of one kind do not add up: the best counts. A faint ring shows an aura while someone else stands in it.

| Item | Slot, size | Effect |
|---|---|---|
| Leaf Pin | accessory 1x1 | +4.4 Dexterity; +8.8% move speed; +11% jump height |
| Budget Phylactery | accessory 1x1, relic (C only), a small green orb ringed with green flames | +11 armor, +11.9% magic damage and -30% healing received (heals, not regeneration; the drawback is worth -18 points and buys the rest); +11 armor; +14.7% magic damage. At C: about 18 armor, +14% magic damage, -35% healing |
| Bone Crusher | greathammer 1x3, relic (C only), patterned skin (Ossuary, Grave Moss, rarely Lich) | the Greathammer's attacks at C; Might 0.67, Viscosity 0.17. Every enemy its wearer kills lets loose a flaming skull from where it fell at the nearest other enemy in sight within 22 m (15 fire, homing, bursts 1.6 m; none near, no skull; a kill by a skull sends another). Lines: -150 health, +25.5 Might, +13.5 Viscosity (at C: -20 health, +3.5 Might, +1.8 Viscosity); +9 Might. A greathammer of bones with green flames, the skull looking ahead |
| Brass Bell | accessory 1x1 | +22 gloop; +4.4 Viscosity; +0.88 gloop/s |
| Glow Bead | accessory 1x1 | +4.4 Luck; +3.67% critical chance; +0.88 gloop/s |
| Rubber Band | accessory 1x1 | +4.4 Elasticity; +11% jump height; +11% class action |
| War Drum | accessory 1x1 | +18.3% physical damage after 10 s of fighting, growing from the first second of combat; +4.4 Might; +11% attack speed |
| Evil Eye | accessory 1x1 | 7.3% less damage from an enemy for every status it carries (at most 50%); +4.4 Hardness; +11 armor |
| Hourglass | accessory 1x1 | +14.7% longer statuses its wearer gives (buffs and debuffs, on anyone); +4.4 Viscosity; +0.88 gloop/s |
| Vampire Fang | accessory 1x1 | 8.8% of physical damage dealt as health; +4.4 Might; +22 health |
| Leech Locket | accessory 1x1 | 8.8% of magic damage dealt as health; +4.4 Viscosity; +14.7% magic damage |
| Eel Scale | accessory 1x1 | +8.8% dodge; +4.4 Dexterity; +8.8% move speed |
| Rainbow Marble | accessory 1x1, a marble with a swirl of every attribute's colour | +0.73 of every attribute in every line (so +2.2 of each at S, +5.9 at Void+) |
| Undying Emblem | accessory 1x1, a brass medal with a heart; only from Skeleton Casters (about one in 50; one in 25 before round 34) | effect: when a hit would leave you under 10% health or kill you, you heal 50% of your health instead, then it rests 10 minutes (the status Emblem resting; a death ends it). Lines: +11 health, +2.2 Hardness; +0.88 health/s |
| Fizzy Cork | accessory 1x1 | effect: every kill makes you Fizzy (+20% move speed) for 5 s times the tier's multiplier, anew. Lines: +4.4% move speed, +2.2 Dexterity; +11% jump height |
| Brimstone | accessory 1x1 | effect: Burning you apply becomes Hellfire. Lines: +7.3% magic damage, +2.2 Viscosity; +0.88 gloop/s |
| Plague Bell | accessory 1x1 | effect: Poisoned you apply becomes Infected. Lines: +5.5% attack speed, +2.2 Dexterity; +3.67% critical chance |
| Bloodstone | accessory 1x1 | effect: Bleeding you apply becomes Bloodletting. Lines: +7.3% physical damage, +2.2 Might; +22% critical damage |
| Spyglass (round 32) | accessory 1x1 | +14.7% ability range; +4.4 Elasticity; +0.88 gloop/s |
| Dandelion | accessory 1x1 | 11% less gravity (never below 30%), so higher jumps and longer throws; +4.4 Elasticity; +11% jump height |
| Bone Spoon | accessory 1x1; only in the Haunted Graveyard: skeletons drop it now and then (`skeleton_rares.tres`, 0.015 a kill since round 34) and it is among the graveyard's finds | +2.2 health and +2.2 gloop a second for 5 s after a kill; +0.88 health/s; +22 gloop |
| Cracked Heart | accessory 1x1 | up to +27.5% damage at no health left, half of it at half health; +22 health; +22% critical damage |
| Cursed Finger | accessory 1x1, Lich set, a bony finger with a green ring; exists at C only (`boss_tier`), so it drops at C | -20 health, +30 gloop, +0.48 gloop/s (the lost health is worth -20 points and buys the rest); +0.88 gloop/s; +4.4 Viscosity |
| Short Sword | one-handed 1x2, normal | 8.0 damage; spin slash 11.4, 16 gloop. Might 0.45, Hardness 0.11. Lines: +6 Might; +30 health |
| Dagger | one-handed 1x1, very fast | 3.8 damage; lunge 7.7, 10 gloop. Dexterity 0.24, Luck 0.1. Lines: +6 Dexterity; +5% critical chance |
| Round Shield | one-handed 2x2 | right click blocks the front half; break cooldown 4 s; bash 15 times its tier's factor. Lines: +12% magic resistance; +6 Hardness; +15 armor |
| Crossbow | two-handed 2x2, slow | bolt 15.7; zoom. Dexterity 0.71. Lines: +9 Dexterity; +7.5% critical chance |
| Fire Staff | two-handed 1x3, slow | fire ball 10.4, 1.8 m, knockback 14 (the strongest), burns, 9 gloop; zoom. Viscosity 0.52. Without gloop a hit for 3. Lines: +9 Viscosity; +1.8 gloop/s |
| Greathammer (id `maul`) | two-handed 1x3, slow | 13.3 damage; ground slam 15.6, 2.8 m, knockback 13, 24 gloop, heard when it strikes. Might 0.67, Luck 0.17. Lines: +9 Might; +45 health |
| Twig Bow | two-handed 1x3, normal | arrow 6.5, flies 63 m/s, straight; zoom. Dexterity 0.34. Arrows. Lines: +9 Dexterity; +18% move speed |
| Flintlock | one-handed 1x2 pistol, slow; two can be held | bullet 14.9, hitscan up to 60 m; zoom. Dexterity 0.5, Luck 0.2. Bullets. Lines: +6 Luck; +5% critical chance |
| Blunderbuss | two-handed 1x3 shotgun, sluggish | 7 pellets of 5.1: one on the aim, the others scattered at random (seeded) between a quarter and all of the way to the edge of a 9° cone, each hitscan up to 22 m, 2 s a shot; zoom. Dexterity 0.12, Luck 0.06 per pellet. Bullets. Lines: +9 Luck; +45% critical damage |
| Greatsword | two-handed 1x3, slow | cleave 14, 1.5 m, wide; whirlwind 3 x 7 around 2.4 m, knockback 5, 22 gloop. Might 0.62, Hardness 0.2. Lines: +9 Might; +22.5 armor |
| Battle-axe | two-handed 1x3, slow | chop 14.5, bleeds on 25% of hits; rend 19, always bleeds, 20 gloop. Might 0.7, Luck 0.12. Lines: +9 Might; +7.5% critical chance |
| Morning Star | two-handed 1x3, slow | smash 13.5; flail 2 x 8 around 2.3 m, knockback 7, 22 gloop (no stuns since round 31: its blows stagger). Might 0.6, Hardness 0.22. Lines: +9 Hardness; +45 health |
| Spear | two-handed 1x3, slow | thrust 13, 2.1 m, narrow; charge 17 with a lunge, knockback 9, 18 gloop. Might 0.5, Dexterity 0.32. Lines: +9 Dexterity; +22.5% attack speed |
| Club | two-handed 1x3, slow | whack 12.5, knockback 4; home run 14, knockback 18, heard when it strikes, 20 gloop. Might 0.82. Lines: +9 Might; +22.5% size |
| Rapier | one-handed 1x3, fast | stab 5, 1.5 m; flurry 4 x 3.5, 14 gloop. Dexterity 0.22, Might 0.12. Lines: +6 Dexterity; +5% critical chance |
| Handaxe | one-handed 1x2, normal | hack 7, bleeds on 15%; throws itself for 12, bleeds on 50%, 10 gloop, once every 3 s. Might 0.3, Dexterity 0.15. Lines: +6 Might; +6 Dexterity |
| Mace | one-handed 1x2, normal | bash 7.2; crush 14, always Slowed, knockback 6, 16 gloop (Weak until round 32). Might 0.38, Dexterity 0.08. Lines: +6 Hardness; +15 armor |
| Claws | one-handed 1x1, very fast, count as unarmed | rake 3.6, bleeds on 10%; pounce 3 x 4 with a lunge, 12 gloop. Dexterity 0.2, Luck 0.06. Lines: +6 Dexterity; +10 unarmed damage |
| Throwing Knives | one-handed 1x1, slow (round 31, before fast) | knife 15 (its factor is 3, for the scaling too), 45 m/s, straight; zoom; they never run out. Dexterity 0.25, Luck 0.08. Lines: +6 Luck; +12% move speed |
| Musket | two-handed 1x3 gun, sluggish | ball 34, hitscan up to 90 m; zoom. Dexterity 0.9, Luck 0.3. Bullets. Lines: +9 Dexterity; +7.5% critical chance |
| Frost Staff | two-handed 1x3, slow | frost ball 10.4, 1.8 m (a white burst), knockback 6, slows, 9 gloop; zoom. Viscosity 0.52. Without gloop a bonk. Lines: +9 Viscosity; +18% magic resistance |
| Storm Staff | two-handed 1x3, slow | storm ball 10.4, no burst and no knockback, jumps to two more enemies for half each (bolts of lightning show it), 9 gloop; zoom. Viscosity 0.52. Lines: +9 Viscosity; +22.5% attack speed |
| Arcane Staff | two-handed 1x3, slow | arcane orb 13, a 1.2 m shockwave (a violet ring), knockback 10, 9 gloop; zoom. Viscosity 0.68. Lines: +9 Viscosity; +30% magic damage |
| Fire Wand, Frost Wand, Storm Wand, Arcane Wand | one-handed 1x2, fast | a bolt of 4.4 (Arcane 5.5), 60 m/s to the point under the crosshair, like a staff's, through 2 enemies, 5 gloop (round 30, was 3); Fire burns on 25%, Frost slows on 40%, Storm jumps to one more for half; zoom. Viscosity 0.17 (Arcane 0.22). Without gloop a bonk. Lines: +6 Viscosity; Fire +1.2 gloop/s, Frost +12% dodge, Storm +12% move speed, Arcane +20% magic damage |
| Fire Tome, Frost Tome, Storm Tome, Arcane Tome | two-handed 2x2, normal | held: a stream of 3.3 (Arcane 4.1) every 0.25 s in a 60° cone of 3.5 m, 9 gloop a second; Fire burns on 20%, Frost slows on 30%, Storm jumps to one more for half; zoom. Viscosity 0.13 (Arcane 0.17). The card shows the cost as 9/s. Without gloop a bonk. Lines: +9 Viscosity; Fire +45 gloop, Frost +22.5 armor, Storm +7.5% critical chance, Arcane +1.8 gloop/s |
| Letter, Ω Letter, Ψ Letter (round 34) | consumable 1x1, stacks of 50, never used | the Blacksmith's scrap: melted from gear, paid for raising it (see The Blacksmith). The Letter keeps its tier and is named by it ("C Letter", above S by its shape, "Triangle Letter"); Ω (a relic's frame) and Ψ (a legendary item's) have no tier. Each is its letter cut out of metal, Ω glowing, Ψ gold |
| Red Jelly, Green Jelly, Fizzy Jelly | consumable 1x1, one per cell (no stacks) | Small: 40 health / 40 gloop / +20% move speed for 10 s. Sizes instead of tiers: Small (F, E), regular (D, C), Large (B, A), XL (S, SS), XXL (▲), Refined (■), Pure (Void), each from the lower tier of its pair: 40, 55, 76, 104, 144, 198, 273. Fizzy lasts that many times longer. Drop only as F, D, B, S, ▲, ■ or Void |
| Warp Stone | consumable 1x1, rankless (no tier, no size: the same whatever drops), stacks to 10 in one cell or slot | used up: takes the character to Glably's Estate (not needed there); with friends it opens a portal there for everyone. From pots |
| Ooze of Hardness, Viscosity, Dexterity, Might, Luck, Elasticity | consumable 1x1, one per cell | Sizes like jellies: Small 1 point of that attribute for good, regular 2, Large 3, XL 4, XXL 5, Refined 6, Pure 7, on top of levels, up to the class maximum (so at most double). What does not fit is lost. Gone with the character. Drop only from bosses, their tier rolled with luck; oozes of one attribute dropped together become one larger one |
| Stone Fists | hands 1x1 | hand models, unarmed damage 5 without. Might 0.3. Lines: +6.67 unarmed damage; +4 Might; +10% attack speed |
| Spiked Mitts | hands 1x1 | +13.3% physical damage; +4 Dexterity; +3.33% critical chance |
| Oven Mitts | hands 1x1 | +13.3% magic damage (fire, frost, lightning, arcane); +4 Viscosity; +0.8 gloop/s |
| Barbed Gloves, Ember Gloves, Venom Gloves | hands 1x1, from C (`lowest_tier`) | effect (`CritStatusEffect`, round 31): every critical hit of an attack, whatever it is made with, also gives Bleeding (3 a second for 4 s), Burning (4 for 3 s) or Poisoned (5 for 3 s), times the gloves' tier, beside what the attack gives itself; +4 physical, fire or poison damage per hit (fire and poison as a second hit that lands with it; at C about 0.5); +4 Might, Might or Dexterity |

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
| Shell Tortoise (plods on the ground; round 30, tanky) | +10 armor, +2 Hardness; +30 health; +15% armor strength, +3 Hardness | Snap: 3 physical, 0.7 a second, 2.5 m, Hardness 0.3 | Shell Up: gives its wearer **Shelled** for 3 s: +50% armor strength and 3 health a second (by tier) |
| Flitter Bat (flits round you; round 30, evasive) | +4 Dexterity, +4% dodge; +12% move speed; +6% dodge, +7.5% attack speed | Flick: 3 physical, 1.6 a second, 3 m, Dexterity 0.25 | Blur: gives its wearer **Blurred** for 2 s: +20% dodge chance, +10% move speed |

A pet's card shows each attack in a part of its own: damage (base + from attributes), rate (its own times the wearer's attack speed), reach, the chance of the special (from Viscosity), knockback, and what each attribute adds per point at its tier.

## Gobshas
The merchant of the estate, a snake without limbs on a rag of wares, takes no coins. He hoards: "Gobshas lovess thingss. Pile them all around him, and he feelss sso rich! Give ssix, and he partss with one." Talking to him opens a box with his portrait, his greeting and one choice, **Combine** (round 32; bartering is for another NPC to come, its offers stay in `resources/offers/`, used by nobody).

**Combine:** six pieces of gear from the bag, of any tiers (no consumables), for one random regular item, never a pet, drawn from the dummies' loot with his own seeded generator. Which tier: the mean of the six gear scores is placed on the scale of tiers (F 100 is 0, E 117 is 1, halfway in between), 1.25 is added, and the whole part is the sure tier, the rest the chance of one more:

| Six items | Become |
|---|---|
| six F | 75% E, 25% D |
| three F, three E | about 25% E, 75% D |
| five F and an F pet (pets score double) | about 80% D, 20% C |
| six S | SS or Triangle, so an accessory or the Paintbrush |

The panel shows the odds. What does not fit into the bag lies at your feet, so a trade never fails for room.

**The wheel** (round 34): combining spins a wheel of twelve slices in the tiers' colours, as many of each tier as its odds give (at least one), spread round it. It turns four times in 3.5 s, slowing down, ticks at every slice that passes, stops on a slice of the tier that came, and shows the item in its middle for 1.6 s with a fanfare (`level_up` for the better tier, else `confirm`). The roll happens in the tick as before; where in its slice the wheel stops is looks only. The item is in the bag at once, but the bag shows it only when the wheel stops, or at once when the inventory is closed (Escape).

## The Blacksmith (round 34)
A red torus slime without eyes at his forge in the catacombs, now a `Merchant` (`smiths`): talking to him offers **Melt** and **Temper**. Both take items from the bag one at a time (the Melt box holds six, each melted on its own), never worn ones, letters or other consumables.

| | Melt gives | Temper to tier N costs |
|---|---|---|
| a regular item | 1 letter of its tier | 4 letters of N (`temper_cost`) |
| a relic or a boss's item (the Cursed Finger too) | one Ω letter for every tier from F up to its own (4 at C) | 4 letters of N, and one Ω letter for every tier from F up to N (C to B: 4 B and 5 Ω) |
| a legendary item | one Ψ letter for every tier from F up to its own | 8 letters of N (`legendary_factor` 2), and one Ψ letter for every tier from F up to N |

Tempering keeps the item's pattern and version, and stops at its highest tier (`top_rank()`, S for gear for now). Letters of N come only from melting items of N, so a raise always costs four items of the tier it becomes; relics and legendary items cost more on purpose, so they are not swapped about easily (the user's call). The Temper panel shows the item at its next tier and every letter it costs as "have/need", red when short. Everything goes through `Inventory.exchange`: all or nothing.

## The vault (round 34)
Eight chests of 9 x 5 cells behind the open gate in the catacombs. E at one opens its panel left of the inventory, with a tab for each of the eight: **four of the character's own** (white tabs; saved with the character and lost with it when it is gone for good) and **four shared ones** (gold tabs; the same for every character saved on this computer, kept in `characters.json` beside the slots). Every player sees only their own vault, also in a friend's estate: nothing in it is ever sent to the others. Items go in and out by dragging (also straight onto an equipment slot, or out onto the ground) or by a right click, which moves them between the chest and the bag; equal stacks join, whether dropped onto each other or moved by a right click. What lies in the vault cannot pay a merchant, be used from there or be stolen. Walking more than a metre out of a chest's reach closes the panel.

## Specials
2x2 in the bag (round 31; shown small in their slot), one class each. Their effect is the primary, so up to D they only do their thing; from C and S they give the two lines listed. Damage grows with the tier, durations and reach do not. Commands are entered while Shift is held.

| Special | Class | Command, gloop | Effect | Lines from C; from S |
|---|---|---|---|---|
| Arcane Focus | caster, Spellslinger | none | scrolls cast from the hotbar are not used up | +9 Viscosity; +1.8 gloop/s |
| Pact | caster, Warlock | none | with both hands empty: spectral sword 18, spear 16, hammer 26 in turn, arcane, 6 gloop each, Viscosity 0.7. Without gloop a normal punch | +9 Viscosity; +9 Might |
| Chalice | tank, Paladin | down, up, up, 25 | Mended: 6 health per second for 5 s, for you and allies within 8 m | +9 Viscosity; +9 Hardness |
| Cloak | assassin, Rogue | down, down, 20 | Cloaked 4 s: invisible, enemies lose you; the next attack ends it and is a critical hit. Being hit does not end it | +9 Luck; +9 Dexterity |
| Poison Flask | assassin, Poisoner | left, down, right, 18 | the next attack throws it, about 20 m at most (28.5 m/s; 12.5 m before round 30): a 3 m puddle for 5 s; enemies in it are poisoned, 5 damage per second, until 3 s after they leave | +9 Luck; +9 Viscosity |
| Marked Deck (reworked in round 32) | assassin, Trickster | Card: right, up, 6. Call: right, left, right, 20 | **Card:** the next attack throws a card (10 arcane, Viscosity 0.5) that puts a **mark** on what it hits; marks stack up to 10 on an enemy and last 8 s, anew with each. **Every weapon hit** on a marked enemy sets off one mark: 8 arcane, Viscosity 0.3, times the tier (cards, marks, chains and damage over time do not). **Call** sets off all marks at once, at any distance and without sight. **Passive:** each mark out gives +5% attack speed (the buff Streak with its count) | +9 Luck; +9 Viscosity |
| Horn | tank, Paladin | up, up, 20 | Taunted: enemies within 10 m go after you for 6 s (skeletons, turret, sentries) | +9 Hardness; +9 Might |
| Reliquary | tank, Paladin | down, right, down, 25 | Sealed: enemies within 8 m deal 25% less for 8 s. Was Knight's Seal | +9 Hardness; +22.5 armor |
| Banner | tank, Warrior | up, down, down, 30 | plants a banner (build, 60 health, 45 s): allies within 6 m are Rallied, +25% attack speed, until 2 s after they leave | +9 Might; +9 Hardness |
| Chain | tank | right, right, down, 18 | the next attack throws a chain 7 m: 12 damage, Might 0.2; what it hits (enemy, ally, crate) is thrown to the Tank's feet in 0.45 s. Allies are not hurt | +9 Might; +9 Elasticity |
| Totem of Giants | tank, Berserker | up, down, up, 25 | Giant: +20 Might for 10 s, so much larger | +9 Might; +45 health |
| Paintbrush (round 32; the Whistle before) | caster, Artist | Paint: left, left, up, 40 | paints a **familiar** that fights beside you (see below), **three at a time** (a fourth replaces the oldest); drops up to Void+ | +9 Viscosity; +1.8 gloop/s |
| Grapnel | ranger, Scout | up, up, 15 | the next shot is a hook (16 m): the Ranger is thrown to where it lands, then Aloft for 3 s: falls with 35% of gravity and at most 35% of the fall speed | +9 Elasticity; +9 Dexterity |
| Quiver | ranger, Hunter | right, right, 12 | bows and crossbows +15%; loads the next arrow (20 s): it slows by 25% for 4 s | +9 Dexterity; +7.5% critical chance |
| Ammo Pouch | ranger, Hunter | right, right, 12 | guns +15%; loads the next bullet (20 s): vulnerable, +25% damage taken for 5 s | +9 Dexterity; +9 Luck |
| Engineer's Manual (round 31: both manuals in one) | ranger, Engineer | down, up, down, 30; down, down, right, 30 | builds a sentry in front: 60 health, bolts of 8 within 10 m every 1.2 s, Dexterity 0.2; or a campfire: allies within 6 m are Warmed, +4 health and +4 gloop regeneration a second until 2 s after they leave, 60 health. Each lasts 45 s, two builds at a time | +9 Elasticity; +9 Dexterity |

**Familiars (round 32):** creatures with a body and health of their own, on the players' side. Enemies go for them as for players. They follow their painter and keep a little apart from each other, fight only while the painter is in combat or down, within 14 m, find their way in dungeon rooms, and mend out of combat. They stay for as long as they live (round 33): until they fall, are the oldest of four, are left more than 35 m behind (a notice says so), or the painter takes the brush off or is gone for good. A painter who is down keeps them. Health and arcane damage grow with Viscosity (1.5 health, 0.2 damage a point), then with the tier; their hits count as the painter's and may be critical. Green on the map and in their bar.

| Familiar | Tiers | Health, hit | Does |
|---|---|---|---|
| Spider, 0.8 m | F to C | 70, 7 every 0.8 s | quick bites that poison; dashes |
| Armadillo, 1 m | B to SS | 130, 15 | curls up (0.35 s) and rolls 14 m/s for 0.7 s through its target and everyone on the way, throwing them at 7 m/s |
| Bear, 1.8 m | Triangle to Void+ | 260, 26 every 1.5 s | swipes all in front within 1.5 m of its paw, throwing at 8 m/s; roars every 9 s: enemies within 9 m are taunted to the bear |

**Builds:** two per player, of all kinds together (sentry, campfire, banner); a third replaces the oldest. They belong to their owner's team and vanish with the owner.

## Hotbar, scrolls and cantrips
Nine slots, keys 1 to 9 (a gamepad's d-pad has 1 to 4), for jellies, oozes, scrolls and cantrips. Items there give no stat bonuses.

Scrolls and cantrips are consumables (1x1, any class) cast with their command while Shift is held; their key only says so. They keep their tier, which scales damage and healing (Feather's time grows with the percentage factor), and have no lines. A scroll is used up when cast, unless Arcane Focus is worn; a cantrip never is. The same spell twice in the hotbar is listed once.

| Item | Kind | Command, gloop | Effect |
|---|---|---|---|
| Scroll of Fireball | scroll | left, right, left, 25 | fireball 35, 3 m, knockback 18; what it hits burns. Viscosity 0.9 |
| Scroll of Frost | scroll | down, left, right, 16 | frostbolt 22, frost, slows by 25% for 4 s |
| Scroll of Sparks | scroll | up, up, right, 20 | a spark above you zaps the 3 nearest enemies in sight within 12 m for 28 lightning (Viscosity 0.6), one more for every 15 Viscosity |
| Scroll of Skulls | scroll, relic (C only) | down, left, down, 30 | three flaming skulls of 12, fire, that home in (2.4 rad/s, 22 m) and burst (1.6 m, knockback 7); Viscosity 0.4 |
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
| Greatsword | wide cleave; whirlwind | Greatsword |
| Battle-axe | chop that may bleed; rend that bleeds | Battle-axe |
| Morning Star | smash; flail around | Morning Star |
| Spear | long thrust; charge with a lunge | Spear |
| Club | whack; home run that throws far | Club |
| Rapier | long stab; flurry | Rapier |
| Handaxe | hack that may bleed; throws itself, with a cooldown | Handaxe |
| Mace | bash; a crush that slows | Mace |
| Claws | rake; pounce; count as unarmed | Claws |
| Throwing Knives | a thrown knife | Throwing Knives |
| Staff | a ball that bursts; a bonk without gloop | Fire, Frost, Storm and Arcane Staff, each with its own shot |
| Wand | a fast bolt that pierces; a bonk without gloop | Fire, Frost, Storm and Arcane Wand, each with its own bolt |
| Tome | a held cone that drains gloop; a bonk without gloop | Fire, Frost, Storm and Arcane Tome, each with its own stream |
| Bow | arrow | Twig Bow |
| Crossbow | bolt | Crossbow; Kicking Crossbow with its own bolt |
| Flintlock | bullet | Flintlock |
| Blunderbuss | 7 pellets | Blunderbuss |
| Musket | a hitscan ball, 90 m | Musket |

**Stagger** (round 31, the user's rule), so melee can do its job: a melee hit that takes at least **4% of an enemy's health** (`Enemy.poise`, after resistances) interrupts it, as in a fighting game: what it does is cut, it flinches and stands. 0.35 s for a hit of just that share, up to 1.2 s for heavy ones (4 s more per whole health bar). Every such hit staggers again, without a guard, so an enemy attacked up close never gets to act. No weapon factors: what a hit takes decides.
- Only melee: shots, spells, a tome's cone, chains and riders never stagger. A shield bash does.
- Immune (`poise` 0): the Skeleton Brute, the Skeleton Bull, the Necromancer, every boss and mini-boss to come.

**Telegraphs** (round 31): an attack that comes down on a spot is shown on the ground by `Telegraph`, a **red** ring that fills up for **1 second** (`Telegraph.TIME`); a shot by a red line along its way that gets brighter and thicker for as long (`AimLine`, round 32). Every such attack from now on uses them. The bull's pawing is its warning, as long, without anything on the ground (the user's wish).

**Dual wielding:** with an attacking weapon in each hand (not a shield) the hands still take turns, but every attack runs 1.5 times as fast (`CombatController.dual_wield_speed`), so about half again the damage a second. Heavy weapons are two-handed, slow and scale with Might; medium ones one-handed with Might and Dexterity; light ones fast with Dexterity. **Elements:** Fire burns, Frost slows, Storm jumps to one more enemy for half the damage (two from the Storm Staff), Arcane deals 25% more and nothing else, and grows 1.3 times as much with Viscosity (staff 0.68, wand 0.22, tome 0.17). The Fire Staff burns on every hit, as the Frost Staff slows (round 25). **Every weapon's normal attack deals 10 to 18 a second at F** before attributes and statuses (a test checks all of them).

**Traits** an attack may have: a chance to give its status, lightning that jumps to nearby enemies for a share of the damage, several strikes in one attack, a cooldown, a held cone, shots that pierce.

| Status | Effect |
|---|---|
| Bleeding | 3 physical per second for 4 s |
| Bloodletting | instead of Bleeding with the Bloodstone: 5% of the victim's current health a second for 4 s, never less than Bleeding's 3 |
| Burning | 4 fire per second for 3 s |
| Hellfire | instead of Burning with Brimstone: 12 fire per second for 3 s |
| Infected | instead of Poisoned with the Plague Bell: 5 poison per second for 3 s, and with every portion it passes to the victim's allies within 3 m (anew), so a crowd keeps it going |
| Stunned | 1 s: no moving, jumping or attacking; still thrown as usual |
| Silenced | 1.5 s (the ghastly room gives it anew while inside): no gloop can be spent, so no spells, magic weapons, tomes, class actions or bashes that cost gloop, no paid wall jumps and no blocking |
| Weak | 5 s: deals 25% less damage (the Reliquary) |

Damage over time is never dodged and skips flat reduction; resistances apply.

**Damage numbers:** physical white, every magic type pale blue, poison and environment in their own colours. They float through the world but are drawn on the screen in the pixel font, the same size at every distance: 8 (criticals and the running sum 16).

**Shield bash (every class):** attack while blocking with a shield. 15 gloop; 15 damage times the shield's tier factor (`bash_ratio`), plus 0.4 per point of Might; it throws everything in front at 6 m/s plus 0.2 per point of that damage (never faster than any knockback), allies too, who are not hurt. Elasticity does not change it; it is no class's action.

**Shots that stay:** arrows, bolts, knives, the thrown Handaxe and cards stay stuck in a wall or floor for 8 s; bullets, musket balls and pellets leave a hole for 10 s (`ProjectileData.stick_time`; only looks, never in what moves).

## Sets
The lowest worn piece gives the tier of the bonus.

The Rain and Trophy sets are gone (round 26). The **Lich set** is meant for a character on very little health (even 1) whose gloop becomes its life:

| Set | Pieces | Bonus |
|---|---|---|
| Lich | the Cursed Finger (accessory, see Items; the only piece so far, from the Novice Necromancer); three more listed but not made yet (`lich_crown`, `lich_robe`, `lich_grasp`) | 2: +20 max gloop. 3: +2 gloop/s. 4: the buff Undying Pact: damage that gets past armor takes gloop instead of health while there is gloop. It cannot be had until the other pieces exist |


## Relics
Relics (category `RELIC`, round 30; called artifacts before) are something special dropped by bosses, mini-bosses and enemies: an effect, a spell or a patterned skin, beyond what their budget buys. They have a wobbling frame with their name on a plate and say ", relic" on their card. The Novice Necromancer's own items (Budget Phylactery, Scroll of Skulls, Bone Crusher) are relics at C (`boss_tier`), since he is a mini-boss. **Legendary items** (category `LEGENDARY`) drop only from real bosses and are crazier than relics; none exist yet. They have the twisting strands round their frame and read "Legendary accessory" and so on. A pattern reads by its version's name and number ("Piebald, pattern 417"). The tier never changes the effect. There is no limit, but the same relic twice counts once.

| Relic | Slot, size | Effect | Rare versions |
|---|---|---|---|
| Kicking Crossbow | two-handed 2x2, slow, 22.9 damage, Dexterity 0.5. Lines: +9 Dexterity; +22.5% jump height | shots throw the shooter back at 11 m/s, each further one in the air half as hard | Dapple 7%, Nightmare 1% |
| Baggy Skin (armor until round 33) | accessory 1x1: +11 armor; +4.4 Elasticity; +2.2% damage reduction (reserved) | pushes are twice as strong | Koi 7%, Northern Lights 1% |

The Downhill Stone was removed in round 30.

## Drops
**A boss's own items** drop only at their tier (`ItemData.boss_tier`) and are never made below it: the Novice Necromancer's relics are C, and so is his set piece, the Cursed Finger. Since round 34 the Blacksmith raises them higher, and saves keep the raised tier. **Special drops** (the Necromancer's rares, the graveyard's finds, the casters' Undying Emblem, the skeletons' Bone Spoon) drop half as often since round 34: they were too common. **Lowest tiers** (`ItemData.lowest_tier`, round 30): Brimstone, Plague Bell and Bloodstone exist only from A, the Vampire Fang, the Leech Locket and the Undying Emblem only from C; at that tier they are as strong as any item of it, and they grow as usual above it. Loot that rolls a lower tier picks another item of its table that exists there, Gobshas never combines one into a lower tier, and anything asked for lower (the creative menu, a save, a test) is made at its lowest tier. **Set pieces** have the twisting strands of legendary items, with one dot per piece of the set at its top, lit for each one worn. Gobshas's **Combine** gives gear only, never a consumable. A trade with a full bag goes through when what is paid makes room: the bag is packed anew if need be, and a consumable bought may take a free hotbar slot. Things that pick their own target (the spark, lightning chains, homing shots, the Bone Crusher's skulls, minions and pets, turrets, spreading statuses) leave pots and tombstones alone; blasts, swings and puddles still break them.

Nothing lies in the test map; the creative menu (F9) gives any item at any tier. Everything dropped vanishes after 300 s and blinks for the last 20. What drops is rolled from a seed drawn when the map loads (`LootDropper.world_seed`), so every visit drops differently.

| Source | Drops | Rate |
|---|---|---|
| Dummies' table (`dummy_loot.tres`) | all regular items (the newer accessories and gloves at weight 1 each), specials, scrolls and cantrips, and rarely the four pets. Dummies never go down since round 25, so it drops only from a dummy made mortal (tests) and feeds Gobshas's Combine | half an item per kill without luck |
| Pots (`pot_loot.tres`) | mostly jellies, sometimes an accessory or a warp stone | 0.8 items a break; a broken pot stays broken |
| Skeletons and archers (`dummy_loot.tres`, up to E) | the common table | half an item per kill |
| Skeleton bull (up to D) | the common table twice | about one item per kill |
| Novice Necromancer (E to D) | the common table three times, never F (`lowest_tier`), so half E and half D; `ooze_drops.tres`: an Ooze of Viscosity one kill in five (0.2 on average), no other attribute; `necromancer_rares.tres` (amount 0.25 since round 34, 0.5 before; weights 1, 1, 0.25, 0.5): the Budget Phylactery, the Scroll of Skulls, the Cursed Finger (about one kill in 22) or, rarest, the Bone Crusher. All of it lies in a wooden chest | |
| Turret | jellies | 0.7 items per kill |

Sets and relics drop nowhere yet, but for the Necromancer's.

## Title screen (round 34)
Before the game starts, Godot shows **Nye Studios' logo** for at least 1.5 s on its own green (#6B753C) to the edges of the screen. Then the title: **GLABLY** in bubbly pixel letters in the icon's colours (outline #24508f, body #7cc4ff, its foot #4f9be6, a pale top edge #d4ecff, a white shine), each letter bobbing after its left neighbour; the buttons on a dark panel under it. Behind them six floating **surf ramps** (prisms 10 m long, 4.5 wide, 3.5 high, faces at 57°) stand in a ring of 13 m at heights from -1 to 3.5 m, and seven slimes surf them at 11 m/s: along the outer face of each, carving down and back up once or twice, then off its end in an arc 2.5 m high onto the next, now and then with a spin or a flip, landing with a squash. A camera circles outside the ring, once in about 2.6 minutes. Nothing there can be played.

## Glably's Estate (metres, north is -Z, y is height)
Round 28 (redone): a rock moored in the night sky above a night sea far below (painted in the sky since round 30, so it never ends at an edge), about 95 x 105 m with its piers. The estate connects the realms, so pieces of them are grafted on: a shelf of the Haunted Graveyard, a tower toppled into the courtyard from somewhere. Chains hang from the rock's underside into the fog. The game starts here.

```
                          +---- CASTLE ROCK, keep floor y 12 ----+
  SPIRE (crystal y 46)    | Gate Hall | GREAT HALL 13 x 25,      |  ROUND TOWER (cone 45 deg)
  chimney 3.2 m           | (portals) | ceiling 16 m, pedestals, |  Stylist's balcony y 18
  WEST TERRACE y 19 ------+           | mezzanine 7 m, Quest Hall|
  gutter chute 20 deg     +---- gate (y 12) < grand stair 35 deg +
  GRAVEYARD SHELF y 2           PLAZA y 6: fountain,              COURTYARD BOWL y 3:
  graves, dead trees,           water rising into the portal,     dummies, pots, Pudding, Thwap,
  campfire + Sizzle             Plop in the pool                  toppled tower 25 deg, lone doorway,
                                causeway 15 deg                   rune stones up to the balcony
           DOCK SHELF y 0: two piers into the void; an airship moored at each (round 30)
```

| Area | Where | Notes |
|---|---|---|
| Keep | x -16 to 14, z -42 to -14, floor y 12 | walls of three heights (west 27, middle 30, east 22) with battlements and lit windows; the gate at x 1 to 5 |
| Great Hall | x -7.5 to 5.5, z -40.5 to -15.5 | 16 m to its roof; a mezzanine at 7 m along the west and north, reached by a 30° stair along the east; the dais under the north mezzanine with the three pedestals at x -5, -2 and 1, z -37.5; a hearth, two chandeliers, banners; the view of the pedestals at -2, 14.2, -31.1 |
| Gate Hall | west wing, ground | three arches: the Haunted Graveyard's portal (challenge F, levels 1 to 3) on green runes, the Undying Beach's (challenge F, levels 2 to 4, turquoise; round 34) in the second, one "Sealed" |
| Quest Hall | west wing, upper floor (y 19) | a long table with a map and candles, chairs, a quest board with notes; doors to the mezzanine and to the west terrace |
| South balcony | over the gate, y 19 | off the mezzanine; a drop to the plaza |
| Catacombs | under the keep's east part, y 4 to 11.5 | down a stairwell in the east wing (from its south end, rails round it): the forge with the Blacksmith (no eyes), an anvil, a trough, a weapon rack; the **Vault** behind a gate of bars standing open (round 34): eight chests and a shelf of jars. Four iron-bound ones along the west wall are the character's own, four gold-bound ones facing them are shared by every character saved on the computer; each holds 9 x 5 (see "The vault" below) |
| West terrace | x -30 to -16, y 19 | the start of the gutter and of the chimney |
| Spire | -22.2, -31, to y 46, a pavilion to 50, a cap to 56 | the 3.2 m chimney between it and the keep's west wall, its ledge 8.5 m up; then 14 rune stones round the shaft, 1.3 m apart in height, up to the **Crystal** pavilion at its top, a glowing double cone that turns and bobs (only by parkour). Its E opens the game to friends (on Steam while Steam runs, else on the network) and closes it again; its light is brighter while open. A friend's crystal only says that the host closes it |
| Round Tower | 24, -8, radius 4, to y 24, a 45° cone to 28.3 | the **Stylist's balcony** at y 18 on its south side, reached only by 11 rune stones from the courtyard (the first at 1, 2, 3.5 and 5 m): a lit doorway under an awning, a mirror, a wardrobe, a hat on a stand |
| Gutter | x -24, from the terrace (y 19, z -12) to the dock (y 0, z 40) | a stone chute at 20°, the long slide; the dock is its run-out |
| Plaza | x -15 to 15, z -12 to 12, y 6 | the grand stair (35°) up to the gate; the fountain at -5, 2: a basin 9 m across, healing 15 health and 10 gloop a second within 4.6 m; blue motes rise from it into the arrival portal 9 m above, green motes rise over the pool; Plop floats in it. Travellers arrive at -5, 9 facing the castle |
| Courtyard bowl | x 15 to 44, z -12 to 24, y 3 | down a ramp from the plaza; three dummies, Thwap beside them, pots, Pudding; a tower toppled at 25° up to a lookout (y 9, a pot); a lone sealed doorway to wall-jump, a stone with a pot behind it at 3.4 m; no labels |
| Graveyard shelf | x -34 to -16, z -8 to 22, y 2 | down a ramp from the plaza; graves, a tomb, dead trees, green lanterns; Sizzle at a warm campfire |
| Dock shelf | x -32 to 32, z 12 to 46, y 0 | up to the plaza by the causeway (15°); two piers out over the void (west 18 m, east 12 m); lamps, crates |
| Airships (round 30, ghost ships before) | beside the piers, decks level with them | moored mid-air, all opaque: a wooden deck on a wicker gondola with rails, sandbags, a wooden plank to its pier, a propeller at the stern, warm lanterns, ropes up to a long envelope of eight-sided rings in two colours with four fins at its tail, which bobs a little (the deck stays still). The **big airship** (26 m, west pier, red and cream) carries the **Wilderness door** ("The Wilderness (not open yet)"). The **small one** (14 m, east pier, in Gobshas's purple and lilac) is his shop: he waits aboard among his wares and crates |
| Sky | | night: stars, the moon drawn as the logo slime (north-east), a red glow on the west-north-west horizon with the black silhouette of a tall tower, like the Spire but far taller; a blue moonlight and a weak red light. Below the horizon the **night sea** (round 30, `ps1_night_sky`): water darkening in bands towards straight down, slow swells in steps, a path of glints flickering under the moon, fading into the haze at the horizon |
| Falling | below y -55 | the estate catches you: you drop out of the arrival portal into the fountain, unhurt |
| Spawn | -2, -22 | in the hall, before a character is chosen |

**The chatty slimes** (`scenes/npcs/plop`, `thwap`, `sizzle`): E talks; each says its lines in turn in the remark box with its own face and name. Plop floats in the fountain, Thwap stands by the dummies, Sizzle sits at the campfire.

**Test pieces in disguise:** the 15° ramp is the causeway, the 25° the toppled tower, the 35° the grand stair, the 45° the Round Tower's cone, the 20° long slide the gutter, the chimney and single wall stand between the keep and the Spire and as the lone doorway, the 1 / 2 / 3.5 / 5 m platforms are the first rune stones. The 60° slope and the practice turret are gone.

**Future rooms** (the room slots can take these): Stylist's Parlour, Quest Hall, Alchemy Lab, Library, Trophy Room, Menagerie, Tavern, Shrine, Observatory, Workshop, Collection Hall, Guest Rooms. 

## Haunted Graveyard (metres, north is -Z)
`scenes/maps/graveyard.tscn`, behind the second door in the estate's west arcade (-13.6, 15). Night: a dark sky, moonlight, green fog from 8 m. **A run is 8 to 10 rooms** (`DungeonLayout`, a new layout every visit, from twelve kinds and the ritual), each of another kind. The first is entered by its south door at the portal; a **main way** leads from it to the ritual, the boss's room, entered from its south; a **branch** of one or two rooms leaves the main way somewhere between and ends in a **dead end** (nothing special waits there). Rooms connect on any side: a door sits in the middle of every cell edge on a room's outline, the layout uses some, the fence stays shut at the others, and a path leads 10 m in from every door in use. Rooms are joined by passages of 6 x 4.5 m (path, iron fence, an iron gate, two green lanterns) turned their way, keep at least 6 m apart elsewhere, and lie in clearings of a dead forest that grows around and between them and fades into the fog. **A room wakes** (its sleepers climb out) once a player is past its halfway mark from the door they came in by, or within 10 m of any other door (round 30: nobody slips along the edge to the next door); then **flame walls** of green fire burn across every door a passage leads on from (not the way in from the portal) until no enemy inside the room stands, and in the ritual until the Necromancer has fallen. Players inside cannot pass them; since round 30 players outside walk in through them, so a friend who comes late is never shut out. Shots pass. **Loot in every room** (round 30): pots to break (the pots' table and a 2.5% roll of the graveyard's finds) or **sealed coffins** to search with E (60% an item, the finds first, else a skeleton climbs out; the lid slides aside): the graveyards 3, 4 and 6 pots and 1, 1 and 2 coffins, the giant graveyard 4 pots, the church and gallows hill 2 pots each besides their chests, the ritual 4 pots, the mass grave 4 coffins in its pit, the bog one on each island, the maze one in each of its four dead ends; the graverobber's graves, the urn crypt's urns and the ghastly room's pots and chest as before. Rank F: pots and graves drop at most F (a boss's item at its own tier). Nothing in a dungeon comes back once knocked out. Arriving, the screen fades in from black under "Haunted Graveyard" in large letters.

| Piece | Where | Notes |
|---|---|---|
| Arrival | room 1's south gap, at 0, 0 | the portal home stands in the gap (an invisible wall behind it); players arrive at 0, -6; walls like it close both sides of the gap (round 31: one could walk out past the portal) |
| Fences | around every room | iron bars every 2 m with stone pillars at the gaps (`GraveFence`); its collider is an invisible wall 40 m high on the bounds layer: players and enemies cannot leave, shots and the camera pass between the bars |
| Dead forest | 45 m around the run | `DeadForest` with the run's rooms and passages kept clear: about one tree per 43 m², stumps, fallen logs and stones, all solid |
| Graveyard room | regular 40 x 40 (kind "graveyard"), long 30 x 64 ("graveyard_long"), XL an **L of three 36 m cells**, 72 x 72 with the north-east corner missing and eight doors round its outline ("graveyard_l") | rows of breakable tombstones 4.5 m apart with cross and broken graves among them, tombs, dead trees, an angel statue, an obelisk (the L: a mausoleum, a well, two statues, two obelisks), coffins, bones, dead bushes, broken fences; 6, 7 or 10 enemies rolled from the pool, lying under the ground until the room wakes, every other one at a tombstone of its own; nothing comes back |
| Graverobber room | 40 x 44 (kind "graverobber") | eight **dug graves** (pit, dirt heap with a shovel, a headstone, a lid) among half-thinned rows of tombstones, a mausoleum, a well, tombs; E searches one once: 55% an item (first a 2.5% roll of the graveyard's finds, `graveyard_finds.tres`: the Necromancer's rares or the Bone Spoon, a boss's item at its own tier; else the common table at most of the dungeon's rank, F), else an enemy from the pool climbs out of it at once, grown for the party; 5 enemies sleep under the ground as in the graveyard; nothing comes back |
| Haunted church | 60 x 68 (kind "church"; no west door, the church stands there) | a **ruined chapel** west of the path (18 x 32, walls 8 m high with holes and broken tops, a broken doorway at the front). Its roof stands only at the north end (10 m deep) and over the door (7 m), at 8.4 m behind parapets; the nave between is open to the sky, with fallen beams, pews and a green-lit altar. **The way up is inside:** six heaps of rubble climb from the door to the north roof in steps of 1.2 m (jumps and vaults). A **bell tower** of 15 m stands at the front west corner, its belfry glowing green: it casts a **homing flaming skull every 5 s** at the nearest player it sees within 34 m (18 damage, `tower_skull.tres`, from the belfry's corner toward the chapel; the caster itself cannot be hit and is not on the map). Round 34: the glow is a **green core** hung like a bell 2.6 m over the belfry's floor (150 health, a `Breakable`), which shows over the tower's top from about 17 m away on the ground and from the chapel's front roof: shot (or reached) and broken, the skulls stop for good and it bursts into loot that falls to the ground south of the tower (the pots' table twice, one roll of the common table and one of the graveyard's finds, at most the dungeon's rank, F, like the pots'). **3 Skeleton Casters posted on the north roof**, awake from the start; on the roof a **wooden chest** filled when the run is laid out from the Necromancer's tables (two rolls of his E to D gear, his oozes and his rares, at least one item); 5 enemies sleep below; nothing comes back |
| Ghastly room | 44 x 44 (kind "ghastly") | spirits drifting in loops (looks only), a **crypt hut** you can walk into, statues, a well, thinned graves; the whole room **silences** players inside (Silenced, 1.5 s after leaving: no gloop can be spent); a **green haze** hangs along its fence (stippled curtains 4.5 m high, `haze.gdshader`) and green motes drift low inside, so the silence shows from outside; 8 **pots** (the common pot's consumables and rare accessories, at most of the dungeon's rank, F, and a 2.5% roll of the graveyard's finds); 6 enemies sleep under the ground. **Its fight is optional** (round 30): the room never wakes by itself, so a silenced caster may walk through; the **chest in the hut** (the Necromancer's tables, like the church's) spills its loot when opened, and then the sleepers climb out and the flame walls burn until they are down; nothing comes back |
| Giant graveyard | 50 x 52 (kind "giant") | two **giant graves** at the north (headstones about 4 m high, mounds of 3 x 8 m), giant bones, an obelisk, a statue, tombs, graves; E at a giant headstone (within 3.6 m) makes the character say a line in its own box: "Thankfully they aren't here." (west) and "What could be so big?" (east); 6 enemies sleep under the ground; nothing comes back |
| Urn crypt | 48 x 48 (kind "urns") | an ossuary under the sky on a stone floor: **20 rows of urn shelves** 2.8 m high (a jump and a vault get you on top) and 1.2 m deep, with dark niches, in two blocks north and south of a middle aisle, with **lanes of 2.6 m** between them and aisles at both ends; its doors lead into the aisles. **8 lane ghosts** each guard one lane (see below). **12 urns** at the shelves' feet, facing into their lanes: E searches one once and it always gives an item (first a 2.5% roll of the graveyard's finds, else the pots' table, at most of the dungeon's rank). 6 enemies sleep in the aisles. The ghosts do not hold it shut: it opens when its enemies are down |
| Mass grave | 48 x 48 (kind "pit") | a **pit 4.5 m deep** in the middle (22 x 22; a jump and a vault reach 3.7 m), sunk into the level ground since round 31 (it was a raised terrace): earth walls, two **ramps** (2.6 m wide) up along its west and east walls, bones, open and sealed coffins. Trees, lanterns and tombstones round it. 4 enemies sleep above, 3 in the pit, and a **skeleton bull** on the rim: a charge or a blast throws you in. Wall jumps and class actions also get you out |
| Sunken bog | 48 x 48 (kind "bog") | the floor is **bog muck** (olive, bubbling): standing in it **poisons** (Poisoned, 5 a second, lasting 3 s after leaving; players only, the skeletons are at home in it). **Dry ground 0.3 m high** to hop across: a stone **causeway** 10 m in from every door, the slate roof of a **sunken crypt** in the middle (10 x 10), a ring of **24 stepping stones** (2 x 2) round it, and four **grave islands** (4 x 4) in the corners with a tombstone and a tree or a lantern; no gap is wider than 3.5 m (a walking jump covers about 5). **3 Skeleton Archers posted**: on the crypt roof and on two islands; 4 enemies sleep in the muck, never a bull (it gets stuck on the dry ground) |
| Gallows hill | 48 x 48 (kind "gallows") | a stepped **hill of three terraces** of grass (28, 18 and 9 m square, their tops at 2, 4 and 6 m; a jump reaches 2.2). **Ramps** wind up: from the south door onto the first terrace, along the second terrace's east wall, along the third's north wall. On top the **gallows** (posts, beam, a noose), a dead tree and a **wooden chest** filled from the Necromancer's tables like the church's. **2 Skeleton Casters** posted on the second terrace, **3 Skeleton Archers** on the first; 4 enemies sleep in the corners; rows of graves round the foot |
| Mausoleum maze | 48 x 48 (kind "maze") | a fixed **maze of mausoleums** on a grid of 9 x 9 cells of 5.33 m, filling the room from fence to fence (no way round): stone blocks 3.2 m high under a slate roof at 3.4 m, so a jump and a vault (3.7 m) get you onto the roofs to run along them. Every door leads into it and through to the middle; sealed doors on every other block, lanterns, bones and coffins. 7 enemies sleep in its lanes and a **skeleton bull** waits in the long lane south of the middle |
| Ritual (the boss's room) | 50 x 50, the end of the main way, entered from the south only | the crypt at the north with the boss's doors; a ritual circle in the middle on a dais 0.3 m high with a sloped rim (round 32: the path covered it) (dark stone, a ring of green fire, a pentagram, ten candles, a pulsing light) with **5 Skeleton Casters** posted on its points, awake from the start; graves and tombs at the sides, statues by the crypt; nothing comes back here |
| The Novice Necromancer | behind the crypt doors | each ritual caster that falls sends a green wisp to the doors (the doorway glows brighter); when all five have flown in **and a player is in the room**, his entrance begins (round 33): the room's flames burn and the doors rattle for 1.4 s, then burst open in a **shockwave** that throws every player, familiar and loose object within 12 m away from them without damage; he walks 5 m out in 2 s, stands for 1 s, and can be neither hit nor stopped until then. Everyone in the room sees it through a camera at the crypt, with black bars and his name, and their controls are off for those 4.4 s; once per visit; his health shows at the top of every player's screen; where he falls his loot lies in a wooden chest (E opens it), a portal to the estate opens 3 m south of it, and nothing in the run comes back any more |

**Lane ghosts** (`scenes/enemies/lane_ghost.tscn`, the urn crypt's): each guards one lane of 11 m. It drifts along it at 2 m/s; while a player stands in the lane (within 1.3 m of its middle, lower than 2.4 m, not down or invisible) it goes for them along it at 6 m/s (a walk is 7), and touching hurts for 35 arcane and throws at 11 m/s, once a second. Round a corner or on top of a shelf a player is out of its lane, and it drifts on. It cannot be hurt, nothing aims at it, and it gives no experience. Its eyes burn while it chases.

**Tombstones** (`scenes/props/graveyard/tombstone.tscn`) break: 30 health, on the enemies' team, stay broken. When one breaks it lets loose a stray flaming skull (18, homing) at the nearest player it sees. An enemy climbing out of the ground breaks the nearest whole tombstone within 2.5 m (`Enemy.tombstone_reach`), so its skull flies at once. A charging bull smashes straight through them; only real walls stun it. Tombs, statues and the crypt stay solid.

**Weights and parties:** every enemy has a weight (skeleton and archer 1, bull and caster 3). A spawn rolls its enemy from the pool with a chance of 1 / weight, and every player beyond the first multiplies the chance of an enemy by 1.1 for each point of weight above 1: about one heavy enemy in four alone, more than one in three with four players. Every player beyond the first also gives every enemy +50% health and the boss +100% (round 34: two players fight a boss of twice the health), every one +20% damage, and adds 35% to every drop's number of items, since all share one pile (`resources/dungeons/graveyard_scaling.tres`; guesses). Players are counted when the party sets out; whoever joins later changes nothing. A run opened to friends only after it began stays one for a single player.

**Challenge F**: meant for levels 1 to 3 (shown on its portal).

**With friends** (`DungeonScaling`, for the players there when the party set out): every enemy has half a share more health for every further player (a boss a whole share), 10% more damage (20% before round 34) and 15% more pace (round 34): its rests between attacks run that much faster (`Enemy.pace()`, its attack speed: the wait between attacks of every enemy, the Necromancer's cooldowns, the bull's rest). Windups, telegraphs and aim lines keep their time, so the warnings stay fair; fights with friends get busier rather than deadlier.

**Skeletons** (all on the enemies' team, green flames while up; they keep after a player they lost sight of for 8 s within 30 m, and go for whoever hurt them in the last 5 s; knocked out they fall into a pile of bones that sinks after 4 s and is passed through by shots; numbers are guesses). Since round 31, in a room whose fight is on they always know where the players in it are, walk round huts and graves, jump over what is up to 1.3 m high and leave pits by their ramps, and never swing at what they cannot see:

| Enemy | Health | Xp | Moves and attacks | Back after (never in a dungeon) |
|---|---|---|---|---|
| Skeleton | 80 | 35 | drops the Bone Spoon now and then, like every skeleton; walks at 4.6 m/s to players it sees within 12 m, hits for 15 in 1.5 m (windup 0.25 s, every 1.3 s; a hit that began lands up to 2.25 m); **dashes** (round 31) at 15 m/s for up to 0.35 s at a target it sees 2.6 to 6.5 m away, after crouching 0.3 s, at most every 4.5 s | 15 s |
| Skeleton Archer | 60 | 40 | sees 16 m; walks at 4 m/s, keeps 6 to 10 m away (backs off, comes nearer, faces the target), draws 0.5 s standing, an arrow for 13 every 2 s | 15 s |
| Skeleton Caster | 70 | 45 | rarely drops the Undying Emblem (`caster_rares.tres`, 0.02 a kill); sees 26 m; keeps 8 to 18 m away and casts within 20 m, raises its staff 0.6 s, then casts a homing flaming skull for 18 every 3 s; weight 3. Posted ones (the church roof's, the ritual's) never walk | 15 s |
| Skeleton Bull | 220 | 70 | walks at 4 m/s, sees 14 m; within 12 m it paws for 1 s turning to the target (growling), bellows and charges straight at 16 m/s for up to 1.2 s: 22 damage and a throw of 16 m/s (and 45% of that up) to the first player in 1.4 m. Into a wall alone: stunned 2.5 s. A player it threw who hits a wall within 0.6 s: stunned 1.5 s. Rests 1 s, 1.5 s between charges | 20 s |
| Skeleton Brute (round 30) | 200 | 80 | a skeleton half again as large with the Maul: walks at 3.4 m/s, sees 12 m, hits for 26 in 2.1 m (windup 0.6 s, every 2 s) and throws at 12 m/s; takes half of every push; never staggered; weight 3 like the bull and the caster; the common table twice | 15 s |
| Novice Necromancer (boss) | 650 | 200 | 2.9 m tall, cloaked, with a staff; sees 20 m, chases 30 s within 60 m, keeps 5 m away. Staff in 2.2 m: 20 and knockback 9 (windup 0.45 s). Green bolt: 14, fire, burns, every 2.6 s (windup 0.5 s). Three homing flaming skulls: 18 each, every 9 s (windup 0.8 s). While none of his stand, raises three skeletons every 22 s (windup 1.2 s) that drop nothing, do not come back and crumble when he falls. **Fireball from the sky** (round 30): every 12 s (the first after 7 s, windup 0.7 s) he marks his target's spot with the red telegraph and 1 s later a green fireball lands there: 45 fire in 2.6 m and a throw of 13 m/s. **With friends** (round 34): the fireball marks every player up within 30 m of him at once, and he raises one skeleton more for every further player there. Never staggered. Takes 35% of every push (`Enemy.knockback_taken`) | never |

## Undying Beach (metres, north is -Z; stage 1 of its plan in UNDYING_BEACH.md)
`scenes/maps/beach.tscn` (round 34, stage 5), behind the Gate Hall's second arch, for levels 2 to 4 (challenge F), harder than the graveyard. A sea cave whose walls are lost in a turquoise haze (fog from 10 to 52 m, the background the fog's colour), lit by a pale moon, shafts of moonlight from the roof and warm lanterns. Written by `tools/generators/beach.py`, its enemies by `beach_enemies.py`; the creative menu's last tab (F9) puts any enemy in front of you. Numbers are first guesses.

**A run is four islands** (`DungeonLayout` again, a new order every visit): the **landing** always first, entered from the strip of sand at the portal home in its south; then the crescent cove, palm hill and the powder store in a drawn order, one after another without a branch. Islands are 44 m cells with a wavy shore inside them (a `SandIsland`: sand that slopes from the shore 2.4 m down over 2 m into the sea, grass on top), 14 m apart. **Between them** a **rope bridge** (14 m, a 2.5 m deck of planks on two beams, posts and sagging ropes that hold nobody, a lantern at each end) or, one time in three, a **sandbar** (4 to 5 m wide). An island wakes and burns its flame walls like a graveyard room; its walls are 14 m wide, over the tongue of sand and the shallows beside it. **There is no boss yet:** once the last island is cleared, a portal home opens at its chosen spot. Arriving, the screen fades in from black under "Undying Beach".

**The sea** (`Water`, its surface 1.2 m below the sand): the first 0.9 m are **shallows**, where one only wades. Whoever sinks deeper:
- **a player** loses 20% of their whole health (armor takes its part, as of any hit; it cannot be dodged and can finish you) and is **washed ashore** where they last stood dry, stopped, with a splash and "Washed ashore";
- **an ordinary enemy drowns**, as a kill of whoever hurt it last (experience, records, loot on the nearest sand);
- **a heavy one** (weight 3 and up: the cannoneer) loses half its health and climbs out at the firm ground nearest to where it last stood;
- **a familiar** is gone, as when left behind; parrots fly and are left alone;
- **items** that would land in it come ashore on the nearest sand.

Enemies' ways end where the ground goes under the sea, so they do not walk in by themselves; they are thrown in.

| Island | Size | Notes |
|---|---|---|
| Landing | a shore about 29 m across | quiet: a wrecked rowing boat, a sign (E: '"Turn back." Signed, the Captain.', then 'Somebody drew a skull under it. A good skull.'), 5 palms, 2 Skeleton Pirates, 2 barrels and an X; lanterns beside its doors |
| Crescent cove | 37 m across, a half moon round a lagoon 18 m wide that opens east (its mouth about 10 m) | run round, or throw yourself across the mouth; 6 palms, two rocks, 6 enemies rolled from the pool, 3 barrels and an X |
| Palm hill | 37 m across | two **grass terraces**, 1.5 m (18 x 14) and 3 m (9 x 7) high, each reached by a ramp of 4 m; **2 Skeleton Musketeers posted on top** shoot down at the shore; palms on the terraces, rocks, 4 enemies rolled, 3 barrels and an X |
| Powder store | 34 m across | three huts (thatch on wooden walls, an open door), four stacks of 2 or 3 **powder barrels**, a **Skeleton Bombardier** beside three of them, 2 more pirates or musketeers, 3 barrels and an X |

**Barrels** break like pots (40 health, the pots' table). **Powder barrels** (black, a pale band with a cross, a fuse; 20 health) hold nothing and **blow up** for whoever breaks them, like a bombardier: 45 fire in 3.5 m (40% at the edge) and a throw of 14 m/s. The blast hurts **everyone**, players, enemies and other barrels, so a stack goes up together; what it does to enemies counts for whoever broke the first. **An X in the sand** (`DugGrave`): E digs it once: 60% an item (the common table, at most of the dungeon's rank), else a Skeleton Pirate climbs out at once; the X sinks and a hole shows.

**Enemies** rolled by weight from the pool: the pirate, the bombardier, the musketeer (weight 1), the cannoneer and the parrots (weight 3); **no thief yet** (it waits for islands where its escape is fair). The graveyard's party scaling (`graveyard_scaling.tres`). All drop from the common table up to E; none come back.

| Enemy | Health | Xp | Does |
|---|---|---|---|
| Skeleton Pirate | 110 | 55 | the sword skeleton at 4.9 m/s with a cutlass: 18, 30% of hits bleed, dashes |
| Skeleton Musketeer | 80 | 60 | keeps 9 to 16 m away, then stands and aims for 1 s with a red line (`AimLine`) that gets brighter and thicker; it follows its target until the last 0.25 s; then a hitscan ball for 26 where the line lies, every 3.4 s |
| Skeleton Bombardier | 45 | 45 | small, a powder barrel for a chest, 5.8 m/s. Within 4.5 m it stops for 1 s, hissing, the barrel blinking faster and faster, then leaps at 13 m/s and blows up on what it meets or where it lands: 40 fire in 3 m (40% at the edge), a throw of 14 m/s. It hurts **enemies too**. Knocked out it blows up at once, also a whole row of them; what its blast does then counts for whoever knocked it out. A stagger puts the fuse out |
| Skeleton Cannoneer (special, weight 3) | 160 | 85 | large and slow, a cannon at its hip. Keeps 8 to 20 m away; aims 1 s with the ball's arc as a red line and the red circle where it ends (both stay put for the last 0.35 s); 45 in 2.6 m and a throw of 15 m/s, every 4.6 s; takes 60% of pushes, never staggered |
| Undead Parrots (special, weight 3) | 18 each | 14 each | always five together (`Enemy.bunch`); float 1 m over the ground to their target at 6.2 m/s, round it, and peck for 6; drop nothing |
| Skeleton Thief (special, weight 3) | 90 | 75 | 6 m/s and dashing. A hit for 8 also takes one random item out of the bag (never what is worn or in the hotbar, not during a trade); then it runs at 6.4 m/s with the item turning over its head. Knocked out it drops it; after 20 s it is gone in smoke with it (the item blinks for the last 5 s) |

## Test map (metres, north is -Z, the starting view direction)
The ground is one 100 x 100 collider. Floor patches have no collider, so there are no seams to trip on. Keep patch edges on even coordinates (see DECISIONS).

| Area | Position | Colour |
|---|---|---|
| Spawn, 20 x 20 | 0, 0 (player at z 4) | pale lime |
| Pots: 40 health, loot, stay broken, two rows of four | x -6, -3, 3, 6, z -3 and -5.5 | clay |
| Wind: no place, all over the map | | |
| Training dummies: 100 health, never go down (a hit that would finish one fills it up), so no xp or loot | x -3, 0, 3, z -9 | |
| Second player "Pudding", Tank, level 7 | 3.5, 1 | |
| Crates, balls | 7.5, -7 and 6 to 7.5, 0 to 1.5 | brown, red |
| Practice turret: 120 health, 60 xp, down for 8 s | -42, 38 | grey |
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
