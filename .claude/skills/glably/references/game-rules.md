# Game rules that are easy to break

## Simulation (see CLAUDE.md's hard rules)
- Gameplay changes only in the physics tick, from `InputFrame`s, config and the world; rolls are seeded.
- Damage only through `Stats.take_hit(Hit)`; items move only through `Inventory.apply`, `swap`,
  `exchange`, `pick_up`, `wear_from_ground`. Nothing weakens knockback.
- `Inventory.exchange` puts the reward into the room the payment leaves: as the bag lies, else packed
  anew, else (a consumable) into a free hotbar slot. Merchants take payment from the bag before the hotbar.

## Combat and targeting
- Shots aim at the point under the crosshair (`InputFrame.look`); cones (tomes) use `view`. Wands
  flew along the view once and missed the crosshair (removed 2026-12-01).
- Whatever picks its own target excludes `Breakable` (spark, chains, homing, Bone Crusher, minions,
  pets, turrets, spreading statuses). Area hits still break pots.
- `HitQuery.find(world, center, radius, from, exclude)` keeps only what `from` sees: put a muzzle where it
  can see its targets (the belfry's caster sat in the tower's middle and the tower hid everyone below).
- `flaming_skull.tres` damage is the player's Scroll of Skulls; enemies set their own skull damage
  (`damage`, `skull_damage`, `stray_damage`) and the belfry has `tower_skull.tres`.
- Enemy ranges are exports in the enemy scenes (casters: `sight`, `near`, `far`; they cast within
  `far + 2`).
- Stagger (round 31): a melee hit (`Hit.is_melee`, set in `_hit_around` and the shield bash; a new way to hit
  in melee must set it too) of `Enemy.poise` (4%) of its health interrupts. `poise` 0 for bosses, mini-bosses
  and the big ones. No weapon factors.
- Attacks that land on a spot use `Telegraph` (red, `Telegraph.TIME` = 1 s). The bull has none on the ground.
- What a critical hit gives besides goes into `Hit.critical_status`, never over `Hit.status`.
- Enemies go for `Enemy.PREY` (players, familiars) and take `Node3D` targets: use `Stats.find_in` and
  `Enemy.is_fair`, never `target.stats`. A hook that only means players casts (`target as Player`).
- `Stats` must not name `Player` (or anything that leads to it): the parse check cannot load the preloaded shield
  bash then. Tell effects through signals of `Records` (`hit_one`, `killed_one`).
- A shot at arm's length passes beside its target if a test aims from the body: aim from `combat.muzzle_at`.
- Pets act only while their wearer `is_in_combat()`: a test must call `stats.enter_combat()`.
- `Player.is_gone` (dead for good, where it died) ends with a class, a saved character or a respawn. Tests that
  let a character perish call `queue_respawn()` after, or every later check runs on a dead one.
- Weapon damage shown to players is `CombatController.shown_damage` (with physical or magic damage
  bonuses); combat itself multiplies in `Hit.make`.

## Loot
- `LootDropper.highest_tier` caps tiers; a dungeon caps its breakables at its rank; a boss item
  (`boss_tier`) ignores every cap. Gobshas's Combine gives gear only.
- Categories (2026-12-02): regular, set, **relic** (from bosses, mini-bosses and enemies: the old artifacts
  and the Necromancer's items; wobbling frame, name plate), **legendary** (real bosses only; twisting
  strands, "Legendary accessory"). Set pieces have the strands with one dot per piece at the top.
- `ItemData.lowest_tier`: `ItemInstance.create` raises to it, loot re-picks among entries that exist at
  the rolled tier, Combine filters. Tests that make such an item low get it at its lowest tier.
- The gear score (`GearScore`) is measured against each item's own line points; a new kind of primary
  (no stat, no weapon damage) counts by `ItemData.effect_worth`.
- Changing `dummy_loot.tres` changes `loot_tests`' entry count.

## Dungeons
- Rooms are cells with a door in the middle of every outer edge; `door_sides` limits them (ritual: south
  only; church: no west). The layout draws the whole run from the scenes' `SceneState` before building.
- A room wakes past half its depth from the door a player came in by; flame walls (bounds layer) burn on
  doors with passages until no enemy inside its cells stands (dormant ones count) and, for the ritual,
  until `BossEncounter.is_done`.
- Hazards that are not `Enemy` (the lane ghosts) never hold a room shut and are never aimed at.
- Rooms also wake within `exit_reach` of any door but the way in; `wakes_by_itself` false waits for the
  room's `trigger` chest (the ghastly room). Lit flame walls let players outside in (collision exceptions)
  and hold those inside. A room with no standing `Enemy` clears on its first check after waking: a test
  that needs a wall to stay lit puts a posted enemy inside.
- `RoomPaths`: one height per 1 m cell, the highest thing under about 3 m. A cell half on a ramp leads enemies
  against its side: inner edges of ramps on whole metres. After changing a room, let skeletons run to a few
  spots (a soak with `room.clear_check_ticks` huge, or the empty room clears at once and nobody chases).
- Nothing in a dungeon respawns. Rooms with no player within 45 m pause; sleepers do not process.
- Invisible walls are on the bounds layer: bodies stop, shots and the camera pass, the wall sensor
  ignores them (no wall jumps).
- The ritual's casters are rolled by the layout: a test that instances `ritual.tscn` alone adds its own. The
  entrance waits for a standing player inside the room, then takes 4.4 s; nothing reaches the boss meanwhile.
- `FollowCamera.glide_from` looks at the character halfway unless `at_target` is off (the entrance's).

## Body armor and allies (round 33)
- Every body armor needs an effect of its own (`item_tests` checks it); they sit on `ItemEffect.taken`, an aura or
  a condition (`aura_effect`). Flat reduction only on armor from A. Names in lists stay short ("Magic resist").
- Who counts as an ally is an `Ally` child node, nothing else. Summons need it through their generator.

## The sea (round 34, stage 5)
- A place to put someone back is checked for firm ground (`Water.nearest_dry`): the last spot a body stood dry may be the edge it was thrown from (2026-12-04).
- The sea's rules run per machine for what each decides about; mirrored, flying, dormant and paused bodies are skipped. Anything new that can land in the sea goes through `Water.ashore` (items do, in `WorldItem.spawn`).
- A room of a run without a boss ends the main way: its `cleared` opens the portal home (`DungeonLayout._open_home`).
