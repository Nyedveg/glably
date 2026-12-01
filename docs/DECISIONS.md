# Decisions

## 2026-12-01, round 29: the Haunted Graveyard as a dungeon
User's choices: rooms lock with flame walls once woken and stay cleared; they wake at their halfway mark; the XL graveyard becomes an L of three cells; 8 to 10 rooms with a dead-end branch holding nothing special; new rooms: the urn crypt with ghosts that cannot be killed, a mass grave pit, a sunken bog, gallows hill and a mausoleum maze.

Stage A:
- **Invisible walls are not walls to the wall sensor** (anything not on the world layer is skipped), rather than taking the bounds layer out of the player's mask: the player must still stop at them.
- **The transition lives under the tree's root,** not in the shell, because the shell goes with its map. The character is saved after the screen is dark, so what happens during the fade travels too; loading is threaded, but building a map (the dungeon and its forest) still takes the main thread, which is now hidden by the dark.
- **The belfry has its own skull** (`tower_skull.tres`): the player's Scroll of Skulls takes its damage from `flaming_skull.tres`, so raising that would have raised the scroll. The others (casters, the Necromancer, tombstones) set their damage themselves.
- **A riser breaks the nearest tombstone** within 2.5 m instead of the rooms pairing each spawn with a stone: it works for graves' risers and any room, and rooms only need stones near their spawns.
- **Boss items found in the graveyard keep their own tier** (C): a boss's item only ever exists at its `boss_tier`, so the dungeon's rank caps only the ordinary finds.
- **Nothing in a dungeon respawns,** so `DungeonRoom.respawns` and the boss's stop-respawning step are gone; the test map's enemies still come back.

Stage B:
- **Rooms are cells with a door in the middle of every outer edge,** rather than doors placed by hand: the L and any later shape get their doors for free, and the generator and `DungeonRoom.doors_of` follow the same rule. Rooms are not turned: a door may be used on any side instead, which keeps the church, the crypt and the tombstones facing as built.
- **Landmarks keep out of the door lanes** (10 m in from every door, asserted by the generator for placed landmarks), since the layout only decides at run time which doors are used. The rooms lost their own north-south paths and lanterns; the layout lays a path in from each door it uses, and the passages bring their lanterns. The ritual's path starts where the path from its door ends, so the two never overlap.
- **The halfway mark is measured from the door a player came in by,** because rooms are entered from any side. Measuring from the room's middle would wake rooms at once for anyone entering from a side door in line with it.
- **A run is drawn before anything is built,** from what the room scenes say about themselves (`SceneState`), and drawn again when it gets stuck: instancing rooms to try them would cost far more than retrying the numbers.
- **Each graveyard variant is its own kind,** so seven kinds give the eight rooms of a run with each kind once; stages C and D bring the kinds for runs of 8 to 10.
- **Flame walls stand on the bounds layer** like the fences' walls: players and enemies stop, shots pass, and nobody wall-jumps off them. **Only enemies inside the room's cells hold it shut:** one that followed a player out (a grave's riser) could otherwise never be reached through the flames.
- **Between stages B and C (user's list):** wand bolts aim at the crosshair like the staff's (the side-by-side flight of two wands missed it); a trade packs the bag anew before saying it is full, rather than dropping the reward on the ground (items only come in through the inventory); the Cursed Finger got the boss's fixed tier (C) since a loot entry's tier is capped by a dungeon's rank; set pieces share the boss frame and keep their dots. **The cost was in scripts, not drawing:** uncapped, a run took 10.8 ms a frame with only 2.3 ms of render CPU and 1.6 ms of GPU; removing the enemies saved 4.6 ms and the pots and tombstones 2 ms. Hundreds of idle nodes ran their ticks (regeneration on full stats, empty status lists, sleeping enemies' looks), so the fixes make idle nodes skip and pause what no player is near, rather than merging meshes. Jolt was not tried: physics is not where the time goes, and it would change the tuned movement.
- **The global shader buffer was raised to 262144** (`rendering/limits/global_shader_variables/buffer_size`): every toon mesh has an instance uniform (`depth_layer`) that takes 16 slots, and a run of eight rooms went past the default's 4096 instances. **Sleepers rest their looks** (flames, animator, status effects): with them a run ran at 86 fps on the RTX 3060, without them at the 100 fps cap.

## 2026-12-01, round 28 redone: the estate as a moored rock at night
User's choices: half the size and more vertical; an asymmetric castle with levels, balconies and towers of different heights; magical floating platforms instead of the testing grounds; no labels, turret or 60° slope; night with the logo as the moon and a red-lit tower on the horizon; a floating rock over the sea with ghost ships (stage 2); falling drops you back into the fountain; one or two services only by parkour (the crystal, the Stylist's balcony); three chatty slimes.
- **The rock is moored like a ship** (chains from its underside, piers into the void) rather than a round island with waterfalls: the estate is a vessel between realms, and grafted pieces of realms (the graveyard shelf, the toppled tower) say so.
- **The fountain's water rises into the arrival portal**, and the catch drops fallers out of it: arrival, healing and the catch are one place.
- **Every feature is sized to the moves:** the chimney is the test map's 3.2 m with its 8.5 m ledge, stones are 1.3 m apart in height and at most 4.4 m from the last, balconies at vault height; the testing grounds' slopes became the causeway, the toppled tower, the grand stair, the cone roof and the gutter.
- **The catch is a kill plane with `catch_at`**, not a new node: the same plane perishes in dungeons.
- **Talking slimes are remarks with a face**, so the round 26 remark box serves NPCs too; their names float on the item layer like Gobshas's, out of their own portraits.
- **The far tower is drawn by the sky shader**, not built: fog leaves the sky alone, so it reads at any distance and costs nothing.
- **Stage 2:** ghost ships are boxes of the spectral materials, so they glow at night and show through the slime; only decks, rails and gangplanks collide, masts and sails do not. The Wilderness door is a portal with an empty destination, which the shell already ignores. The vault is shut with bars of real colliders until its storage exists.

## 2026-12-01, round 28: Glably's Estate rebuilt
User's choices: about three times the size; dungeon portals in a Gate Hall inside the castle; no door to the testing grounds (the courtyard replaces it for players); the castle built from room scenes in fixed slots now. Round 27's stages B (hats, the S cap) and C (the ruined chapel) wait.
- **The courtyard is a copy of the testing grounds, made by the generator from `test_map.tscn`'s nodes** (moved 15 m north under `Courtyard/Training`), so both keep the same sizes; the test map stays the tests' home.
- **Rooms own their insides, the castle owns the walls:** two rooms never share a wall face, and a slot's scene can change without touching the shell.
- **The dungeon is real space under the castle**, not a separate map: the plateau leaves a hole and the wing's floor is a slab with a stairwell, so walking down needs no travel.
- **The fountain's healing is a `StatZone`** with a new `health_per_second`, the same piece as the damage pad and the gloop pool.
- **The arrival portal is only looks** (a swirl, a ring, shards) over the fountain: it is where travellers land, not something to use.

## 2026-12-01, round 27: trinkets, status upgrades, hats, the S cap, the ruined chapel
User's choices: non-accessory items stop at S for now (their SS+ looks come in a later round, then they drop above S as before); the Hardhat gives physical resistance, not the reserved damage reduction; the Undying Emblem also saves from a hit that would kill.

Stage A:
- **Three stats at Void for every trinket:** the six one-attribute charms of round 26 overlapped others (Bouncy Ball and Rubber Band) and were removed; the Rainbow Marble gives all six attributes instead.
- **Effect trinkets** have their effect as the primary and two lines, the secondary of two stats, so the value budget and the three-stat rule hold without making them stronger than plain trinkets.
- **Effects are written out** on cards (`StatBonuses.WRITTEN`): a name like "Fighting damage" said too little. They stay stats underneath, so they still grow with the tier and count for the upgrade arrow.
- **The emblem's rest is a status** (`emblem_spent`, 600 s): it shows its countdown in the buff list, and taking the emblem off and on cannot reset it. The save goes through `Stats.last_stand`, one hook in `take_hit`, so a deadly hit is caught too.
- **Upgrades swap the status in `Statuses.apply`**, the one place every status passes, rather than at every source (hits, gloves, staffs, wands, scrolls, zones).
- **Stage B:** gear stops at S in drops and in Gobshas's Combine, not in `ItemInstance.create`, so saves, the creative menu and the tests still make any tier while the SS+ looks do not exist. The Hardhat gives physical resistance (user's choice), as damage reduction stays reserved. A percentage may stand in two lines of an item; the growth test now compares with all its lines together.
- **Stage C, the ruined chapel:** the climb is inside so the roof is earned through the casters' fire; the walls are 8 m, above a jump and vault (3.4 m). The belfry's skulls reuse `PracticeTurret` (layer 0, undying, its model hidden) instead of a new script. It stands outside the belfry's corner toward the chapel: from the middle of the tower's top, the tower itself hid every player below within reach. Players under the two pieces of roof are hidden from it too, which is the shelter on the way.
- **The coffin flickered** because its dark inside lay 1 cm above the box's top and PS1 vertex snapping jitters depth; it is now walls round a low floor. Tombstone lines stand out 3.5 cm instead of 1.5.

## 2026-12-01, round 26: fixes, a sleeping graveyard, the Lich set, new accessories and gloves
User's choices: two stages (fixes and the graveyard first, then sets, accessories and gloves); the Lich set has only the Cursed Finger for now, dropped by the Novice Necromancer; the attribute accessories are one per attribute.

