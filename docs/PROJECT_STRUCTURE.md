# Project structure
Game data (classes, items, maps) is in `docs/DESIGN.md`. Playing with friends is in `docs/NETWORK.md`. The second dungeon's map is planned in `docs/UNDYING_BEACH.md`. What waits for the user's word is in `docs/IDEAS.md`.

## Folders
```
addons/godotsteam/       the GodotSteam extension (Windows 64-bit), unchanged; only SteamLink uses it
docs/                    documentation (ignored by Godot)
resources/
  attacks/ projectiles/ spells/   combat definitions
  weapons/               weapon primitives (the attacks of a kind of weapon)
  actions/ classes/      class actions; caster, assassin, tank, ranger
  statuses/              buffs, debuffs, zones on the ground
  items/ qualities/ loot/   item definitions, the 14 tiers, loot tables
  offers/                swaps for a bartering NPC to come
  sets/ skins/           item sets, relic patterns
  sounds/                chip sounds (numbers, no files)
  materials/             palette, slime, gold
  dungeons/              how a dungeon grows with its players
scenes/
  camera/ maps/ props/ ui/   maps/graveyard/ holds the graveyard's rooms and passage; props/graveyard/ its props; maps/beach/ and props/beach/ the beach's
  builds/                sentry, campfire, banner
  enemies/               skeletons: sword, bow, bull, and their models
  npcs/                  Gobshas, the Blacksmith
  items/                 item and projectile models
  player/                player.tscn, bodies/ (one per class), effects/ (effects, pets)
scripts/
  camera/ debug/ visuals/ ui/
  actions/ attributes/ builds/ casting/ classes/ combat/ enemies/ input/ interaction/ net/ npcs/
  components/            reusable nodes (stats, input buffer, zones)
  inventory/ items/ loot/   items/effects/ holds what relics and effect trinkets do
  maps/                  level pieces, dummy, turret, props, shell, travel
  player/                player.gd, movement/ (states/), visuals/
  saving/ settings/ audio/ status/ trading/
shaders/
tests/
tools/                   helpers for work on the game, not part of it (tests, warnings, screenshots, generators)
.claude/skills/          ponytail (how to change things), glably (how work is done here, lessons learned)
```

