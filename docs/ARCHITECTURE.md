# Architecture

```
devices + camera ─ LocalInputSource ─┐
tests ──────────── ScriptedInputSource ├─> InputFrame ─┐
network ────────── (later) ───────────┘                ├─> Player.simulate() ─> state, signals ─> visuals, HUD
inventory UI ───── InventoryCommand (queued) ──────────┤
trade UI ───────── TradeCommand (queued) ──────────────┤
merchant UI ────── MerchantCommand (queued) ───────────┤
class selection ── queue_class(id) ────────────────────┤
character slots ── queue_character(save) ──────────────┘
```

## One tick (60 Hz, `Player._physics_process`)
1. `input_source.sample(tick)` returns an `InputFrame`. With no source set, nothing runs until someone calls `simulate()`.
2. A queued respawn is applied, then a queued perish, a queued class, a queued saved character, a queued level (debug), then queued inventory commands (a USE command goes to the `Hotbar`, which uses the consumable where it is), then queued merchant requests. A player who is down only falls and waits for help (`_advance_downed`); steps 3 to 6 are skipped.
3. `InputBuffer.record_frame()` logs presses, releases and direction changes, relative to the frame's aim.
4. `CastController.step()` collects tokens or performs a spell, and returns the frame everything else may see.
5. `Interactor`, `Trading`, `Hotbar`, `BlockController`, `ClassActionRunner`, `EffectRunner` and `CombatController` step, in this order.
6. `MovementMachine.step()`:
   1. `motor.begin_tick()` applies config to the body, sets the facing to the aim and updates the crouch collider.
   2. Queued impulses throw the body into the air. A requested dash (class action or lunge) switches to the dash state.
   3. `next_state()` is asked until it settles (at most 4 times). Jumps happen here.
   4. `update()` of the final state applies forces and calls `motor.move()`, which refreshes the sensors.
7. `Records.step()` adds the distance walked.

`Stats` (regeneration), `Statuses` (time, damage over time), `GroundZone`, `Build`, `MendingPost`, `Strawman`, `Projectile`, `TrainingDummy` and `PracticeTurret` run in their own `_physics_process`. Because transitions are decided at the start of a tick, the state label shows a landing one tick after contact. A buffered jump does not lose a tick.

## Directions
- `InputFrame.move` and `aim` are world XZ vectors. `aim` is the view direction and the facing.
- `InputFrame.look` is the 3D direction from the muzzle to the point under the crosshair. Both sides use `CombatController.muzzle_at(feet, aim)`, so there is no parallax error and the simulation needs no camera. A server should check `look` against `aim`.
- **The muzzle is the hand that fires next** (`next_hand()`, which asks without taking a turn): `muzzle_position(feet, aim, size, hand, is_zoomed)` is the grip of the ranged pose (`CombatController.HOLD`, `HOLD_ZOOMED`, which `HandMotion` reads too), times size, mirrored for the left hand. During an attack it keeps the hand and the zoom from when the attack began, so `ThrowArc` and the shot agree.
- `frame.view_to_world(direction)` turns a view-relative direction (x right, y back) into world XZ.

## Casting
- Casting mode is on while the `cast` button is held. Presses in `InputActions.TOKENS` become tokens (`InputRecord`s).
- The rest of the simulation then gets a frame without direction or presses. Buttons that were already down when casting began stay held until let go (`_carried`), so a slide, a full jump or the zoom continues.
- Records made while casting are flagged, and `InputBuffer.consume_press` skips them, so a press cannot become a jump or an attack after casting.
- `CastController.learn(equipment)` takes the worn special's moves first, then the spells of the hotbar (`ConsumableData.spell`) in slot order, each spell once (from its first slot), at most `MAX_SPELLS` (12). It remembers the item each spell comes from, so a scroll keeps its tier. `Player._on_equipment_changed` calls it when the special or any hotbar slot changes.
- **Scrolls are used up.** After a scroll's spell is cast, `_release` takes one copy with `Inventory.use_one`, unless it is a cantrip (`ConsumableData.keeps`) or the worn special has `keeps_scrolls` (Arcane Focus). A primed attack is dropped only when the special changes, so a scroll used up by its own cast keeps what it primed.
- On release, the spells are compared with the *end* of the sequence. The longest command wins, pays its gloop and `Spell.cast(player, source)` runs. Without enough gloop, `cast_failed` is emitted.
- Kinds of spell: `PrimeAttackSpell` (replaces the next attack; scrolls, the Mote cantrip, flask, cards, chain, grapnel), `StatusSpell` (a status for the caster, allies or enemies around, shown by a `Pulse`), `BuildSpell` (puts up a scene with a `Build`), `DetonateSpell` (hits every enemy in sight that carries a status, then ends it there; the status still counts for that hit).
- `cancel()` (death) leaves casting without performing anything.

## Inventory
- `InventoryGrid` (bag) and `Equipment` (slots) only hold items. `Inventory.apply(command)` is the single way to move them: it tries, and restores a snapshot if anything fails.
- `can_apply` does the same without keeping the result. The UI uses it for highlighting. `preview_wearing(item)` returns what all bonuses and the complete set would be with an item on, whoever owns it and however full the bag is; `ItemCard` compares with it.
- Without a given slot, `Equipment.best_slot` picks a free one. Otherwise weapons replace weapons and shields replace shields; of several accessories the one with the lowest tier goes, then the first. A right click uses this; Shift and a click on a consumable uses it instead (`InventoryCommand.USE`, carried out by the `Hotbar`; `Inventory.apply` refuses it, since by itself it would only take the item away).
- One item in the way is swapped to where the moved item came from, else into the bag. Two-handed weapons always go to the right slot and displace both.
- `Player` reacts to `equipment_changed`: `refresh_stats()` works everything out anew, `EffectRunner.refresh()` starts and ends effects, `CastController` learns its list anew when the special or a hotbar slot changes, and a primed attack is dropped when the special changes.
- `Inventory.swap` lets two bags exchange items, completely or not at all. Trades use it. `Inventory.exchange` gives counts of owned items for a new one, completely or not at all; merchants use it. These are the only other ways to move items.
- `ItemData.classes` is the only limit there is (empty: everyone). `Equipment.accepts` checks it against `Inventory.character_class`. There is no level requirement.
- Commands from the network: `InventoryCommand.from_dict` returns null for nonsense; unknown ids, cells and slots fail in `apply`.
- New items enter through `pick_up` (into the bag) and `wear_from_ground` (Q: straight into the best slot; what it replaces goes into the bag, or is dropped if it is full). A saved character's items come back through `restore` (worn ones with `wear_new` like starting items, the rest at their cells; what does not fit goes anywhere into the bag, else it is dropped).
- **No stacks.** `ConsumableData.MAX_STACK` is 1, so `stacks_with` is false and every consumable is an item of its own, in a cell or a hotbar slot. The stacking code (`ItemInstance.count`, `_stack`, topping up, never swapping a full stack with its like) stays behind that constant. `State` (snapshot of bag, slots and counts) makes every move undoable. A save from when stacks held more brings each stack back as that many single ones (at most `OLD_STACK`), the rest anywhere in the bag.
- **Consumable slots** are nine `Equipment` slots (`CONSUMABLE_1..5`, then `CONSUMABLE_6..9` after `PET`, since saves store slot numbers), so every command, check and trade rule works for them. `Hotbar` uses one per press of keys 1 to 9 (`InputActions.USE`), with one second of shared waiting. Nothing is used up if it would do nothing (`ConsumableData.is_useful`). Not while casting, because casting hides presses. Items in hotbar slots give no stat bonuses.
- **Scrolls and cantrips** are consumables with a `spell`. Their key (or Shift and a click) uses nothing: `Hotbar` emits `inventory.message` with `Hotbar.CAST_HINT` ("Hold {cast} to cast this spell"), and `NoticeLabel` draws `{action}` as the key cap of that action. They keep their tier (`ConsumableData.has_size()` is false for them).
- **Tomes are gone.** `InventoryCommand.INSCRIBE` stays in the enum, since its number is a wire format, and `Inventory._try` refuses it.