Stage 2 (user's choices: the Lich set has only the Cursed Finger for now, dropped by the Novice Necromancer; one accessory per attribute):
- **New effects are bonuses, not `ItemEffect`s:** fighting damage, wounded damage, guard per status, status duration, physical lifesteal, lightness, kill regeneration and the gloves' chances and added damage are `StatBonuses` fields, so they grow with the tier like every line, sit on the value budget, and show on cards and the stats page by themselves.
- **One field per glove status** (bleeding, burning, poison) and per added damage type, rather than one field read by an effect, so a card says what the gloves do. Added fire and poison come as `Hit.rider`, a second hit that lands only if the first did, because one hit has one type.
- **The Lich set lists its future pieces by id** (`lich_crown`, `lich_robe`, `lich_grasp`), so it holds four pieces and its pact cannot be had with the finger alone. Its pact (`GloopBodyEffect`) is real and tested by starting it by hand.
- **The sets' tests use a set made in code** (`ItemTests.test_set()`, registered only while needed): set bonuses, tiers, cards, trails, the golden body and buffs are still features, though no set of the game can be completed. The Rain clouds, trail, items and materials were removed; `MinionEffect` stays as the pets' base.
- **The guard per status is capped at 50%** (`Stats.status_guard_cap`), and lightness leaves at least 30% gravity (`Stats.lightest`): neither may make a player untouchable or weightless. Lightness only lengthens throws, as hard rule 5 asks.

Graveyard stages (user's choices: one map of rooms joined by open passages; +50% health and +20% damage per extra player; silence blocks every gloop cost; only graveyard rooms respawn):
- **One map, generated in `_ready`:** rooms are scenes placed by `DungeonLayout` before the shell is ready, so the map display gets the run's bounds and the player starts at a fixed spawn by the first room's gap. Enemies are rolled on the first physics tick instead, in the simulation, when the players are known.
- **Weights decide rolls, not counts:** every spawn holds one enemy, so a room keeps its shape; more players make heavy enemies likelier and everything sturdier and harder hitting, through `Stats` (a `damage_dealt` bonus reaches every hit through `Hit.make`).
- **Posted enemies** instead of pathing: casters on the ritual's points (and later the church's roof) never walk, so they never wander off.
- **The ritual's casters raise the boss,** through the same `BossEncounter` and wisps as before, now watching the ritual's node. The encounter also watches enemies added later, since the dungeon spawns them on its first tick.
- **Enemies shoot through each other.** Before, a skull or an arrow burst on the first body it met, ally or not, so the ritual's casters would have blown each other off their posts. Players' shots still meet allies on purpose: a fireball throws them and a chain pulls them.
- **A scene looked into must not leak.** `StatusEffects` made its particle nodes as member variables and added them in `_ready`, so an enemy freed before it was ever in the tree (the layout instancing a pool scene to read its weight) leaked them. `StatusEffects` frees them when deleted unadded, and the layout reads weights from the scene's `SceneState` without instancing. An instanced scene that is never freed (a test once read a bull's weight that way) leaves visual instances behind, and the headless renderer then crashes at exit: free what you instance.
- **Fences are built from numbers** (`GraveFence`, `@tool`), not hundreds of posts in each scene: the old graveyard had 55 nodes per side.
- **Silence lives in `Stats.spend_gloop`** (stage B), the one place gloop is paid, so every cost fails alike and nothing new can forget it. Blocking is refused up front, since a block pays only when hit. Costs of 0 (a free wall jump) still go through.
- **Remarks are only words** (stage B): the `RemarkBox` reads `Interactor.interacted` like the merchant dialogue, but takes no input and blocks nothing, so it can be used anywhere later (signs, clues, NPC asides). Its face reuses the inventory's `CharacterView`, filmed closer.
- **Dungeon chests and graves are seeded by the layout** (stage B), from the run's generator when it is laid out, so one seed gives the same run, chest and graves; pots keep the drop seed of the map and are only capped at the dungeon's rank.
- **A map's shell in the test tree draws its own drop seed** (found in stage B): round 19 opens the estate, whose `GameShell` set `LootDropper.world_seed = randi()`, and nothing set it back until round 25's last test, so every drop in between was random and the Necromancer's chest test failed about one run in twenty. Whatever adds a map with a shell to the tests sets the seed back to 1; the chest test's droppers now have seeds of their own (12 to 14) that drop with it.
- **The church's roof is reached by the rubble only**: steps of 1.2 m that a jump or a vault takes and that skeletons, which step 0.35 m, cannot. Its casters are posted, as enemies do not path.

Stage 1:
- **Stacks per consumable** (`ConsumableData.max_stack`), not one global limit: the warp stone stacks to 10 while jellies stay one per cell. **Rankless** (`ConsumableData.rankless`) for what never gets better: always made at the lowest tier, no tier mark, no size. The warp stone is the only one.
- **A lost drawback already showed as a gain** on the card (the Maul over the Bone Crusher: Health, a green arrow, 20). Nothing else showed it as a loss in a search of the card, the comparison and the upgrade arrow, so only a test was added; the bag's upgrade arrow still judges weapons by damage per second alone.
- **The Scroll of Sparks summons instead of throwing:** a spark above the caster zaps the nearest enemies itself (`ZapSpell`, built like Call), 3 and one more per 15 Viscosity, so it needs no aim. The thrown spark, its attack and model are gone.
- **Accessories are worn once each,** by item, not by kind: a second copy goes into the first one's place, so wearing a better copy of an accessory still works with one click.
- **Portals have no collider:** the Interactor finds interactables by group and distance, so E still works.
- **Enemies rise** from under the ground: one `Enemy` state for the graveyard's first wake, every respawn and the Necromancer's raised skeletons. While rising they cannot be hit or act, so nobody is struck by a skeleton half in the ground. The rise is looks on the `Pivot` (every enemy scene has one); the timing is simulation.

## 2026-11-30, round 25: fixes, staffs, skeletons, the Haunted Graveyard, Records and Character
User's choices:
- the escape menu's screen is **Records** (what the character has done); the inventory gets a **Character** tab beside **Gear** (what it is);
- the strawman and the Big Ooze are replaced by three skeletons in a new map, the Haunted Graveyard; the Skeleton Bull drops oozes, rarely;
- one hard landing for the heavy thud and the Tank's landing shockwave, at 15 m/s;
- four stages, each played before the next.