## Scenes
- **Maps:**
  - `scenes/maps/estate.tscn`: **main scene**, Glably's Estate (the lobby; see DESIGN), a rock moored in the night sky: the night environment (`ps1_night_sky`), the moon and ember lights, the rock (terraces, the slab over the catacombs, the underside, chains, the sea), the keep (walls of three heights, floors, mezzanine, roofs, battlements, windows, `MapHall`, `MapUpper`), the Spire with its stones, the Round Tower, the gutter, the room slots, the plaza (grand stair, fountain with its motes, portal and catch point, Plop), the courtyard bowl (toppled tower, lookout, lone doorway, rune stones, dummies, Thwap, Pudding, pots), the graveyard shelf (Sizzle's campfire), the harbour (causeway, piers, the two airships with the Wilderness door and Gobshas's wares, Gobshas aboard), the catching kill plane, the shell.
  - `estate/rooms/`: `great_hall` (pedestals, hearth, chandeliers), the slot rooms `gate_hall` (the graveyard's and the beach's portals), `quest_hall`, `stylist` (the Round Tower's balcony), `crystal_chamber` (the Spire's pavilion and crystal with its `CrystalSwitch`), `vault`, `forge_stair` (the stairwell's rails); `estate/dungeon.tscn` is the catacombs (the forge, the Blacksmith, the vault's open gate and its eight chests, `MapCatacombs`).
  - `graveyard.tscn`: the Haunted Graveyard (see DESIGN): environment and green fog, the ground, the portal home in the first room's gap with an invisible wall behind it, the spawn, the `Dungeon` (`DungeonLayout`) that builds the run, the kill plane, the shell.
  - `graveyard/rooms/`: the rooms a run is made of, each a `DungeonRoom` with its `GraveFence`, props, `EnemySpawn`s and `Awakening`: `graveyard`, `graveyard_long`, `graveyard_xl` (the L of three cells), `graverobber` (dug graves), `haunted_church` (the church with posted roof casters and a roof chest), `ghastly` (spirits, a silencing `StatZone`, pots, the crypt hut whose chest starts its fight), `giant_graveyard` (two giant graves with remarks), `urn_crypt` (urn shelves, lane ghosts, urns to search), `mass_grave` (a pit 4.5 m deep in the ground, two ramps; its `pits` cut the layout's ground), `bog` (poisonous muck, dry stones and islands, posted archers), `gallows_hill` (three terraces, ramps, the gallows and a chest on top), `mausoleum_maze` (a maze of mausoleums from fence to fence), `ritual` (the boss's room: crypt, boss doors, the ritual circle with five posted casters, the `BossEncounter`). `graveyard/passage.tscn` joins two rooms.
  - `beach.tscn` (round 34, stage 5): the Undying Beach (see DESIGN): the cave's haze and moon, the strip of sand with the portal home and a wall behind it, the spawn, the `Water` with its sea surface (a plane of 600 m), the `Dungeon` that builds a run of four islands, the kill plane, the shell, the wind.
  - `beach/`: `rope_bridge.tscn` and `sandbar.tscn` (the ways between islands, 14 m); `beach/islands/`: `landing` (always first: the boat's wreck, the sign), `cove` (a crescent round a lagoon), `palm_hill` (two terraces, ramps, posted musketeers), `powder_store` (huts, powder barrels, bombardiers), each a `DungeonRoom` without a fence on a `SandIsland`, with lanterns, palms, barrels, an X, a light shaft and a `PortalSpot`.
  - `test_map.tscn`: the testing grounds, where the tests run. Test areas, pots, dummies, physics objects, turret, second player, door to the estate, the shell. No items lie in it.
  - `game_shell.tscn`: what every map needs, instanced once per map as `Shell` (a `Node3D` at the origin). It holds the PS1 look, player, camera, prompts and world panels, HUD, map display, inventory, debug overlay and keys, class selection, escape and start menus, game over screen (CanvasLayer 7), character slots, creative menu, the remark box (CanvasLayer 4), the ping marks and, last, the chat box (CanvasLayer 7). The map gives it its spawn, arrival point, size and (estate) pedestals. What players spawn (projectiles, puddles, dropped items) goes under it.
  - `teleport_door.tscn` (a swirl without a collider, E; name and challenge above), `pedestal.tscn` (stone base, glowing ring, light; E switches character), `ps1_style.tscn` (PS1 look and dither, CanvasLayer -1).
  - `training_dummy.tscn` (layers 1 and 4), `practice_turret.tscn` (shoots enemies of its team within 12 m), `test_player.tscn` (a second player that stands and trades), `pot.tscn` (breakable, layers 1 and 4, loot, stays broken).
- **Familiars:** `scenes/familiars/`: `spider`, `armadillo`, `bear` (the Artist's, team players).
- **Enemies and builds:**
  - `scenes/enemies/`, all on layer 4 with green flames and status effects: `skeleton.tscn` (the plain `Enemy` with a sword: walks and hits), `skeleton_archer.tscn` (keeps its distance and shoots), `skeleton_caster.tscn` (the archer's script with a staff and homing flaming skulls, weight 3), `skeleton_bull.tscn` (paws, charges, stuns on walls; rolls the common table twice), `skeleton_brute.tscn` (the plain `Enemy` half again as large with the Maul, weight 3), `necromancer.tscn` (the Novice Necromancer, group `bosses`), `lane_ghost.tscn` (the urn crypt's `LaneGhost`, no `Stats`); `skeleton_model.tscn`, `skeleton_bull_model.tscn` and `necromancer_model.tscn` (larger, cloak and hood) are their bones, with pivots at the joints and `HandRight`, `HandLeft` for weapons.
  - `scenes/builds/`: `sentry`, `campfire` (the Survival Manual's: stones, logs, fire and a light; Warmed for allies around), `banner` (both run `mending_post.gd` without healing).
- **Player:**
  - `scenes/player/player.tscn` (tree below).
  - `remote_player.tscn`: `player.tscn` with a `PlayerMirror`, someone who plays on another machine.
  - `bodies/`: `sphere` (assassin), `octahedron` (caster), `cube` (tank), `cone` (ranger), `torus` (unused since the Brute); each has one `MeshInstance3D` "Body".
  - `effects/`: `aura_linked`, `aura_covered`, `aura_herbs` (faint rings of body armors' auras), `pet_pill_bug`, `pet_lantern_moth`, `pet_shell_tortoise`, `pet_flitter_bat`.
- **Camera and UI:**
  - `scenes/camera/follow_camera.tscn`: third-person camera with the `SoundListener`.
  - `scenes/ui/`: `hud` (bottom bars, casting panel, down display, emote wheel), `map_display` (CanvasLayer 2), `inventory_screen` (5; inventory with its `View`, vault, trade, merchant, cards), `class_select` (6), `character_slots` (6), `creative_menu` (6, F9), `merchant_dialogue` (6, last in the shell so it takes Escape first), `debug_overlay`; `title_world` (round 34, written by `tools/generators/title.py`): the world behind the title screen, six floating surf ramps in a ring of the test map's colours, seven slimes surfing them (four in the player's blue with their class bodies, Plop, Thwap and Sizzle in theirs, five with hats), cloud puffs far below, a sky, a sun, the PS1 look and a camera on a slowly turning pivot.
- **Gobshas:** `scenes/npcs/gobshas.tscn`, a purple snake of primitives without limbs: three coils, a raised neck, beady yellow eyes, a forked tongue, his sack beside him and a rag of wares in front (boxes, pouches, jellies, a sword, a warp stone). It is a `Merchant` with five offers, a `face` for its portrait, and idle looks.
- **The chatty slimes:** `scenes/npcs/plop.tscn`, `thwap.tscn`, `sizzle.tscn`: a `Remark` each with a body from `scenes/player/bodies/` in its own slime colour (`plop_slime`, `thwap_slime`, `sizzle_slime`), a hat or a stick, a `Face` to film, a name and idle looks from `merchant_visual.gd`.
- **The Blacksmith:** `scenes/npcs/blacksmith.tscn`, a red torus slime (`blacksmith_slime`) without eyes and the Maul's model as his big hammer, leaning beside him; a `Merchant` that smiths (Melt, Temper; round 34) with a `Face` marker in front of him for the portrait, idle looks and his name. Hand-made, no generator writes it.
- **Items:** `scenes/items/*.tscn` are models of primitives; `warp_stone` is the Warp Stone, `letter` the empty root of the Blacksmith's letters (`LetterModel` cuts the letter), `paintbrush` the Artist's brush, `spyglass`, `cutlass` and `cannonball` (the beach's enemies'), `budget_phylactery` the Necromancer's jar, `bone_crusher` his greathammer (head with `skin.tres`, flames). Shots of the Necromancer: `flaming_skull` (also the Scroll of Skulls'), `necro_bolt`. Parts with `skin.tres` take an artifact's skin. Pets (`pill_bug`, `lantern_moth`, `shell_tortoise`, `flitter_bat`) are built as large as a new assassin and shrunk by tier. Cantrips share `charm.tscn` (`mote`, `salve` and `feather` inherit it); `arcane_focus`; `mote_bolt` is Mote's shot. Shots of the newer weapons: `throwing_knife`, `fire_staff_ball`, `frost_staff_ball`, `storm_staff_ball` and `arcane_orb` (the four staffs), `wand_bolt_<element>`; the thrown Handaxe flies as `handaxe`. Round 26's accessories and gloves have their own small models (`war_drum`, `evil_eye`, `hourglass`, `vampire_fang`, `leech_locket`, `eel_scale`, `pebble`, `honey_drop`, `thimble`, `dandelion`, `bone_spoon`, `cracked_heart`, `barbed_gloves`, `ember_gloves`, `venom_gloves`, `cursed_finger`) and round 27's (`rainbow_marble` with a swirl of every ooze colour, `undying_emblem`, `fizzy_cork`, `brimstone`, `plague_bell`, `bloodstone`); `budget_phylactery` is a small orb ringed with green flames. Round 27's hats: `wizard_hat`, `propeller_hat`, `hardhat`, `cowboy_hat`, `viking_helm`, `crown`, `chefs_hat`, `top_hat`, `beanie`, `tricorn`, `iron_helm`, `flower_crown`, `jesters_cap`. Round 33's armors: `chain_shirt`, `quilted_robe`, `greased_coat`, `plate_armor`, `stuffed_coat`, `travellers_coat`, `herbalists_apron`; `baggy_skin` is small now, an accessory.
- **Props:** `scenes/props/lamp_post.tscn` (a warm lamp with a flickering light, the estate's), `vault_chest.tscn` (an iron-bound chest of the character's own, a `VaultChest`), `vault_chest_shared.tscn` (the same bound in gold, for the shared chests). `scenes/props/graveyard/`: `tombstone` (a `Breakable` that lets loose a stray skull), `tomb`, `cross_grave`, `broken_grave`, `obelisk`, `angel_statue`, `mausoleum`, `well`, `coffin`, `bones`, `dead_bush`, `dead_tree`, `broken_fence`, `lantern_post` (green fire and a flickering light), `iron_gate`, `dug_grave` (a `DugGrave` to search), `urn` (a `DugGrave` that always gives an item), `sealed_coffin` (a `DugGrave` whose lid slides aside), `giant_grave` (a `Remark`: headstone and mound), `church` (the ruined chapel: broken walls, two pieces of roof, rubble steps inside up to the north roof, a bell tower whose glowing belfry holds an unhittable `PracticeTurret` casting its own flaming skulls, `tower_skull.tres`, while the green `Core` hung there, a `Breakable`, is whole), `spirit` (a drifting ghost). `scenes/props/beach/`: `palm`, `barrel` (a `Breakable` with the pots' loot), `powder_barrel` (a `Breakable` that blows up), `rowing_boat` (the wreck), `sign` (a `Remark`), `x_mark` (a `DugGrave` with an X that sinks), `lantern` (a warm light on a post), `hut`. `scenes/props/`: `tree`, `rock` (static), `crate`, `ball` (physics), `loot_chest` (a boss's loot, opened with E), `fireplace` (stone hearth and chimney of blockout boxes, logs, fire and a flickering light).
- `test_scene.tscn` (root): empty and unused.

```
Player (CharacterBody3D, layer 2, mask 1)     player.gd; origin at the feet; group "players"
├─ CollisionShape3D                           capsule, resized by CrouchCollider; same for all classes
├─ LocalInputSource                           devices and camera -> InputFrame
├─ InputBuffer, Casting (cast_controller.gd), Inventory, Hotbar (keys 1-5), Interactor, Trading
├─ Action (class_action_runner.gd), Effects (effect_runner.gd: relics, effect trinkets and sets), Block, Combat
├─ Movement (movement_machine.gd, holds the config)
├─ Stats (health, armor, gloop, regen, combat time, bonuses, team), Statuses, Attributes, Progression
├─ BlobVisual (top_level) / Lean / Squash / Facing / (body scene of the class)
├─ HandRight, HandLeft (top_level)            floating_hand.gd
├─ EquipmentVisual (top_level)                hat, accessories, held weapons, effect visuals, pets
├─ SwingTrail, ActionTrail, SlideEffects (top_level), BlobShadow (top_level, Decal)
├─ Sounds                                     player_sounds.gd
└─ HitSounds                                  hits on the player, dodges, going down
```

## Scripts
**`input/`**
- `input_actions.gd`: action names, button list (bit order), tokens, key directions.
- `input_frame.gd`: one tick of intent (move, aim, look, buttons), serialisable.
- `input_source.gd` (base), `local_input_source.gd` (devices, view and crosshair direction, blocking while a menu is open), `post_input_source.gd` (a standing test player).
- `input_record.gd`: a history entry, and the eight-way direction enum.

**`attributes/`**
- `attribute_values.gd`: one number per attribute.
- `attribute_config.gd`: what points and levels give.
- `attributes.gd`: own, oozes, gear, total; eats oozes up to the class maximum.
- `progression.gd`: level and experience.
- `xp_reward.gd`: experience for the last attacker, and for friends near.
- `records.gd`: damage dealt, monsters, bosses, kills by kind, drops by tier and consumables, distance; cleared with the character.

**`actions/`**: `class_action.gd` (base; may give bonuses while it is the class's; upgrades at levels 10 and 20, a damage factor), `class_action_runner.gd` (also runs the shield bash every class has), `double_jump_action.gd` (Caster: more jumps), `dash_action.gd` (Assassin: cheaper, then through enemies), `charged_jump_action.gd` (Tank's high jump: take-off and landing shockwaves), `stride_action.gd` (Ranger, always on: lower gravity, more damage in the air), `shield_bash_action.gd` (every class).

**`loot/`** (tables in `resources/loot/`; `caster_rares.tres` is the Skeleton Caster's Undying Emblem, `skeleton_rares.tres` the skeletons' Bone Spoon, `graveyard_finds.tres` what the graveyard's graves and pots may turn up besides: the Necromancer's rares and the spoon): `loot_table.gd`, `loot_entry.gd` (what can drop), `loot_dropper.gd` (drops when its sibling Stats dies, capped by tier, or into a chest), `loot_chest.gd` (a chest of loot that glows by its best item and spills it when opened).

**`casting/`**
- `cast_controller.gd`: casting mode, tokens, a spell on release; learns the special's moves and the hotbar's spells, uses up scrolls; filters the frame for everything else.
- `spell.gd`: base, with command, picture and description; `cast(player, source)` knows its item.
- `prime_attack_spell.gd` (replaces the next attack), `status_spell.gd` (a status for self, allies or enemies around; may last longer by tier), `build_spell.gd`, `mark_spell.gd` (sets off all marks: Call), `paint_spell.gd` (paints a familiar by tier), `zap_spell.gd` (a spark that zaps the nearest enemies, more with Viscosity: the Scroll of Sparks).

**`classes/`**: `character_class.gd` (id, body, hat and accessory points with room and scale, starting items, the specials a new character chooses from, attribute maximum, action), `starting_item.gd`, `class_registry.gd` (the four classes).

**`items/`**
- `item_data.gd`: category, allowed sizes, classes.
- `weapon_data.gd`: melee, ranged, shield, ammunition, pace.
- `special_data.gd`: its effect is its primary; `subclass` it makes of its class; `keeps_scrolls` (Arcane Focus).
- `weapon_primitive.gd`: what a kind of weapon does (its attacks, the off hand's grip, unarmed), shared by the weapons made from it.
- `consumable_data.gd`: one per cell, a size instead of a tier, its name and model; oozes add an attribute point; scrolls and cantrips carry a `spell` and keep their tier (cantrips are never used up); a warp stone has a `warp_to` map and no size; letters are `is_scrap` (never used, never into the hotbar on their own; the tiered one named by its tier).
- `stat_bonuses.gd`: everything that can be added to stats, names, texts, reserved.
- `item_quality.gd`: a tier, its value and line factors.
- `item_values.gd`: points per stat.
- `item_instance.gd`: one concrete item (id, tier, pattern, count); bonuses, name, colour, model.
- Sets: `item_set.gd`, `set_bonus.gd`, `set_appearance.gd`, `item_set_registry.gd`.
- `item_effect.gd`: base, also for set buffs.
- `effect_runner.gd`.
- `effects/`:
  - `kick_effect`, `loose_effect` (the Downhill Stone's `momentum_effect` went with it in round 30);
  - `gloop_body_effect` (the Lich set's pact: damage takes gloop before health);
  - `undying_effect` (the Undying Emblem: a deadly hit heals instead, then rests), `kill_status_effect` (a status on every kill: the Fizzy Cork), `mark_effect` (the Marked Deck's marks and streak), `crit_status_effect` (a status with every critical hit: the Barbed, Ember and Venom Gloves), `upgrade_status_effect` (a status the wearer gives becomes another: Brimstone, Plague Bell, Bloodstone);
  - `minion_effect` (helpers that follow and hit, also spirits);
  - `pet_effect` (one helper beside the wearer, its rate times attack speed, a special by Viscosity);
  - `pact_effect` (spectral weapons for empty hands);
  - `ammo_effect` (quiver and pouch);
  - `skull_effect` (a flaming skull from every enemy killed: the Bone Crusher);
  - body armors': `aura_effect` (a status for allies around, or oneself while crouching or fast), `ward_effect` (swallows a magic hit), `cap_effect` (no hit above a share of the health), `first_hit_effect`, `slippery_effect` (dodge per hit taken), `regrowth_effect` (heals when armor breaks).
- `letter_model.gd` (`LetterModel`): a letter (F to S, a tier's shape, Ω, Ψ) cut out of metal, pixel boxes from `PixelFont`'s rows in one `MultiMeshInstance3D`.
- `artifact_skin.gd` (`ArtifactSkin`, named before artifacts became relics), `skin_version.gd`: procedural relic patterns and rare versions; a pattern reads by its version's name and number.
- `gear_score.gd` (`GearScore`): an item's and a character's gear score (see DESIGN).

**`inventory/`**
- `inventory.gd`: applies commands completely or not at all. Stacks (dormant while stacks hold one), wears from the ground, `swap`s between two bags, `exchange`s with merchants, holds the vault's chests (own and shared), sums item and set bonuses, previews wearing.
- `inventory_grid.gd`: bag cells.
- `equipment.gd`: slots and their rules (nine consumable slots, one pet slot).
- `inventory_command.gd`: serialisable requests (MOVE_TO_CHEST stores in the vault); USE is carried out by the hotbar.
- `hotbar.gd`: uses the consumable slots, and Shift-clicked consumables in the bag, one second apart; on a scroll or cantrip it says to hold Shift.

**`combat/`**
- `combat_controller.gd`: attacks, repeating while held, gloop of magic weapons, hand choice, zoom, primed attack.
- `block_controller.gd`: block, break, cooldown.
- `hit.gd`: amount, type, source, attacker, team, an optional status; over time; chains to nearby enemies.
- `attack_data.gd`, `projectile_data.gd`: definitions.
- `projectile.gd`: swept flight (sphere plus a ray along its middle), hitscan, impact (also on walls), piercing, a trail, the line of hooks that stays while it pulls; leaves a `StuckShot` in walls and floors.
- `tracer.gd`: a short streak (pet hits).
- `explosion.gd`: visual.
- `damage_type.gd`: types, names, colours.
- `hit_query.gd`: what is in a sphere and in sight.
- `knockback.gd`: pushes players and physics objects.

**`interaction/`**
- `interactor.gd`: the nearest pickup, player or interactable. It takes (a consumable goes into a free hotbar slot), wears from the ground (Q), drops, pokes, and uses doors and merchants (it tells; others act).
- `interactable.gd`: base for E (group `interactables`, prompt, reach).
- `remark.gd`: something the character has a word to say about, or someone with a `face` who talks; its lines in turn (shown by the `RemarkBox`).
- `world_item.gd`: an item on the ground; with friends the host's, taken once.
- `drop_point.gd`: where dropped things land.

**`npcs/`**
- `merchant.gd`: swaps for items, never coins. Fixed offers to barter for, six pieces of gear combined into one (`combined` after it), and with `smiths` melting into letters and tempering for them; carries out `MerchantCommand`s through `Inventory.exchange`.
- `merchant_offer.gd`, `offer_part.gd`: an offer.
- `merchant_command.gd`: a serialisable request.
- `merchant_visual.gd`: idling (bob, tail, head turning to players, tongue; tail and tongue optional, so the Blacksmith uses it too).

**`net/`** (see NETWORK): `net_session.gd` (`NetSession`: a game with friends: opening, joining, letting in, messages), `player_link.gd` (tells the others about the own player), `player_motion.gd` (a player at one moment, packed and checked), `player_mirror.gd` (shows a player of another machine), `party.gd` (`Party`: who is ready at a portal, going to other maps together, the portal of a warp stone, home when nobody lives), `world_link.gd` (`WorldLink`: the host's world told to the guests, and what players do to what another machine decides about: hits, pushes, statuses, shots, states), `net_clock.gd` (`NetClock`: which moment of another machine is shown), `net_check.gd` (`NetCheck`: checks arguments, finds files by name), `lan_finder.gd` (games on the same network), `router_port.gd` (asks the router to open the port), `steam_link.gd` (`SteamLink`: friends over Steam, lobbies, invitations, the only script that speaks to GodotSteam), `talk.gd` (`Talk`: lines of chat, pings, the messages of trades between machines; who says too much is not heard).

**`trading/`**: `trading.gd` (asking, agreeing, queued commands, what friends' machines said), `trade_session.gd` (one trade shared by both sides), `remote_trade.gd` (`RemoteTrade`: one side of a trade with another machine, and its swap in two steps), `trade_command.gd`.

**`status/`**: `status_data.gd` (time, picture, bonuses, damage and healing over time, taunt, slow fall, invisible, sure critical hit, stun, effect), `statuses.gd` (next to `Stats`, runs them; `shelled` and `blurred` are the new pets' gifts), `zone_data.gd`, `ground_zone.gd` (a puddle that gives a status to enemies in it).

**`familiars/`**: `familiar.gd` (`Familiar extends Enemy`: fights beside its painter; the spider), `familiar_armadillo.gd` (rolls), `familiar_bear.gd` (swipes, roars).

**`builds/`**: `build.gd` (makes its parent a build: owner, tier, lifetime, team), `mending_post.gd` (gives allies around a status, and may heal them; the campfire and the banner only give their status).

**`enemies/`**: `enemy.gd` (the base and the plain skeleton: walks to whoever taunted it, else the nearest visible player who is not down, or any player in its awake room, finding its way and jumping; may dash; hits and may throw; staggers; goes back; can be thrown and slowed; may lie dormant and climbs out of the ground when woken and when it comes back after being knocked out; hooks for others), `skeleton_archer.gd` (keeps 6 to 10 m, draws standing, shoots arrows), `skeleton_bull.gd` (walk, paw, charge, rest; a charge throws, a wall stuns; its sounds), `necromancer.gd` (staff, burning bolt, homing skulls, the fireball from the sky, raises skeletons), `skeleton_musketeer.gd` (aims with a red line), `skeleton_cannoneer.gd` (with the ball's arc and a circle), `skeleton_bombardier.gd` (fuse, leap, blast that knows no friends), `undead_parrot.gd` (floats, five at a time), `skeleton_thief.gd` (steals from the bag and runs), `sky_fireball.gd` (`SkyFireball`: the red telegraph marks a spot, a green fireball lands there a second later).

**`saving/`**
- `character_save.gd`: one character as data (class, level, oozes, records, items with cells and slots, its own vault chests), written from a player and read back with every value checked; what does not fit is left out (no older formats are read). Its standing is its level, or its renown.
- `save_slots.gd`: `user://characters.json` with three slots, the shared vault chests and a graveyard of the last ten, written whole or not at all.

**`audio/`**
- `chip_sound.gd`: one sound as numbers (wave, gliding pitch, notes, vibrato, envelope, a low-pass that may ring and wobble, loop, rate, bits). It renders itself into an 8-bit stream once, and plays following a node, at a point or flat.
- `player_sounds.gd`: a player's sounds from its signals. Slide loop, landings by speed, the charge hum and launch, rising air jumps, attacks heard when they start or strike.
- `hit_sounds.gd`: hits, critical hits, dodges, broken armor and going down of its sibling `Stats`, plus an `Impact` where a hit lands.
- `ambience.gd`: a loop without a place (the wind).

**`settings/`**: `game_settings.gd` (static keys, mouse, volumes, window, frame limit, PS1 look, the name friends see; loads, saves `user://settings.cfg`, applies, the mouse pointer too).

**`components/`**: `input_buffer.gd`, `stats.gd`, `damage_numbers.gd` (for its sibling Stats), `stat_zone.gd` (damage pad, gloop pool, healing fountain, a status kept on all inside), `kill_plane.gd` (perishes, or with `catch_at` puts a faller back: the estate), `ally.gd` (`Ally`: tags its parent as an ally for the HUD and auras).

**`player/`**
- `player.gd`: simulation root. `simulate(frame, delta)`; queues for commands, trades, class and saved character; respawn, going down, revive, perishing, `refresh_stats()`, username.
- `movement/`:
  - `movement_config.gd` (tuning);
  - `movement_machine.gd` (runs the states);
  - `movement_motor.gd` (physics, sensors, jumps, dash, vault, steps, impulses);
  - `ledge_sensor.gd`, `ledge.gd`, `wall_sensor.gd`, `crouch_collider.gd`, `movement_state.gd`;
  - `states/`: `ground_state` (idle, walk, crouch), `airborne_state`, `slide_state`, `wall_slide_state`, `dash_state`, `vault_state`.
- `visuals/`:
  - `blob_visual.gd`: body, material, size, squash, stretch, lean, facing, glow, emotes.
  - `emote.gd` (`Emote`): wave, hop, sad, dance: what each adds to the pose and the hands at a moment.
  - `blob_shadow.gd`: lighter with height.
  - `slide_effects.gd`: dust.
  - `set_trail.gd`: a complete set's trail (no set of the game has one now; the tests' set does).
  - `throw_arc.gd`: arc and ring of an aimed primed throw, for the thrower.
  - `swing_trail.gd`: streak and motes of a swing.
  - `channel_motes.gd`: motes over a held cone attack.
  - `action_trail.gd`: air sheet of a dash, ring and streak of a double jump, dust ring of a charged jump.
  - `pet_visual.gd`: model sized by tier, going for its target.
  - `aura_visual.gd`: the ring of an armor's aura.
  - `floating_hand.gd`: a spring body without collision; waves and dances with an emote.
  - `hand_motion.gd`, `hand_pose.gd`.
  - `equipment_visual.gd`: worn items, drifting accessories, set looks, effect visuals, sparks from tier A.
  - `effect_visual.gd`: base.

**`camera/`**: `follow_camera.gd` (orbit, zoom, wall collision, mouse capture, crosshair direction; glides in from another camera's view), `sound_listener.gd` (hears from the followed character, turned like the camera).

**`visuals/`**
- `pose_clock.gd`: stop-motion, 12 poses a second for everything animated, on the same frames.
- `ps1_style.gd`: the PS1 look's settings, and the pixel outlines (a screen-covering quad with `outline.tres`, faded with the map's fog; off also turns off the slimes' outline).
- `streak.gd`: a fading ribbon through pairs of points with motes, at the world origin, or through middles that face the camera.
- `impact.gd`: motes in the damage colour and a knock where a hit lands.
- `muzzle_flash.gd`: a gun's flash in front of its muzzle.
- `visual_layers.gd`: render layers.
- `damage_number.gd`: floats through the world, drawn on the screen (CanvasLayer 0) in the pixel font, one size at every distance.
- `shadow_decal.gd`: a round shadow painted onto the level, or white for puddles.
- `stuck_shot.gd`: an arrow, bolt or knife left stuck in a wall or the floor, or a bullet hole (a decal), for a while.
- `bone_pile.gd`: a body's meshes falling into a heap and sinking.
- `skeleton_animator.gd`, `bull_animator.gd`: walking, attacks, casts, stuns and the bone pile from the enemy's state.
- `soul_flames.gd`: green flames rising from an undead body, out while it is down; with another `flame` material, any fire (hearth, campfire).
- `fire_light.gd`: a light that flickers like a fire.
- `lightning_arc.gd`: a flickering bolt between a chained hit's target and the next victim.
- `status_effects.gd`: on a body, its statuses shown: embers, green skulls, white swirls, stars around the head.
- `loot_light.gd`: a light column over items, taller for better tiers.
- `loot_glow.gd`: tier-coloured light on the ground.
- `pulse.gd`: a ring showing the reach of horn, seal and post.
- `aim_line.gd` (`AimLine`): the red line before a shot, brighter and thicker towards it.
- `parrot_animator.gd`, `familiar_animator.gd`: wings and pecks; legs, the armadillo's ball, the bear's roar.
- `telegraph.gd` (`Telegraph`): the one warning before an attack that lands on a spot, a red ring filling up for a second.
- `spirit.gd`: a ghost drifting in a figure of eight, bobbing.
- `hover.gd`: turns slowly and bobs (the estate's crystal).

**`ui/`**
- **Map:** `explored_map.gd` (felt out with rays; one per level and per floor), `map_view.gd` (one picture with markers, the floor over the level), `map_display.gd` (five modes on M: minimap, large, see-through left and right, none; + and - zoom, which floor).
- **Drawing:** `pixel_font.gd`, `stat_icon.gd`, `command_arrows.gd` (commands and key caps), `tier_mark.gd`, `item_frame.gd` (frames and names), `item_tile.gd` (items in cells and slots), `item_icons.gd` (renders items).
- **Items:**
  - `item_card.gd`: what a card says, and whether a bag item is an upgrade.
  - `item_card_view.gd`: draws it, a weapon's damage large with what each attribute adds, description last.
  - `spell_details.gd` (`SpellDetails`): the long form of the abilities of specials, scrolls and cantrips, for cards while Shift is held.
  - `item_cards.gd`: the hovered item's card left of the inventory, and with Shift those of what it replaces, left of it.
  - `inventory_screen.gd`: open, close, slide, the merchant panel or a vault chest beside it.
  - `inventory_panel.gd`: one panel at the right edge, with two bookmarks (Gear, Character), on the bag's columns: equipment around the character view, attributes, bag and the hotbar under it. Drag and drop, clicks, Q to drop, upgrade arrows, lit slots for the hovered or dragged item.
  - `character_view.gd`: a `SubViewport` whose camera films only the own character, from the front, while the inventory is open.
  - `merchant_panel.gd`: one of a merchant's trades: Barter (swaps), Combine (the box for six, and the wheel that spins to what came), Melt (a box of six) or Temper (one item, its next tier, the letters it costs).
  - `vault_panel.gd` (`VaultPanel`): a chest of the vault left of the inventory: tabs for the four own and the four shared chests (gold), its cells; input comes from `inventory_panel.gd`.
  - `merchant_dialogue.gd`: talking to a merchant: its live portrait (a `SubViewport` filming its face), greeting, Barter and Combine.
  - `mouse_cursor.gd`: the mouse pointer, a larger classic arrow with a shadow, drawn in code.
  - `attribute_grid.gd`: the six attributes as small numbers (totals, colours, oozes eaten; names in the tooltip).
  - `records_page.gd` (records, and kills and drops for the escape menu), `stats_page.gd` (four subtabs), `character_page.gd` (the inventory's Character page: class action, milestones, oozes, then the stats), `character_sheet.gd` (rows and tooltips), `stat_tooltip.gd`, `trade_panel.gd`.
- **In the world:**
  - `world_panel.gd`: a sharp picture in the world, or drawn on the screen at its place.
  - `world_panel_content.gd`: base.
  - `item_prompt.gd`, `player_prompt.gd`, `talk_prompt.gd` (E at a door or merchant).
  - `nameplate.gd`: other players, with statuses.
  - `enemy_bar.gd`: health and statuses above enemies.
  - `status_pips.gd`.
  - `world_prompts.gd`: owns them. Prompts are on the screen; nameplates and bars are in the world.
  - `ping_marks.gd` (`PingMarks`): the middle mouse shows friends what is under the crosshair; every ping as a `ping_mark.gd` (`PingMark`) plate with a name, on the screen.
- **HUD:**
  - `hud.gd`.
  - `vitals_bar.gd`, `vitals_shape.gd`: health with armor, and gloop, as round blobs.
  - `bar_value.gd`.
  - `level_bar.gd`: experience line over the slots, level, renown.
  - `buff_list.gd`.
  - `slot_bar.gd`: consumables and specials at the bottom; places the blobs.
  - `cast_display.gd`: the casting panel.
  - `crosshair.gd`, `block_indicator.gd`, `notice_label.gd` (draws `{action}` as a key cap).
  - `downed_display.gd`: time left while down, revive bar.
  - `ready_line.gd` (`ReadyLine`): with friends, how many are ready to go through a portal, at the top middle.
  - `chat_box.gd` (`ChatBox`, CanvasLayer 7): with friends, the chat at the lower left; Enter opens the line, its keys are its own.
  - `emote_wheel.gd` (`EmoteWheel`): hold V, the mouse chooses one of four emotes.
  - `remark_box.gd`: what the own character says about a `Remark`, or what a speaker says, with that face filmed live; takes no input.
  - `boss_bar.gd`: a standing boss's name and health at the top middle.
  - `ally_list.gd`: other players and own summons at the top left: name, level or tier, health, gloop; moves the buffs down.
  - `boss_intro.gd` (CanvasLayer 4): films a boss's entrance with a camera of its own, black bars and the name.
- **Characters:**
  - `class_select.gd` (a new character's class and special, F5), `class_cards.gd` (two pages: classes, then the class's specials).
  - `class_preview.gd`: the full look of a character (size, set body, hat, accessories, gloves, weapons); also for slots and statues.
  - `character_slots.gd`: choosing, making and deleting characters; keeps the one played saved; opens when one is gone; pedestals; arriving through a door.
  - `slot_cards.gd`: class, level and gear score; small and without pictures in the estate.
- **Menus:**
  - `menu_view.gd`: a drawn list of buttons, sliders, toggles, choices, keys and lines to type into, with scrolling.
  - `settings_panel.gd`: controls, audio, graphics.
  - `start_menu.gd`: CanvasLayer 8. Play leads to the slots; Join to friends' games (found on the network or on Steam, or by address); also the graveyard. Behind it the title world in a `SubViewport` of its own, the logo above the buttons, a panel behind them.
  - `title_world.gd` (`TitleWorld`): the title's world; turns the camera's pivot. `title_slider.gd` (`TitleSlider`): one surfing slime, its way worked out from the ramps. `title_logo.gd` (`TitleLogo`): "GLABLY" in bubbly pixel letters in the icon's colours, bobbing.
  - `escape_menu.gd`: CanvasLayer 7. Also opens and closes the game to friends, on the network or on Steam, and invites Steam friends.
  - `statistics_panel.gd`: the escape menu's Records: records left, kills and drops right.
  - `game_over_screen.gd`: CanvasLayer 7, a moment after the end: the character's records and main menu or quit at the edges, the place it died in the middle; with friends, watching them one after the other.
  - `keywords.gd` (`Keywords`): status words drawn in colour in item descriptions and effects.
  - `area_transition.gd`: CanvasLayer 20 under the tree's root, so it outlasts a map: the dark between maps, the next map loaded in the background, and its `GameShell.area_name` in large letters as the dark fades; with friends the dark waits for all.

**`debug/`**: `debug_controls.gd` (F1 to F3, F6 to F9), `debug_overlay.gd` (F4), `creative_menu.gd` (F9: any item at any tier into the bag, or worn at once; any enemy ahead).

**`maps/`**
- `map_floor.gd`: a storey box the map looks into.
- `blockout_box.gd`, `blockout_ramp.gd`: `@tool` pieces with collider; a box's `lies_on` says how many surfaces it lies on (floors 1).
- `blockout_patch.gd`: a floor colour area, `lies_on` 1 by default.
- `dead_forest.gd`: `@tool`, crooked trees, stumps, logs and stones from a seed around a square clearing, as MultiMeshes with colliders.
- `blockout_mesh.gd` (also `add_triangle`).
- `sand_island.gd` (`SandIsland`): `@tool`, an island of sand from an outline, its top cut into cells and its sides sloping into the sea, with a collider of the same faces.
- `water.gd` (`Water`): the sea round the islands: washes players ashore, drowns enemies, sends familiars away, brings items ashore.
- `training_dummy.gd`: wobbles; its `Stats` are `undying`.
- `practice_turret.gd`: also the sentry.
- `breakable.gd`: pots and tombstones break, drop loot (and maybe come back), let loose a stray shot, or blow up (powder barrels).
- `physics_prop.gd`.
- `auto_trader.gd`: the second player's trades.
- `game_shell.gd`: places the player, sizes the map, hands pedestals to the slots, starts travels.
- `travel.gd`: map to map with the same character, through an `AreaTransition`.
- `teleport_door.gd`.
- `awakening.gd`: wakes a room's dormant enemies, one after another, when its room tells it to.
- `dug_grave.gd`: an open grave searched once with E: an item (its `rares` rolled first) or an enemy climbing out; an optional `lid` slides aside (sealed coffins).
- `dungeon_layout.gd` (a run of 8 to 10 rooms drawn door to door, a main way and a dead-end branch, passages turned their way and drawn from a list, paths in from the doors, the forest and ground around it, enemies rolled on the first tick; without a boss's room, a portal home once the last room is cleared), `dungeon_room.gd` (a room's kind, cells, doors and the sides allowed; wakes at the halfway mark or near any other door, or by its `trigger` chest only; burns its flame walls until cleared; its `pits`; its enemies' `paths`), `room_paths.gd` (`RoomPaths`: a grid of ground heights felt out a few cells a tick, nothing under the sea, and paths over it, with or without jumps), `flame_wall.gd` (green fire across a doorway on the bounds layer, lit and put out by its room; players outside walk in through it, those inside are held), `dungeon_scaling.gd` (health, damage and enemy weights by players), `enemy_spawn.gd` (where an enemy is rolled), `../enemies/lane_ghost.gd` (a ghost that chases along its lane, cannot be hurt), `grave_fence.gd` (`@tool` iron fence with a 40 m invisible wall, around a room's cells with gaps at its doors, or along a passage; drawn on the map).
- `boss_encounter.gd`: a boss behind doors: wisps from fallen enemies, its entrance once a player is in the room (rattling, a shockwave, the walk out), the portal home when it falls.
- `wisp.gd`: a soul flying from a fallen enemy to the boss's door.
- `pedestal.gd`: an `Interactable` showing a slot's character as a turning statue, lit while chosen.
- `vault_chest.gd` (`VaultChest`): an `Interactable` that opens one of the vault's chests beside the inventory.
- `crystal_switch.gd` (`CrystalSwitch`): the estate's crystal; E opens the game to friends (Steam first) or closes it, its light brighter while open.

## Resources and shaders
- **Resources:**
  - `icon.svg` (root): the game's icon, a 16 x 16 pixel blue slime with a white shine, as rects (no texture).
  - `boot_splash.png` (root, round 34): Nye Studios' logo (1000 x 1000, a white framed bird on #6B753C), the boot splash and the game's only picture file.
  - `default_bus_layout.tres` (root): buses Master, Music, Effects. Every sound plays on Effects; there is no music.
  - `resources/sounds/*.tres`, 47 `ChipSound`s:
    - Moving (slimy): jump, land, land_heavy, dash, slide (soft brushing loop), poke, charge (loop), charged_jump.
    - Attacking: swing, heavy_swing (airy), slam, shot, gun, blunderbuss, magic, stream (a tome's loop), block, explosion; the bull: bull_growl, bull_bellow; the beach: fuse_hiss, cannon, squawk, thief_laugh.
    - Pets: pet_jingle.
    - Being hit: hit, impact, critical, hurt, dodge, break, death, smash.
    - Casting: token, spell, fizzle.
    - Items and levels: pick_up, equip, drop, gulp, level_up.
    - Interface: menu_move, menu_click, bag, confirm, deny.
    - Ambience: wind (a loop at 4000 Hz).
  - `item_values.tres` (points per stat), `movement_config_default.tres`, `attribute_config.tres`, `actions/*.tres`. Values equal to script defaults are not written.
  - `statuses/*.tres` (buffs, debuffs including bleeding, burning, stunned, silenced and weakened, their upgrades hellfire, infected and bloodletting, emblem_spent (the Undying Emblem resting), poison puddle; body armors': linked, covered, herbs, hunkered, windborne, slippery, regrowth, regrowth_spent, ward_spent), `spells/*.tres` (special moves), `offers/*.tres` (Gobshas, as `MerchantOffer`).
  - `materials/*.tres`:
    - Estate: `stone_wall`, `stone_floor`, `stone_dark`, `slate`, `carpet`, `grass`, `water`, `portal` (glowing).
    - Gobshas: `scales`, `belly`, `eye`, `pupil`, `tongue`, `sack`; the Blacksmith: `blacksmith_slime` (the slime shader in red).
    - Bodies: `slime`, `slime_faceted`.
    - `ghost`: the ghastly room's spirits (spectral); `haze`: its green curtains; `dirt`: graves and heaps; `bog`: the sunken bog's muck.
    - The beach's (`beach.py`): `sand`, `beach_grass`, `sea` (`sea.gdshader`), `shaft` (the moonlight shafts, the haze shader in pale).
    - `outline` (the outline pass, render priority -128), `outline_hull` (the slimes' next pass).
    - `window_glow` (lit windows, the toon shader's glow), `rune_glow` (rune stones, the crystal, the fountain's rising water).
    - Charms: `charm_mote`, `charm_salve`, `charm_feather`.
    - `storm`: the yellow of storm gems (Storm Staff, Wand and Tome), lightning bolts and stun stars.
    - `snow`: the Frost Staff's snowball and slowness swirls; `skull`: poison's green skulls.
    - `bone`, `soul_fire`: skeletons and their green flames; `necro_cloak`; `grave_grass`: the graveyard's ground; `portal_swirl`: portals.
    - `skin` is the relic skin placeholder and `gold` the golden body; `blob.tres` is unused.
    - `balloon_red`, `balloon_cream`: the big airship's envelope (the small one is in Gobshas's `scales` and `belly`).
- **Shaders:**
  - `ps1.gdshaderinc`: vertex snap, affine, procedural texels.
  - `ps1_night_sky`: the estate's night (stars, the logo moon from a 16 x 16 table, a red glow with a tower's silhouette, and below the horizon the night sea with swells and the moon's glints).
  - `toon` (all opaque world meshes; dithered band steps and rim; `depth_layer` draws a surface lying on others a step in front; `highlight` rims items on the ground; glow 0.5 and up is left without outlines), `slime` (bodies, hands), `metal` (opaque bodies), `spectral` (pact weapons, spirits, the tome's cone), `artifact_skin`.
  - `swing_trail`: a stippled streak, thinner as it fades.
  - `portal_swirl`: a portal's swirl, turned to the camera.
  - `world_panel`, `loot_light`, `explosion`, `dust`.
  - `haze`: a stippled curtain, thick below and drifting (the ghastly room's, and the beach's moonlight shafts).
  - `sea`: the beach's sea, opaque and unshaded, a swell shown at 12 poses a second, dithered crests, blinking glints.
  - `outline`: pixel outlines from depth and normals, one pass over the picture; `outline_hull`: a pixel's outline round see-through slimes, the next pass of their materials.
  - Stippled effects (`spectral`, `haze`, `swing_trail`, `portal_swirl`, `loot_light`, `explosion`, `world_panel`) draw in the see-through pass (`ALPHA = 1.0`), out of the depth the outlines read.
  - `map` (canvas), `ps1_screen` (dither and 15-bit colour), `ps1_sky`.

## Tools
- `export_presets.cfg` (root): the Windows 64-bit debug build for friends, with `glably.console.exe` beside it, without `tests/` and `tools/`, exported to `../build/Glably/` beside the repo and zipped as `../glably-build.zip` (command in STATUS).
- `godot.sh`: sourced by the others; finds Godot and the project, makes `.godot/tools/` for logs and pictures.
- `test.sh`: import, then every test under a timeout; prints failures and the summary.
- `net_test.sh`: several headless games on this machine that join each other (`tests/net_play.gd`), with late and lost messages.
- `warnings.sh`, `warnings.cfg`: Godot's default warnings (except `unused_signal`) as errors in a temporary `override.cfg`, and a parse check of each file.
- `shot.sh`, `shot.gd` (`ShotTool`, a `SceneTree`), `shot_plan.gd` (`ShotPlan`): screenshots. A plan extends `ShotPlan` and calls `play_map`, `show_scene`, `look_from`, `follow`, `place`, `set_class`, `wear`, `add`, `apply_status`, `show_inventory`, `wait`, `ticks` and `snap`. Maps load like the tests load them: scripted input, menus shut, characters saved to `user://shot_characters.json`.
- `generators/`: Python that writes scenes, the source of truth for what it writes (run with `python -I`, from anywhere):
  - `graveyard.py`: the graveyard's props (with the `sealed_coffin`), the rooms `graveyard`, `graveyard_long`, `graveyard_xl`, `ritual`, the passage, the map; then
  - `graveyard_rooms.py`: the props `dug_grave`, `giant_grave`, `spirit`, `church`, `urn`, the `lane_ghost`, and the rooms `graverobber`, `haunted_church`, `ghastly`, `giant_graveyard`, `urn_crypt`, `mass_grave`, `bog`, `gallows_hill`, `mausoleum_maze` (and `resources/materials/bog.tres`);
  - `estate.py`: Glably's Estate, its rooms, the catacombs, the chatty slimes, the vault chest, the airships and their cloth (`balloon_red`, `balloon_cream`);
  - `beach.py`: the Undying Beach: its materials, props, the rope bridge and sandbar, the four islands (an `Island` is a `Room` without a fence on a `SandIsland`) and the map;
  - `beach_enemies.py`: the Undying Beach's six enemies, the cutlass, the cannonball, their sounds; `familiars.py`: the spider, the armadillo, the bear, the Paintbrush, the paints (`paint_teal`, `paint_rust`, `paint_plum`); `title.py`: the title screen's world (`scenes/ui/title_world.tscn`);
  - libraries: `tscn.py` (the scene writer; it marks the instances a scene changes inside as editable), `room.py` (a dungeon room with its doors and lanes, `thing`, `pot` and `loot` for things to break or search; `fence=False` for islands), `items.py` (items on the value budget, models, loot entries; point values read from `item_values.gd`).
- `.claude/skills/glably/`: `SKILL.md` and `references/` (generators, workflow, Godot pitfalls, shaders, performance, game rules, networking), for Claude.

## Tests
- **The runner:** `tests/run_tests.tscn`/`.gd` holds the runner, helpers, movement, casting, dash and stats. It runs on the test map (`t.map`); shared nodes are under `Shell/`, and `player.get_parent()` is the shell.
- **The older suites** use `TestRunner.neutral_config()`: attributes give nothing (gear's neither), 100 health and gloop, normal size. Attribute, action, loot, tier, gear, armor and card tests use the real config where it matters.
- **Saving:** tests save to `user://test_characters.json`, never the real file.
- **Input:** `scripted_input_source.gd` gives scripted input.
- **By subject:**
  - `item_tests` (inventory, pickups, bonuses), `combat_tests` (attacks, zoom, projectiles, fireball, hands).
  - `damage_tests` (types, criticals, numbers), `interface_tests` (equipping, menu pages, stats screen, vitals, map, shadow).
  - `attribute_tests` (attributes, levels, dodge, resistances, teams, scaling), `action_tests` (class actions, slam).
  - `loot_tests` (quality, loot, level bar, stats page, cards, debug keys), `tier_tests` (tiers, looks, ground, map, comparison, F9).
  - `gear_tests` (sets, with `ItemTests.test_set()` as no set of the game can be completed; bodies, accessories, relics, skins, hats), `armor_tests` (armor, combat time, reserved stats, special attack costs).
  - `card_tests` (font, icons, keys, item cards and their place, Shift compare, upgrade arrows, tiles, world panels, screen prompts).
  - `social_tests` (second player, poking, trading), `vault_tests` (ledges).
  - `class_tests` (classes, block, turret, knockback, physics objects, regen).
  - `status_tests` (statuses, poison, invisibility, sure criticals, puddles, the plain skeleton).
  - `hotbar_tests` (no stacks, jellies, bottom bars, casting panel).
  - `special_tests` (every special, the caster's start and scrolls, builds, Ranger, slide jumps of every class), `third_special_tests` (chalice, deck, taunt, banner, chain, grapnel, slow fall).
  - `sound_tests`: what the chip renders, every sound, who plays them.
- **Friends:** `net_tests` (in the suite, without a network: motions, names, who may come in, a mirror fed late and with losses, gear, nonsense, typing, menus; stage 2: hits told and read back, names of files, who decides what, an enemy as a guest has it, copies of shots, what an enemy always has; stage 3: the party's ready count, its trips, who is not asked, home when nobody lives, the warp stone's portal, items taken once, chests, graves and portals as the host tells them, a class chosen after death); `net_play.gd` (one machine of a game for `net_test.sh`, a `SceneTree` with roles); `steam_tests` (in the suite, a double in Steam's place: starting, opening, joining, who may come in, friends' games, invitations, without Steam); `talk_tests` (in the suite, without a network: chat lines, their limits and the box, typing, pings on a spot, an item and an enemy, the wheel and emotes, watching a friend who leaves, trades between two machines: asking, swaps, changes, no room, cut off at every step, held items, nonsense, random trades).
- **By round:**
  - `round11` (floors, pistol, two-handed holds, stat tooltips), `round12` (oozes, records, down, revive, perish, Statistics, the inventory view, settings, menus).
  - `round13` (value by tier, percentages, jelly sizes, attributes in the menu), `round14` (projectile speeds, cones, hitscan, Blunderbuss, hook line, round-13 bug gaps).
  - `round15` (pace, one hand at a time, new class without oozes, saves, hostile saves, slot file and screen, leaving while down).
  - `round16` (soft caps, size, slot rules, physical and magic damage, primed zoom, throw arc against a real throw, puddle, enemy bars, sparks).
  - `round18` (listener, slide loop, landings, loops and filters, swing trails, damage sums, level, halved weapons, hotbar on pick up, oozes by size, pets, pots, creative menu).
  - `round19` (streak at the blade, pets on ledges and in the air, pet cards, gold attributes, action particles, pot pieces, using from the bag, one air dash, Gobshas and his dialogue, the estate: played last, with the test map out of the tree).
  - `round20` (zoom keys, full looks, renown on cards, charge hum, slam on strike, impacts, steps, wall jump prices, rising air jumps, facing streaks, giving up, game over, graveyard).
  - `round22_fixes` (pet ground, overshoot and heading; lean on the ground below; physical resistance; number colours), `round22_weapons` (primitives, factors, claws, status chance, chains, flurry, reach, thrown alt and cooldown, damage over time, stun, no air float, hand motions, card lines), `round22_spells` (scrolls in the hotbar, Arcane Focus, cantrips, the cast hint, keys 1 to 9), `round22_inventory` (one-panel layout, lit slots, Q drop, damage block, view framing), `round22_projectiles` (muzzle, straight shots, trails, gun flash and impacts, pierce, held cone attacks), `round22_arsenal` (the 22 newer weapons: primitives, damage per second of every weapon, bleeding, stuns, reach, lunges, throws, elements, the tome's stream and card).
  - `round23` (steps met at an angle, icons drawn at their size, axes held blade forward, the tome's cone, damage numbers on the screen, shots that stay and bullet holes, the warp stone, drop arcs, prompts that leave the mouse alone, patches drawn in front).
  - `round24` (four classes, old ids unknown, the Tank, the trophies gone, upgrades at levels 10 and 20 of all four actions, resting regeneration, Blunderbuss scatter, the mouse pointer, subclasses).
  - `round26` (stage A: tombstones and their skulls, the bull through them, the caster and posted enemies, weights and party scaling, a run of rooms with its forest, spawns, respawns and the ritual's boss; stage B: room kinds, dug graves, the church's roof casters, chest, belfry skulls and climb inside, the ghastly room's pots and silence, the giant graves' remarks and the remark box; stage 2: the Cursed Finger and the Lich's pact, the War Drum, Cracked Heart, Evil Eye, Hourglass, Vampire Fang, Bone Spoon, the attribute charms, the Dandelion, the gloves and their drops; stage 1: the rankless warp stone in stacks, a lost drawback shown as a gain, the spark that zaps the nearest enemies, accessories worn once each, portals without a collider, enemies rising, the sleeping graveyard).
  - `round28` (the redone estate: room slots, the only portal, the Blacksmith in the catacombs without eyes, no turret and no labels, the fountain's motes and no ring, the hidden slopes and the gutter, the chimney, both rune stone routes, floor where players stand, healing, the catch, the chatty slimes).
  - `round29` (stage A: no wall jumps off invisible walls, the dark transition and area names, harder skulls and further casters, tombstones broken by risers, the Bone Spoon and the graveyard's finds, the ghastly haze; stage B: doors on any side and the L, runs of eight with a dead end drawn for many seeds, fence gaps, clear lanes, tombstones at spawns, the halfway mark, flame walls and the ritual's; between B and C: trades that fit once paid, gear-only Combine, auto-targeting that leaves pots alone, the Cursed Finger at C, the large map, the well's roof, paused rooms, frozen sleepers and the forest in tiles; stylisation: the outline pass and its switch, slime outlines, the ground items' rim, 12 poses a second for every class and for enemies; stage C: the urn crypt, lane ghosts, urns, the crypt opening without its ghosts, the mass grave's terrace and ramps, runs of 8 to 10; stage D: the bog's poison and its dry ground in reach, a walk up gallows hill's ramps, the maze filling its room with every door through to the middle, its roofs within a vault, twelve kinds).
  - `round30` (no attacks while wall sliding, wands and the flask, the Downhill Stone gone, lifesteal under Vitals, "apply" and keywords, lowest tiers, relics and legendary items, the skin's rim, damage bonuses on weapon cards, loot in every room, sealed coffins, the ghastly room's chest, rooms waking near exits, flame walls that let players in, the pit's fills, the sharp title, the Skeleton Brute, the sky fireball, stagger, the gear score, the two new pets).
  - `round31` (one shadow map, no shadows from ghosts and motes, hammers and axes striking with -Y, the one Engineer's Manual, slow knives, gloves by critical hits, texts with facts only, the long form of every ability and its height, moving frames in the hotbar, pets in combat, gifts, wings, weight and tilt, the one-second warnings, the bull without a mark on the ground, stagger by share of health, the dash, paths round walls and over stones, knowing players in an awake room, the sunken pit and its ramps, no bull in the bog, the portal's side walls, the turning map and Escape, gates and fences, a character gone for good where it died, the camera's glide, the pedestals' cards and statues).
  - `round32` (no poison at the bog's start, the dais, the map's modes, the dead off the map, close melee, criticals, scores and arrows, six combined and their odds, ability range and Viscosity, a farther throw against its arc, marks, familiars and enemies that go for them, the beach's six enemies, F9's enemies).
  - `round33` (flame walls at every door of two rooms over the whole width, relic scores, the Necromancer's entrance and its camera, three familiars, the ally list, every body armor's effect, auras, status resistance).
  - `round34` (every scene packed again as the export does keeps what it sets, the boss's health and spells with friends, the belfry's core), `round34_stage3_tests` (the title's world runs only while seen, the slimes' ways, the logo's colours, the splash), `round34_stage2_tests` (letters, melting and tempering, their commands, the wheel, down times, reviving draws enemies, enemies' pace with friends, the halved special drops), `round34_stage4_tests` (the vault's commands and moves, all or nothing, own chests in the character's save and shared ones in the file, the panel, the chests and gate in the catacombs, the crystal), `round34_stage5_tests` (the sand island, the sea washing players ashore, drowning enemies and bringing items ashore, the cove's ways, the beach's runs and their portal home, powder barrels, the Gate Hall's arch).
  - `round27` (stage A: three stats on every trinket, the Rainbow Marble, written-out cards, the Undying Emblem, the Fizzy Cork, Hellfire, Infection and Bloodletting, the casters' rare drop, the phylactery's flames, the open coffin).
  - `round25` (one hard landing for thud and shockwave, no vault while crouching, the longer dash and the dash through what it touches, dummies that never go down; the staffs' shots, flashes and explosions, the burning Fire Staff, lightning arcs, Arcane scaling, the tome's view and cost per second, the view in frames, refusals, status effects, wands along the view; skeletons, archers, the bull and its walls, the graveyard and its door; chasing and anger, numbers and loot caps, bones, halved armor, portals, healing received and lifesteal, the phylactery and skull scroll, homing, the Necromancer and his rising, boss items and the chest; kills and drops in Records and saves, the Character page; dual wielding, skulls and invisibility, going home, the orb; ranged falloff, the dead forest; boss pushes, skeletons staying down, the Necromancer's drops, experience, the burning fireball, the Bone Crusher's drawback and skulls, greathammers edge first, the fence, the loot seed; the Blacksmith and the fireplace, names left out of portraits, the low charge hum).