## Combat
- `CombatController` runs one `AttackData` at a time: windup, active, recovery. Melee tests a sphere every active tick and hits each target once per strike: `AttackData.hits` (a flurry) splits the active time into strikes, and what is in reach also gets the strikes that began since the last tick. Projectile attacks fire once after the windup.
- **Weapon primitives.** A `WeaponPrimitive` (`resources/weapons/`) holds the attacks of a kind of weapon (`primary`, `special`, `fallback`), its `off_hand_point` and whether it counts as `unarmed`. `WeaponData.primitive`'s setter fills those fields of the weapon only where they are still empty, so a weapon's own values win in whatever order a file sets them, and every reader of `weapon.primary` stays as it was. `WeaponData.damage_factor` multiplies base and attribute damage, `reach_factor` melee reach, radius and the knockback radius (`CombatController.damage_factor_of`, `reach_factor_of`; 1 for punches and specials).
- **Traits of an attack:** `status_chance` (rolled with the critical-hit generator `_random` in `_add_status`, which every hit path calls; a chance of 1 rolls nothing, so critical sequences stay as they were); `chain_count`, `chain_radius`, `chain_share` (`Stats.take_hit` calls `Hit.chain_from(target)` after a hit lands: the nearest living enemies in the radius and in sight take the share, of the same type, with no status and no further chain); `cooldown` (simulation seconds per `AttackData`, `cooldown_left`; `_start_weapon` refuses while it runs, without spending gloop). A melee weapon's `special` may carry a `projectile` (a throw); it goes through `_fire`.
- **Held attacks** (`channel_interval` > 0, shape `AROUND`, `cone_angle`, motion `channel`): gloop drains by `gloop_per_second` every tick from the start; while the button is held, `elapsed` stays at the end of the active time and the hit list is cleared every interval (faster with attack speed and pace), so `_hit_around` hits again, through `_add_status` and `Stats.take_hit` like any hit. Letting go during the windup ends it with no hit, after it recovers. Out of gloop: `starved`, and the repeat ends. `_in_cone` measures from the body centre along `look`.
- **Air float.** `_start` calls `motor.note_air_attack()` for attacks without a projectile; a landed melee hit on a living non-ally calls `note_air_hit()`. See Gravity.
- Hits need `Stats` as a direct child and physics layer 2 (players) or 4 (hittable). Nobody hits themselves. World geometry (layer 1) blocks the line from the attacker.
- Left click: the primed attack if any, else the weapon of the chosen hand, else `unarmed`. Two weapons or none alternate.
- Holding it repeats. Only a press that started an attack arms this (`_repeats`), and letting go, a respawn or another class ends it. Casting, blocking and vaulting pause it. Presses that belong to casting, a bash or a menu never arm it. Meanwhile a special attack may be asked for during the whole attack before it, because there is no gap to press in.
- `AttackData.gloop_cost` is paid when an attack starts. Without enough gloop it becomes `WeaponData.fallback` (or nothing, for special attacks) and `starved` is emitted. A weapon is magic if its normal attack costs something; there is no other flag. Special attacks always cost something, or there would be no reason to use the normal one.
- With both hands empty, an effect may supply the attack (`ItemEffect.unarmed_attack`, the Pact). It costs gloop; without enough it is a normal punch and does not count as used. A shield in hand counts as not empty.
- `AttackData.status` (with `status_chance`) and `ProjectileData.zone` put a status on what is hit, or a `GroundZone` where the projectile lands. `ItemEffect.shot(weapon, hit)` may add a status to a shot (loaded arrows and bullets). `WeaponData.ammo` says what a weapon shoots; crossbows count as bows.
- An attack calls `Statuses.note_attack()` when it starts: invisibility ends, and a sure critical hit (Cloak) applies to this attack only.
- Right click: zoom while an attack is primed (to aim the throw; `BlockController` does not block then), else block if a shield is equipped, else `special` for a melee main weapon, else zoom. The main weapon is the right hand's, else the left's; shields never count as weapons to attack with.
- A projectile first sweeps from the body to the muzzle, so it cannot start behind a wall, and is then drawn from the muzzle (`reset_physics_interpolation()` after the sweep). It carries a `Hit`, made when it was shot. Weapon shots have no gravity, so they fly to the crosshair; thrown specials keep theirs.
- `ProjectileData.pierce`: a victim with `Stats` is hit, left out of the sweep by its RID, and the sweep goes on; the world always stops it. `trail_color` (transparent: none) draws a `Streak` behind it, which ends at the impact.
- Every step sweeps its sphere and, if that finds nothing, a ray along the middle: Godot's shape sweep can miss a character's capsule on a long step. What was hit is found where it first touches.
- **Hitscan** (`ProjectileData.hitscan`, guns): the whole `reach` is swept at once when it is shot, so it hits in the same tick. No streak: `FloatingHand` shows a `MuzzleFlash` in front of the model's "Muzzle" node on `attack_struck`, and where it stops in the world an `Impact` shows (`Projectile._surface` moves that point onto the surface, for looks only). Speed and gravity do not matter then.
- **Hooks** (`pull_time`, `hook_speed`): the line (`tether`) runs from the shooter to the hook, stretched along its own length. When the hook pulls, the projectile stays for the time of the pull (`is_holding`), on the wall or following what it pulls, and the line with it.
- `elapsed` runs faster with attack speed, so windup, active and recovery shorten together. Every melee attack tests at least once.
- **Pace.** `WeaponData.pace` sets how many normal attacks the weapon makes per second (`PACE_RATES`: sluggish 0.5, slow 1, normal 2, fast 3, very fast 4). `pace_factor()` = primary duration x rate multiplies `elapsed` for all attacks of that weapon, special and fallback included, so the normal attack lasts exactly 1/rate at attack speed 1 and the others keep their length relative to it. It comes from what the attack is made with (`CombatController.pace_of(current_weapon)`), so with two weapons each hand swings at its own pace. Punches, spectral weapons and primed attacks of specials run as their timings say. The item card shows attack speed x rate and a Pace row.
- Reach and radius of melee attacks grow with `Stats.total_size()`. `AttackData.knockback` pushes everything around the attack except the attacker.

## Attributes and levels
- `Attributes.total` = class maximum x growth(level) + gear. `AttributeConfig.bonuses_for()` turns it into `StatBonuses`, the same resource items use. `Player.refresh_stats()` adds the gear, hands the sum to `Stats` and passes speed and jump height to the motor. It runs on every equipment, level and class change. Nothing else may write these.
- Base values and curves (dodge, magic and physical resistance, damage reduction, smallest hit, armor regeneration, combat time) are in the config too and are written into `Stats` by `apply_base`.
- **No hard caps.** Dodge, magic and physical resistance and damage reduction are `Stats.soft(raw, half)` = raw / (raw + half): `half` (1.0) of the raw share gives 50%, more always gives more, never all. Attributes add 0.005 per point before the curve, so 200 points give 50%. A half of 0 turns the curve off (tests use it for sure dodges). Might's size is `AttributeConfig.size_of(might)` = growth x might / (might + half): 1.35 times at 50, 2 at 200, under 3 ever. The stat tooltip shows the share before the curve. Actors without attributes use the exports of `Stats`.
- `Progression` holds level and experience within the level. A new level adds what the maximum gains to the current health and gloop. A new class or a new character starts at 1.
- **Renown.** At the highest level experience keeps counting: every `AttributeConfig.renown_cost()` (what level 19 to 20 took, 3085) is one point of `Progression.renown`, and `needed()` returns that cost. `reset()` clears it with the character.
- **Oozes.** `Attributes.total` = own + oozes + gear. `eat_ooze(kind)` adds one point while `ooze_room(kind)` (class maximum minus oozes eaten) is at least 1, so a class can at most double what level 20 gives. `ConsumableData.use` eats it and calls `refresh_stats()`; `is_useful` keeps a full attribute from wasting one. Oozes are cleared only when the character is gone.
- **Records.** `Records` next to `Stats` counts damage dealt, monsters and bosses killed (group `bosses`) and distance walked on the ground (steps over 2 m, such as teleports, do not count). `Stats.take_hit` reports to the attacker's `Records`: what armor and health lost, and the kill before `died`. Players do not count as monsters.
- `XpReward` and `LootDropper` listen to the `died` signal of their sibling `Stats` and use `get_last_attacker()`, which `reset()` forgets. Experience comes first, so a kill that levels up already drops with the new luck.
- **No attribute touches knockback.** Impulses never pass through `Stats`.

## Damage of an attack
(Base x `damage_factor` + mix · attributes x `scaling_share` x `damage_factor`) x `multiplier` of the tier, plus the flat unarmed bonus for punches and weapons whose primitive counts as unarmed (claws). The mix is `AttackData.scaling` if set (punches, spells), else the weapon's. The tier is that of the weapon, or of the special for spells (`CombatController.primed_source`), never both. `CombatController.base_damage`, `scaling_damage` and `total_damage` are used for hits, the stats page and item cards; `AttackData.scaling_per_point(weapon_scaling, kind)` splits the scaling per attribute for the card. `EffectRunner.damage_factor` comes last and is not on cards, because it depends on the moment.

