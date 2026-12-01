# Project structure
Game data (classes, items, maps) is in `docs/DESIGN.md`.

## Folders
```
docs/                    documentation (ignored by Godot)
resources/
  attacks/ projectiles/ spells/   combat definitions
  weapons/               weapon primitives (the attacks of a kind of weapon)
  actions/ classes/      class actions; caster, assassin, tank, ranger
  statuses/              buffs, debuffs, zones on the ground
  items/ qualities/ loot/   item definitions, the 14 tiers, loot tables
  offers/                Gobshas's swaps
  sets/ skins/           item sets, artifact patterns
  sounds/                chip sounds (numbers, no files)
  materials/             palette, slime, gold
  dungeons/              how a dungeon grows with its players
scenes/
  camera/ maps/ props/ ui/   maps/graveyard/ holds the graveyard's rooms and passage; props/graveyard/ its props
  builds/                sentry, campfire, banner
  enemies/               skeletons: sword, bow, bull, and their models
  npcs/                  Gobshas, the Blacksmith
  items/                 item and projectile models
  player/                player.tscn, bodies/ (one per class), effects/ (effects, pets)
scripts/
  camera/ debug/ visuals/ ui/
  actions/ attributes/ builds/ casting/ classes/ combat/ enemies/ input/ interaction/ npcs/
  components/            reusable nodes (stats, input buffer, zones)
  inventory/ items/ loot/   items/effects/ holds what artifacts do
  maps/                  level pieces, dummy, turret, props, shell, travel
  player/                player.gd, movement/ (states/), visuals/
  saving/ settings/ audio/ status/ trading/
shaders/
tests/
tools/                   helpers for work on the game, not part of it (tests, warnings, screenshots)
```

