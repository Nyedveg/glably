# Glably

Hub-based online action RPG in Godot 4.5.1 (Forward Plus, GDScript). Third person, modern PS1 look, no texture files (the one picture is the boot splash, Nye Studios' logo). The player is a slime whose shape is its class: octahedron (Caster), sphere (Assassin), cube (Tank), cone (Ranger).
Current stage: a playable prototype (systems listed in STATUS under Done). The game starts in Glably's Estate, the lobby, where characters are chosen on pedestals; its catacombs hold each player's vault, and its crystal opens the game to friends. Its portal leads to the **Haunted Graveyard** (challenge F, levels 1 to 3): a run of 8 to 10 rooms drawn anew every visit from twelve kinds, five kinds of skeleton that do not come back, and the ritual with the Novice Necromancer, a mini-boss. A second dungeon is begun: the **Undying Beach** (levels 2 to 4), behind the Gate Hall's second arch: a run of four islands in a sea cave, joined by rope bridges and sandbars, whose sea washes you ashore for a fifth of your health and drowns enemies thrown in, with powder barrels and a portal home on the last island; F9's last tab puts any enemy in front of you. Death is permanent. A test map and a second player ("Pudding") exist for testing. Friends can join each other's game (up to six, over LAN, an address or Steam), travel and fight together, share loot and experience, and chat, ping, emote and trade. There is no real boss and no music yet.

@docs/PROJECT_STRUCTURE.md
@docs/STATUS.md

Read when relevant:
- `docs/DESIGN.md`: classes, attributes, tiers, item values, every item, special, set, pet and relic, drops, map layouts.
- `docs/ARCHITECTURE.md`: tick order, casting, inventory, combat, blocking, vaulting, classes, rendering, how to extend.
- `docs/DECISIONS.md`: why things are the way they are.
- `docs/UNDYING_BEACH.md`: the plan of the second dungeon's map (nothing built).
- `docs/IDEAS.md`: ideas and questions that wait for the user (the Blacksmith's job and others).
- `docs/NETWORK.md`: playing with friends: who decides what, the messages, how to make a new thing work online, the stages to come.

## Keep the docs current
`docs/` exists so that nobody has to rescan the project. In the same session as a change:
- file added, moved or removed: update `docs/PROJECT_STRUCTURE.md`
- items, classes, numbers or map layouts changed: update `docs/DESIGN.md`
- data flow or extension point changed: update `docs/ARCHITECTURE.md`; messages between machines: `docs/NETWORK.md`
- non-obvious choice made: add a dated entry to `docs/DECISIONS.md`
- work finished, or a problem found: update `docs/STATUS.md`

## Hard rules
1. **Input → simulation → visuals, one way only.**
   - Only `LocalInputSource` reads `Input` for gameplay. The camera reads look input, but reaches the simulation solely through `InputFrame.aim`. `scripts/debug/` may handle debug keys.
   - The simulation takes one `InputFrame` per physics tick, plus queued `InventoryCommand`s, `TradeCommand`s, `MerchantCommand`s and class changes. It does not know about the camera, the UI or devices.
   - Visuals and UI read state and signals. They never change the body, the collider, stats or the inventory.
   - Hits are tested at the simulated position, never at a hand or weapon model.
   - Hands and worn items never touch the environment.
2. **Playing with friends (peer to peer, one hosts; see `docs/NETWORK.md`).**
   - A player's own machine decides about its character; the host decides about the world. What a player does to the world is worked out on the player's machine and told to the host; what the world does to a player is worked out on that player's machine.
   - Someone else's player (`player.mirror != null`) is shown, never simulated or changed here. Alone (`NetSession.current == null`) everything stays as it is without a network.
   - `addons/godotsteam` may be missing: only `SteamLink` uses it, by name (`Engine.get_singleton`, `call`). Tests and tools never start Steam (`NetSession.is_private`).
   - Everything that arrives from another machine is checked and does nothing if it is nonsense. Raise `NetSession.protocol` when a message changes.
   - Gameplay state changes only inside the physics tick and depends only on `InputFrame`s, config and the world. No wall-clock time, and no unseeded randomness (critical hits, dodges and loot use seeded generators; pure looks may use real randomness).
   - `InputFrame`, `InventoryCommand`, `TradeCommand` and `MerchantCommand` data is untrusted. Validate in `from_dict`.
   - Items move only through `Inventory.apply` (also into and out of the vault's chests), in trades `Inventory.swap`, and with merchants `Inventory.exchange`. All succeed completely or change nothing. New items come in through `Inventory.pick_up` and `wear_from_ground`.
   - `InputActions.BUTTONS` order is a wire format. Append only.
3. **Spells and combos (fighting-game style, no ability keys).**
   - Every gameplay press goes through `InputBuffer`. Movement marks presses as consumed but never deletes them.
   - Spells are input sequences entered while Shift is held and performed on release. They come from the worn special (`SpecialData.moves`, at most 3) and from scrolls and cantrips in the hotbar (`ConsumableData.spell`), at most 12 in all, each listed once. Don't add dedicated ability actions. Keys 1 to 9 use consumables; on a scroll or cantrip the key only shows how to cast it.
   - Casting presses must never leak into movement or attacks.
4. **Tuning values live in resources** (`MovementConfig`, `AttributeConfig`, `AttackData`, `ItemData`, `ClassAction`...) or exports, not in code.
5. **Nothing may weaken knockback.** No attribute, item, armor or dodge. Being thrown around is the point of the game.
6. Damage goes through `Stats.take_hit(Hit)`. Only `Player.refresh_stats()` writes bonuses into the player's `Stats` and motor.

## Conventions
- Static typing everywhere. `untyped_declaration` is a compile error in this project.
- Work the ponytail way (`.claude/skills/ponytail/SKILL.md`): the smallest complete change, reuse before writing, no abstraction nobody asked for, one small test for logic that is not trivial, and end replies with what was skipped or not checked.
- Work alone, one step at a time: no parallel agents or subagent workers in this project (the user's rule since 2026-11-30).
- Small, single-purpose scripts; `@export` for tunables; `##` doc comments on classes and public methods.
- Scenes and resources are text (`.tscn`, `.tres`). Keep the `.uid` files next to scripts and shaders.
- The graveyard's, the beach's and the estate's scenes, the title screen's world, the beach's enemies and the familiars are written by `tools/generators/`: change the generator and run it, never only its output.
- Load the `glably` skill (`.claude/skills/glably/`) for work on the game: how things are done here and the mistakes already made. Add a line to it when a new one is found.
- Opaque meshes use `shaders/toon.gdshader` through a material in `resources/materials/` (exceptions: relic skins (`artifact_skin.gdshader`) and metal bodies). New spatial shaders include `shaders/ps1.gdshaderinc` and snap their vertices. No texture files; patterns are procedural. The only picture is `boot_splash.png`, shown by Godot before the game starts.
- Groups: `players`, `world_items`, `map_targets`, `map_patches`, `map_fences`, `map_gates`, `builds`, `interactables`, `bosses`, `prey` (whom enemies go for: players and familiars), `familiars`, `allies` (`Ally` nodes: who is shown at the top left and gets auras), `dungeon_rooms`, `boss_encounters`, `net_state` (things of the map whose state friends are told: `net_state()`, `take_net_state()`), `start_menus`.
- Physics layers: 1 world, 2 players, 3 triggers, 4 hittable, 5 physics objects, 6 bounds (invisible map edges only bodies meet). Render layers: 1 world, 2 own character, 3 items on the ground, 4 other players; everything is on exactly one (`VisualLayers`).
- The colour of an item's frame, name and mark always means its tier. A red background means "not for your class", and nothing else does. The kind of gear is a shape (`ItemFrame`). Tiers are drawn with `TierMark`. Consumables have a size instead of a tier, in the colour of its pair of tiers; scrolls and cantrips keep their tier, and so do the Blacksmith's letters (named by it); oozes, the warp stone and the Ω and Ψ letters have neither.
- Items are made on a value budget: three lines (`bonuses`, `secondary`, `tertiary`), each worth the slot's budget in `ItemValues` points (see PROJECT_STRUCTURE). A test checks every item at every tier.
- **Animation is shown at 12 poses a second**, stop-motion, all on one clock (`PoseClock`): bodies and hands, enemies, NPCs, pets, idles, doors, lids, statues, ghosts. A new animation gathers its frame time and poses only when `PoseClock.advance(delta)` says so; springs may run every frame and be shown on pose frames. Where things are, effects (particles, trails, flashes, flickering lights, numbers) and UI stay smooth.
- **Telegraphs:** an attack that lands on a spot warns with `Telegraph` (a red ring that fills up), a shot with `AimLine` (a red line along its way, brighter and thicker towards it), both for `Telegraph.TIME`, one second. Every new one uses them; no other colour, no other time. The bull's pawing is its own warning, without a mark.
- **Melee models** point along -Z from the grip at the origin and strike with their **-Y** side. Held tip up, that side faces the front in any hand, so nobody rolls them. Take a still of every new holder (player, enemy, statue, NPC).
- **Enemies of a dungeon room** find their way with the room's `RoomPaths` (a 1 m grid of ground heights): keep the edges of ramps and steps on whole metres, what must be jumped under 1.3 m, and gaps at least 1 m wide.
- **Abilities:** magic ones get their damage from Viscosity only, physical ones from their own attribute; every range, radius and throwing distance of an ability grows with `Stats.total_effect_range()` (Elasticity, the Spyglass). Weapons have neither.
- **Item texts:** `ItemData.description` holds facts the card does not say elsewhere, or nothing. Only relics and legendary items have flavor text.
- The game renders at 640 x 360. Size UI for that. Text uses `PixelFont`, stats have a `StatIcon`. Button commands are always drawn with `CommandArrows`, never written out.
- Damage reduction and drop bonuses (`StatBonuses.RESERVED`) are rare and low: only on complete sets and relics. Flat reduction is only on body armor that exists from A.
- **What a slot is for:** body armor has defensive stats and one protective effect or aura of its own that nothing else has; gloves buff attacks; accessories and hats are for wacky effects.
- Don't overwrite or reorganise existing files without asking.
- Before editing, check that the Godot editor is closed (see `docs/STATUS.md`). Never close it yourself.

## Before calling something done
Run the tests and the import check (commands in `docs/STATUS.md`). Both must be clean. Shader changes also need a windowed run, because headless only checks their syntax.