## Statuses
- `StatusData` is one buff or debuff: time, `StatBonuses`, damage over time, invisible, sure critical hit, and optionally an `ItemEffect` (spirits of trophies). `Statuses` sits next to `Stats` and runs them. The same status again starts its time anew; nothing stacks.
- Players add `Statuses.bonuses()` in `Player.refresh_stats()`; other actors get them written into their `Stats` directly. Statuses with an effect are started by `EffectRunner.refresh(inventory, statuses)` like the effects of items.
- Death, respawn and a new class end them all. The dead get none.
- Damage over time is a `Hit` every 0.5 s with its attacker, so a kill by poison gives experience to whoever poisoned. These hits have `over_time` set: never dodged, no flat reduction; resistances still apply (bleeding is physical, burning fire).
- **Stun** (`StatusData.is_stun`, `Statuses.is_stunned()`): a stunned player's frame is `Player._stunned_frame` (tick, aim and look only) instead of `casting.step`, with `casting.cancel()` and `InputBuffer.consume_all()`, which marks presses used without deleting them. The strawman stops walking and drops a hit in windup; turrets and sentries do not shoot. Knockback is untouched. Poison (`DamageType.POISON`) is no hit: it cannot be dodged, blocked or reduced. New bonuses `damage_taken` (vulnerable) and `damage_dealt` (sealed) work through `Stats.total_damage_taken()` and `Hit.make`.
- A `Hit` may carry a status (`hit.status`, `status_power`). It is given when the hit lands on a non-ally and is not dodged.
- Invisible players are ignored by turrets and the strawman. Their body fades, worn items and hands hide, and their nameplate goes.
- `StatusData.healing` heals every tick, times the power it was given with (the tier). `is_taunt` makes `Statuses.taunter()` return whoever gave it while they live; the strawman then goes after them anywhere, turrets and sentries shoot them if in reach and sight, else as usual. `fall_scale` (lowest of all running) goes to `motor.fall_multiplier` in `refresh_stats`: gravity while falling and the highest fall speed shrink, so a fast fall is caught at once.
- `GroundZone` lies on the ground and gives its status to enemies within its radius and 1.5 m height, four times a second, so it lasts a while after they leave.

