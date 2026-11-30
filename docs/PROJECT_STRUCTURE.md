# Project structure
Game data (classes, items, maps) is in `docs/DESIGN.md`.

## Folders
```
docs/                    documentation (ignored by Godot)
resources/
  attacks/ projectiles/ spells/   combat definitions
  weapons/               weapon primitives (the attacks of a kind of weapon)
  actions/ classes/      class actions; wizard, rogue, knight, brute, marksman
  statuses/              buffs, debuffs, zones on the ground
  items/ qualities/ loot/   item definitions, the 14 tiers, loot tables
  offers/                Gobšas's swaps
  sets/ skins/           item sets, artifact patterns
  sounds/                chip sounds (numbers, no files)
  materials/             palette, slime, gold
scenes/
  camera/ maps/ props/ ui/
  builds/                sentry, mending post, banner, trophy spirit models
  enemies/               strawman, big ooze
  npcs/                  Gobšas
  items/                 item and projectile models
  player/                player.tscn, bodies/ (one per class), trails/ (complete sets), effects/ (effects, spirits, pets)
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
```

## Scenes
- **Maps:**
  - `scenes/maps/estate.tscn`: **main scene**, Glably's Estate (the lobby; see DESIGN). Environment, light, wind, the hall with pedestals, the courtyard with Gobšas and Pudding, pots, crates, the door to the testing grounds, the shell.
  - `test_map.tscn`: the testing grounds, where the tests run. Test areas, pots, dummies, physics objects, turret, second player, door to the estate, the shell. No items lie in it.
  - `game_shell.tscn`: what every map needs, instanced once per map as `Shell` (a `Node3D` at the origin). It holds the PS1 look, player, camera, prompts and world panels, HUD, map display, inventory, debug overlay and keys, class selection, escape and start menus, game over screen (CanvasLayer 7), character slots and creative menu. The map gives it its spawn, arrival point, size and (estate) pedestals. What players spawn (projectiles, puddles, dropped items) goes under it.
  - `teleport_door.tscn` (E, sign above), `pedestal.tscn` (stone base, glowing ring, light; E switches character), `ps1_style.tscn` (PS1 look and dither, CanvasLayer -1).
  - `training_dummy.tscn` (layers 1 and 4), `practice_turret.tscn` (shoots enemies of its team within 12 m), `test_player.tscn` (a second player that stands and trades), `pot.tscn` (breakable, layers 1 and 4, loot, back after 20 s).
- **Enemies and builds:**
  - `scenes/enemies/strawman.tscn` (layer 4, walks and hits); `big_ooze.tscn` (strawman script, group `bosses`, drops oozes).
  - `scenes/builds/`: `sentry`, `mending_post`, `banner` (a mending post without healing), `strawman_model`, `turret_model` (trophy spirits).
- **Player:**
  - `scenes/player/player.tscn` (tree below).
  - `bodies/`: `sphere`, `octahedron`, `cube`, `torus`, `cone`; each has one `MeshInstance3D` "Body".
  - `trails/rain_trail`.
  - `effects/`: `rain_clouds`, `strawman_spirit`, `turret_spirit`, `pet_pill_bug`, `pet_lantern_moth`.
- **Camera and UI:**
  - `scenes/camera/follow_camera.tscn`: third-person camera with the `SoundListener`.
  - `scenes/ui/`: `hud` (bottom bars, casting panel, down display), `map_display` (CanvasLayer 2), `inventory_screen` (5; inventory with its `View`, trade, merchant, cards), `class_select` (6), `character_slots` (6), `creative_menu` (6, F9), `debug_overlay`.
- **Gobšas:** `scenes/npcs/gobsas.tscn`, a purple lizard of primitives with a big sack, beady yellow eyes and a forked tongue. It is a `Merchant` with four offers and idle looks.
- **Items:** `scenes/items/*.tscn` are models of primitives. Parts with `skin.tres` take an artifact's skin. Pets (`pill_bug`, `lantern_moth`) are built as large as a new rogue and shrunk by tier. Cantrips share `charm.tscn` (`mote`, `salve` and `feather` inherit it); `arcane_focus`; `mote_bolt` is Mote's shot.
- **Props:** `scenes/props/`: `tree`, `rock` (static), `crate`, `ball` (physics).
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
- `records.gd`: damage dealt, monsters, bosses, distance; cleared with the character.