## Scenes
- **Maps:**
  - `scenes/maps/estate.tscn`: **main scene**, Glably's Estate (the lobby; see DESIGN), a rock moored in the night sky: the night environment (`ps1_night_sky`), the moon and ember lights, the rock (terraces, the slab over the catacombs, the underside, chains, the sea), the keep (walls of three heights, floors, mezzanine, roofs, battlements, windows, `MapHall`, `MapUpper`), the Spire with its stones, the Round Tower, the gutter, the room slots, the plaza (grand stair, fountain with its motes, portal and catch point, Plop), the courtyard bowl (toppled tower, lookout, lone doorway, rune stones, dummies, Thwap, Pudding, pots), the graveyard shelf (Sizzle's campfire), the harbour (causeway, piers, the two ghost ships with the Wilderness door and Gobshas's wares, Gobshas aboard), the catching kill plane, the shell.
  - `estate/rooms/`: `great_hall` (pedestals, hearth, chandeliers), the slot rooms `gate_hall` (the graveyard portal), `quest_hall`, `stylist` (the Round Tower's balcony), `crystal_chamber` (the Spire's pavilion and crystal), `vault`, `forge_stair` (the stairwell's rails); `estate/dungeon.tscn` is the catacombs (the forge, the Blacksmith, the vault's barred wall, `MapCatacombs`).
  - `graveyard.tscn`: the Haunted Graveyard (see DESIGN): environment and green fog, the ground, the portal home in the first room's gap with an invisible wall behind it, the spawn, the `Dungeon` (`DungeonLayout`) that builds the run, the kill plane, the shell.
  - `graveyard/rooms/`: the rooms a run is made of, each a `DungeonRoom` with its `GraveFence`, props, `EnemySpawn`s and `Awakening`: `graveyard`, `graveyard_long`, `graveyard_xl` (the L of three cells), `graverobber` (dug graves), `haunted_church` (the church with posted roof casters and a roof chest), `ghastly` (spirits, a silencing `StatZone`, pots), `giant_graveyard` (two giant graves with remarks), `ritual` (the boss's room: crypt, boss doors, the ritual circle with five posted casters, the `BossEncounter`). `graveyard/passage.tscn` joins two rooms.
  - `test_map.tscn`: the testing grounds, where the tests run. Test areas, pots, dummies, physics objects, turret, second player, door to the estate, the shell. No items lie in it.
  - `game_shell.tscn`: what every map needs, instanced once per map as `Shell` (a `Node3D` at the origin). It holds the PS1 look, player, camera, prompts and world panels, HUD, map display, inventory, debug overlay and keys, class selection, escape and start menus, game over screen (CanvasLayer 7), character slots, creative menu and the remark box (CanvasLayer 4). The map gives it its spawn, arrival point, size and (estate) pedestals. What players spawn (projectiles, puddles, dropped items) goes under it.
  - `teleport_door.tscn` (a swirl without a collider, E; name and challenge above), `pedestal.tscn` (stone base, glowing ring, light; E switches character), `ps1_style.tscn` (PS1 look and dither, CanvasLayer -1).
  - `training_dummy.tscn` (layers 1 and 4), `practice_turret.tscn` (shoots enemies of its team within 12 m), `test_player.tscn` (a second player that stands and trades), `pot.tscn` (breakable, layers 1 and 4, loot, stays broken).
- **Enemies and builds:**
  - `scenes/enemies/`, all on layer 4 with green flames and status effects: `skeleton.tscn` (the plain `Enemy` with a sword: walks and hits), `skeleton_archer.tscn` (keeps its distance and shoots), `skeleton_caster.tscn` (the archer's script with a staff and homing flaming skulls, weight 3), `skeleton_bull.tscn` (paws, charges, stuns on walls; rolls the common table twice), `necromancer.tscn` (the Novice Necromancer, group `bosses`); `skeleton_model.tscn`, `skeleton_bull_model.tscn` and `necromancer_model.tscn` (larger, cloak and hood) are their bones, with pivots at the joints and `HandRight`, `HandLeft` for weapons.
  - `scenes/builds/`: `sentry`, `campfire` (the Survival Manual's: stones, logs, fire and a light; Warmed for allies around), `banner` (both run `mending_post.gd` without healing).
- **Player:**
  - `scenes/player/player.tscn` (tree below).
  - `bodies/`: `sphere` (assassin), `octahedron` (caster), `cube` (tank), `cone` (ranger), `torus` (unused since the Brute); each has one `MeshInstance3D` "Body".
  - `effects/`: `pet_pill_bug`, `pet_lantern_moth` (also the Whistle's called pets).
- **Camera and UI:**
  - `scenes/camera/follow_camera.tscn`: third-person camera with the `SoundListener`.
  - `scenes/ui/`: `hud` (bottom bars, casting panel, down display), `map_display` (CanvasLayer 2), `inventory_screen` (5; inventory with its `View`, trade, merchant, cards), `class_select` (6), `character_slots` (6), `creative_menu` (6, F9), `merchant_dialogue` (6, last in the shell so it takes Escape first), `debug_overlay`.
- **Gobshas:** `scenes/npcs/gobshas.tscn`, a purple snake of primitives without limbs: three coils, a raised neck, beady yellow eyes, a forked tongue, his sack beside him and a rag of wares in front (boxes, pouches, jellies, a sword, a warp stone). It is a `Merchant` with five offers, a `face` for its portrait, and idle looks.
- **The chatty slimes:** `scenes/npcs/plop.tscn`, `thwap.tscn`, `sizzle.tscn`: a `Remark` each with a body from `scenes/player/bodies/` in its own slime colour (`plop_slime`, `thwap_slime`, `sizzle_slime`), a hat or a stick, a `Face` to film, a name and idle looks from `merchant_visual.gd`.
- **The Blacksmith:** `scenes/npcs/blacksmith.tscn`, a red torus slime (`blacksmith_slime`) without eyes and the Maul's model as his big hammer, leaning beside him; a `StaticBody3D` with idle looks and his name, nothing more yet.
- **Items:** `scenes/items/*.tscn` are models of primitives; `warp_stone` is the Warp Stone, `whistle` the Whistle, `budget_phylactery` the Necromancer's jar, `bone_crusher` his greathammer (head with `skin.tres`, flames). Shots of the Necromancer: `flaming_skull` (also the Scroll of Skulls'), `necro_bolt`. Parts with `skin.tres` take an artifact's skin. Pets (`pill_bug`, `lantern_moth`) are built as large as a new assassin and shrunk by tier. Cantrips share `charm.tscn` (`mote`, `salve` and `feather` inherit it); `arcane_focus`; `mote_bolt` is Mote's shot. Shots of the newer weapons: `throwing_knife`, `fire_staff_ball`, `frost_staff_ball`, `storm_staff_ball` and `arcane_orb` (the four staffs), `wand_bolt_<element>`; the thrown Handaxe flies as `handaxe`. Round 26's accessories and gloves have their own small models (`war_drum`, `evil_eye`, `hourglass`, `vampire_fang`, `leech_locket`, `eel_scale`, `pebble`, `honey_drop`, `thimble`, `dandelion`, `bone_spoon`, `cracked_heart`, `barbed_gloves`, `ember_gloves`, `venom_gloves`, `cursed_finger`) and round 27's (`rainbow_marble` with a swirl of every ooze colour, `undying_emblem`, `fizzy_cork`, `brimstone`, `plague_bell`, `bloodstone`); `budget_phylactery` is a small orb ringed with green flames. Round 27's hats: `wizard_hat`, `propeller_hat`, `hardhat`, `cowboy_hat`, `viking_helm`, `crown`, `chefs_hat`, `top_hat`, `beanie`, `tricorn`, `iron_helm`, `flower_crown`, `jesters_cap`.
- **Props:** `scenes/props/lamp_post.tscn` (a warm lamp with a flickering light, the estate's), `vault_chest.tscn` (an iron-bound chest, only a model for now). `scenes/props/graveyard/`: `tombstone` (a `Breakable` that lets loose a stray skull), `tomb`, `cross_grave`, `broken_grave`, `obelisk`, `angel_statue`, `mausoleum`, `well`, `coffin`, `bones`, `dead_bush`, `dead_tree`, `broken_fence`, `lantern_post` (green fire and a flickering light), `iron_gate`, `dug_grave` (a `DugGrave` to search), `giant_grave` (a `Remark`: headstone and mound), `church` (the ruined chapel: broken walls, two pieces of roof, rubble steps inside up to the north roof, a bell tower whose glowing belfry holds an unhittable `PracticeTurret` casting its own flaming skulls, `tower_skull.tres`), `spirit` (a drifting ghost). `scenes/props/`: `tree`, `rock` (static), `crate`, `ball` (physics), `loot_chest` (a boss's loot, opened with E), `fireplace` (stone hearth and chimney of blockout boxes, logs, fire and a flickering light).
- `test_scene.tscn` (root): empty and unused.

```
Player (CharacterBody3D, layer 2, mask 1)     player.gd; origin at the feet; group "players"
├─ CollisionShape3D                           capsule, resized by CrouchCollider; same for all classes
├─ LocalInputSource                           devices and camera -> InputFrame
├─ InputBuffer, Casting (cast_controller.gd), Inventory, Hotbar (keys 1-5), Interactor, Trading
├─ Action (class_action_runner.gd), Effects (effect_runner.gd: artifacts and sets), Block, Combat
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
- `xp_reward.gd`: experience for the last attacker.
- `records.gd`: damage dealt, monsters, bosses, kills by kind, drops by tier and consumables, distance; cleared with the character.

**`actions/`**: `class_action.gd` (base; may give bonuses while it is the class's; upgrades at levels 10 and 20, a damage factor), `class_action_runner.gd` (also runs the shield bash every class has), `double_jump_action.gd` (Caster: more jumps), `dash_action.gd` (Assassin: cheaper, then through enemies), `charged_jump_action.gd` (Tank's high jump: take-off and landing shockwaves), `stride_action.gd` (Ranger, always on: lower gravity, more damage in the air), `shield_bash_action.gd` (every class).

**`loot/`** (tables in `resources/loot/`; `caster_rares.tres` is the Skeleton Caster's Undying Emblem, `skeleton_rares.tres` the skeletons' Bone Spoon, `graveyard_finds.tres` what the graveyard's graves and pots may turn up besides: the Necromancer's rares and the spoon): `loot_table.gd`, `loot_entry.gd` (what can drop), `loot_dropper.gd` (drops when its sibling Stats dies, capped by tier, or into a chest), `loot_chest.gd` (a chest of loot that glows by its best item and spills it when opened).

**`casting/`**
- `cast_controller.gd`: casting mode, tokens, a spell on release; learns the special's moves and the hotbar's spells, uses up scrolls; filters the frame for everything else.
- `spell.gd`: base, with command, picture and description; `cast(player, source)` knows its item.
- `prime_attack_spell.gd` (replaces the next attack), `status_spell.gd` (a status for self, allies or enemies around; may last longer by tier), `build_spell.gd`, `detonate_spell.gd` (hits enemies that carry a status and ends it: Call), `zap_spell.gd` (a spark that zaps the nearest enemies, more with Viscosity: the Scroll of Sparks).

**`classes/`**: `character_class.gd` (id, body, hat and accessory points with room and scale, starting items, the specials a new character chooses from, attribute maximum, action), `starting_item.gd`, `class_registry.gd` (the four classes).

**`items/`**
- `item_data.gd`: category, allowed sizes, classes.
- `weapon_data.gd`: melee, ranged, shield, ammunition, pace.
- `special_data.gd`: its effect is its primary; `subclass` it makes of its class; `keeps_scrolls` (Arcane Focus).
- `weapon_primitive.gd`: what a kind of weapon does (its attacks, the off hand's grip, unarmed), shared by the weapons made from it.
- `consumable_data.gd`: one per cell, a size instead of a tier, its name and model; oozes add an attribute point; scrolls and cantrips carry a `spell` and keep their tier (cantrips are never used up); a warp stone has a `warp_to` map and no size.
- `stat_bonuses.gd`: everything that can be added to stats, names, texts, reserved.
- `item_quality.gd`: a tier, its value and line factors.
- `item_values.gd`: points per stat.
- `item_instance.gd`: one concrete item (id, tier, pattern, count); bonuses, name, colour, model.
- Sets: `item_set.gd`, `set_bonus.gd`, `set_appearance.gd`, `item_set_registry.gd`.
- `item_effect.gd`: base, also for set buffs.
- `effect_runner.gd`.
- `effects/`:
  - `kick_effect`, `momentum_effect`, `loose_effect`;
  - `gloop_body_effect` (the Lich set's pact: damage takes gloop before health);
  - `undying_effect` (the Undying Emblem: a deadly hit heals instead, then rests), `kill_status_effect` (a status on every kill: the Fizzy Cork), `upgrade_status_effect` (a status the wearer gives becomes another: Brimstone, Plague Bell, Bloodstone);
  - `minion_effect` (helpers that follow and hit, also spirits);
  - `pet_effect` (one helper beside the wearer, its rate times attack speed, a special by Viscosity);
  - `pact_effect` (spectral weapons for empty hands);
  - `ammo_effect` (quiver and pouch);
  - `skull_effect` (a flaming skull from every enemy killed: the Bone Crusher).
- `artifact_skin.gd`, `skin_version.gd`: procedural artifact patterns and rare versions.

**`inventory/`**
- `inventory.gd`: applies commands completely or not at all. Stacks (dormant while stacks hold one), wears from the ground, `swap`s between two bags, `exchange`s with merchants, sums item and set bonuses, previews wearing.
- `inventory_grid.gd`: bag cells.
- `equipment.gd`: slots and their rules (nine consumable slots, one pet slot).
- `inventory_command.gd`: serialisable requests; USE is carried out by the hotbar.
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
- `world_item.gd`: an item on the ground.
- `drop_point.gd`: where dropped things land.

**`npcs/`**
- `merchant.gd`: swaps for items, never coins. Fixed offers to barter for, plus three of a tier combined into one of the next; carries out `MerchantCommand`s through `Inventory.exchange`.
- `merchant_offer.gd`, `offer_part.gd`: an offer.
- `merchant_command.gd`: a serialisable request.
- `merchant_visual.gd`: idling (bob, tail, head turning to players, tongue; tail and tongue optional, so the Blacksmith uses it too).

**`trading/`**: `trading.gd` (asking, agreeing, queued commands), `trade_session.gd` (one trade shared by both sides), `trade_command.gd`.

**`status/`**: `status_data.gd` (time, picture, bonuses, damage and healing over time, taunt, slow fall, invisible, sure critical hit, stun, effect), `statuses.gd` (next to `Stats`, runs them), `zone_data.gd`, `ground_zone.gd` (a puddle that gives a status to enemies in it).

**`builds/`**: `build.gd` (makes its parent a build: owner, tier, lifetime, team), `mending_post.gd` (gives allies around a status, and may heal them; the campfire and the banner only give their status).

**`enemies/`**: `enemy.gd` (the base and the plain skeleton: walks to whoever taunted it, else the nearest visible player who is not down; hits and may throw; goes back; can be thrown and slowed; may lie dormant and climbs out of the ground when woken and when it comes back after being knocked out; hooks for others), `skeleton_archer.gd` (keeps 6 to 10 m, draws standing, shoots arrows), `skeleton_bull.gd` (walk, paw, charge, rest; a charge throws, a wall stuns), `necromancer.gd` (staff, burning bolt, homing skulls, raises skeletons).

**`saving/`**
- `character_save.gd`: one character as data (class, level, oozes, records, items with cells and slots), written from a player and read back with every value checked; what does not fit is left out (no older formats are read). Its standing is its level, or its renown.
- `save_slots.gd`: `user://characters.json` with three slots and a graveyard of the last ten, written whole or not at all.

**`audio/`**
- `chip_sound.gd`: one sound as numbers (wave, gliding pitch, notes, vibrato, envelope, a low-pass that may ring and wobble, loop, rate, bits). It renders itself into an 8-bit stream once, and plays following a node, at a point or flat.
- `player_sounds.gd`: a player's sounds from its signals. Slide loop, landings by speed, the charge hum and launch, rising air jumps, attacks heard when they start or strike.
- `hit_sounds.gd`: hits, critical hits, dodges, broken armor and going down of its sibling `Stats`, plus an `Impact` where a hit lands.
- `ambience.gd`: a loop without a place (the wind).

**`settings/`**: `game_settings.gd` (static keys, mouse, volumes, window, frame limit, PS1 look; loads, saves `user://settings.cfg`, applies, the mouse pointer too).

**`components/`**: `input_buffer.gd`, `stats.gd`, `damage_numbers.gd` (for its sibling Stats), `stat_zone.gd` (damage pad, gloop pool, healing fountain, a status kept on all inside), `kill_plane.gd` (perishes, or with `catch_at` puts a faller back: the estate).

**`player/`**
- `player.gd`: simulation root. `simulate(frame, delta)`; queues for commands, trades, class and saved character; respawn, going down, revive, perishing, `refresh_stats()`, username.
- `movement/`:
  - `movement_config.gd` (tuning);
  - `movement_machine.gd` (runs the states);
  - `movement_motor.gd` (physics, sensors, jumps, dash, vault, steps, impulses);
  - `ledge_sensor.gd`, `ledge.gd`, `wall_sensor.gd`, `crouch_collider.gd`, `movement_state.gd`;
  - `states/`: `ground_state` (idle, walk, crouch), `airborne_state`, `slide_state`, `wall_slide_state`, `dash_state`, `vault_state`.
- `visuals/`:
  - `blob_visual.gd`: body, material, size, squash, stretch, lean, facing, glow.
  - `blob_shadow.gd`: lighter with height.
  - `slide_effects.gd`: dust.
  - `set_trail.gd`: a complete set's trail (no set of the game has one now; the tests' set does).
  - `throw_arc.gd`: arc and ring of an aimed primed throw, for the thrower.
  - `swing_trail.gd`: streak and motes of a swing.
  - `channel_motes.gd`: motes over a held cone attack.
  - `action_trail.gd`: air sheet of a dash, ring and streak of a double jump, dust ring of a charged jump.
  - `pet_visual.gd`: model sized by tier, going for its target.
  - `floating_hand.gd`: a spring body without collision.
  - `hand_motion.gd`, `hand_pose.gd`.
  - `equipment_visual.gd`: worn items, drifting accessories, set looks, effect visuals, sparks from tier A.
  - `effect_visual.gd`: base.

**`camera/`**: `follow_camera.gd` (orbit, zoom, wall collision, mouse capture, crosshair direction), `sound_listener.gd` (hears from the followed character, turned like the camera).

**`visuals/`**
- `ps1_style.gd`.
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
- `spirit.gd`: a ghost drifting in a figure of eight, bobbing.
- `hover.gd`: turns slowly and bobs (the estate's crystal).

**`ui/`**
- **Map:** `explored_map.gd` (felt out with rays; one per level and per floor), `map_view.gd` (one picture with markers, the floor over the level), `map_display.gd` (square minimap and the large map on M, + and - zoom, which floor).
- **Drawing:** `pixel_font.gd`, `stat_icon.gd`, `command_arrows.gd` (commands and key caps), `tier_mark.gd`, `item_frame.gd` (frames and names), `item_tile.gd` (items in cells and slots), `item_icons.gd` (renders items).
- **Items:**
  - `item_card.gd`: what a card says, and whether a bag item is an upgrade.
  - `item_card_view.gd`: draws it, a weapon's damage large with what each attribute adds, description last.
  - `item_cards.gd`: the hovered item's card left of the inventory, and with Shift those of what it replaces, left of it.
  - `inventory_screen.gd`: open, close, slide, the merchant panel beside it.
  - `inventory_panel.gd`: one panel at the right edge, with two bookmarks (Gear, Character), on the bag's columns: equipment around the character view, attributes, bag and the hotbar under it. Drag and drop, clicks, Q to drop, upgrade arrows, lit slots for the hovered or dragged item.
  - `character_view.gd`: a `SubViewport` whose camera films only the own character, from the front, while the inventory is open.
  - `merchant_panel.gd`: one of a merchant's trades: Barter (swaps) or Combine (the box for three of a tier).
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
  - `remark_box.gd`: what the own character says about a `Remark`, or what a speaker says, with that face filmed live; takes no input.
  - `boss_bar.gd`: a standing boss's name and health at the top middle.
- **Characters:**
  - `class_select.gd` (a new character's class and special, F5), `class_cards.gd` (two pages: classes, then the class's specials).
  - `class_preview.gd`: the full look of a character (size, set body, hat, accessories, gloves, weapons); also for slots and statues.
  - `character_slots.gd`: choosing, making and deleting characters; keeps the one played saved; opens when one is gone; pedestals; arriving through a door.
  - `slot_cards.gd`: shorter, without pictures, in the estate.
- **Menus:**
  - `menu_view.gd`: a drawn list of buttons, sliders, toggles, choices and keys, with scrolling.
  - `settings_panel.gd`: controls, audio, graphics.
  - `start_menu.gd`: CanvasLayer 8. Play leads to the slots; also the graveyard.
  - `escape_menu.gd`: CanvasLayer 7.
  - `statistics_panel.gd`: the escape menu's Records: records left, kills and drops right.
  - `game_over_screen.gd`: CanvasLayer 7, red tint, the character's records, main menu or quit.
  - `area_transition.gd`: CanvasLayer 20 under the tree's root, so it outlasts a map: the dark between maps, the next map loaded in the background, and its `GameShell.area_name` in large letters as the dark fades.

**`debug/`**: `debug_controls.gd` (F1 to F3, F6 to F9), `debug_overlay.gd` (F4), `creative_menu.gd` (F9: any item at any tier into the bag, or worn at once).

**`maps/`**
- `map_floor.gd`: a storey box the map looks into.
- `blockout_box.gd`, `blockout_ramp.gd`: `@tool` pieces with collider; a box's `lies_on` says how many surfaces it lies on (floors 1).
- `blockout_patch.gd`: a floor colour area, `lies_on` 1 by default.
- `dead_forest.gd`: `@tool`, crooked trees, stumps, logs and stones from a seed around a square clearing, as MultiMeshes with colliders.
- `blockout_mesh.gd`.
- `training_dummy.gd`: wobbles; its `Stats` are `undying`.
- `practice_turret.gd`: also the sentry.
- `breakable.gd`: pots and tombstones break, drop loot (and maybe come back), or let loose a stray shot.
- `physics_prop.gd`.
- `auto_trader.gd`: the second player's trades.
- `game_shell.gd`: places the player, sizes the map, hands pedestals to the slots, starts travels.
- `travel.gd`: map to map with the same character, through an `AreaTransition`.
- `teleport_door.gd`.
- `awakening.gd`: wakes a room's dormant enemies, one after another, when its room tells it to.
- `dug_grave.gd`: an open grave searched once with E: an item (its `rares` rolled first) or an enemy climbing out.
- `dungeon_layout.gd` (a run of 8 to 10 rooms drawn door to door, a main way and a dead-end branch, passages turned their way, paths in from the doors, the forest and ground around it, enemies rolled on the first tick), `dungeon_room.gd` (a room's kind, cells, doors and the sides allowed; wakes at the halfway mark, burns its flame walls until cleared), `flame_wall.gd` (green fire across a doorway on the bounds layer, lit and put out by its room), `dungeon_scaling.gd` (health, damage and enemy weights by players), `enemy_spawn.gd` (where an enemy is rolled), `grave_fence.gd` (`@tool` iron fence with a 40 m invisible wall, around a room's cells with gaps at its doors, or along a passage).
- `boss_encounter.gd`: a boss behind doors: wisps from fallen enemies, the doors bursting open, the portal home when it falls.
- `wisp.gd`: a soul flying from a fallen enemy to the boss's door.
- `pedestal.gd`: an `Interactable` showing a slot's character as a turning statue, lit while chosen.

## Resources and shaders
- **Resources:**
  - `icon.svg` (root): the game's icon, a 16 x 16 pixel blue slime with a white shine, as rects (no texture).
  - `default_bus_layout.tres` (root): buses Master, Music, Effects. Every sound plays on Effects; there is no music.
  - `resources/sounds/*.tres`, 39 `ChipSound`s:
    - Moving (slimy): jump, land, land_heavy, dash, slide (soft brushing loop), poke, charge (loop), charged_jump.
    - Attacking: swing, heavy_swing (airy), slam, shot, gun, magic, stream (a tome's loop), block, explosion.
    - Being hit: hit, impact, critical, hurt, dodge, break, death, smash.
    - Casting: token, spell, fizzle.
    - Items and levels: pick_up, equip, drop, gulp, level_up.
    - Interface: menu_move, menu_click, bag, confirm, deny.
    - Ambience: wind (a loop at 4000 Hz).
  - `item_values.tres` (points per stat), `movement_config_default.tres`, `attribute_config.tres`, `actions/*.tres`. Values equal to script defaults are not written.
  - `statuses/*.tres` (buffs, debuffs including bleeding, burning, stunned, silenced and weakened, their upgrades hellfire, infected and bloodletting, emblem_spent (the Undying Emblem resting), poison puddle), `spells/*.tres` (special moves), `offers/*.tres` (Gobshas, as `MerchantOffer`).
  - `materials/*.tres`:
    - Estate: `stone_wall`, `stone_floor`, `stone_dark`, `slate`, `carpet`, `grass`, `water`, `portal` (glowing).
    - Gobshas: `scales`, `belly`, `eye`, `pupil`, `tongue`, `sack`; the Blacksmith: `blacksmith_slime` (the slime shader in red).
    - Bodies: `slime`, `slime_faceted`.
    - `ghost`: the ghastly room's spirits (spectral); `haze`: its green curtains; `dirt`: graves and heaps.
    - `window_glow` (lit windows, the toon shader's glow), `rune_glow` (rune stones, the crystal, the fountain's rising water).
    - Charms: `charm_mote`, `charm_salve`, `charm_feather`.
    - `storm`: the yellow of storm gems (Storm Staff, Wand and Tome), lightning bolts and stun stars.
    - `snow`: the Frost Staff's snowball and slowness swirls; `skull`: poison's green skulls.
    - `bone`, `soul_fire`: skeletons and their green flames; `necro_cloak`; `grave_grass`: the graveyard's ground; `portal_swirl`: portals.
    - `skin` is the artifact skin placeholder and `gold` the golden body; `blob.tres` is unused.
- **Shaders:**
  - `ps1.gdshaderinc`: vertex snap, affine, procedural texels.
  - `ps1_night_sky`: the estate's night (stars, the logo moon from a 16 x 16 table, a red glow with a tower's silhouette).
  - `toon` (all opaque world meshes; `depth_layer` draws a surface lying on others a step in front), `slime` (bodies, hands), `metal` (opaque bodies), `spectral` (pact weapons, spirits, the tome's cone), `artifact_skin`.
  - `swing_trail`: a stippled streak, thinner as it fades.
  - `portal_swirl`: a portal's swirl, turned to the camera.
  - `world_panel`, `loot_light`, `explosion`, `dust`.
  - `haze`: a stippled curtain, thick below and drifting (the ghastly room's).
  - `map` (canvas), `ps1_screen` (dither and 15-bit colour), `ps1_sky`.

## Tools
- `godot.sh`: sourced by the others; finds Godot and the project, makes `.godot/tools/` for logs and pictures.
- `test.sh`: import, then every test under a timeout; prints failures and the summary.
- `warnings.sh`, `warnings.cfg`: Godot's default warnings (except `unused_signal`) as errors in a temporary `override.cfg`, and a parse check of each file.
- `shot.sh`, `shot.gd` (`ShotTool`, a `SceneTree`), `shot_plan.gd` (`ShotPlan`): screenshots. A plan extends `ShotPlan` and calls `play_map`, `show_scene`, `look_from`, `follow`, `place`, `set_class`, `wear`, `add`, `apply_status`, `show_inventory`, `wait`, `ticks` and `snap`. Maps load like the tests load them: scripted input, menus shut, characters saved to `user://shot_characters.json`.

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
  - `gear_tests` (sets, with `ItemTests.test_set()` as no set of the game can be completed; bodies, accessories, artifacts, skins, hats), `armor_tests` (armor, combat time, reserved stats, special attack costs).
  - `card_tests` (font, icons, keys, item cards and their place, Shift compare, upgrade arrows, tiles, world panels, screen prompts).
  - `social_tests` (second player, poking, trading), `vault_tests` (ledges).
  - `class_tests` (classes, block, turret, knockback, physics objects, regen).
  - `status_tests` (statuses, poison, invisibility, sure criticals, puddles, the plain skeleton).
  - `hotbar_tests` (no stacks, jellies, bottom bars, casting panel).
  - `special_tests` (every special, the caster's start and scrolls, builds, the Whistle, Ranger, slide jumps of every class), `third_special_tests` (chalice, deck, taunt, banner, chain, grapnel, slow fall).
  - `sound_tests`: what the chip renders, every sound, who plays them.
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
  - `round29` (stage A: no wall jumps off invisible walls, the dark transition and area names, harder skulls and further casters, tombstones broken by risers, the Bone Spoon and the graveyard's finds, the ghastly haze; stage B: doors on any side and the L, runs of eight with a dead end drawn for many seeds, fence gaps, clear lanes, tombstones at spawns, the halfway mark, flame walls and the ritual's; between B and C: trades that fit once paid, gear-only Combine, auto-targeting that leaves pots alone, the Cursed Finger at C, the large map, the well's roof, paused rooms, frozen sleepers and the forest in tiles).
  - `round27` (stage A: three stats on every trinket, the Rainbow Marble, written-out cards, the Undying Emblem, the Fizzy Cork, Hellfire, Infection and Bloodletting, the casters' rare drop, the phylactery's flames, the open coffin).
  - `round25` (one hard landing for thud and shockwave, no vault while crouching, the longer dash and the dash through what it touches, dummies that never go down; the staffs' shots, flashes and explosions, the burning Fire Staff, lightning arcs, Arcane scaling, the tome's view and cost per second, the view in frames, refusals, status effects, wands along the view; skeletons, archers, the bull and its walls, the graveyard and its door; chasing and anger, numbers and loot caps, bones, halved armor, portals, healing received and lifesteal, the phylactery and skull scroll, homing, the Necromancer and his rising, boss items and the chest; kills and drops in Records and saves, the Character page; dual wielding, skulls and invisibility, going home, the orb; ranged falloff, the dead forest; boss pushes, skeletons staying down, the Necromancer's drops, experience, the burning fireball, the Bone Crusher's drawback and skulls, greathammers edge first, the fence, the loot seed; the Blacksmith and the fireplace, names left out of portraits, the low charge hum).