## Builds
- A build is a scene whose root has a `Build` child (owner, tier, lifetime, team) and a `Stats`. It is torn down when its time is over, when it dies, or when its owner is gone. `Build.all_of(player)` returns them oldest first; `BuildSpell` keeps at most `limit` (2) of all kinds.
- The sentry is `practice_turret.gd`: it shoots at enemies of its own team. Its hits are made in the owner's name, so they give experience and count as the owner's combat. `MendingPost` heals players of its team.
- `MendingPost` also gives an optional status every interval, with its owner as the giver. The banner is one with no healing; its Rallied lasts 2 s, so it ends soon after leaving or after the banner is gone.
- `Build.strength_of(base)` = (base + owner's attributes x scaling) x tier multiplier.

## Going down and perishing
- Death is permanent. At 0 health `Stats.died` puts the player down for `down_time` (30 s): no moving, attacking, casting or trading, only falling. Enemies and turrets ignore them, because they skip the dead.
- An ally who holds interact on them (`Interactor`, nearest player, same team) calls `help_up()` every tick. After `revive_time` (3 s) without letting go, `Stats.revive(revive_share)` gives 30% health and no armor. Letting go starts over.
- **Giving up:** while down, holding interact (`frame.is_held`) runs the time `give_up_speed` (5) times faster (`Player.is_giving_up`). A hold from before going down counts only after it was let go once.
- When the time is over, or at once at the kill plane (`queue_perish`), `_perish` emits `perishing` while the character is still as it was, respawns and makes a new character of the same class (level 1, starting items), then emits `perished`. `CharacterSlots` writes the character down on `perishing`, and on `perished` empties its slot, puts it into the graveyard (`SaveSlots.bury`) and opens the `GameOverScreen`: a red tint, "Game over", class and level (or renown) with its records, and Main menu or Quit. Escape does not open over it.
- Every new character (`_become`, also for another class) and every saved one played (`_play`) starts in `_start_character`: builds torn down, items, statuses, level, records and oozes cleared.
- `queue_respawn()` is still there for tests and the debug reset. It ends being down without perishing.

## Strawman
- `Strawman` is a `CharacterBody3D` on layer 4 (players pass through it). It walks to the nearest player it can see within `sight`, hits after a windup, and goes back to its post. Stunned, it stands and drops a hit in windup, but can still be thrown. Speed follows its `Stats` (slowed works). `Knockback.push` throws it; it brakes on the ground. Knocked out, it lies still and is back at its post after `recover_time`. With `knockback` above 0 its hits throw the target away and up.
- The big ooze is a strawman with other exports and the group `bosses`. A boss is anything in that group; it counts in `Records.bosses_killed`.

## Class actions
- `CharacterClass.action` is a `ClassAction`. `ClassActionRunner` runs a duplicate per player, so the resource may hold state. `enter` and `leave` must mirror each other.
- Strength is `Stats.total_action_strength()` (Elasticity). `pay()` spends gloop and emits `used` or `failed`.
- Jumps hook into the motor: `jump_boost` changes the height of a floor jump (charged jump, never cut short), `air_jump` allows a jump in the air. It is asked last, after vault, coyote and wall jumps, and only for a press of this tick. A press shortly before landing stays a buffered floor jump.
- A jump in the air adds its full height to whatever upward speed there is.
- `ClassAction.bonuses` are added in `refresh_stats` while the action is the class's, scaled by its strength (Marksman: move speed). The long stride also sets `motor.slide_friction` and `motor.keeps_slide_jumps`.
- The bash is immediate, not an `AttackData`. It consumes the attack press, so no attack follows. Damage goes to enemies, the push to every player and physics object in the sphere.

## Tiers and loot
- `ItemInstance.quality` is one of the 14 tiers in `ItemQuality.PATHS`. `item.bonuses()` includes it; `item.data` never does.
- **Value budget.** `ItemQuality.value` grows 17% per tier, 8 at Void+. It is the sum of three factors: `multiplier` (primary line, damage, attribute scaling, spells, statuses, builds, helpers, set bonuses), `secondary` (from C) and `tertiary` (from S). `ItemData.bonuses`, `secondary` and `tertiary` are written as what the item's whole F value would buy; `ItemData.bonuses_at(quality)` adds them with their factors. Percentages (`StatBonuses.PERCENT`) are capped at `share_multiplier` (at most 2); the points they miss (`ItemValues`) go into the flat stats of the first line that has some, so the item keeps its value. Below C an item whose primary is a percentage has no such line and loses that little.
- Weapons and specials have no primary line: their damage or effect is the primary. Up to D a special only does its thing.
- A new item takes its slot's budget (see PROJECT_STRUCTURE). `round13_tests` checks every item at every tier against it.
- **Consumables have sizes**, not tiers: `ConsumableData.size_of(quality)` is rank / 2. Names, models (`dress`), icons and amounts follow the size; amounts and status durations are times the value of the size's lower tier. `stacks_with` compares sizes, and `LootTable.roll` drops consumables (not oozes) as the lower tier of their size. `ItemInstance.has_tier()` is false for them, so no `TierMark` is drawn; `ItemInstance.color()` is the tier's colour, which pairs already share, and plain for oozes.
- `LootTable.roll` uses the generator it is given, for the number, the item, the tier and the skin, in this order. A `LootEntry.quality` fixes the tier (oozes are always A), and no tier is rolled for it. `LootDropper` seeds it from its seed and the position of its parent.
- `WorldItem.time_left` counts down in the physics tick; 0 means forever. Loot and dropped items get 300 s, pickups placed in a map stay. Below `BLINK_TIME` they blink, also on the map.
- The colour of frame, name and mark always means the tier. A red background means "not for your class". The kind of gear is a shape: `ItemFrame` (plain, dots, wobbling) and the map markers (square, two squares, ring). `TierMark` draws the tier itself.

## Sets and artifacts
- `ItemData.category` says which kind an item is. It decides how it looks; what it does is in `ItemSet` and `ItemEffect`.
- `ItemSet` lists its pieces by id, so items and sets do not load each other. `Inventory.total_bonuses()` adds `bonuses_for(count, tier)`: different pieces count, of copies the best one, and the lowest worn piece gives the tier.
- `ItemEffect` works like `ClassAction`: `EffectRunner` runs a duplicate per player and item id, so a copy worn twice counts once and swapping copies keeps the state. `enter` and `leave` mirror each other. Hooks: `step`, `reset`, `damage_factor`, `fired`, `push_factor`.
- `ItemSet.buff` is an `ItemEffect` too, and runs while every piece is worn. Its key is the set, its `item` is null and its `quality` is that of the set. `EffectRunner.buffs()` returns these; the HUD names them.
- `ItemEffect.visual` is a scene with an `EffectVisual` at its root. `EquipmentVisual` shows it between `started` and `ended`. It reads the effect and never writes to it.
- `MinionEffect` (Rainman) moves its helpers in the tick. Each hits the nearest enemy in its reach that the wearer can see, so helpers inside a wall do not see through it.
- `StatBonuses.RESERVED` (both kinds of reduction, both drop bonuses) is for complete sets and artifacts only. A test enforces it.
- `Knockback.push` multiplies pushes on players by `push_factor()`, which is never below 1. That is the only place where gear touches knockback.

## Skins and looks
- `ItemInstance.pattern` (0 to 999) and `version` are rolled with the loot and belong to the item, like its tier. They change nothing but looks. `WorldItem`s placed in a map roll from their position.
- `ArtifactSkin` gives parts with the material `skin.tres` a material of `artifact_skin.gdshader`. The pattern number is where the piece is cut out of an endless pattern. The first `SkinVersion` is the normal one, others are rare.
- Models of items are always made with `ItemInstance.create_model()`, or they miss their skin.
- `ItemSet.appearance` is shown by `EquipmentVisual` while every piece is worn: `body_material` replaces the slime of body and default hands (`BlobVisual.set_body_material`; the parameter `faceted` follows the body), `trail` is a scene with `SetTrail` at its root. With two complete sets the first in the registry is shown.
- Armor is invisible, so its skin is only seen in icons, on the ground and in trades.

## Damage, blocking, regeneration
- `Stats.take_hit(hit)`: own team (nothing happens), dodge, share reduction from gear, magic resistance (magic types) or physical resistance (`PHYSICAL` only), flat reduction, the guard (`BlockController`), armor, health. Environment damage cannot be dodged or reduced flatly. `take_damage(...)` is a hit by nobody. `hit.source` is where it comes from: the attacker, the shooter or the centre of the explosion. Without a source it cannot be blocked.
- One point of armor takes `total_armor_strength()` damage (1 + 0.02 per Hardness). All armor comes from gear. It takes every kind of damage, from the ground too. `damaged` reports what armor and health lost together.
- Every hit that is aimed at someone, also a dodged or blocked one, puts both sides into combat (`enter_combat`). After `combat_time` without one, armor grows again. Health regenerates all the time. Friendly hits are none.
- Blocking covers `WeaponData.block_arc` around the aim. Damage costs gloop one to one. More than the gloop that is left breaks the block: gloop goes to 0, the rest hits health, and blocking is off for `break_cooldown`.
- While blocking there are no attacks and no gloop regeneration.
- Damage types are in `DamageType`. Melee takes the type from `AttackData`, shots from `ProjectileData`.
- Critical hits are rolled by the attacker's `CombatController` with its own seeded generator: per victim for melee, per shot for projectiles. Same seed and inputs give the same rolls. Chance and damage come from the attacker's `Stats`.
- `DamageNumbers` next to a `Stats` shows every loss as a floating number: `DamageNumber.color_of(type)` is white for physical, a pale blue (`MAGIC_COLOR`) for every magic type, else `DamageType.COLORS` (which impacts and icons keep using); outline for criticals. Amounts below 1 are collected.
- Dodges are rolled by the defender with its own seeded generator. A dodged hit is shown as a word and still pushes.
- `Stats.team`: the same non-empty team takes no damage from each other, but is pushed. `Hit.make` copies the team of the attacker, so it still counts if the attacker is gone.
- Regeneration is in `Stats.health_regen_rate()` and `gloop_regen_rate()`.

## Knockback
- `ProjectileData.knockback` (fireballs only) makes the explosion push players and physics objects, the caster included. The caster takes no damage. The ground slam and the shield bash push too, but not their user.
- `Knockback.throw_to(body, target, time)` gives the velocity that lands a body at a point after `time` under its own gravity, minus what it had: the result does not depend on how it was moving. It goes through `push`, so it is never weakened (a Baggy Skin doubles it, and the wearer overshoots).
- Projectiles with `pull_time` throw what they hit directly to the shooter's feet (chain). With `hook_speed` they throw the shooter to where they land and give `hook_status` (grapnel). Neither happens when they only run out of time. `tether` draws a line back to the shooter.
- `AttackData.projectile_count` shoots several at once over `spread` degrees, each with its own critical roll and status: a flat fan, or with `cone` one in the middle and the rest on a ring around it (`CombatController.shot_direction`). Cards show several as "7 x 16" and compare the whole volley.
- `Knockback.push` only moves players, the strawman and `RigidBody3D`s. An enemy that should fly needs a line there.
- Players get it through `motor.queue_impulse()`. It adds to their momentum, ends dash and vault, and reduces air control for `push_lock_time`.
- Physics objects are `RigidBody3D`s and not deterministic. On a server they must be simulated there.

## Vaulting
- In the air with jump held, `LedgeSensor` looks in the direction of movement, or of the view without input: a near-vertical face in reach, a walkable top between `vault_min_height` and `vault_max_height` above the feet, ground to stand on behind the edge, and room for the body there and on the way up.
- It comes before wall jumps, except for a moment after a wall jump or a push. `VaultState` moves the body directly; the way was checked before.
- `motor.vault` holds the ledge meanwhile. Hands grip its edge.

## Classes
- `CharacterClass` sets the body scene, where hat and accessories sit, the starting items, the attribute maximum and the action. The collider is the same for all.
- `Player.queue_class(id)` is applied in the tick and replaces all items. Until a class is chosen, the player has the exported class and no items.
- Accessories float inside the body: `accessory_points`, with `accessory_room` to drift and `accessory_scale`. A test checks that they stay inside, so a new shape needs its formula there.

## Other players, poking, trading
- `Interactor.candidate` is the nearest item (1.8 m) or other player (2.2 m), else the nearest `Interactable` within its own reach (doors, merchants; group `interactables`). E takes, pokes, or uses an interactable, T trades. Using one only emits `Interactor.interacted(target)`: the `GameShell` travels through doors, the `InventoryScreen` opens a merchant's offers. A poke is two signals (`poked`, `got_poked`) and changes nothing else; hand and body react to them.
- `Trading.ask(other)` asks, or agrees if the other has asked. Then both share one `TradeSession`, which the first side steps.
- Offers are `InventoryGrid`s of items that stay in their owner's bag. Every tick, items that have left the bag leave the offer.
- Any change takes both acceptances back, raises `revision` and locks accepting for `LOCK_TIME`. An acceptance names the revision it was decided on, so nobody can be tricked by a change on the way.
- When both have accepted, `Inventory.swap` runs. It ends by cancelling, distance, respawn, class change or when a player leaves the game.
- `TradeCommand.from_dict` returns null for nonsense. Unknown items, items of others, worn items and commands of strangers are ignored by the session.
- `Player.is_remote` marks players of others. It only decides their render layer. Teams keep them from being hurt.
- `test_player.tscn` is a real player whose `PostInputSource` makes frames; `AutoTrader` queues commands like an interface would.

## Floor velocity is stored flat
`CharacterBody3D` removes vertical velocity on the floor every tick, which would eat slide momentum. So on the floor `velocity` is horizontal: direction = heading, length = speed *along the surface*, with `floor_constant_speed` on.
- `motor.surface_velocity()` gives the real 3D velocity; `motor.set_surface_velocity()` converts back.
- A slide that runs off an edge becomes its real 3D velocity. Walking off an edge stays horizontal.

## Air momentum
No drag. Up to walk speed, input accelerates normally. Above it, input *rotates* the velocity and keeps its length; input against the motion brakes toward walk speed.

## Gravity
Applied as half a tick before and half after the move, so jump apexes match `jump_height`. (Wall slide applies it once; its speed is clamped anyway. Dash has none.)

**Air float.** `motor.note_air_attack()` gives the first melee attack of each airtime `air_attack_float` seconds of float; `note_air_hit()` refreshes it to `air_hit_float` for every hit that lands. While floating (`is_floating()`), `apply_gravity` takes the lower of `float_gravity_scale` and `fall_multiplier` and the lower fall cap (`float_max_fall_speed`): only falling slows, rising speed is kept. Landing gives the first-attack float back. `apply_impulse` ends the float and uses up the first-attack float, so only a landed hit brings it back; the impulse keeps its full strength in that tick. Script defaults are off; the tuning is in `movement_config_default.tres`. Held attacks (the Tome) count as melee here.

## Movement states
| State | Leaves when |
|---|---|
| idle, walk, crouch | jump, no floor, or another grounded state fits |
| slide | jump, no floor, crouch released, or too slow on flat ground |
| airborne | floor, vault, or wall slide possible. Floor jump (coyote) and wall jump stay in airborne |
| wall_slide | floor, vault, wall jump, no longer pushing or touching, or time is up |
| dash | time is up, jump on the floor, or blocked by a wall |
| vault | at the top, or pushed |

An impulse from outside puts any state into airborne.

**Slide jumps cost speed.** A jump out of a slide, or within `slide_jump_window` after it (`motor.time_since_slide`), keeps `walk_speed + excess x slide_jump_keep`. Unless `motor.keeps_slide_jumps` (Marksman). Dashes and ramps are untouched.

A slide starts when crouching on a slope of 12° or more, or anywhere 1.5 m/s above the own walking speed. A dash leaves with the higher of its exit speed and the entry speed. Chained dashes reuse the first entry speed, so they do not stack.

Wall slide needs only contact while falling. Pushing or moving away lets go. Every wall jump costs gloop: `wall_jump_cost` times the price from gear, times one more for every wall jump since the floor was last touched (`motor.wall_jumps`, `motor.wall_jump_cost()`). Without enough there is no jump and `wall_jump_failed` is emitted.

**Steps.** After a move on the floor that a steep face no higher than `step_height` (the lowest vault) stopped, `motor._step_up` tries the rest of the tick's way again from a step's height (`test_move` up, along, down) and puts the body down on the top with the speed it had. It goes far enough to land on the top rather than on the capsule's rounded edge. A wall (no room along), a gap (nothing below), a top too steep and physics objects are no steps.

Surfaces: up to 50° is floor; within 12° of vertical is a wall. Anything between can be neither stood on nor wall-jumped, and input into it is ignored while airborne.

## Visuals
`BlobVisual`, `FloatingHand`, `EquipmentVisual`, `BlobShadow` and `FollowCamera` are `top_level` with physics interpolation off. In `_process` they follow `get_global_transform_interpolated()`. Call `reset_physics_interpolation()` after teleporting the body.
- Ranged weapons point along `Player.look` (muzzle to crosshair), and their shots wind up from rest (`HandMotion.attack(..., from_rest)`), so the gun does not rise before firing. `HandMotion.uses_both_hands(motion)` (claw, channel) moves the other hand too, mirrored. `ChannelMotes` on each hand streams motes over the cone while it channels.
- Two-handed weapons with `WeaponData.off_hand_point` are held with both hands: the other `FloatingHand` (its `partner`) sits exactly on that point of the weapon and turns with it, also in swings. Melee ones rest in front of the body (`HandMotion.IN_FRONT`). Vault and wall scrape come first. Looks only.
- `BlobVisual.current_size()` follows `Stats.total_size()`. Body, hands, worn items and shadow use it; the collider never does.
- `BlobVisual.body_transform(point)` gives a point on the body that follows size, squash, lean and facing without being deformed. Hat and accessories use it. Accessories also drift (`EquipmentVisual.drift_of`): a spring in world space that lags behind changes of speed.
- `slime.gdshader` tints by how much slime is in front of what is behind it (`full_depth`), so things inside keep their colours.
- `FloatingHand` is a spring with inertia and passes through everything. `HandMotion` only says where it wants to be. The default hand copies the body's mesh, so it has the shape of the class.
- `VisualLayers.mark_character(node, player)` and `mark_item()` put a node on the layer of the own character, of other players or of items on the ground, instead of the world's. Shadows are painted on the world only, so new visuals on the player must be marked.
- Hits never depend on where a hand or weapon is drawn.

- `ShadowDecal` paints a disc straight down onto the world layer, so it follows rocks and edges. Decals belong to the opaque pass, so it shows through the slime. It reaches up as far as the slope needs and 0.9 m down, so a floor below a ledge stays clear. `BlobShadow` and `WorldItem` use it.
- The opacity of `BlobShadow` falls with the height above the ground and starts anew when the ground below jumps, e.g. at a ledge.

## Map
- `ExploredMap` is what one player has seen: a view, not simulation. Cells of 2 m around the player become known, and each is drawn by 16 rays from above, spread over frames. Any level works without preparation, but only the topmost surface is seen, so levels with several floors need a lower `TOP` or one map per floor.
- Only solid world geometry is drawn. `RigidBody3D`s and the group `map_targets` are left out. Colours come from `base_color` of the material; `BlockoutPatch` areas override it.
- `MapView` shows it turned by the camera yaw through `map.gdshader`. For many points, ask `projection()` once instead of `to_screen` for each: it made up most of the cost with 70 items. Items and targets are shown where explored, other players always (at the edge when out of range).
- `MapDisplay.bounds` must cover the level. The minimap is square; `map_zoom_in` and `map_zoom_out` (+ and -: the keys next to Backspace, those that say so in the layout, and the number pad's) change its reach between `nearest` and `furthest`.
- **Floors:** a `MapFloor` box marks a storey (inside a building, under a bridge). Its own `ExploredMap` has the box as bounds and rays from its top to below its floor. While the player's feet are in a box (the smallest, if several), only that map is explored, and `MapView.floor_map` is drawn over the level's map, which is dimmed. Elsewhere nothing changes. Boxes are never turned.
- **Cost:** `explore()` does nothing until the player is in another 2 m cell; colours are cached per collider; only patches that overlap a cell are checked; the picture is uploaded at most every `UPLOAD_EVERY` (6) ticks or when all is drawn; markers keep a list of candidate items, found again only when items appear or vanish, the map changes or the player changes cell, and each frame only those are projected. Walking through new ground on Intel Iris Xe: 0.84 to 1.2 ms before, about 0.33 ms now (0.12 standing).

## Interface
- All text uses `PixelFont`, a bitmap font built from drawings in the script. Sizes below 16 are drawn at 8, others at 16; the canvas must use nearest filtering.
- `StatIcon` has one 7 x 7 picture and colour per stat, attribute, kind of damage and slot. `CommandArrows` draws buttons; key caps read the input map.
- **The open inventory** is one full-screen `InventoryPanel` with one panel (`PANEL_SIZE`, 236 x 360, top left `origin()`) at the right edge, sliding in: weapons, armor and hat in the top row, the character view (`view_rect()`, 64 x 72) with hands, special, pet and accessories beside it (`RING_RECTS`, fixed), the six attributes as small numbers in two rows of three (`AttributeGrid`), the hotbar laid out for `Hotbar.SLOTS` (`HOTBAR_GAP`, centred), the bag, and hints. The equipment shows while trading and with a merchant too; a worn item dragged onto an offer is refused.
  - **The view** is a `CharacterView`, a `SubViewport` sharing the main world, whose camera films only the own character's render layer (`VisualLayers.CHARACTER`) from the front. It has its own background and ambient light, and its distance follows `BlobVisual.current_size()`, which changes slowly. It renders only while the inventory is open. Since the view shows the front, the right hand's slot is on the left.
  - **The game camera stays where it is.** `LocalInputSource` takes the aim from `FollowCamera.yaw`, so the character keeps facing where it did.
  - **While trading or with a merchant**, `TradePanel` or `MerchantPanel` stands left of the panel.
  - **Free screen:** `free_width()`, the screen left of it all (404 px at 640, less a trade or merchant panel), is where the cards go.
  - **Q drops** the hovered item: `InventoryScreen._unhandled_input` reads the rebindable `equip` action and calls `InventoryPanel.drop_hovered()`, which queues `InventoryCommand.drop` like a drag out. Not while dragging, trading or at a merchant.
  - **Upgrade arrows:** bag items for which `ItemCard.is_upgrade` holds get a small green arrow, worked out again only when the inventory or the attributes change. `is_upgrade` judges weapons by the damage per second of their normal attack, the rest by the `ItemValues` points of their lines, against what they would replace (nothing counts as 0). It is never true for consumables, specials, worn items, or items of other classes.
- `AttributeGrid` shows only totals: green above `Attributes.own` (class and level), red below, and `+x` in the colour of the ooze's material when x were eaten.
- **Statistics** (`StatisticsPanel`, from the escape menu): `RecordsPage` (level, renown, records) on the left, `StatsPage` (four clickable subtabs, Vitals, Defensive, Movement and Offensive, of `CharacterSheet.rows()`) on the right. A tooltip covers the other half.
- Every row of Statistics and every attribute has a tooltip (`CharacterSheet.tip`, drawn by `StatTooltip` beside the menu). Stats list the base, every source of `Player.bonus_sources()` (attributes, gear, buffs, class action; `refresh_stats` sums the same), the limit and the total. What attributes give is split into one line per attribute ("From Viscosity"). Attributes list what their points give this character, which held weapons grow with them, and the class action. Only the hovered row is worked out.
- `ItemCard` collects everything about an item as data (rows, moves, set, changes) and is tested. A weapon's Damage row is `is_large` (drawn at 16 px) with `parts`: one per scaling attribute, its icon, the damage per point at this tier and what it adds now. Traits (hits, status chance, chains, cooldown) are moves without buttons; `ItemCardView` only lays it out, with the same function for measuring and drawing. The card's order: what it is, values with their changes, buttons, parts, effects, the set, the class, and last the description.
  - `ItemCards` shows the card of the item under the mouse in the free screen left of the inventory (`free_width()`), its top level with the item. It stays put while the same item is hovered and never covers the panel.
  - The cards of what it would replace show only while the cast button (Shift) is held (`is_comparing()`), left of it (`ItemCards.worn_rect`), with the same top; where there is no room on the left, on its right. Without it, a line under the card says "hold [Shift] to compare". There is no comparison for consumables.
  - Nothing shows while an item is dragged.
  - It redraws only when something changed, Shift changed, or an artifact or Void mark moves.
  - `ItemCards.place` (beside an anchor, either side) is left for the creative menu.
- `ItemTile` draws items in cells and slots, for bag, equipment and trades. Stacks show their count.
- `SlotBar` (bottom of the screen): nine consumable slots (a count only above 1) and, if the worn special has moves, up to three special slots with picture, cost and whether the gloop suffices, with the health blob left and the gloop blob right (`health_center`, `gloop_center`). The group moves aside for the open menu (`covered`, set by `InventoryScreen`); only the slots sink while the casting panel is up. Where what the open inventory leaves is too narrow for the slots, they sink too (the menu has the hotbar) and the blobs stand together. It redraws only when what it shows changes.
- `CastDisplay` slides up while casting: a line per spell with its arrows and cost. Arrows light up as they are entered (`progress_of` looks at the end of the tokens), and what letting go would cast is marked. Afterwards the spell's name shows for a moment.
- `ItemPrompt` shows the compact card (`ItemCardView.draw_compact`): everything but picture and description, with keys for E and Q.
- `InventoryPanel` gets all input of the menu, also for `TradePanel`, so that items can be dragged from one to the other.
- `VitalsBar`: two round blobs (`VitalsShape`). The full health blob is maximum health plus maximum armor; armor lies on the health that is left. Slivers too thin to triangulate are skipped. Redrawn 30 times per second. `LevelBar` is a straight line over the slots from the first to the last, with the level in its middle on its bottom edge and the renown beside it. It is not drawn while the slots have sunk beside the open inventory, whose header shows the level.
- `WorldPanel` shows a `WorldPanelContent` at the place of a thing, on whole screen pixels. In the world it is a quad that shows the content from a `SubViewport` pixel by pixel, always facing the camera, at the depth of the thing: opaque, so it is dithered, hidden by walls and seen through the slime. `on_screen` it puts the content itself on a `CanvasLayer` (layer 1, with the HUD) at the projected place instead, so nothing hides it. Pictures are renewed 12 times per second. `WorldPrompts` owns them: on the screen `ItemPrompt`, `PlayerPrompt` and `TalkPrompt` (shown only while the player is free and up); in the world one `Nameplate` per other player and one `EnemyBar` per node of `map_targets`. Nameplates have no plate: statuses, name, level and a thin bar, and numbers only within 6 m of the viewer. An enemy bar stands above the top of its collider (worked out once) while the enemy is hurt or carries a status, always for bosses. `StatusPips` draws statuses as their `StatusData.icon` in a green or red frame, with a line under each that runs out with its time.
- Items on the ground: `LootLight` (a dithered column, taller and denser for better tiers) and `LootGlow` (a `ShadowDecal` that shines in the tier's colour).

- `ThrowArc` (in the player) shows, while a primed throw with gravity is aimed, dots along its way and a ring of its zone's reach where it lands. It steps like `Projectile` (one tick at a time, gravity before moving) from `CombatController.muzzle_at` with `Player.aim` and `Player.look`, and stops at the world, so the throw lands where the ring is. Only on the thrower's layer.
- `GroundZone` looks: a puddle (`ShadowDecal.puddle()`, uneven edge, darker rim at its reach), a splash on landing, bubbles that swell and pop, fading in and out. `EquipmentVisual` lets worn items of tier A and better give off a spark of their colour every 4 to 10 s (real randomness, looks only), not while hidden.

## Menus
`InventoryScreen` sets `LocalInputSource.actions_enabled` and `FollowCamera.look_enabled`; `ClassSelect` also sets `input_enabled`, which stops everything. A trade opens the inventory, and closing it ends the trade. Blocked buttons stay blocked until let go, so a click that closes a menu or grabs the mouse is not an attack.
- `EscapeMenu` holds Resume, Statistics, Settings, Main menu and Quit.
- `StartMenu` (CanvasLayer 8) shows at launch and loads the settings; Play opens the character slots. `EscapeMenu` (CanvasLayer 7) opens on the action `menu` (Esc, Start) unless the title, the slots, the class selection or the inventory is up. Both take the controls with `ClassSelect.set_controls`. **The game does not pause** underneath, as it will not online.
- Both draw a `MenuView` (a list drawn with `PixelFont`, driven by mouse, ui actions and keys) and a `SettingsPanel`. Every change goes into `GameSettings` (static, not simulation) and is applied and saved at once: buses, window mode, V-sync, frame limit, `Ps1Style` (found by its group), shadow size, mouse factor (`FollowCamera` reads it) and key bindings. A rebind replaces the keys and mouse buttons of an action and keeps its gamepad buttons.
- Tests set `StartMenu.loads_settings` off and start from `GameSettings.use_defaults`, so a settings file on the machine cannot change them.

## Saved characters
- `CharacterSlots` (CanvasLayer 6, `scenes/ui/character_slots.tscn`) holds three slots in `user://characters.json` (`SaveSlots`). A full slot is played with `Player.queue_character`; an empty one opens `ClassSelect`, whose `picked` makes the new character the one in that slot and saves it after the next tick (the screen's physics runs after the player's, `process_physics_priority` 1). Escape in the class selection goes back to the slots, Escape there to the title. Delete must be pressed twice.
- `CharacterSave.dict_of(player)` writes down class, level, experience, renown, oozes, records, worn items by slot name and bag items with their cells; each item as id, tier (index into `ItemQuality.all()`), count, pattern and version. Health, statuses, builds and the place are not kept: a saved character comes back at the spawn, whole.
- **Graveyard.** The same file holds `"graveyard"`, the last `SaveSlots.GRAVES` (10) characters gone for good, newest first, each as `dict_of` wrote it: those that perished and those that left while down. `write` keeps it and `bury` keeps the slots. The title screen's Graveyard lists them as class and `CharacterSave.standing()`: the renown once there is any (it already means the highest level), else the level. Slot cards say the same.
- The file is untrusted. `CharacterSave.from_dict` checks every value: only an unknown class makes a slot unreadable (shown as such, kept until deleted). Unknown items are left out, numbers are clamped and oozes kept within the class. **Old tomes:** an item's old `written` pages (at most 3, spell consumables only) come back as scrolls in the bag, though the tome is unknown and left out; an item in a slot of the wrong kind (a scroll worn as the special) goes to the bag; both follow the rule for old stacks. `Progression.restore` keeps level and experience within the config.
- The character being played is saved every `autosave_interval` (30 s), when the slots open, on the way to the main menu, and when it leaves (another slot, Quit, closing the window). While down, saves are skipped, so the last one stays; leaving while down empties the slot, like perishing. Going to the main menu while down does not, since the character is still in the world.
- A write goes to a `.tmp` file first and replaces the old one only when it is complete; a file that cannot be read is moved aside to `.broken` before anything overwrites it. Only the slot being written changes.
- Tests point `CharacterSlots.save_path` at `user://test_characters.json`, so they never touch the characters on the machine.

## Rendering
- 640 x 360, scaled up by the window's `viewport` stretch mode.
- Opaque pass: `toon.gdshader` (snap, procedural texels, vertex colours, bands). Then Godot copies the screen, then the slime draws and bends that copy. **Transparent objects are missing from the copy**, so anything that should be seen through the blob must be opaque (explosions and loot lights are stippled for this reason, shadows are decals).
- Then `ps1_screen.gdshader` on CanvasLayer -1 dithers the whole 3D picture. The HUD is above it.
- `Ps1Style` sets the global shader parameters. Their project defaults switch snapping and affine off, so the editor view is stable.
- Vertex snapping moves vertices on screen but keeps their depth, so nearly coplanar surfaces fight unless their vertices line up.
- Item icons are `SubViewport`s with their own world, rendered once.

## Sound
Sounds are looks: they listen to signals and read state, and never change anything. There are no sound files. A `ChipSound` (`resources/sounds/`) is a few numbers, as on the sound chips of old consoles: a wave (square, triangle, saw, sine or noise), a pitch that glides, notes in turn, vibrato, an envelope with punch, a low-pass that glides and may ring (`resonance`, a state-variable filter whose cutoff stops at a sixth of the rate) and wobble (`filter_wobble`), a loop over the hold (`loops`; the end blends into what comes before the start, so the seam does not click), and its resolution (11025 samples a second and 8 bits unless set). `stream()` renders it once into an 8-bit `AudioStreamWAV`, as loud as 8 bits allow; `volume_db` alone says how loud it is heard. The start menu renders all of them at launch (about 0.2 s), so none stalls a frame later.
- The world is heard from the followed character, not from the camera: `SoundListener` (a child of the camera) stands 1 m above its target's feet, turned like the camera. A sound in the world is never louder than its volume (`max_db` = volume), as loud as set within 4 m (`unit_size`) and 6 dB quieter for every doubling beyond. So zooming in changes nothing, and own sounds keep their balance.
- Quitting first stops every sound and waits a moment (`ChipSound.stop_all`, from `CharacterSlots.quit` and the test runner; closing the window goes through `quit` too). A sound still playing at the very end, like the wind's loop, is never freed by the audio server and shows as a leak.
- `play(source)` follows a node. `play_at(parent, point)` stays where it began: hits, going down and explosions use it, so a body that is freed at once (a fallen build) does not cut its sound. `play_flat(parent)` is for the interface. All play on the Effects bus, vary their pitch by `pitch_spread` (real randomness, since they are looks), are heard up to 60 m and free themselves when done. A sound plays at most once a frame, so seven pellets make one hit.
- `PlayerSounds` (the node Sounds of the player): jump (each jump in the air before landing a whole tone higher than the last, without end: `air_pitch()`), a hum while a class action charges (a loop, its pitch rising with the charge) and a launch instead of the jump for a charged jump, landings from 3 m/s (louder and lower the harder, up to 20 m/s; from 12 m/s a thud too), dash, one slide loop for as long as a slide or wall slide lasts (its pitch follows the speed, lower on walls; it fades in and out, so a slide has no impact), poking (heard at the other player), attacks (`AttackData.sound`, else swing for melee and shot for ranged attacks; when it starts, or when it strikes with `sound_on_strike`, from `CombatController.attack_struck`: the slam), block and shield break, every casting token (higher with each), spell, fizzle (a spell or attack without gloop), pick up (`Interactor.took`), equip, drop, using a jelly, a level gained (not one set at once, as on loading) and being revived.
- `HitSounds` next to a `Stats`: a hit of 1 or more, a critical hit, a dodge, broken armor, being knocked out. The player's hit is `hurt`. Where a hit from somewhere lands (`Stats.struck`, with its source) it shows an `Impact`: motes in the damage type's colour bursting back towards the source (more for a critical hit) and a knock. Hits from nowhere show none. `Explosion.spawn`, `PracticeTurret` (sentries too), `MenuView` (move and choose), the class and slot cards and the inventory (opening, lower on closing) play their own.

## Maps, the shell and travel
- Every map instances `scenes/maps/game_shell.tscn` once, as `Shell`: player, camera, HUD, menus, inventory, debug. The map tells the shell its `spawn` and `arrival` (markers that are direct children of the map), `map_bounds`, and in the estate `selection_view` and `pedestals`. The shell places the player in `_enter_tree`, before the player's `_ready` keeps that place as its spawn.
- The shell is a `Node3D` at the origin, so what players spawn under their parent (projectiles, puddles, dropped items, builds, pulses) lands in world coordinates, and `player.get_parent()` is the shell, not the map.
- `Travel.go` (a door) saves the character into its slot, remembers the slot and the save file in statics (so tests and their file stay together), stops the sounds and changes the scene. The next map's shell puts its player at `arrival` and calls `CharacterSlots.arrive(slot)`, which plays the saved character there and skips the title. Health, gloop and statuses start fresh, like any loaded character. Travel is not simulation: a server would move a player between worlds itself.
- In the estate the slots are chosen on pedestals: opening them makes `selection_view` current and `SlotCards.in_world` draws shorter cards at the bottom; each `Pedestal` shows its slot's character (`ClassPreview.build_model`), the one being played excepted, and lights while its card is selected. The chosen character's spawn becomes its pedestal, so it starts and respawns there. A `Pedestal` is an `Interactable` ("Switch character"): the shell opens the slots with `open(true)`, and Escape then goes back to the character being played.
- **Full looks.** `ClassPreview.build_model(class, worn, size)` places what `EquipmentVisual` would on a resting body: a complete set's body material (`BlobVisual.fitted_material`), the hat at `hat_height`, accessories at their points, both hands (the gloves, or a copy of the body), weapons in them. `ClassPreview.size_of(save)` works out the body's size as `refresh_stats` would without buffs: Might from class, level, oozes and gear, and the gear's size. Statues and slot pictures use both.

## Merchants
A `Merchant` is an `Interactable`. A `MerchantPanel` beside the inventory shows its offers and a box for trading up; its clicks queue `MerchantCommand`s on the player (`queue_merchant`), applied in the tick. The merchant checks reach and that the player is up, finds what an offer takes (`payment_for`: bag and hotbar, the smallest first) or checks the three items to trade up (`trade_up_problem`), rolls a trade-up from its own seeded generator, and hands it all to `Inventory.exchange`, which takes the counts and puts the new item in like `pick_up`, completely or not at all. Items in the trade-up box are only marked by the panel and stay in the bag until the trade.

## Damage numbers
`Stats.damaged` tells the damage of a hit after resistances, the guard and armor, not cut to the health that was left, so a killing blow shows its whole damage; records count what was really lost. `DamageNumbers` shows a small number per hit (damage over time collected for 0.4 s), and from the second hit of a run their sum above the body; a run ends after 1 s without damage, and the sum fades. The single numbers start above the sum.

## Pets
A pet is an item of kind PET (3x3) in the pet slot whose `effect` is a `PetEffect` (a `MinionEffect` with one helper). The `EffectRunner` runs it like other effects, so it only acts in the tick and not while its wearer is down. Each tick its `interval` is 1 / (`attack_rate` x attack speed); when it strikes it rolls, from its own generator seeded by the wearer's stats and the item's id, whether this is the special (`special_chance`). Hits come from the wearer, through `Hit.make`, and may be critical (`CombatController.roll_critical`). `PetVisual` is its `visual`: it only reads where the pet is and its `struck` signal. Where the pet is, is simulation: each tick `PetEffect._place_of` tries spots beside and behind the wearer and takes the first with walkable ground within 0.7 m of the wearer's feet and no wall between (rays against the world only); with the wearer in the air it floats beside it. "Behind" is `_heading`: the wearer's horizontal velocity while faster than `moving_speed` (0.5 m/s), else the last one, never the camera. `_follow` pulls it there on a nearly critical spring (damping 15), so it overshoots by about 2 cm. `_stay_on_ground()` then casts a world ray down from above the pet and its place and keeps it on the ground, dropping any downward speed.

## Creative menu and pots
F9 opens `CreativeMenu` (debug code, which may give items): it lists every `ItemData` in `resources/items/`, by kind, at a chosen tier; consumables take the size of that tier. A click queues an item for the next physics tick, where it goes through `Inventory.pick_up` (or lands at the feet), a right click through `wear_from_ground`. While it is open the game takes no controls. F8 eats every ooze there is room for (`Attributes.fill_oozes`).
A `Breakable` (the pot) has a `Stats` without a team, a `LootDropper`, `DamageNumbers` and `HitSounds`. When it dies its collision layer goes, its model hides, pieces fly (looks only) and after `respawn_time` it resets. Helpers and turrets skip breakables when they look for targets.

## Streaks
`Streak` (`scripts/visuals/streak.gd`) is a fading ribbon through pairs of world points, with motes, standing at the world origin. Pieces added with `add_facing(middle, half_width)` turn to the camera every frame (`edges_of`): across both the way the ribbon goes and the line of sight, or across the view when it goes straight away. `SwingTrail` feeds it the blade of a swung weapon (real edges); `Projectile` faced pieces of a shot with a `trail_color` (0.1 s each); `ActionTrail` faced pieces of the body during a dash and of the feet while a double or charged jump rises, plus a ring of motes or dust (`ring`, local to its burst) on `ClassActionRunner.used`.

## How to extend
- **Item:** model scene in `scenes/items/`, definition in `resources/items/` (`ItemData`, `WeaponData` or `SpecialData`) with three lines (`bonuses`, `secondary`, `tertiary`), each worth the slot's budget in `ItemValues` points; weapons and specials leave out `bonuses`. Sizes must be in `ItemData.ALLOWED_SIZES`. Put a `Node3D` with `world_item.gd` in a map to place it.
- **Magic weapon:** `gloop_cost` in its `AttackData`, and a free `fallback` in the weapon.
- **Weapon:** a `WeaponData` with a `primitive` (and its grip, style, ammo, pace, scaling, model and lines); `damage_factor` and `reach_factor` change it, an attack set in the weapon itself replaces the primitive's. A new kind of weapon: a `WeaponPrimitive` in `resources/weapons/` with its attacks; a new movement is a name in `HandMotion`. A claw-like weapon: `unarmed` in the primitive. A thrown alt: a `special` with a `projectile` and a `cooldown`.
- **On-hit trait:** `AttackData.status` with `status_chance`; lightning jumps with `chain_count`, `chain_radius`, `chain_share`; a flurry with `hits`.
- **Held cone attack:** `channel_interval`, `gloop_per_second`, `cone_angle`, shape `AROUND` (`radius` is the cone's length), motion `channel`.
- **Shot:** `pierce` to pass through targets, `trail_color` for a trail.
- **Set:** an `ItemSet` in `resources/sets/`, listed in `ItemSetRegistry.PATHS`; pieces with the category SET. Looks: a `SetAppearance`. Buff (optional): an `ItemEffect` with a `display_name` and perhaps a `visual`.
- **Class limit:** ids in `ItemData.classes`.
- **Panel in the world:** extend `WorldPanelContent` (`content_size`, `draw_content`), show it with `WorldPanel.create`.
- **Artifact:** category ARTIFACT, an `ItemEffect` from `scripts/items/effects/` and an `ArtifactSkin` from `resources/skins/`. Give the parts of the model that take the skin the material `skin.tres`. A new hook goes into `ItemEffect` and `EffectRunner`.
- **Attack:** an `AttackData` resource. A new hand movement is a new name in `HandMotion`.
- **Spell:** extend `Spell` (or use `PrimeAttackSpell`, `StatusSpell`, `BuildSpell`), implement `cast(player, source)`, set `command`, `icon` and `description`, save in `resources/spells/`, list it in a special's `moves`.
- **Special:** a `SpecialData` with `classes`, `moves`, and a `secondary` and `tertiary` line of 45 points. A passive part: an `ItemEffect`. Scrolls not used up: `keeps_scrolls`.
- **Scroll or cantrip:** a `ConsumableData` with a `spell` (and `keeps` for a cantrip), no lines, no class; its command must not equal or end another's (a test checks).
- **Spell that cashes in a status:** a `DetonateSpell` naming it.
- **Status:** a `StatusData` in `resources/statuses/`. Give it with a `StatusSpell`, `AttackData.status`, a `ZoneData`, an `ItemEffect` or a consumable.
- **Consumable:** a `ConsumableData` (health, gloop, a status, a `spell`, or `is_ooze` with an attribute), kind CONSUMABLE, 1x1. Amounts are for Small; sizes grow them. Its model should have its middle at the origin, so the band of Refined sits right.
- **Boss:** an enemy in the group `bosses`. Oozes: a `LootDropper` with `resources/loot/ooze_drops.tres`.
- **Setting:** a static value in `GameSettings` with a default in `use_defaults`, a line in `load_and_apply` and `save`, what it does in `apply`, and an entry in `SettingsPanel`. A rebindable action: append it to `REBINDABLE` and name it in `ACTION_NAMES`.
- **Record:** a field in `Records` (cleared in `reset`), a row in `CharacterSheet.record_rows`, and a line in `CharacterSave` (`dict_of`, `from_dict`, and `Player._play`).
- **Something a character keeps:** write it in `CharacterSave.dict_of`, read and check it in `from_dict`, restore it in `Player._play`. Raise `CharacterSave.VERSION` if old files need converting.
- **Weapon pace:** set `pace` in the `WeaponData`; the timings of its attacks only give their shape. Give it damage for that many attacks per second.
- **Regular item:** follow the slot rules in PROJECT_STRUCTURE (armor first in hats and body armor, damage or speed in hands, anything in accessories); `round16_tests.gd` checks them.
- **Build:** a scene with a `Stats`, a `Build` child, layer 4, and a `BuildSpell` that names it.
- **Pet:** an `ItemData` of kind PET, size 3x3, three lines of 30 points, a `PetEffect` with its two attacks and a `visual` scene whose root is a `PetVisual` with the model. Build the model as large as a new rogue.
- **Map:** a scene with environment, sun, ground, a kill plane, a `Spawn` marker (and an `Arrival` marker if doors lead in), and one `game_shell.tscn` instance named `Shell` with `spawn`, `arrival` and `map_bounds` set. A door into it: a `teleport_door.tscn` elsewhere with `destination` and `sign_text`.
- **Merchant:** a scene whose root is a `Merchant` (StaticBody3D on layer 1, so it is solid but not hit) with a collider, a model, a `Label3D` name and, if wanted, a `MerchantVisual`. Its offers are `MerchantOffer` resources (`resources/offers/`) of `OfferPart`s.
- **Something used with E:** extend `Interactable` (`prompt`, `reach`) and react to `Interactor.interacted` where it belongs (the shell: doors and pedestals; a screen: merchants).
- **Breakable:** a `StaticBody3D` with `breakable.gd`, layers 1 and 4, a `Model` node, a `Stats` without a team, a `LootDropper` and, if wanted, `DamageNumbers` and `HitSounds`.
- **Class:** a body scene with a "Body" mesh, a `CharacterClass` in `resources/classes/` with 160 attribute points and an action, and an entry in `ClassRegistry.PATHS`.
- **Class action:** extend `ClassAction`, save in `resources/actions/`, set it in a class. Undo in `leave` what `enter` did.
- **Attribute on gear:** set `attributes` in an item's `StatBonuses`.
- **Tier:** a resource in `resources/qualities/`, listed in `ItemQuality.PATHS`.
- **Loot:** a `LootTable` and a `LootDropper` next to a `Stats`. Experience: an `XpReward`.
- **Shield:** a `WeaponData` with style `SHIELD`.
- **Physics object:** a `RigidBody3D` with `physics_prop.gd`, layers 1 and 5 (17), mask 19.
- **Damage type:** a value in `DamageType.Kind` plus a name and a colour.
- **Sound:** a `ChipSound` in `resources/sounds/`, played from a look or a signal with `play`, `play_at` or `play_flat`. An attack heard when it strikes: `sound_on_strike`. A loop: `loops`, played and later freed by whoever started it, or an `Ambience` node. An attack's own: `AttackData.sound`. Hits on something: a `HitSounds` node next to its `Stats`.
- **Enemy on the map:** add it to the group `map_targets`. Numbers: give it a `DamageNumbers` node, sounds of its hits a `HitSounds` node. Buffs and debuffs: a `Statuses` node next to its `Stats`. To be thrown: a line in `Knockback.push`. To lose invisible players: check `statuses.is_invisible()`.
- **Bonus:** add a field to `StatBonuses`, a text in `LABELS` and `NAMES` (and `PERCENT`), a picture and a colour in `StatIcon`, a getter in `Stats`, points in `ItemValues`, a row in `CharacterSheet`. Damage of a kind (like physical or magic damage) is applied in `Stats.dealt_factor`, which `Hit.make` uses.
- **Status picture:** set `StatusData.icon` to a `StatIcon` name; the HUD list, nameplates and enemy bars use it. If it comes from an attribute, a line in `AttributeConfig.bonuses_for`.
- **Something to hit:** physics layer 4 (plus 1 if solid) and a `Stats` child with a team. Hit it with `take_hit(Hit.make(...))`.
- **Button:** add it to the InputMap and *append* it to `InputActions.BUTTONS`. Frames, buffer and serialisation pick it up. Add it to `TOKENS` if spells may use it, to `LocalInputSource.BLOCKABLE` if menus should block it, and to `CommandArrows.KEYS` if it is shown as a key.
- **Movement state:** add a name in `MovementState`, a script in `states/`, register it in `MovementMachine._states`, return it from other states' `next_state()`. Per-player data goes in the motor, not in the state.
- **Zone:** use `StatZone`, or any Area3D with mask 2 and `Stats.find_in(body)`.
- **Level piece:** StaticBody3D with `blockout_box.gd` or `blockout_ramp.gd` and a palette material.
- **Server:** set `input_source` to null, call `queue_command(InventoryCommand.from_dict(data))`, `queue_trade(TradeCommand.from_dict(data))` and `simulate(InputFrame.from_dict(data), delta)`. For client re-simulation, note that signals fire again on every replayed tick, so visuals must ignore them during a replay. Item ids must then come from the server.