Details:
- **One threshold, in `MovementConfig.hard_landing_speed`.** The thud (12 m/s) and the shockwave (8 m/s) had their own numbers, and both fired after a plain jump, which lands at about 13.3 m/s. 15 is about a 2.8 m drop: charged jumps and real drops count, jumps do not. The sound reads the config; looks may read config.
- **No vault while crouch is held** (`MovementMotor.try_vault`). A ledge that needs crouching still crouches the body itself.
- **Dummies refill instead of having infinite health** (`Stats.undying`): a hit that would finish one fills health and armor up again. Damage numbers, enemy bars, Records and every test that reads a dummy's health keep working, and `died` never fires, so dummies no longer give xp or loot. Their `XpReward` and `LootDropper` stay for tests that make one mortal.
- **No backward compatibility until release** (user's rule): the old class ids (`ClassRegistry.OLD_IDS`), old stacks and old tome pages in saves, and moving items from a slot they no longer fit into the bag are removed. A save from before simply fails to load or loses what does not fit.
- **The dash through enemies clears its path when it is asked for.** It looked only at the start of each tick while dashing, so an enemy the body already touched stopped the dash in its first move (the motor ends a blocked dash) and was hurt a tick later. Now the first look is made in the dash's direction before the body moves.
- **Gobshas's sword lies on the rag at depth layer 3.** The rag (layer 2) is drawn up to about 14 cm in front at a few metres, so from above it covered the flat sword; from the side the sword was not behind it.
- **Why every staff looked like the fireball:** all four burst with the one orange `Explosion`, and the Storm Staff's ball was the scroll's spark in the orange flame material. Now each has a model of its own (`fire_staff_ball`, `frost_staff_ball`, `storm_staff_ball`, `arcane_orb`), `ProjectileData.colors` tints the explosion (Frost white), and Storm has no explosion at all, so it lost its splash and knockback but jumps to two enemies. Arcane first lost its burst too; the user then asked for a small shockwave with knockback, so it got a 1.2 m explosion shown as a violet ring (`ProjectileData.shockwave`). Fire throws hardest (14), Frost (6) and Arcane (10) keep theirs.
- **The cast flash reuses `MuzzleFlash`**, larger and longer (`FloatingHand.cast_flash_size`), at the hand, where the shot leaves; the staff's gem is about 1.2 m further out (a known issue).
- **Lightning between chained enemies is spawned by `Hit.chain_from`,** a look started from the simulation like `Explosion` and `Impact`. Every chain shows it, so the Storm Wand and Tome got it too.
- **Arcane scales 1.3 times as much** with Viscosity on staff, wand and tome; a scaling is not part of the value budget, so the lines stay as they were.
- **Wand bolts fly along the view too** (`ProjectileData.along_view`): to the point under the crosshair, two wands in both hands crossed at anything close.
- **Tomes aim with `InputFrame.view`, the camera's forward.** `look` runs from the hand to the point under the crosshair; with a wall or an enemy right in front that point lies above the hand, so the cone turned up. Guns keep `look`, which is what makes them hit what the crosshair is on.
- **Refusals sound in two places:** the hotbar's `refused` signal for the player's sounds (a sim event), and the merchant and trade panels themselves for clicks on what cannot be done, which they already check with the same functions the simulation uses.
- **Status effects are one node per body** (`StatusEffects`), reading statuses like every look, with meshes made in code (no textures): skulls with eyes on all four sides, so that they face the camera from anywhere without a billboard shader; stars and swirls in two crossed planes, seen from both sides.
- **`class_action_runner.gd`'s `BASH` is typed `Resource`** with a typed accessor: its script refers back to the runner, and a parse check alone (`tools/warnings.sh`) could not untangle the cycle. `loot_table.gd`'s dictionary is keyed by `ConsumableData` for the same reason.
- **The strawman became `Enemy`,** the base of every skeleton and the plain skeleton itself (`git mv`, so its history stays). The archer and the bull change it only through hooks called from one `_physics_process`, so stun, throws, slowness, taunts and coming back work the same for all. Tests that used the strawman use the plain skeleton, which kept its 80 health.
- **The bull's charge is distance, not physics:** players and enemies do not collide (layers), so the first player within `reach` of a charging bull is rammed. Walls are `is_on_wall()` after `move_and_slide`, for the bull and, for 0.6 s after a ram, for the player it threw.
- **Skeletons drop the common table** (`dummy_loot.tres`, which dummies no longer drop since they never go down); the bull rolls it twice (`LootDropper.rolls`) and has a second dropper with `ooze_drops.tres` at amount 0.2, so oozes still exist without a boss.
- **The graveyard is generated and then kept as text**, like every scene: the fence is one collider per side as high as its bars (bars alone would let a slime through), graves and the crypt are `BlockoutBox`es, so the bull can crash into them.
- **The graveyard reworked (user's choices):** armor halved everywhere (it costs 2 points, so every item's armor is halved at every tier and the budget still balances); portals are a swirl without a frame; the Novice Necromancer comes once per visit.
- **Animation is code on joint pivots,** like every look: the models were regenerated with pivots at the joints, and animators read the enemy's state (velocity, windup, time since the strike, action, phase), so nothing in the simulation knows about them. The strike pose starts when the hit lands (`since_strike`), which was the delay players could dodge: the old lean began at the windup.
- **A pile of bones is the same meshes,** made top-level and laid down at random (real randomness, only looks), not a separate model; standing up restores their local transforms.
- **Skeletons keep after players** (8 s out of sight, 30 m leash) and go for whoever hurt them while in combat, instead of losing them at the edge of sight.
- **Loot caps by tier in the dropper** (`highest_tier`): one common table, capped per enemy (skeletons E, bull and boss D), instead of a table per enemy. A roll above the cap drops at the cap.
- **The Necromancer's oozes moved from the bull,** so `ooze_drops.tres` is back at 1 or 2 per kill.
- **The Budget Phylactery lost its lifesteal** (user: lifesteal is healing too, so the drawback would fight it). Less healing received now pays for a lot of armor and some magic damage: `ItemValues.DOWNSIDES` count with their sign, so -30% healing is worth -18 points and the first line carries 40 points of armor and magic damage. The numbers were solved so the item meets the budget at F and the tier's value at C, its only tier.
- **Boss items are a category with one tier** (`BOSS`, `boss_tier`), enforced in `ItemInstance.create`, so drops, the creative menu, saves and trades all make them at C. The value test checks them only there.
- **A boss's loot lies in a chest the droppers share** (`LootChest.for_body`, the chest made in the same physics frame) instead of a chest that collects from a list of tables: each dropper keeps its own cap and seed. The exit portal moved 3 m south, off the chest.
- **The portal swirl lost its white core and sparkles** (user: too cartoonish, like the Rick and Morty portal): one colour with darker and lighter bands, a brighter lip and a rippling rim. Lifesteal is not lessened by it, or the item would fight itself. Healing received does not touch regeneration.
- **Homing is a projectile property,** the nearest enemy of the shooter's team in sight, so the same skull serves the boss (at players) and the scroll (at enemies).
- **Records and Character** (stage 4, names chosen by the user): the escape menu's screen became Records, what the character did: its records, kills by kind and drops by tier. The stats with their subtabs moved to a Character page in the inventory, under the class action and its milestones, so what a character is and what it did are told apart.
- **Drops count when they fall,** credited to the killer in `LootDropper`, picked up or not, chest or ground: that is what "drops you got" can mean without following items between players.
- **The Character page is bookmarks, not a header row,** so the gear page's layout (and its tests) stayed as it was; at 640 x 360 the bookmarks sit in the strip left of the panel.
- **A new character chooses its special** (user's request): the class selection gets a second page with the class's `starting_specials`, and no class is handed one in its starting items. The Ranger chooses from four (Quiver, Grapnel, both Manuals): every Ranger special but the Ammo Pouch, which only helps guns while the Ranger starts with a bow. `Player.queue_class` carries the choice, checked like any command.
- **The Manual of Mending became the Survival Manual** (user's request): it builds a campfire instead of a mending post. The campfire is `mending_post.gd` with no healing and the Warmed status (+4 health and +4 gloop regeneration a second), like the banner with Rallied; the mending post scene is gone. Regeneration rather than healing, so it keeps working the same in and out of fights (resting regeneration multiplies it outside of them).
- **Gobshas's portrait looked at his neck:** the camera stood level with his head and looked 0.25 m below it, so his head was cut off at the top. It now looks level at a point 0.1 m above the head's middle. Raised, it saw his floating name, so names over NPCs moved to the item layer, which the portrait does not film.
- **Rotations in scene files are rows.** A `Transform3D(...)` in a `.tscn` lists its basis row by row (x.x, y.x, z.x, x.y, ...), not axis by axis; the Blacksmith's hammer first stood on its haft and he faced the wall. Transforms written by hand are checked in a still.
- **Bosses shrug off pushes** (user's request): `Enemy.knockback_taken`, 0.35 for the Novice Necromancer. Hard rule 5 (nothing weakens knockback) is about players: no attribute, item, armor or dodge of theirs may weaken it. A boss still flies and is interrupted, only less far.
- **Drops were the same every visit.** Each `LootDropper` was seeded from a fixed number and where it stood, so the first kill of the bull always rolled the same item (the Tin Barrel at D). Now a world seed is drawn when a map loads, as an authoritative server would draw it, and mixed in at the first death; every roll after it stays seeded. Critical hits, dodges and Gobshas's Combine still use fixed seeds per character, so they repeat their sequences between sessions (not changed).
- **The graveyard's fence is an invisible wall on its own layer** (6, bounds), not a taller wall on the world layer: on the world layer it would push the camera in, stop shots in mid-air above the fence, and give wall slides and vaults something to climb. On its own layer only bodies meet it. The forest's outer wall went: nobody gets out to need it.
- **The Bone Crusher's drawback is a line, not an effect** (rule 6: only `refresh_stats` writes stats): -150 health in its secondary line, counted with its sign (`ItemValues.DOWNSIDES`), so it buys more Might and Viscosity. A weapon's secondary line is 0.136 at C, so it is written large to be felt: -20 health at C.
- **Greathammers are held edge first.** Weapon models strike with their +X side, which the hand turns to the front; the Maul's head and the Bone Crusher's skull were built along Y, so they were held sideways (the skull looked up the haft). Both heads now lie along X, the skull's face at +X.
- **The charge hum was a helicopter:** its filter swung an octave six times a second. It is now a thin, nasal square with a fast, narrow vibrato (28 times a second), a stretched rubber band rising with the charge.
- **Ranged falls off** (user's choice of four, for melee having a harder time): shots deal all their damage within 10 m and 60% from 30 m, guns too. Melee keeps its numbers; ranged keeps its safety but pays for it. The other options were a damage bonus for melee, less damage taken while a melee weapon is held, and gloop or attack speed regained on melee hits. It applies to enemies' shots too, since `Projectile` does not know who shot it.
- **The dead forest is built from a seed** (`DeadForest`), not placed by hand: hundreds of trees as a few MultiMeshes are cheap to draw, the same everywhere (the trunks are solid, so it must be deterministic), and one number changes the layout. The fence is the edge of play; the forest is solid where shots would otherwise pass through trunks.
- **Dual wielding runs faster** (user's choice of three): the hands still take turns, one attack at a time, but each runs 1.5 times as fast while both hands hold attacking weapons. Simplest for every pair, mixed ones too, and each hit still feels like its weapon.
- **Wisps are simulation, not looks:** the boss rises when the fifth arrives, so their flight (a fixed time from their speed) runs in the physics tick. The doors' swing and the glow are looks.
- **A character made or chosen outside the estate goes there** (`CharacterSlots.home_map`), a tick later through the same travel as doors, so dying in a dungeon and starting again begins in the lobby.
- **Tools** (`tools/`): tests, the warnings check and screenshots in one command each, with logs in `.godot/tools/`. Screenshots run a plan script against the real game, set up as the tests set up theirs.
- **The icon** is drawn from a hand-made 12 px circle mask (a computed one came out octagonal); the shade is a crescent: what lies outside the same circle moved 1.5 px up and left.

## 2026-11-30, four classes with subclasses and upgrades, the Whistle (round 24)
User's choices:
- the Brute is gone; four classes with broad names: **Caster** (was Wizard), **Assassin** (was Rogue), **Tank** (Knight and Brute together), **Ranger** (was Marksman);
- each keeps its base action and gets better at levels 10 and 20: Caster triple then quadruple jump; Assassin cheaper dash, then a dash through enemies that hurts them; Tank high jump, a take-off shockwave (flat damage plus Might), then landing shockwaves (more from a harder fall, plus Might); Ranger lower gravity, then more damage in the air;
- subclasses by special: Spellslinger, Warlock, Summoner (a new Whistle that calls temporary pets); Rogue, Poisoner, Trickster; Paladin (Reliquary, Horn, and the Chalice, which moved here), Warrior, Berserker; Engineer, Scout, Hunter. They are named by the worn special, not chosen;
- the Tank is the cube with sword and shield; the trophy summons are removed; the Chain stays;
- also: Gobshas's file renamed, much smaller damage numbers, a pixel blue-slime icon, a larger pointer with a shadow, a more scattered Blunderbuss, faster regeneration out of combat.

Details:
- **Class ids changed too** (caster, assassin, tank, ranger), so "rogue" is free for the subclass and the code reads like the game. `ClassRegistry.OLD_IDS` maps the old ones, so saves and graves still load (Knights and Brutes as Tanks, with their gear).
- **Tank attributes** blend the two: Hardness 44, Viscosity 18, Dexterity 14, Might 46, Luck 18, Elasticity 20 (160 like every class). Its action is the high jump (the old charged jump); the shield bash stays every class's and is no class's action, so the runner always runs it.
- **Upgrades are counted by the action** (`ClassAction.upgrades()` from the level) and kept in its resource: numbers in exports, names for the cards. One shared `damage_factor()` hook gives the Ranger its air damage without a status or a stat refresh every time it leaves the ground.
- **The dash through enemies** adds collision exceptions for what it meets (dummies and pots stand on the world's layer; strawmen already let players through) and removes them when the dash ends; each enemy is hit once per dash, through `Hit.make`.
- **Lower gravity scales all of it,** rising and falling, so the Ranger jumps higher and longer; `fall_multiplier` stays for slow fall, which a status sets.
- **The Whistle reuses what the trophies were built on:** a status with an effect. Its two statuses carry a copy of the Pill Bug's or the Lantern Moth's `PetEffect` for 20 s, so their visual, card numbers and tier scaling come for free. The trophies, their spells, statuses, spirits and the turret's spirit model were deleted; the strawman's model stays, the strawman wears it. Gobshas now wants 4 Fizzy Jellies for the Pill Bug.
- **Resting regeneration is in `AttributeConfig`** (3x), written into players' stats like the base rates, so the neutral test config keeps 1x and enemies are unchanged.
- **The Blunderbuss scatters with its own seeded generator,** so critical-hit sequences stay as they were; spread 12° → 9°, the outer pellets between a quarter and all of the way out.
- **Pointer and icon are made without image files:** the pointer is drawn from a text pattern in code (`MouseCursor`), the icon is an SVG of rects (it replaced Godot's default icon).
- **Not done:** the character sheet does not list the upgrades reached (the class cards do); the torus body stays unused.

## 2026-11-30, the estate's tilt, z-fighting, icons, the look, a bash for all, Gobshas (round 23)
User's choices:
- every class can shield bash, for a flat cost and flat damage plus Might, with the push from that damage; the Knight's bash is the same as everyone's ("same bash for all");
- the Mace makes its target Weak (25% less damage) instead of stunning;
- Gobshas (no longer Gobšas) is a snake without limbs on a rag of wares; talking to him opens a box with his portrait and two choices, named **Barter** and **Combine** so they are told apart;
- damage numbers on the screen, one size at every distance; pots stay broken; a warp stone home; dropped items arc out of whoever drops them; special slots only for the moves there are.

Details:
- **The wrong-way tilt in the estate was the markers, not the ground.** `GameShell._enter_tree` copied the spawn's and arrival's whole transform onto the player, and both estate markers are turned (180° and 90°). `BlobVisual` becomes top-level in `_ready` and keeps the turn it has then, so its world-space lean was applied in a turned frame: walking leaned it backwards or sideways and slopes tilted it into the slant. On the test map the spawn is not turned. The shell now places by position only; nothing read the player's turn.
- **The look stopped near dummies and pots because of prompts.** With the mouse captured, the GUI still hit-tests motion at the cursor, which sits in the middle of the screen; an item prompt (loot lies around dummies and pots) or the poke prompt standing there took it, and the camera read it in `_unhandled_input`. The camera now reads captured motion in `_input`, and world panel contents ignore the mouse. An earlier probe missed this because `push_input` takes window coordinates.
- **Z-fighting: a depth bias by layer, and no shared faces.** Floors were 2 cm above the ground and the runner 2 cm above the floor; vertex snapping's depth error is larger than that from about 10 m. Raising floors would have moved everything standing on them, so the toon shader got `depth_layer` (an instance parameter): a constant step in reversed depth, which in view space is a few cm at the character and grows with the square of the distance as the snapping's error does, staying under a pixel. Pieces of one material that shared faces (roofs, courtyard walls, pillars and beams, pedestal base and cap) now butt or sit inside each other instead.
- **Icons lost thin parts when shrunk.** A 1x3 weapon in a 1x1 cell was drawn at a third of its icon with nearest filtering, which drops whole columns: the rapier's blade vanished. Icons drawn smaller are rendered at that size with 8x multisampling, so sub-pixel parts stay faint instead of vanishing. Not done: drawing long weapons diagonally in square cells, which would make them larger.
- **Weapons are held edge first.** Models have their edge at +X, and nothing rolled them, so axes rested blade to the side and the right hand swung back first. A roll of -90° about the haft (blade to the front) at rest and in thrusts, throws and slams; swings across the body roll so the edge leads.
- **Steps met at an angle.** The step-up moved the body forward along the walking direction by the head-on distance, so at 45° it landed on the step's corner at 67°, steeper than a floor, and gave up. The distance is now measured across the face.
- **The bash is a second action every player runs** (`ClassActionRunner.bash`), skipped when the class action is a bash itself, so the Knight's runs once. Elasticity no longer changes it. 15 gloop, 15 damage times the shield's tier factor plus 0.4 per Might, push 6 m/s plus 0.2 per damage.
- **Weak is a status with `damage_dealt` -0.25**, which `Hit.make` already applies for players and enemies alike.
- **Damage numbers stay `Node3D`s** that float through the world, so everything that finds or moves them is unchanged; each draws itself on CanvasLayer 0 at its unprojected place in the pixel font (16, criticals and sums 24). Layer 0 is above the dithered picture and below the HUD and prompts.
- **Shots that stay are looks** (`StuckShot`): an arrow, bolt, knife, thrown Handaxe or card is left as its model where it touched a static wall or floor; a hitscan bullet leaves a decal. `ProjectileData.stick_time` (8 s, holes 10 s). Not in what moves (crates), since it would float.
- **The warp stone has no size** (sizes mean nothing for it), keeps its tier like a scroll, and is not needed in the estate. Using it emits `Player.warp_requested`; the shell travels, connected deferred so the stone is used up before the character is saved.
- **Gobshas's file keeps its name** (`gobsas.tscn`); renaming files was not asked. His dialogue is its own CanvasLayer at the end of the shell, so it takes Escape before the escape menu. Its portrait films the world live from in front of his face. The stall in the courtyard is gone; the rag of wares is part of his scene, with no collider.
- **Dropped items arc only in looks.** The item lies where it lands from the first tick, so pickups and saving are unchanged; only its model flies out of the dropper (0.45 s, 0.9 m high), and its loot light waits.

## 2026-11-30, the lean on slopes back, a Minecraft-like inventory, no air float, the 22 newer weapons (round 22, second part)
User's choices:
- the body's tilt with the ground comes back, without tilting the wrong way;
- the inventory goes back to round 21's arrangement around the character, with the smaller view, so the pet fits; the bag is 9 x 5, as wide as the hotbar; Minecraft's inventory is the model;
- hovering or dragging an item lights the slots it can go into;
- the air float is removed (balance);
- then the weapons: the 22 still missing from the user's list.

Details:
- **The body stands on the ground below its middle,** a ray straight down, not the collider's floor normal. That normal caused the wrong-way tilt: on an edge or a step lip the capsule's round bottom touches the corner, and the normal points from the corner to the capsule, away from what the body stands on. A ray from the middle sees the real face: the ramp's on a ramp, flat (or nothing, so world up) on a box edge. It replaces round 22's "the body leans around world up".
- **One grid of columns, as in Minecraft:** the bag's nine 24 px columns are the panel's grid; the hotbar stands under the bag in the same columns (its gap is gone) and the equipment slots stand on them too, except the hat, centred above the view. Round 21's arrangement: hat above the view, accessories under it, the right hand's weapon with hands, special and pet on the left, the left hand's weapon with the armor on the right. The view is 72 x 72. The hotbar moved under the bag, as Minecraft's does and as the HUD's sits at the bottom of the screen.
- **Lit slots use `Equipment.accepts`** (kind and class; a two-handed weapon only the right hand), not `Inventory.can_apply`, so a full bag or a swap does not hide where an item belongs: the drop target's green or red still tells whether letting go works. An item for another class lights nothing, beside its red background.
- **No air float:** melee in the air falls as before round 22. The held cone attack's float went with it.
- **Weapon numbers follow the old balance** and are placeholders: every normal attack deals 10 to 18 a second at F before attributes (the old weapons lay between 10.4 and 17.8), specials cost 10 to 22 gloop, and the two lines are on the slot's budget. A test holds every weapon to that band, so a new one cannot drift far.
- **The Club is a primitive of its own,** not the Greathammer with other factors (DESIGN's "log" example): its special throws hardest (knockback 18), which a factor cannot give.
- **Claws are one-handed,** so two can be worn and alternate like two daggers; the claw motion moves both hands anyway.
- **Tomes are two-handed and shoot like ranged weapons** (right click zooms), as the held-cone test's staff did; a held attack alternating with a second weapon was never tried. Wand and Tome reuse the Staff's bonk without gloop.
- **An element is the weapon's own attack** on a shared primitive (Staff, Wand, Tome), so the primitive stays one kind of weapon. The Fire Staff kept its numbers and does not burn. The Storm Staff chains to one enemy only, since its blast chains from every victim it hits.
- **Cards count held attacks by `WeaponData.hit_rate()`:** a tome shows 4 hits a second, and the upgrade arrow compares its real damage per second.
- **Drops:** every new weapon is in the dummies' table at weight 1, like the newest weapons before it.
- **Models** were written by a scratch generator from primitives (`BoxMesh`, `CylinderMesh`, `PrismMesh`, `SphereMesh`, `TorusMesh`), grip at the origin and the business end along -Z like the old ones; one material was added, `storm`.

## 2026-11-30, weapon primitives, scrolls in a hotbar of nine, air attacks, one-panel inventory (round 22, first part)
User's choices:
- weapons are built from primitives, so a boss katana can use the Shortsword's and a log the Greathammer's; the user's full list of 30 weapons, of which the 22 new ones are still to come;
- tomes are removed; scrolls are consumables in a shared hotbar of nine, cast with their Shift sequence, and their key only says to hold Shift; any class may cast one; it is used up unless Arcane Focus (wizard) is worn; cantrips are reusable spells for every class;
- air attacks float while hits land; any knockback ends it;
- physical resistance comes from Hardness, beside magic resistance from Elasticity;
- physical damage numbers are white, magic ones pale blue;
- shots fly straight with a trail; guns get a muzzle flash and impacts instead;
- the inventory goes into one 236 px panel with a smaller character view; Q drops the hovered item; weapon cards show a large damage number with what each attribute adds;
- the project moved to `D:\Glably\glably` and is a git repository on GitHub. After this part, the user ruled out parallel agents in this project.

Details:
- **The primitive fills only what the weapon leaves empty** (`WeaponData.primitive`'s setter), so the order of a file's lines does not matter, saves keep their ids and no reader of `weapon.primary` changed. The Maul keeps its id and is shown as "Greathammer".
- **Chains start in `Stats.take_hit`,** so melee, shots, hitscan and held attacks all get them without more code. Chained hits give no status and do not jump again. A sure chance rolls nothing, so the critical-hit sequences of existing tests stay as they were.
- **Stun uses presses up instead of deleting them** (`InputBuffer.consume_all`), since movement must never delete presses. It never touches knockback.
- **The float only slows falling,** and a push uses up the first-attack float, so a combo cannot be restarted in the air without a hit. Its script defaults are off; the numbers are in `movement_config_default.tres`.
- **Damage over time is never dodged and skips flat reduction** (`Hit.over_time`): otherwise every tick of a bleed would roll a dodge.
- **The muzzle is the hand:** `CombatController.HOLD` is shared with `HandMotion`, so the drawn gun and the shot cannot drift apart. The zoom is taken when an attack starts, so the throw arc agrees with the throw. Shots wind up from rest, because a gun raised in the windup was up to 0.2 m from its muzzle. The staff's muzzle is therefore its grip, behind the gem.
- **A held cone attack keeps `elapsed` at the end of its active time** and clears its hit list every interval, so it reuses `_hit_around` and every trait.
- **Scrolls keep their tier,** not a size: their tier scales their spell. They lost their stat lines, or nine scrolls in the hotbar would give nine times the bonus. The healing cantrip is Salve, since a Mend spell exists (Manual of Mending).
- **Old saves lose nothing:** a tome's written pages come back as scrolls in the bag, and a scroll worn as the special goes to the bag, by the rule for old stacks.
- **The pet's "behind" follows where the wearer goes,** not the camera, which swung its place 1.7 m when the camera turned. Its spring is nearly critical (damping 15), and a ray keeps it on the ground: it was 27 cm under the floor after a 6 m landing.
- (Replaced 2026-11-30 by the ground below the middle.) **The body leans around world up,** not the floor normal: the capsule on box edges gave normals of up to 50°, which caused the random slant.
- **The pet sits beside the character view,** not under it, so the panel fits 360 px. With Shift the worn card stands left of the hovered one, which keeps its place. The equipment stays visible while trading, as the panel has no room to free. Attribute names moved into the tooltip.
- **How it was built:** five agents worked at once in git worktrees. They hit the usage limit together and stopped for hours, and two merges broke a test file, which hung the headless run. Since then the work is done by one agent, and tests run under a time limit.

## 2026-11-29, the character view back in the inventory, cards by best practice, compressed docs (round 21)
User's choices:
- the inventory goes back to a view of the character inside the panel, which the user named the big pain point;
- a live camera rather than a model copy;
- equipment and bag together at the right edge;
- Shift to compare;
- the description at the bottom of cards;
- no cards while dragging;
- upgrade arrows on bag items.

Details:
- **Why the view is back.** Since round 13 the slots stood around the real character, projected from a close camera. Every change of camera, size or screen width moved them, and the cards had no fixed place: the inventory needed four designs and the cards five places. A panel at a fixed place ends that. It replaces round 13's "the inventory shows the real character" and "the slots are drawn around the body", round 16's "the close camera follows a change of size slowly", and round 19's "cards stand beside the item".
- **A live camera, as on 2026-11-25:** a second camera on the real character, on its own render layer, so it cannot show something different from the game (hands, squash, cloak, pets). It has its own ambient light, so dark places such as the estate hall do not darken it too much.
- **Seen from the front,** like the statues and slot pictures, so each weapon slot stands beside the hand that holds it: the right hand's on the left.
- **Hold Shift to compare (Diablo 4).** At 640 x 360 the panel leaves about 200 px, room for one card of 158 but not two. The hovered card already shows every change in green or red, so the worn card is shown on demand, over the equipment column. Shift is free in the menu (casting is off), and Shift with a click still uses consumables.
- **Upgrade arrows judge by item value points** (the budget's own measure), and weapons by the damage per second of their normal attack. Sets, effects and specials are not judged, since points do not cover them, so the arrow is a hint and not a verdict.
- **The description comes last:** numbers first, flavour last, as in Diablo and Path of Exile.
- **No cards while dragging:** only the green or red target shows, and nothing covers where the item goes.
- **Beside the open inventory the slots of the bottom bar sink** and the two blobs stay. The slots no longer fit beside 440 px, and the panel has the hotbar anyway.
- **Docs:** the game data moved from PROJECT_STRUCTURE into `docs/DESIGN.md`, which is read when needed, so less is loaded every session. STATUS lists what is done by system instead of by round.

## 2026-11-27, prompts on the screen, pedestals, full looks, giving up, game over, graveyard (round 20)
User's choices: interaction prompts belong on a UI layer; consumables do not stack after all (balancing); every wall jump before landing costs one more time the price; jumps in the air rise in pitch without end; holding E while down gives up at 5x speed; a game over screen with the character's records, the main menu and Quit; a graveyard of the last ten characters, showing only level or renown; cards show the renown instead of the level once there is any.
- **Prompts are drawn on the screen at the thing's place,** not as quads in the world (`WorldPanel.on_screen`, a `CanvasLayer` on layer 1 with the HUD). They are no longer hidden by walls, bodies or the slime, and are not dithered. **Nameplates and enemy bars stay in the world:** they are not about something to do, and being hidden behind walls is right for them. Prompts also hide while the player is down.
- **Consumables do not stack:** `ConsumableData.MAX_STACK` is 1 and `stacks_with` is false while it is, so every jelly and ooze takes a cell and a hotbar slot of its own. The stacking code stays behind that constant instead of being torn out of inventory, trades, merchants and saves. **Old saves lose nothing:** a stack comes back as that many single ones (at most the old 6), the rest anywhere in the bag, or on the ground if it is full.
- **Steps up to `step_height` (0.35 m, the lowest vault) are walked up.** After a move on the floor that a steep face no higher than that stopped, the rest of the way is tried again from a step's height and the body is put down on top, with its speed. It goes far enough forward to land on the top and not on the rounded edge of the capsule, which would count as a wall and drop it again (at most about 0.15 m more than the tick's own way). Physics objects are never steps.
- **+ and - zoom the map on any keyboard:** besides the keys next to Backspace, the keys that say + and - in the layout, and the number pad's.
- **The wall jump price rises per jump since the floor,** not per wall: a wall slide or a double jump does not reset it, landing does.
- **Giving up needs a fresh hold.** Interact held from before going down (helping someone up, say) does not count until it was let go once, so nobody gives up by accident.
- **`Player.perishing`** is emitted before the character is reset, so the slots can write down what it was (`CharacterSave.dict_of`) for the game over screen and the graveyard. The screen replaces the slots opening after death; its Main menu leads to Play and the slots as before. Leaving while down also buries the character.
- **The graveyard lives in the same file as the slots** (`"graveyard"` next to `"slots"`), whole characters as `dict_of` wrote them, so it can show more later without a new format. Every write keeps the other part.
- **Statues and slot pictures show the full look:** body at the size Might gives (worked out from class, level, oozes and gear, as `refresh_stats` would), a complete set's body, hat, accessories, gloves or slime hands, weapons. Placed like `EquipmentVisual` places them on a resting body; no pets, trails or sparks.
- **Using a pedestal opens the slots;** Escape then goes back to playing instead of to the title.
- **Impacts are shown at what is hit,** like hit sounds: `Stats.struck` tells where a hit came from, and `HitSounds` shows an `Impact` (motes in the damage type's colour, flying back towards the source, more for a critical hit) with a low knock, on top of the hit sound. Hits from nowhere (damage over time, the ground) show none.
- **The slam is heard when it strikes** (`AttackData.sound_on_strike`), with a deep thud of its own; its long windup made the old whoosh at the start sound early. The Brute's charge hums and rises with the charge, and a charged jump launches with its own sound instead of the jump.
- **The slide is a soft brush:** plain filtered noise with a slow swell, 10 dB quieter, without the ringing filter that made it whistle.
- **Streaks of dashes and jumps face the camera** (`Streak.add_facing`): each piece is turned every frame across both the way the streak goes and the line of sight, so a dash straight away from the camera is still seen. Swing trails keep their real edges, the blade.

## 2026-11-27, Glably's Estate, Gobšas, pets on the ground, cards beside items (round 19)
User's choices: the lobby is called Glably's Estate; characters are chosen with the camera on three pedestals and slim cards below them; Gobšas offers fixed swaps and a trade-up; the player, camera, HUD and menus move into one scene shared by both maps (this reorganised the test map, with the user's leave).
- **One shell for every map.** `game_shell.tscn` holds everything that is the same in each map, so the estate and the testing grounds cannot drift apart. It is a `Node3D` at the origin, because code that spawns things under the player's parent expects a 3D parent (a puddle of a thrown flask did not appear under a plain `Node`). Tests reach its nodes as `Shell/...`; `player.get_parent()` is the shell now, so tests that meant the map use `t.map`.
- **Doors need E.** A door that is walked through would throw tests and careless players into the other map. Travel saves the slot, changes the scene and plays the slot again where the door leads in; the character arrives whole (full health and gloop, no statuses), like any loaded character. Not simulation: online, a server would move players itself.
- **The estate is the main scene,** with the title over the hall; the test map stays what the tests load. A new map only needs its world, a spawn and the shell.
- **Characters are chosen on pedestals,** each showing its character as a turning statue (the same model as the old card previews, now built by `ClassPreview.build_model`). The one being played walks around instead of standing there. Whoever is chosen starts on their pedestal, and respawns there.
- **Gobšas's swaps are resources,** four to begin with (jellies for accessories, a trophy for the Pill Bug, oozes for the Lantern Moth), so they can be changed without code. He takes from the bag and the hotbar, never what is worn, and the smallest jellies first. The trade-up takes whole items of one tier from the bag and rolls the next tier from the dummies' loot with his own seeded generator.
- **`Inventory.exchange` is the only new way for items to move,** next to `apply` and `swap`: it takes counts and puts the new item in like `pick_up`, all or nothing. A failed swap changes nothing, also when the bag is full.
- **Shift and a click use a consumable** from the bag or the hotbar, and no longer equip (a right click still does). `InventoryCommand.USE` was appended, so old numbers keep their meaning. The hotbar carries it out with the usual wait; `Inventory.apply` refuses it, since its match would otherwise take the item away and use nothing.
- **Pets find their own ground,** as simulation (rays against the world only, so it is the same everywhere), so their hits come from where they are seen. They float beside a wearer in the air instead of waiting on the ground below, and follow on a spring that overshoots a little.
- **Pet attacks are parts of the card** with rows like weapons (damage with what attributes add, rate with the wearer's attack speed, chance with the wearer's Viscosity, per attribute), not sentences.
- (Replaced 2026-11-29 by the view in the panel.) **Cards stand beside the item, not the mouse,** and stay where they are while the same item is hovered, with the tops of both cards level, so the eye does not chase them.
- **The swing streak stood at the spawn's offset:** its node is `top_level` and kept the player's place at start, while its ribbon was given world positions. `Streak` now stands at the world origin. Pot pieces were added to the world before being placed; they now burst as a child of the pot itself.
- **One dash in the air** for the rogue; the ground, a wall slide or a vault gives it back, like the wizard's second jump.
- **Left out for now:** the wall-jump pair of the parkour course (the course is steps, a beam and a vault), Gobšas walking or speaking, quests by deeds rather than items, music in the estate.

## 2026-11-27, sound from the player, creative menu, pets, damage sums, oozes by size, pots (round 18)
User's choices: the sum of damage stands above each enemy; the weapon cut halves base damage only; oozes merge only with the same attribute; melee gets a dry whoosh and an animated trail, other sounds get slimier as I see fit.
- **The listener sits at the character, not at the camera.** Godot adds the distance gain to a sound's volume before `max_db` cuts it, so a quiet sound near the camera came out much louder when zoomed in. With the listener at the player and `max_db` set to each sound's own volume, nothing is louder than set, and only distance from the character matters. Panning still follows the camera's turn. All sounds in the world got 3 dB, which the camera's 7 m used to give.
- **One slide loop for ground and wall,** started and faded by `PlayerSounds`, so a slide never begins with a hit. Landings are by vertical speed only, so landing into a slide is soft unless the fall was hard.
- **A ringing filter and a loop in the chip** rather than sound files: the slimy splats and gurgles come from a resonant low-pass sweeping down, the wind from slow filter wobbles in a 6 s loop. The wind runs at 4000 samples a second, since it holds nothing higher, which makes it a third as costly to render.
- **The damage of a hit, not what was left,** is what `Stats.damaged` tells now, so the last hit no longer reads 1. Records still count what was really lost.
- **The sum shows from the second hit,** since for one it would only repeat the number.
- **Oozes have sizes with 1 to 7 points,** so two Small oozes make exactly one regular one. Old saved oozes were tier A and are now Large (3 points); nobody had many yet. What does not fit the class maximum is lost when eaten, as with a full jelly.
- **Pets are three lines of 30 points** plus the buddy, so the value check covers them like any other item. Their attacks reuse the helper code of spirits; their special chance uses the same curve as dodge, so 200 Viscosity give 50%.
- **A pet's size is only looks.** It does not change reach or what it hits.
- **Helpers and turrets leave pots alone,** or sentries and pets would break every pot near a fight.
- **The creative menu stands alone,** to the left, and closes the inventory, instead of living inside it; it is debug code and may give items, through the same `pick_up` and `wear_from_ground` as everything else. The map's 60 pickups are gone, and eight pots stand where some of them were.
- **Consumables picked up go to a free hotbar slot,** as Q already did: the `Interactor` moves them there with an ordinary `InventoryCommand` after `pick_up`, which itself still fills the bag, so loot rolled into the bag by code, trades and tests are unchanged. Stacking onto an equal one still comes first.
- **Quitting waits for the sounds to stop** (0.15 s and three frames). The wind loops for as long as the map lives; without the wait the audio server kept its last playback and Godot reported a leak at exit. Closing the window therefore no longer quits at once but through `CharacterSlots.quit`.

## 2026-11-27, sounds (round 17)
The user offered Magnific's sound library at a lower bitrate, or a programmable sound generator for chiptune sounds.
- **A sound chip of our own.** Its sounds are a few numbers each, so there are no files to store or license and nothing to pay for, and they fit the rest of the game, where nothing is a texture file and patterns are procedural. The numbers live in resources like every other tuning value.
- **Rough by design:** 11025 samples a second at 8 bits. Godot smooths them on playback, much as the PS1 smoothed its own low-rate samples.
- **Every sound uses all its 8 bits** (it is made as loud as they allow when rendered); how loud it is heard is only `volume_db`. The volumes were set by measuring loudness, not by ear: frequent sounds (jumps, menus) quieter, hits, critical hits, explosions and levels louder.
- **Hits are heard at what is hit, not from the attacker,** so hits of projectiles, helpers, zones and enemies sound too. Damage under 1 (most damage over time) is silent.
- **A sound plays at most once a frame.** Many hits at once (pellets, an explosion) or many slots changing at once (a new class, a loaded character) make one sound, not a pile.
- **A level sounds only when it rises by one,** so loading a character or the highest level (F7) is silent.
- **Left out for now:** music, footsteps, statuses, projectiles hitting walls, the strawman's swing (its hit on a player is heard), trading.

## 2026-11-27, inventory view, pace by attacks per second, item redesign, soft caps, aiming throws, bars, sparks (round 16)
User's choices: the character stands in the middle of the free screen and the view no longer turns; item cards stand away from the mouse; a pace is a number of attacks per second (normal 2) and every weapon keeps its damage per second; the redesign adds two body armors, two hand items and physical and magic damage; dodge and the other caps become one smooth curve, 50% at 200 points. The user's slot rules for regular items are kept in PROJECT_STRUCTURE and in memory.
- **Pace sets the rate of the normal attack; the timings only give the shape.** The special and fallback run as much faster or slower, so a weapon keeps its rhythm. Normal is 2 per second because most weapons were near it; the other rates are the user's shares of it.
- **Paces as given:** Dagger very fast; Short Sword and Twig Bow normal; Fire Staff, Crossbow, Kicking Crossbow, Flintlock and Maul slow; Blunderbuss sluggish. Each weapon's damage, scaling and gloop costs were multiplied by 1 / (old duration x rate), so it deals and spends per second what it did, and damage per gloop stays. Gloop costs were rounded to whole numbers.
- **The pace has its own row on the card.** As a note beside the attacks per second it did not fit a card's width.
- **One curve, `raw / (raw + half)`, for dodge, magic resistance and damage reduction.** Half is 1, and attributes give 0.005 per point, so 200 points give exactly 50% and gear adds to the same raw share. It is smooth from the first point, so a class at its maximum dodges less than before (Marksman 30% to 20%); that was the user's pick over keeping today's values. Critical chance still stops at 100% and flat reduction still leaves a fifth of a hit: those are no caps on a share that could pass all.
- **Might's size has the same kind of curve** (growth 2.12, half 186): 1.35 at 50 Might, 2 at 200, under 3 ever. The Brute at its class maximum is smaller than before (1.5 to 1.35), and the Totem's 20 Might add less. A curve rather than a lower factor, because 200 and more can be reached with oozes and gear.
- **The slot rules fit the value budget.** A line may mix stats, so hats give 15 armor and 10 points of their own stat in the primary, and a pure armor (Tin Barrel) gives armor in every line. Every line is still worth the slot's budget, so the check of every item at every tier still holds.
- **Physical and magic damage** are shares in `Hit.make`, by the hit's type, like damage dealt. Magic is fire, frost, lightning and arcane (as for magic resistance); poison counts as neither. 1.5 points per %, less than attack speed, which helps every hit.
- **New items** (Tin Barrel, Moss Shawl, Spiked Mitts, Oven Mitts, Rubber Band) drop from dummies and lie in a new row in the test map. The Rubber Band is the user's example of three accessories of one attribute.
- **The arc is only shown while aiming** (the right button held), and only to the thrower. It steps the throw tick by tick with the same order as `Projectile`, so the ring is where the flask lands; the test checks it against a real throw. The flask's speed and gravity stayed: with the arc it is predictable.
- **The puddle shows its reach** with a darker rim at exactly the zone's radius (it used to be drawn 10% larger), and fades in and out.
- **Enemy bars hide at full health without statuses,** so the dummies around the spawn do not crowd the view. Bosses always show theirs.
- **Sparks are looks only**, so they use real randomness, and never show on a hidden (cloaked) player. Consumable slots never spark.
- (Replaced 2026-11-29 by the view in the panel.) **The close camera follows a change of size slowly,** and the slots around the character use the same size, so neither jumps.

## 2026-11-26, weapon pace, a new class without oozes, saved characters (round 15)
User's choices: five paces (sluggish a quarter, slow half, normal as today, fast 150%, very fast double); with two weapons each hand swings at its own pace; leaving the game while down ends the character.
- **Pace multiplies the weapon's own timings,** like attack speed, instead of replacing them. Today's timings already differ a lot (a dagger stab 0.26 s, a maul swing 0.9 s), so they are what "normal" means for each weapon, and every weapon stays normal until someone sets another pace. A slow maul would swing in 1.8 s.
- **The factors are constants, not tuning.** Their names are the factors the user gave; a different number would need a different name.
- **Each hand its own pace.** A swing runs at the pace of the weapon making it, so a fast off-hand speeds up every second swing. It needs no rule about pairs, and a weapon feels the same in a pair and alone.
- **Attacks of specials run at normal pace,** primed ones too: a hook from the Grapnel does not get the bow's pace. They have their own timings.
- **The ooze bug:** a new class made a new character at level 1 but kept the oozes eaten and the records; only perishing cleared them. Every new character now starts in one place (`Player._start_character`), which also tears down the old character's builds.
- **Three slots in one JSON file in `user://`,** not a ConfigFile: `ConfigFile` reads `Object(...)` back as an object, JSON only gives plain values, and the file is untrusted. Items are kept by id and tier index, slots by name, so adding a slot or item does not shift old files.
- **A slot that cannot be read is kept,** shown as such and only emptied by Delete. During development an item or class may vanish; a character must not disappear with it, so only an unknown class makes the slot unreadable and unknown items are left out.
- **A saved character comes back at the spawn and whole.** Health, statuses, builds and the place last a life, not a character.
- **Saving while down is skipped, leaving while down perishes.** Otherwise quitting would escape permadeath. The main menu does not count, because the character stays in the world (the game does not pause) and may still be revived.
- **Choosing the character being played just goes back to it,** without loading it again at the spawn.
- **Restoring items is a new way in** (`Inventory.restore`), next to `pick_up` and `wear_from_ground`. Worn items use `wear_new` and `apply` like starting items, so the slot rules still decide.
- **Perishing opens the slots, not the class selection,** so another saved character can be played.

## 2026-11-26, faster projectiles, hitscan guns, Blunderbuss, the hook's line (round 14)
- **The line of hooks was stretched along the world's Z axis** (`Basis.scaled` scales world axes), so it was right only when shooting north or south. It is now stretched along itself, hidden until it is first placed, and stays while the hook pulls.
- **Projectiles are 1.5 times as fast,** which is my choice of "faster". Gravity grew by 2.25 so arcs and where things land stay the same, only sooner; hook lifetimes shrank so their reach stays.
- **Guns are hitscan, nothing else is.** Bows, crossbows, cards, fireballs, turret and sentry bolts still fly, so their projectiles stay dodgeable.
- **Hitscan reaches 60 m for the pistol and 22 m for pellets.** Without a limit a pistol would hit anything in sight.
- **The shotgun is called Blunderbuss,** to go with the Flintlock: seven pellets of 7 in a 12° cone, slow to reload. Up close it hits harder than the pistol; further away fewer pellets reach.
- **Sweeps also cast a ray along their middle.** The faster Chain flew through the strawman: Godot's shape sweep missed its capsule while a ray along the same path hit.

## 2026-11-26, menus around the character, HUD at the bottom, renown, sizes, item value (round 13)
User's choices: health and gloop as round jelly blobs beside the hotbar, made larger after the first look, with experience as a straight line over the slots; the four stat lists go with the records into Statistics in the escape menu; Void+ is worth 8 times F (Void 6.8); percentages grow on the slow curve and what they miss goes into flat stats; item lines can be any stat and F keeps today's value; the slots sit at the body parts around the real character.
- (Replaced 2026-11-29 by the view in the panel.) **The inventory shows the real character, not a second camera.** The camera comes close and turns around it on the arrow buttons; only the picture turns, `yaw` (the aim) stays, so the character does not turn with the camera and moving still works.
- (Replaced 2026-11-29 by the view in the panel.) **The slots are drawn on the screen around the body's projected middle,** not as panels in the world. Drag and drop between slots and bag needs one control; the camera keeps the character in the same place, so the slots do not move once it has arrived.
- (Replaced 2026-11-29 by the view in the panel.) **The character stands at the left of the free screen,** so the card of a hovered item fits between the slots and the menu. The card of what it would replace still stands to its left and covers part of the slots while comparing; at 4:3 the first card does too.
- **During a trade the slots around the character are hidden.** Worn items cannot be offered, and the offers need the room.
- **The Round Shield gives magic resistance first, armor only from S.** With armor first, a knight started with 30 armor and blocking with gloop became hard to read.
- **The Borrowed Shell gives armor strength first,** because the Dented Bucket already gives armor first, and every hat does something of its own.
- **Attributes are green above class and level, red below,** compared exactly, not rounded: a C hat with 0.7 Might is green although both show 13.
- **Renown costs what level 19 to 20 took (3085),** and experience past level 20 that does not fill a point is kept towards the next one.
- **Item value is points:** health, gloop and armor 1, per second 25, an attribute point 5 (what `AttributeConfig` makes it give), percentages 1 to 6 per % by what they do. The F budget of a slot is what its items were worth on average; Glow Bead (60) and Frying Pan (16) were the far ends.
- **Each line is written as the whole F value.** The tier gives the factors (primary 1 to 4, secondary 0.14 to 2.2 from C, tertiary 0.25 to 1.8 from S), which add up to the tier's value. So one table in the tier files decides all items, and a check can prove every item's value at every tier.
- **The primary keeps growing at about the old multiplier** (4 at Void+). The new value comes from the second and third line, which matches "1, 2, 3 stats" without numbers that explode.
- **Weapon scaling now grows with the full multiplier,** not its root. At level 20 most of a hit came from attributes, which grew only 1.9 times; that is why Void felt weak. A Void+ Fire Staff now hits a level 20 wizard's fireball for about 154 instead of 84, and brings Viscosity of its own.
- **Below C a percentage primary loses a little** (up to 19% at D), because there is no flat line yet to give it to. Giving it to the secondary would make that line appear early.
- **Consumables have sizes, not tiers.** Pairs of tiers already share a colour, so the colour still says how good it is; the tier mark goes. They drop only as the lower tier of a pair, so equal sizes always stack. Amounts grow with the value of that tier (40 to 273 for a red jelly); buffs last longer instead of getting stronger, so move speed cannot pile up.
- **Oozes have no tier or size,** and a plain frame. Inside they stay A, which only their light on the ground shows.
- **The large map is gone;** + and - zoom the minimap (10 to 45 m), and the mouse wheel no longer does.

## 2026-11-26, oozes, records, permadeath, menus (round 12)
User's choices: oozes come on top of levels, up to double; the first practice boss drops them; the stats subtabs are clickable; death is permanent, but an ally can revive within 30 s by holding E (3 s, back with 30% health and no armor); falling off the map ends the character at once; enemies leave the downed alone; a gone character becomes a new one of the same class, back at the class selection.
- **The ooze cap is the class maximum, not a fixed number.** So the Marksman needs 50 oozes of Dexterity and only 12 of Might, as asked.
- **Oozes are consumables in the hotbar,** not a new kind of item. Stacks, the hotbar, trades and cards work without new code. A full attribute does not waste one.
- **Oozes are always tier A** (`LootEntry.quality`), and the tier does nothing else for them: one point is one point.
- **The big ooze is a strawman with other numbers** and a group, not a new enemy script. A real boss can replace it later; the group `bosses` stays.
- **Its hits throw (14).** A boss that only does damage would not be this game; strawman hits still do not throw (`knockback` 0).
- **Distance counts on the ground only,** and not in steps over 2 m, so a respawn, a teleport or a long throw is not walking.
- **Damage dealt is what armor and health lost,** not the hit before reductions, so dodged and blocked hits count nothing.
- **While down, the player still falls** but cannot do anything else.
- **`queue_respawn` stays as a teleport** for tests and the debug reset. Only perishing resets the character.
- **The escape menu does not pause the game,** since others will be playing online. It only takes this player's controls.
- **The audio settings change buses** (Master, Music, Effects). Sounds play on Effects since round 17; the menu says there is no music yet.
- **Settings are not simulation.** `GameSettings` is static and saved per machine. The server never sees it.

## 2026-11-26, map floors, pistol, two-handed holds, stat tooltips (round 11)
User's choices: floors are marked in the level; the Flintlock becomes a 1x2 pistol; two-handed melee weapons are held with both hands on the handle, in front of the body.
- **Floors are boxes in the level, not guessed from the player's height.** Cutting the map at head height hid tall walls and platforms in open ground.
- **Inside a floor the rest of the map is dimmed, not hidden,** so the way out stays readable.
- **The map was measured before it was changed.** The largest part was finding the items to mark every frame, not the rays. Marks now come from a list that is rebuilt only when something changed.
- **Two pistols take turns,** like any two weapons. Damage stays 30; the pistol is a choice of hands, not of strength.
- **The second hand sits exactly on the weapon,** without a spring. A spring lagged behind in swings and looked like a third object.
- **The staff counts as ranged,** so its hands sit apart on the shaft.
- **Tooltips read the same sources as `refresh_stats`,** so they cannot drift from the real numbers. Attribute tooltips are computed from `AttributeConfig`, with no number written into the text.
- **Size counts from 90%,** its base, so Might shows only what it adds.

## 2026-11-26, third specials (round 10)
User's choices: Knight = Horn taunts, Reliquary weakens enemies, Banner buffs allies (planted); Chain pulls in; Grapnel hooks, then slow fall; Marked Deck is magic with three spells, one of which marks.
- **The Knight's three were re-cut, not added to.** The Horn lost Rally to the Banner and now taunts; Knight's Seal became the Reliquary with the same effect (its status is still called Sealed). This fills the missing "draws enemies onto himself" role without a sixth class.
- **The Banner keeps rule 5.** It rallies (attack speed); nothing about it touches knockback.
- **Taunt follows the taunter anywhere** for the strawman, but turrets only shoot what they can reach and see.
- **The Banner is a mending post without healing** (`mending_post.gd` with a status), instead of a new script. Its Rallied lasts 2 s, refreshed every second.
- **The Deck: Card, Fan, Call.** Marked is +15% damage taken from everyone, so marks help allies too. Call ends the mark after its hit, so that hit still gets the 15%.
- **Every card of a fan rolls its own critical hit,** like every pellet would.
- **Chain and grapnel use one throw that aims at a point** (`Knockback.throw_to`), with the body's own gravity and whatever it was doing cancelled. Aiming a push at a point needed this; plain speed overshot crates and undershot players.
- **The chain pulls allies too, without hurting them,** like every push in the game.
- **Slow fall also lowers the highest fall speed,** or Aloft would not catch a fall that is already fast.
- **A hook that lands nowhere does nothing, and its gloop is gone.**
- **Item cards list a status once,** even if two moves give it (Card and Fan both mark).

## 2026-11-26, hotbar, statuses, specials, Marksman
User's choices: ten specials now, the third of each class next round; every slide jump costs speed; Q puts the old item into the bag, or on the floor if it is full; consumables are instant with one second of shared waiting, stacks of 6; scrolls written into a tome keep their tier and stay forever; the pact only works with empty hands; trophies are made of one kind and drop from that enemy; one simple walking enemy; bow and gun now; ponytail as a text file only.
- **The special decides the role, not the class.** Five classes with three specials each cover melee, shooter, caster, minions, poison and support (Last Epoch has the same 5 x 3). Third specials agreed for next round: Wizard Chalice (healer), Rogue Marked Deck (quick magic), Knight Banner (holds ground), Brute Chain (thrower), Marksman Grapnel (shoots in the air). Still missing: someone who draws enemies onto himself, and a fighter without weapons; neither needs a sixth class.
- **The Banner must not weaken knockback.** "Cannot be thrown" would break hard rule 5. Unless that rule gets an exception, it only makes armor grow in combat.
- **The tome starts empty, the Fireball scroll lies in the bag.** Pages are final, so a tier F Fireball already written in would block a page forever.
- **No spell twice in a tome, not even a better copy.** Otherwise a tome could hold the same spell three times and the five special slots would fill with copies.
- **Two more scrolls (Frost, Sparks).** With one scroll a tome would have nothing to hold. Frost brought the damage type frost; the pact brought arcane. Both are magic.
- **Consumable slots are `Equipment` slots.** Every command, check, snapshot and trade rule works for them without new code.
- **Stacks only of the same item and tier.** Otherwise using one would have to pick a tier.
- **A jelly that would do nothing is not used.** "Not needed now" instead of wasting it at full health.
- **Specials give attributes only above F** (`multiplier - 1`). At F they just do their thing, as asked. Durations and reach never grow with the tier; damage does, like everywhere else.
- **Being hit does not end invisibility.** Only attacking or time does. Otherwise any stray hit would cancel the cloak.
- **The sure critical hit belongs to the attack that ends the cloak,** and to no later one.
- **Poison is no hit.** It cannot be dodged, blocked or reduced, but a kill by poison counts for whoever poisoned.
- **Again means a fresh time, never a stack.** Easier to read on the HUD and impossible to pile up.
- **Two builds per player, of all kinds together** (Risk of Rain's Engineer has two turrets, Deep Rock's sentry one or two). A third replaces the oldest. They vanish with their owner.
- **The sentry is the practice turret** with a team; it looks for enemies of its team instead of players. Its hits are made in the owner's name.
- **Spirits of trophies are statuses that run a `MinionEffect`,** like Rainman's clouds. No new kind of helper was needed.
- **Slide jumps keep 60% of the speed above walking speed,** also within 0.3 s after a slide, so letting go of crouch first does not avoid it. Slide hops now end at 8.8 m/s after 2 s, against 15.5 before. Only the Marksman keeps everything.
- **The Marksman's action is always on.** A class action may now give bonuses (`ClassAction.bonuses`), scaled by Elasticity.
- **The strawman is only on layer 4.** Players pass through it, so it cannot block a path or be stood on.
- **Every tier glows, F included,** and the glow on the ground has the tier's colour. The user found the glow too weak.
- **Nameplates lost their plate.** Name, level and a thin bar; numbers only within 6 m.
- **Q says "Equip".** It also puts jellies into the hotbar, where "Wear" sounds wrong.
- **Pages of a tome show their tier as a mark,** not as a letter in brackets, which did not fit beside the damage.
- **The bars at the bottom sink while the casting panel is up,** since nothing on them can be used then, and move aside for the open menu.
- **Gamepad:** d-pad for jellies 1 to 4, right stick click for Q. The fifth jelly has no button there yet.

## 2026-11-25, armor, set buffs, item cards, interface in the world, another player
User's choices: Luck and Might weakened; armor only from gear; class limits only on specials; full trade window; armor on top in the health bar; two cards beside the bag; patterns of armor are not shown on the character; Rainman replaces the free wall jumps.
- **Armor is a second pool, not a reduction.** At 0 Hardness a point takes exactly one damage, like health; +2% per point of Hardness. Share reduction on gear is gone except for 3% on Baggy Skin, and its limit fell from 80% to 15%.
- **Dealing hits is combat too,** also the zaps of Rainman, and dodged and blocked hits. Otherwise armor would grow in the middle of a fight against something that cannot hit back.
- **Changing gear does not fill armor,** like health. Otherwise taking it off and on would.
- **Magic resistance is not reserved.** Only damage reduction and drops were named.
- **Special attacks without enough gloop do nothing,** instead of a weak version. Normal attacks are the weak version.
- **The bubbles went with the crystal.** They looked like smaller crystals.
- **Accessories are tinted less than the background,** by the depth of slime in front of them. With the full tint all of them were blue.
- **An opaque golden body hides the accessories.** They are inside it.
- **Buffs of sets are `ItemEffect`s,** like those of artifacts, so one runner handles both and a buff can do anything an artifact can. They are optional: the Trophy set has none.
- **Helpers hit what their wearer sees,** not what they see. A cloud may be inside a wall.
- **Free wall jumps stay possible as a stat,** but no item gives them now.
- **A pixel font, drawn in code.** Open Sans at 8 px is blurred at 640 x 360; compared side by side. No font file, like there are no textures.
- **Cards always stand in the same place, with the same order of lines.** Values of the worn item that the new one lacks are lines too. Changes through sets are listed apart, because they do not belong to the item.
- **No changes are shown against a full bag.** The comparison asks what wearing would do, not whether the bag has room.
- **Red background for other classes.** The rule that colour means the tier holds for frame, name and mark. Square tiers are red too, but never as a background.
- **The health bar is wide at the bottom, bulges and sloshes.** The user's example is another game's bar, to be kept in mind but not copied.
- **Panels in the world are quads at one texel per pixel,** not labels on the HUD and not tilted planes. Tilted text cannot be read at this resolution; a HUD label would not look like part of the world.
- **They stand beside the thing on the side away from the own body,** and move onto the screen at its edges.
- **The other player is a real `Player`** with another input source, not a lookalike. What works with it should work with people.
- **Other players have their own render layer.** The character viewer showed them when they stood close.
- **T asks, and T on the other side agrees.** Nobody is pulled into a window.
- **Offers stay in the bag until the swap.** Nothing has to be given back when a trade breaks off, and nothing can get lost.
- **Acceptances name the revision of the offer,** besides the lock of one second. On a network a change and an acceptance can cross.
- **Only items of the bag can be traded.** Worn ones have to be taken off first.
- **While trading, dragging an item out of the menu does not drop it.**

## 2026-11-25, tiers, sets, artifacts, skins, auto-attack, decal shadow
User's choices: 14 tiers instead of item levels; colour means tier, shape means kind of gear (gold and purple names would have meant two things each); Void+ is four times F; Might scales size and reach more; magic weapons cost gloop, with a weak free hit without; no limit on artifacts; the lowest worn piece gives the tier of a set; everything dropped vanishes after 5 minutes; artifacts have randomly rolled pattern skins with rare versions; complete sets change the looks; ten hats.
- **The tier raises base and scaling,** which reverses the rule that quality never multiplies scaling. Scaling and percentages use the root, or a Void+ Bark Vest alone would reach the limit of 80%.
- **Shields bash by the root too.** A bash spends all gloop, so the full factor would be 400 damage.
- **Scrolls: their tier scales their spells,** or a Void scroll would be an F scroll. The held weapon still does not matter.
- **Gear got attributes** (2 points each at F), because the tier should raise them and no item had any.
- **The tier never changes the effect of an artifact.** One found at F already plays differently, which is the point of artifacts.
- **The same artifact twice counts once,** like pieces of a set. Three Downhill Stones would multiply.
- **Every further shot of the Kicking Crossbow in the air kicks half as hard,** also after taking it off and on. With attack speed and a Baggy Skin it would hover forever.
- **`push_factor` never goes below 1.** Gear may strengthen knockback, but the rule that nothing weakens it stays.
- **Only an honoured press arms the repeated attack.** Reading the held button alone would let casting presses and the click that closes a menu become attacks.
- **While holding attack, a special attack can be asked for during the whole attack before it.** The normal 0.15 s would miss most clicks with slow weapons.
- **Wanting to block beats repeating,** or a Knight holding attack could never raise the shield.
- **Staff shots cost 6 gloop.** Replaces "free for now".
- **The shadow is a decal.** A plane turned to the ground normal floats over rocks and edges. A projected box in a transparent shader would be missing from the copy the slime reads. Decals are opaque-pass.
- **Render layers became exclusive,** because a decal paints everything that shares a layer with its mask.
- **The Void symbol is a hollow square whose sides slid apart, with a core that looks around.** The planned open five-cornered outline looked like a star at 7 pixels. It is drawn pixel by pixel.
- **Skins are cut out of an endless procedural pattern,** so there are no texture files and every number is a different piece. The number is part of the item and rolled by the seeded loot generator, so a server decides it.
- **The Trophy set was added** to show a set that replaces the slime. Its metal looks up a stepped gradient by the reflected direction, like the environment maps of the time.
- **Drop weights halve per tier** as a placeholder, until drop rates are decided.
- **Sets and artifacts do not drop yet.** They are meant for later enemies, bosses and events, so they lie in the test map.
- **F9 drops items, not F8.** A game started from the Godot editor stops on F8.
- **No packed arrays inside constants:** Godot 4.5.1 crashes when reading them.

## 2026-11-25, attributes, levels, class actions, Brute, loot
User's choices: sixth attribute Elasticity; growth automatic per class, highest level 20; Might changes looks and reach, not the collider; each weapon has its own mix; dodge and flat reduction with limits, not against the environment; bash = gloop x shield + Might; allies pushed but not hurt; simple loot now; experience from dummies and turret plus debug keys; crouch then jump for the Brute, two-handed maul, upright torus. Dexterity is only dodge, attack and move speed and scaling; Elasticity drives every class action, jumps and magic resistance.
- **No attribute reduces knockback** (user's rule: physics is the fun). A dodged hit still pushes, and the push skips `Stats` altogether.
- **Attributes become `StatBonuses`,** the resource items already use. One path into `Stats`, and gear can give anything an attribute gives.
- **Everyone has 160 points.** Classes differ in where they go, so balance is a question of what points are worth.
- **Level 1 is weaker than before** (about 70 to 95 health instead of 100) and level 20 much stronger.
- **A class action is a resource that runs as a copy per player,** instead of a definition and a separate runner script for each.
- **Only the Rogue dashes.** `dash_ability.gd`, `dash_config.gd` and `dash_config.tres` became `dash_action.gd` and `resources/actions/dash.tres`.
- **The second jump adds height to upward speed,** so pressing early wastes nothing, and it is kept as a normal jump right before landing.
- **Charged jumps are not cut** by letting go, because jump is only tapped there. With too little gloop they use what there is.
- **The bash hits at once,** without windup. All gloop is price enough, and blocking stops after it anyway.
- **A Knight without a shield has no action.**
- **The slide threshold stays 1.5 m/s above the own walking speed.** At a fixed 8.5 a fast Rogue could not crouch-walk.
- **Attack speed speeds up the attack's clock,** so hand animation and hit stay together. The distance of a lunge does not change.
- **The turret got health** for experience, and dummies and turret are one team, so stray bolts do not give experience.
- **`CommandArrows` draws jump, crouch and attacks as symbols.** Dots for all of them said nothing on the class cards.

## 2026-11-25, map, damage numbers, stats screen, wall slide
User's choices: explored map that turns with the camera, shows items, targets and other players, and opens large on M; damage types physical, fire and environment; critical chance as a seeded stat (5%, 150%); a fixed level per item (replaced by tiers); a read-only stats screen.
- **The map is felt out with rays** instead of a second camera or hand-made plans. It costs little, works for any level, and fits a later server that only sends what was explored.
- **The minimap is covered while the menu is open.** Both belong at the right edge.
- **Shift-click and right click do the same.** Shift is also the cast button, but casting is off in the menu.
- **Weapons swap by kind, not by level.** A shield never replaces a sword.
- **Wall slide no longer needs input,** is slower (1.4 m/s instead of 2.5) and lasts 2 s instead of 1.2. Walking off an edge does not trigger it, because moving away from the wall lets go.
- **A wall jump costs 8 gloop.** The chimney needs about four, so a full bar is plenty but not endless.
- **The shadow never disappears** (25% at 4 m and above), because height is read from it.
- **Number randomness is real,** because it is only looks. Critical rolls are seeded.
- **`StatBar` was replaced** by `VitalsBar` and `BarValue`.

## 2026-11-25, classes, shield, vault, knockback, inventory on the right
User's choices: class selection screen at start; explosions push the caster without damage; the shield blocks the front only; hands have no contact with the environment.
- **Same collider for every class.** The shape is only looks, so movement and hits are equal. Different hitboxes would be a separate decision.
- **A shield always takes the right button,** also for a knight with a sword, and also during the break cooldown. The sword's special needs the shield taken off.
- **On a break the rest hits health.** The request left open where it goes.
- **No attacks and no gloop regeneration while blocking.** Otherwise a block could be held forever against weak damage.
- **Holding jump near a ledge vaults, before a wall jump.** Not right after a wall jump or a push, or it would end on the same wall.
- **Vault reach is 1.5 m above the feet.** With a jump that is about 3.4 m in total.
- **Explosions push as if they happened 0.5 m lower,** so that they throw things up. Without it, a fireball at the feet barely lifted the caster.
- **Physics objects, their nudging by walking, and the practice turret were added,** because nothing could be pushed, and nothing attacked with a direction.
- **The character viewer is a second camera on the real player,** not a copy. It cannot show something different from the game.
- **Space does not confirm in the class selection.** A stray jump would choose a class.
- **Health regenerates at a flat 1 per second.** Replaces the earlier rule that health never regenerates.

## 2026-11-25, inventory, hands, combat
User's choices: left click alternates hands when dual wielding; simple stat bonuses; moving and jumping stay possible while the inventory is open; spells are performed when Shift is let go; dash is a plain double tap.
- **Nine slots.** The request said eight but listed nine.
- **"Must be dual wielded" means two-handed:** it needs both weapon slots and sits in the right hand.
- **"Held by an invisible hand" means no arm.** The hand blobs themselves are always visible.
- **Three weapons instead of one,** to cover one-handed pairs, two-handed, melee special and ranged zoom.
- **Training dummies were added,** because there was nothing to hit.
- **Inventory changes are queued commands applied in the tick,** with snapshot and restore. A server can validate them, and a failed move can never lose an item.
- **Commands match the end of the sequence, longest first.** A slip at the start does not ruin the input; a slip at the end cancels it.
- **The inventory cannot be opened while casting.** Opening it would let go of Shift and perform the spell.
- **A primed fireball has no time limit.** It is lost on death or when the special changes.
- **No self-damage, and melee and explosions need a clear line** to the target.
- **Custom spring hands, not RigidBody3D.** Easier to keep stable, and nothing physical can push the player. (They used to collide with the world; removed because they got stuck.)
- **Equipping does not heal.** A higher maximum only fills through regeneration or a reset.
- **Gear and bag are kept on death** for now.
- **Camera focus was raised** (0.9 to 1.75 m), so the crosshair clears the blob and a hat.

## 2026-11-25, camera, casting, momentum, slime and PS1 look
- **The blob always faces the view direction** (user's choice). This settles the old question of facing versus combo directions: key directions and view directions are the same thing.
- **The camera sends only `aim`.** Pitch, distance and collision are view only.
- **Spell tokens are key presses, not eight-way directions.** A double tap is then exact, whatever else is held. Diagonal spells would need chord detection.
- **Keys held when casting starts are not tokens**, and held crouch or jump carries on, so casting mid-slide keeps the slide.
- **Casting coasts** (`casting_deceleration`) instead of braking at full strength.
- **Dash exit speed is capped by entry speed, not by dash speed,** so chained dashes are distance, not acceleration.
- **No air drag, and air steering rotates.** The user wants momentum to persist. Perfect slide hops lost almost nothing until slide jumps began to cost speed (2026-11-26).
- **Crouching at 8.5 m/s or more slides on flat ground.** Before, landing from a slide jump dropped into crouch-walk and braked hard.
- **640 x 360** (user's choice). Scales evenly to 720p, 1080p, 1440p and 4K.
- **PS1 features kept:** low resolution, vertex snapping, 5-bit colour with the console's 4x4 dither matrix, affine warping (on procedural texels), vertex colours, subdivided surfaces, close fog, hard low-res shadows. **Left out:** missing depth buffer (popping polygons hurt platforming) and texel shimmer (patterns fade out when smaller than a pixel).
- **Dither covers the whole 3D picture.** The console dithered only shaded or modulated polygons.
- **Affine warping fades out near the camera,** where it would be extreme.
- **Floor patches use the same 2 m grid as the ground.** Otherwise vertex snapping makes them fight for depth.
- **Signs are upright billboards.** Text on the floor was unreadable from the new camera.

## 2026-11-25, movement prototype
- **Move direction is world-space in `InputFrame`.** The client applies the camera yaw, so the server never needs the camera.
- **History uses simulation time**, not wall-clock time, so client and server agree.
- **Flat floor velocity** (see ARCHITECTURE). Alternative was a separate slide velocity that has to be kept in sync with the body.
- **`floor_max_angle` is 50°**, so that the 45° ramp is safely inside. The unwalkable test slope is 60°.
- **Two slide frictions.** Slope friction is low (3), flat friction higher (6). With one low value the long ramp's run-out would be over 60 m.
- **Wall slide time is limited** (1.2 s). It refills on the floor, after a wall jump and on respawn.
- **One wall alone cannot be climbed.** The push away and the same-wall lock guarantee it; a test checks it.
- **The blob casts no directional shadow.** Only the disc marks its ground position. The disc widens when the blob flattens, or the blob would cover it. It is hidden over the void, where there is no ground.
- **One `StatZone`** instead of separate damage and gloop zone scripts.
- **Idle, walk and crouch share `GroundState`.** They differ only in top speed.
- **Bars animate in `_process`, not with a Tween.** Gloop changes every tick while regenerating, which would restart a Tween forever and stop the ghost bar from ever catching up.
- **Default Godot Physics.** No slope jitter showed up in the tests. Switching to Jolt later means retuning.

## PS1 references
- [psx-spx GPU](https://psx-spx.consoledev.net/graphicsprocessingunitgpu/): dither matrix, colour depth, resolutions
- [Pikuma: How to make PS1 graphics](https://pikuma.com/blog/how-to-make-ps1-graphics): causes of the look, subdivision, vertex colours
- [Hackaday: Why PlayStation graphics wobble](https://hackaday.com/2026/02/06/why-playstation-graphics-wobble-flicker-and-twitch)
- [Godot: screen-reading shaders](https://docs.godotengine.org/en/4.5/tutorials/shaders/screen-reading_shaders.html)