**`actions/`**: `class_action.gd` (base; may give bonuses while it is the class's), `class_action_runner.gd`, `dash_action.gd`, `double_jump_action.gd`, `shield_bash_action.gd`, `charged_jump_action.gd`, `stride_action.gd` (Marksman, always on).

**`loot/`**: `loot_table.gd`, `loot_entry.gd` (what can drop), `loot_dropper.gd` (drops when its sibling Stats dies).

**`casting/`**
- `cast_controller.gd`: casting mode, tokens, a spell on release; learns the special's moves and the hotbar's spells, uses up scrolls; filters the frame for everything else.
- `spell.gd`: base, with command, picture and description; `cast(player, source)` knows its item.
- `prime_attack_spell.gd` (replaces the next attack), `status_spell.gd` (a status for self, allies or enemies around; may last longer by tier), `build_spell.gd`, `detonate_spell.gd` (hits enemies that carry a status and ends it: Call).

**`classes/`**: `character_class.gd` (id, body, hat and accessory points with room and scale, starting items, attribute maximum, action), `starting_item.gd`, `class_registry.gd`.

**`items/`**
- `item_data.gd`: category, allowed sizes, classes.
- `weapon_data.gd`: melee, ranged, shield, ammunition, pace.
- `special_data.gd`: its effect is its primary; `keeps_scrolls` (Arcane Focus).
- `weapon_primitive.gd`: what a kind of weapon does (its attacks, the off hand's grip, unarmed), shared by the weapons made from it.
- `consumable_data.gd`: one per cell, a size instead of a tier, its name and model; oozes add an attribute point; scrolls and cantrips carry a `spell` and keep their tier (cantrips are never used up).
- `stat_bonuses.gd`: everything that can be added to stats, names, texts, reserved.
- `item_quality.gd`: a tier, its value and line factors.
- `item_values.gd`: points per stat.
- `item_instance.gd`: one concrete item (id, tier, pattern, count); bonuses, name, colour, model.
- Sets: `item_set.gd`, `set_bonus.gd`, `set_appearance.gd`, `item_set_registry.gd`.
- `item_effect.gd`: base, also for set buffs.
- `effect_runner.gd`.
- `effects/`:
  - `kick_effect`, `momentum_effect`, `loose_effect`;
  - `minion_effect` (helpers that follow and hit, also spirits);
  - `pet_effect` (one helper beside the wearer, its rate times attack speed, a special by Viscosity);
  - `pact_effect` (spectral weapons for empty hands);
  - `ammo_effect` (quiver and pouch).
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
- `projectile.gd`: swept flight (sphere plus a ray along its middle), hitscan, impact (also on walls), piercing, a trail, the line of hooks that stays while it pulls.
- `tracer.gd`: a short streak (pet hits).
- `explosion.gd`: visual.
- `damage_type.gd`: types, names, colours.
- `hit_query.gd`: what is in a sphere and in sight.
- `knockback.gd`: pushes players and physics objects.

**`interaction/`**
- `interactor.gd`: the nearest pickup, player or interactable. It takes (a consumable goes into a free hotbar slot), wears from the ground (Q), drops, pokes, and uses doors and merchants (it tells; others act).
- `interactable.gd`: base for E (group `interactables`, prompt, reach).
- `world_item.gd`: an item on the ground.
- `drop_point.gd`: where dropped things land.

**`npcs/`**
- `merchant.gd`: swaps for items, never coins. Fixed offers, plus three of a tier traded up; carries out `MerchantCommand`s through `Inventory.exchange`.
- `merchant_offer.gd`, `offer_part.gd`: an offer.
- `merchant_command.gd`: a serialisable request.
- `merchant_visual.gd`: idling (bob, tail, head turning to players, tongue).

**`trading/`**: `trading.gd` (asking, agreeing, queued commands), `trade_session.gd` (one trade shared by both sides), `trade_command.gd`.

**`status/`**: `status_data.gd` (time, picture, bonuses, damage and healing over time, taunt, slow fall, invisible, sure critical hit, stun, effect), `statuses.gd` (next to `Stats`, runs them), `zone_data.gd`, `ground_zone.gd` (a puddle that gives a status to enemies in it).

**`builds/`**: `build.gd` (makes its parent a build: owner, tier, lifetime, team), `mending_post.gd` (heals allies around and gives a status; the banner only gives the status).

**`enemies/`**: `strawman.gd` (walks to whoever taunted it, else the nearest visible player who is not down; hits and may throw; goes back; can be thrown and slowed; comes back after being knocked out). The big ooze is one with other exports.

**`saving/`**
- `character_save.gd`: one character as data (class, level, oozes, records, items with cells and slots), written from a player and read back with every value checked. Old stacks come back as single items; old tome pages and items in a wrong slot go to the bag. Its standing is its level, or its renown.
- `save_slots.gd`: `user://characters.json` with three slots and a graveyard of the last ten, written whole or not at all.

**`audio/`**
- `chip_sound.gd`: one sound as numbers (wave, gliding pitch, notes, vibrato, envelope, a low-pass that may ring and wobble, loop, rate, bits). It renders itself into an 8-bit stream once, and plays following a node, at a point or flat.
- `player_sounds.gd`: a player's sounds from its signals. Slide loop, landings by speed, the charge hum and launch, rising air jumps, attacks heard when they start or strike.
- `hit_sounds.gd`: hits, critical hits, dodges, broken armor and going down of its sibling `Stats`, plus an `Impact` where a hit lands.
- `ambience.gd`: a loop without a place (the wind).

**`settings/`**: `game_settings.gd` (static keys, mouse, volumes, window, frame limit, PS1 look; loads, saves `user://settings.cfg`, applies).

**`components/`**: `input_buffer.gd`, `stats.gd`, `damage_numbers.gd` (for its sibling Stats), `stat_zone.gd` (damage pad, gloop pool), `kill_plane.gd`.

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
  - `set_trail.gd`.
  - `throw_arc.gd`: arc and ring of an aimed primed throw, for the thrower.
  - `swing_trail.gd`: streak and motes of a swing.
  - `channel_motes.gd`: motes over a held cone attack.
  - `action_trail.gd`: air sheet of a dash, ring and streak of a double jump, dust ring of a charged jump.
  - `pet_visual.gd`: model sized by tier, going for its target.
  - `floating_hand.gd`: a spring body without collision.
  - `hand_motion.gd`, `hand_pose.gd`.
  - `equipment_visual.gd`: worn items, drifting accessories, set looks, effect visuals, sparks from tier A.
  - `effect_visual.gd`: base.
  - `rain_clouds.gd`.

**`camera/`**: `follow_camera.gd` (orbit, zoom, wall collision, mouse capture, crosshair direction), `sound_listener.gd` (hears from the followed character, turned like the camera).

**`visuals/`**
- `ps1_style.gd`.
- `streak.gd`: a fading ribbon through pairs of points with motes, at the world origin, or through middles that face the camera.
- `impact.gd`: motes in the damage colour and a knock where a hit lands.
- `muzzle_flash.gd`: a gun's flash in front of its muzzle.
- `visual_layers.gd`: render layers.
- `damage_number.gd`.
- `shadow_decal.gd`: a round shadow painted onto the level, or white for puddles.
- `loot_light.gd`: a light column over items, taller for better tiers.
- `loot_glow.gd`: tier-coloured light on the ground.
- `pulse.gd`: a ring showing the reach of horn, seal and post.

**`ui/`**
- **Map:** `explored_map.gd` (felt out with rays; one per level and per floor), `map_view.gd` (one picture with markers, the floor over the level), `map_display.gd` (square minimap, + and - zoom, which floor).
- **Drawing:** `pixel_font.gd`, `stat_icon.gd`, `command_arrows.gd` (commands and key caps), `tier_mark.gd`, `item_frame.gd` (frames and names), `item_tile.gd` (items in cells and slots), `item_icons.gd` (renders items).
- **Items:**
  - `item_card.gd`: what a card says, and whether a bag item is an upgrade.
  - `item_card_view.gd`: draws it, a weapon's damage large with what each attribute adds, description last.
  - `item_cards.gd`: the hovered item's card left of the inventory, and with Shift those of what it replaces, left of it.
  - `inventory_screen.gd`: open, close, slide, the merchant panel beside it.
  - `inventory_panel.gd`: one panel at the right edge: equipment around the character view, attributes, hotbar and bag. Drag and drop, clicks, Q to drop, upgrade arrows.
  - `character_view.gd`: a `SubViewport` whose camera films only the own character, from the front, while the inventory is open.
  - `merchant_panel.gd`: swaps and the trade-up box.
  - `attribute_grid.gd`: the six attributes as small numbers (totals, colours, oozes eaten; names in the tooltip).
  - `records_page.gd`, `stats_page.gd` (four subtabs), `character_sheet.gd` (rows and tooltips), `stat_tooltip.gd`, `trade_panel.gd`.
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
- **Characters:**
  - `class_select.gd` (a new character's class, F5), `class_cards.gd`.
  - `class_preview.gd`: the full look of a character (size, set body, hat, accessories, gloves, weapons); also for slots and statues.
  - `character_slots.gd`: choosing, making and deleting characters; keeps the one played saved; opens when one is gone; pedestals; arriving through a door.
  - `slot_cards.gd`: shorter, without pictures, in the estate.
- **Menus:**
  - `menu_view.gd`: a drawn list of buttons, sliders, toggles, choices and keys, with scrolling.
  - `settings_panel.gd`: controls, audio, graphics.
  - `start_menu.gd`: CanvasLayer 8. Play leads to the slots; also the graveyard.
  - `escape_menu.gd`: CanvasLayer 7.
  - `statistics_panel.gd`.
  - `game_over_screen.gd`: CanvasLayer 7, red tint, the character's records, main menu or quit.

**`debug/`**: `debug_controls.gd` (F1 to F3, F6 to F9), `debug_overlay.gd` (F4), `creative_menu.gd` (F9: any item at any tier into the bag, or worn at once).

**`maps/`**
- `map_floor.gd`: a storey box the map looks into.
- `blockout_box.gd`, `blockout_ramp.gd`: `@tool` pieces with collider.
- `blockout_patch.gd`: a floor colour area.
- `blockout_mesh.gd`.
- `training_dummy.gd`.
- `practice_turret.gd`: also the sentry.
- `breakable.gd`: pots break, drop loot and come back.
- `physics_prop.gd`.
- `auto_trader.gd`: the second player's trades.
- `game_shell.gd`: places the player, sizes the map, hands pedestals to the slots, starts travels.
- `travel.gd`: map to map with the same character.
- `teleport_door.gd`.
- `pedestal.gd`: an `Interactable` showing a slot's character as a turning statue, lit while chosen.

## Resources and shaders
- **Resources:**
  - `default_bus_layout.tres` (root): buses Master, Music, Effects. Every sound plays on Effects; there is no music.
  - `resources/sounds/*.tres`, 36 `ChipSound`s:
    - Moving (slimy): jump, land, land_heavy, dash, slide (soft brushing loop), poke, charge (loop), charged_jump.
    - Attacking: swing, heavy_swing (airy), slam, shot, gun, magic, block, explosion.
    - Being hit: hit, impact, critical, hurt, dodge, break, death, smash.
    - Casting: token, spell, fizzle.
    - Items and levels: pick_up, equip, drop, gulp, level_up.
    - Interface: menu_move, menu_click, bag.
    - Ambience: wind (a loop at 4000 Hz).
  - `item_values.tres` (points per stat), `movement_config_default.tres`, `attribute_config.tres`, `actions/*.tres`. Values equal to script defaults are not written.
  - `statuses/*.tres` (buffs, debuffs including bleeding, burning and stunned, poison puddle), `spells/*.tres` (special moves), `offers/*.tres` (Gobšas, as `MerchantOffer`).
  - `materials/*.tres`:
    - Estate: `stone_wall`, `stone_floor`, `stone_dark`, `slate`, `carpet`, `grass`, `water`, `portal` (glowing).
    - Gobšas: `scales`, `belly`, `eye`, `pupil`, `tongue`, `sack`.
    - Bodies: `slime`, `slime_faceted`.
    - Charms: `charm_mote`, `charm_salve`, `charm_feather`.
    - `skin` is the artifact skin placeholder and `gold` the golden body; `blob.tres` is unused.
- **Shaders:**
  - `ps1.gdshaderinc`: vertex snap, affine, procedural texels.
  - `toon` (all opaque world meshes), `slime` (bodies, hands), `metal` (opaque bodies), `spectral` (pact weapons, spirits), `artifact_skin`.
  - `swing_trail`: a stippled streak, thinner as it fades.
  - `world_panel`, `loot_light`, `explosion`, `dust`.
  - `map` (canvas), `ps1_screen` (dither and 15-bit colour), `ps1_sky`.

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
  - `gear_tests` (sets, Rainman, bodies, accessories, artifacts, skins, hats), `armor_tests` (armor, combat time, reserved stats, special attack costs).
  - `card_tests` (font, icons, keys, item cards and their place, Shift compare, upgrade arrows, tiles, world panels, screen prompts).
  - `social_tests` (second player, poking, trading), `vault_tests` (ledges).
  - `class_tests` (classes, block, turret, knockback, physics objects, regen).
  - `status_tests` (statuses, poison, invisibility, sure criticals, puddles, strawman).
  - `hotbar_tests` (no stacks, jellies, bottom bars, casting panel).
  - `special_tests` (every special, the wizard's start and scrolls, builds, Marksman, slide jumps of every class), `third_special_tests` (chalice, deck, taunt, banner, chain, grapnel, slow fall).
  - `sound_tests`: what the chip renders, every sound, who plays them.
- **By round:**
  - `round11` (floors, pistol, two-handed holds, stat tooltips), `round12` (oozes, boss, records, down, revive, perish, Statistics, the inventory view, settings, menus).
  - `round13` (value by tier, percentages, jelly sizes, attributes in the menu), `round14` (projectile speeds, cones, hitscan, Blunderbuss, hook line, round-13 bug gaps).
  - `round15` (pace, one hand at a time, new class without oozes, saves, hostile saves, slot file and screen, leaving while down).
  - `round16` (soft caps, size, slot rules, physical and magic damage, primed zoom, throw arc against a real throw, puddle, enemy bars, sparks).
  - `round18` (listener, slide loop, landings, loops and filters, swing trails, damage sums, level, halved weapons, hotbar on pick up, oozes by size, pets, pots, creative menu).
  - `round19` (streak at the blade, pets on ledges and in the air, pet cards, gold attributes, action particles, pot pieces, using from the bag, one air dash, Gobšas, the estate: played last, with the test map out of the tree).
  - `round20` (zoom keys, full looks, renown on cards, charge hum, slam on strike, impacts, steps, wall jump prices, rising air jumps, facing streaks, giving up, game over, graveyard).
  - `round22_fixes` (pet ground, overshoot and heading; upright lean; physical resistance; number colours), `round22_weapons` (primitives, factors, claws, status chance, chains, flurry, reach, thrown alt and cooldown, damage over time, stun, air float, hand motions, card lines), `round22_spells` (scrolls in the hotbar, Arcane Focus, cantrips, the cast hint, old tomes in saves, keys 1 to 9), `round22_inventory` (one-panel layout, Q drop, damage block, view framing), `round22_projectiles` (muzzle, straight shots, trails, gun flash and impacts, pierce, held cone attacks).
