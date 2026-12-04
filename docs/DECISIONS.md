# Decisions

## 2026-12-04, round 34, stage 5: the Undying Beach, stage 1
- **The sea is a node that watches feet, not physics** (as planned): nothing of it collides; whoever's feet are 0.9 m under its surface is taken out. Each machine does it for what it decides about, so nothing new is sent.
- **Armor takes its part of the fall** (the plan said armor stays as it is): the fall is a hit through `Stats.take_hit` like all damage, and a hit that skipped armor would be the one exception. It cannot be dodged.
- **Washed ashore onto firm ground near where one last stood dry:** the last dry spot is often the very edge one was thrown from, and standing there again could drop one back in. The same for a heavy enemy climbing out.
- **A drowned enemy takes its health and armor ten times over, as a hit from whoever hurt it last,** so experience, records, kill effects and loot work as for any kill; its loot comes ashore (`Water.ashore`).
- **The islands' flame walls are 14 m wide:** at 4.6 m one could wade round the end of a bridge in the shallows beside it.
- **No thief yet:** the plan wants at most one an island and none on the first two; with four islands and nothing that limits a kind, it waits for the rest of the islands.
- **No boss yet:** the last island opens a portal home once cleared (`DungeonRoom.cleared`, a layout without a `final_room`), as asked for stage 1.
- **Passages are drawn from a list that may repeat a scene** (two bridges, one sandbar): one way in three is a sandbar, as planned, without a setting for weights.
- **The sea is opaque and unshaded:** a see-through plane of 600 m costs much and confuses the outlines' depth. The islands' sides slope under it, so the shore still reads.
- **The background is the fog's colour** (`fog_sky_affect` 1): with 0 a black sky showed above the haze, and the cave had an edge.
- **A dug X shows a rim of dirt round a dark middle:** a plain black square looked like a hole in the picture, not in the sand.
- **Tests throw enemies into the sea instead of putting them there:** a body moved by hand keeps the floor of the tick before, so the water noted the sea as dry ground.

## 2026-12-04, round 34, stage 4: the vault and the crystal
- **Each player's own vault** (the user's design): four chests of the character's own and four shared by every character on the computer, 9 x 5 each. They live in the player's `Inventory`, not in the world, so a friend's estate shows the same chests and each player sees their own; nothing about them is sent.
- **The shared chests are kept in `characters.json`, not a file of their own** (the plan said `vault.json`): one write holds the character and the shared chests, so moving an item between them can never be saved twice or lost by a crash between two files.
- **A chest is opened with E and shown as one panel with eight tabs** beside the inventory, like a trade or a merchant: one more place to drag to, no new screen. The tabs let any chest be reached from any of the eight, so where one stands matters little.
- **Moving uses the inventory's commands:** one new command stores (`MOVE_TO_CHEST`), and the old ones take out, because `apply` finds an item anywhere now. The vault stays out of `find()`, so merchants, the hotbar, thieves and trades cannot reach into it.
- **A character's own chests go with it when it is gone for good** (the user's call): the graveyard keeps neither them nor the shared ones.
- **The crystal opens on Steam first** when Steam runs, as the more likely way friends come in; the escape menu still has both. A guest's crystal does nothing but say that the host closes it.
- **The bars became a gate standing open** rather than a door to open: the vault is always there for the character, so there is nothing to unlock.

## 2026-12-04, round 34, stage 3: the boot splash, the title's world, the logo
- **One picture file:** the boot splash is Nye Studios' logo as the user gave it (`boot_splash.png`); a splash cannot be drawn in code, since it shows before any script runs. Its own green is the splash's background, so it fills a screen of any shape. The transparent version (white on nothing, which would not show on a light background) was deleted, and the logo halved to 1000 x 1000, as the user asked: it looks the same at 1440 lines. The plain green that shows for about half a second before the logo is the graphics starting, not the picture loading: halving it changed nothing.
- **The title has a world of its own** in a `SubViewport`, not a place in the estate: it is the same on every map's shell, never meets the players, and the estate behind it is not drawn meanwhile (the title costs 2.6 ms a frame alone, 3.55 with the estate drawn behind it, RTX 3060 at 1280 x 720). Not a real surf map with physics: the slimes follow ways worked out from the ramps, so they never fall off and nothing needs simulating.
- **Stop-motion there too:** where a slime and the camera are moves smoothly; a slime's tilt, tricks and squash, and the logo's letters, change 12 times a second, as every animation does.
- **The logo is drawn, not a picture:** hand-made letter bitmaps with an outline that leaves out corners (rounder) and shading in the icon's five colours, so it stays sharp at 640 x 360 and follows the PS1 rules.

## 2026-12-04, round 34, stage 2: the Blacksmith, the wheel, going down, enemies with friends
- **Scrap is letters, items in the bag** (the user's idea): melted gear becomes a consumable letter of its tier, so scrap stacks, can be traded and needs no new field in saves. Only equal tiers stack.
- **A raise costs 4 letters of the tier it becomes** (the user's call, after first choosing 6): letters of a tier come only from items of that tier, so tempering never outruns what is found. Relics and boss items also cost one Ω letter for every tier from F up to the new one, legendary items twice the letters and Ψ letters instead; melting them gives as many as their own tier. Greek letters because the tiers above S already have shapes (the user's choice).
- **Boss items may exist above their tier now:** `boss_tier` is their lowest tier (`ItemInstance.create` raises to it and never lowers), and loot still drops them only at it.
- **Gobshas's wheel shows a roll that already happened.** Combining stays one command in the tick, rolled by his seeded generator; the wheel only shows the result, and the bag hides the item until it stops. Twelve slices by the odds with at least one per tier, so a 2% tier shows as one slice of twelve; the odds stay written under the box.
- **Going down costs more** (the user chose two of my suggestions): 30, 15, then 8 s in a map, and every 0.5 s of helping someone up taunts the enemies within 15 m onto the helper for 2 s, so one player can no longer keep every enemy away while another revives. The count lives in the player, so a new map starts it again: a simple rule.
- **Enemies with friends attack faster and hit a bit harder** (the user's call): +15% pace and +10% damage for every further player (20% damage before). Only the rests between attacks speed up; windups, telegraphs and aim lines keep their time, so every attack stays readable.
- **Special drops at half their rate** (the user: "way too common"): the amounts of the four rare tables halved, their weights kept.
- **Preload cycles:** `player.gd` and `merchant.gd` cannot `preload` resources whose scripts reach back to `Player` (the taunt status, the letters): Godot refuses with "Could not preload resource". Their values are set in `player.tscn` and `blacksmith.tscn`.
- **Found on the way:** item icons were framed by `MeshInstance3D`s only, so a model of multimeshes got a camera of size 0 ("p_size" errors) and a broken icon.

## 2026-12-03, round 34, stage 1: what the second build lost, the boss with friends, the belfry
- **Scenes mark the instances they change inside as editable.** In the build every enemy held nothing: the sword, bow, staff, hammer, cannon and barrel are nodes a scene adds inside its model's instance (`Pivot/Model/.../HandRight`), and the export packs every scene again (`PackedScene.pack`), which leaves out whatever lies inside an instance not marked `[editable]`. The same took the belfry's hidden turret parts' `visible` (so the turret showed) and its `undying`, the chatty slimes' colours, the creative menu's player, camera and inventory, Gobshas's hidden wares and a bombardier's glow. The editor writes the mark; our generators and hand-written scenes never did. `Scene.text()` writes it now wherever a scene adds to or changes an instance's insides, the seven scenes nobody generates got it by hand, and a test packs every scene again and compares every value each file sets. Gobshas's sword on his rag lost its `depth_layer` even marked: Godot lists instance parameters only for a node that carries its material, so those five parts now carry it.
- **A boss grows a whole share of health per further player** (other enemies half a share, as before): all of them fight it at once, and with three players at +100% it was over quickly. Its damage still grows by 20% a player.
- **The Necromancer's fireball marks every player up within 30 m at once, and he raises a skeleton more per further player there.** Counted where he stands, not when the party set out, so a friend who is down or far away does not add a skeleton. Alone nothing changes. Pudding counts as a player too, which matters only on the test map.
- **Levels take twice the experience** (`xp_base` 300), the user's call after the first games with friends; renown too, since it costs the last level.
- **The belfry has a core to break,** the user's choice of ideas for the tower: a green box hung like a bell (2.6 m over the floor, so it shows over the tower's top from 17 m on the ground) with 150 health (a guess). Broken, the skulls stop for good and it bursts into loot; the drops land around a point 4.5 m south of the tower (`LootDropper.spill`), since beside the core they would land on the tower's top or behind its pillars, out of reach. Capped at the dungeon's rank like the pots'.
- **Found on the way:** `Necromancer.minions()` filtered with a typed argument, which refuses a freed skeleton, so once a raised skeleton was gone for good while he stood, every tick printed an error and the list was never cleaned. It takes a `Variant` now.

## 2026-12-03, the first build: weapons without attacks
- **Weapons read their primitive's attacks when asked, instead of copying them while loading.** In the exported game, 22 of the 33 weapons had no attack: the primitive's setter ran before the primitive's own attacks were loaded (the build stores resources in binary, which loads in another order), so the weapon kept nothing, counted as an empty hand and punched with the free one. No shot flew; the sound was the punch. Getters on `primary`, `special`, `fallback` and `off_hand_point` replace the setter; a test sets a primitive while it is still empty. Playing from the project, as all tests do, never showed it.
- **A build is checked against the project:** every resource's values loaded in both and compared (only these 47 attacks differed), and a crossbow fired inside the build.

## 2026-12-03, playing with friends, stage 5: talking and trading
- **The swap is begun by one of the two traders, not confirmed by the host** (the plan said the host). The host would be a third machine that sees neither bag, and its confirmation would not make the swap safer. The machine with the lower id (the host whenever it trades) holds its items out and asks; the other swaps its whole side or refuses. Each bag is always as before or as after. If the connection breaks between the other's swap and its answer, the first gets its items back while the other has them too: in that tenth of a second an item may be doubled, but nobody loses anything. Losing was the worse of the two among friends.
- **Held-out items are saved with the character,** so a crash while asking loses nothing either.
- **Offers are counted, not acknowledged one by one:** an acceptance names how often both offers have changed, so an acceptance for an offer that changed on the way counts for nothing, as `revision` does on one machine.
- **Trade messages are read inside the physics tick** (`Trading.listen`), since the last one moves items. Chat, pings and emotes are not, and need no bits in `InputFrame`.
- **Chat takes only letters the pixel font has,** so nothing arrives that cannot be drawn, and names go through the same filter. 80 letters a line, 8 lines or pings in 4 s for each player: more is not heard, also not from oneself ("Not so fast").
- **A ping follows an item or an enemy and goes with it,** and only those: a spot is enough for the rest. One ping per player, so a spammer covers no more than one place.
- **Emotes are a look only,** told like `jumped`: nobody can be hit or stopped by one. Moving, attacking or casting ends them, and the hands drop a two-handed weapon's off hand to wave.
- **Found on the way:** watching a friend who left the game followed what was gone, with an error every frame (since stage 3): a freed body looks like null, so `watched != null` never noticed. The game over screen now keeps `is_watching` and hands the view on the moment the watched one leaves.
- **The gamepad has the ping** (the left stick's press) **but no chat and no wheel** yet: typing needs a keyboard, and the wheel reads the mouse.

## 2026-12-03, playing with friends, stage 4: Steam
- **GodotSteam 4.24, GDExtension, only its Windows 64-bit files and the licence** (the user's choice; about 8.6 MB). Its updater for the editor was left out: it would look for new versions by itself. `steam_api64.dll` carries Valve's valid signature; GodotSteam's own two files are not signed.
- **The plugin is used by name only,** so that the project parses and plays without it. Tried with `addons/` moved away.
- **Steam starts when it is asked for,** not with the game: with Valve's test app, friends would see "Spacewar" whenever somebody plays alone. The price: an invitation reaches only whoever has opened Join once since the start. With an own App ID this turns round.
- **Two ways to open, not one that does both.** A game has one transport, and whoever plays at home should not need Steam. A mixed game would need a peer made of two.
- **Our own list of friends instead of Steam's overlay:** the overlay does not appear in a game that Steam did not start.
- **A lobby is an address** (`steam:<number>`), so the title's way to join, with or without a character, is used as it is.
- **`create_host` and `create_client` instead of the plugin's `host_with_lobby`,** which connects every member of the lobby with every other: ours is a star with the host in the middle, and the relay through the host was already there.
- **The host lets in friends and members of the lobby,** because anyone who knows a Steam number could connect. Both are asked for: a newcomer's greeting may be faster than the news that they joined the lobby.
- **Nobody is asked for a name:** Steam's takes the place of "Slime".

## 2026-12-03, playing with friends, stage 3: the dungeon together
- **Travellers come in like newcomers.** Every machine forgets the others on the way and is let in again in the next map, so there is still only one way in. A trip has a number: both machines may well be in the same map before and after.
- **The dark waits, not the enemies.** The plan said that the host waits up to 30 s for slow machines before enemies are rolled. The number of players goes out with the trip instead, so every machine rolls at once and alike, and the screen stays dark until all are there. Nobody starts before the others, and nothing in the dungeon had to learn to wait.
- **Being ready is standing at the portal,** not a switch: whoever walks away is not ready, and nobody has to take anything back.
- **The dead are not asked** in a dungeon, or one of them reading their records would hold the others; they come along without a character. In the estate they count, since there they are about to choose one.
- **A warp stone leaves a portal home** (as planned), only to the estate: a guest's machine cannot send the party anywhere else.
- **Whoever asks first gets an item.** The guest looks first whether it fits, so a full bag answers at once; what does not fit any more when it arrives falls to their feet. Every pick-up on a guest takes the way to the host and back.
- **One pile, 35% more for every further player:** a guess. Six players share 2.75 times the loot of one, so each gets a bit less than half of it, and a drop that six can use does not lie there six times.
- **Full experience for everyone near** (the user's choice), kills and damage in the records only for whoever did them.
- **A thief's item is the host's again:** it lies on the ground once, also when the thief fell before the robbed machine answered.
- **A boss's chest and the portal home come from the host** (`WorldLink.bring`) instead of one on every machine.
- **A host that vanishes while a guest waits in the dark** left that guest alone in a dungeon without enemies: `Travel.go` did nothing, since the guest was still travelling. `GameShell.go_home` waits for the end of the way now (found by reading, proven by `vanishes` and `left`).
- **A class chosen at the pedestals after death was lost** when the estate's arrival set the character back in the same tick (older than the network, found by the new script): the respawn no longer makes a new one of the old class if another one was chosen.

## 2026-12-03, playing with friends, stage 2: fighting together
- **The hook sits in four places** (`Stats.take_hit`, `Knockback`, `Statuses.apply`, `Projectile.launch`), not in the 45 that call them. So every weapon, special, scroll and item effect works with friends without knowing of them.
- **The attacker sees its own hit at once** (number, sound, knock) and the host leaves it out when it tells the hit. The number may differ by a dodge or a block, which comes late; waiting a tenth of a second for every blow felt worse on paper. Nobody has felt either.
- **An enemy's blow is checked again where the victim plays,** against the enemy as seen there. What you dodged on your screen is dodged; the host only decides that it strikes.
- **Shots are copies that fly by themselves,** not told place by place: the same start, speed and gravity give the same way. A homing one may turn differently on two machines.
- **Enemies come only from the host.** A guest frees whatever else tries to make one (a room's spawns, a boss's helpers), so no script had to be taught not to.
- **Numbers of half precision** for what looks need (`net_values`): 27 to 60 bytes an enemy, 20 times a second, only those that are awake.
- **References by path** for everything that stands in the map; only enemies get numbers. Rooms needed fixed names for it.
- **Familiars are the host's,** builds their builder's. A familiar is an enemy on the other side and walks among the host's enemies; a sentry only shoots, and its owner's hits are worked out on the owner's machine anyway.
- **Loot, chests, graves and experience stay each machine's own until stage 3,** as planned. A boss leaves a chest on everyone's machine, so nobody goes empty for now. What climbs out of a grave is the host's, or it would fight one player only.
- **A thief takes the item with it on paper only:** the robbed player's machine keeps the item and drops it where the thief falls, so nothing can be doubled.
- **`Stats.innate`:** the first status on an enemy used to wipe what `strengthen` had given it (found while telling it to guests). It matters in solo play too: grown enemies and bosses kept their damage bonus only until they first burned or bled.
- **`AttributeConfig` and the shield bash load on first use** now (`ClassPreview`, `ClassActionRunner`): `Stats` reaches the network, which reaches the shell, which reaches both.
- **A countdown that is over is told as -0.001** (`WorldLink._put_state`): at half precision a hair below zero arrives as -0.0, which is not "below zero", and an enemy on a guest would have stood in its strike, the cannoneer with a new red circle every tick.
- **`ProjectileData.origin` is a path,** not the resource: the copy made by `ranged` and its original held each other, were never freed, and now and then the engine crashed when the game was closed.
- **`Stats.find_in` and `Statuses.find_in` try the usual name first:** with six players, enemies asking whom they may go for cost 1.7 ms a tick for 20 of them, now 0.5. Solo play gains as well.
- **The prompt beside someone who is down says "Hold to help up"** instead of "Poke", with or without friends.
- **Walking against a crate on a guest** asks the host for a push every fourth tick (`FAR_PUSH_TICKS`), four times as strong, instead of 60 messages a second.

## 2026-12-03, playing with friends, stage 1
User's choices: peer to peer, up to six in one map; Steam on top of LAN and addresses; friends only (each machine decides about its own character); the party travels together once all are ready; joining at any time; shared loot; full experience for all nearby; watching after death; chat, ping and emotes.
- **No authoritative server after all** (the old hard rule 2). Every slide, wall jump, push and item effect would have to be predicted, taken back and replayed; that is several times the work and feels worse on a bad line. The price is that a friend could cheat.
- **Mirrors show, they do not simulate,** and get the same signals. All looks and sounds work unchanged. Measured, a mirror costs about 0.85 ms a frame on the desktop (bodies, hands and gear 0.4, the connection 0.2, the rest nameplate, list and map).
- **Hosting opens the solo game.** So every guest is a late joiner, and there is one way in to build and test instead of a lobby beside it.
- **A guest travels like through a door,** with its save. Nothing of the own world comes along, and a lost connection leaves a saved character.
- **0.1 s late.** With 30 motions a second two may be lost in a row before a body has to coast. A starting value: no other delay was tried.
- **Events are played at their time,** not when they arrive, or a swing would come 0.1 s before the body is where it was made.
- **`Stats.mirrored` is a switch in `Stats`** rather than a check at every one of the 45 places that hit, heal or charge. Stage 2 turns it into sending.
- **No autoload:** `tools/warnings.sh`, the shots and lone scenes do not run one.
- **The same seed instead of sending the dungeon:** rooms and enemy rolls were seeded already.
- **`GameSettings` are read once per start,** not again with every map, so the games of `net_test.sh` keep the names their scripts set when they travel.
- **The host's clock is no one's:** each sender's time is followed by itself, so nobody's hitch moves the others.
- **The bang and the knock load on first use** (`Explosion.sound()`, `Impact.sound()`) and are no constants any more: the new references from `Player` to `scripts/net/` changed the order in which scripts load, and the explosion's sound came without its script, silent and with an error at every bang. The full suite found it.
- **The name setting stands second in the Controls,** not under all the keys; virtual switches (`vEthernet`) are not shown as addresses, since no friend is in them.

## 2026-12-03, round 33: the Necromancer's entrance, armors with effects, three familiars, allies, the beach's plan
User's choices: every body armor gets a protective effect nothing else has (instead of "armor stays boring"); health, all-round and cleansing armors besides physical, magic, dodge and flat; Baggy Skin becomes an accessory, the Moss Shawl keeps its speed; falling into the beach's water hurts and washes you ashore; the beach ends with a mini-boss.
- **Flame walls measured "inside" wrongly:** the direction into the room was given in the room's space but turned by the wall's own basis, which is turned at east and west doors. There, one half of the doorway let people out. Now the room itself says who is inside.
- **The entrance waits for a player in the room,** or a caster killed from outside would play it to nobody; it wakes the room for the same reason.
- **No red circle for the shockwave:** it does no damage and cannot be dodged; the rattling is the warning. It pushes from behind the doors, so always away from them, at 12 m still about half as hard.
- **Controls off through `LocalInputSource` only,** so the simulation knows nothing of the camera. The boss cannot be touched until it stands, so nobody loses anything by it. Burning and poison go on.
- **Relics 1.25 and legendary items 1.5 on the whole score** ("boss items" are the legendary ones; the Necromancer's are relics). Before, the factor was on the effect and on top of everything else, so a C Bone Crusher scored more than twice a C Maul.
- **The growth sentence is gone from the cards,** the numbers under a weapon's damage and the long form stay.
- **Three familiars are three times as strong:** balance waits for the user's play. A fourth replaces the oldest, so painting never fails. Taking the brush off still ends them, or anyone could paint three and switch specials.
- **Left behind beyond 35 m, not put beside the painter:** the user's wish, and simpler than solving every wall.
- **`Ally` is a node, not a team check:** who is worth a row at the top left is another question than who may be hurt (sentries and pets are on the team too). Auras use it as well, so summons get them.
- **Armor effects hang on one hook** (`Stats.protect`), a Callable like the last stand, since `Stats` must not know players.
- **Regrowth heals over four seconds:** armor breaks before health is lost, so a heal at once would mostly be wasted.
- **Flat reduction left the reserved stats,** but only body armor from A has it: at low tiers 1 point off every hit of small enemies is too much.
- **The resistances are called "Physical resist" in lists:** "Physical resistance +48%" did not fit a card.

## 2026-12-02, round 32: the Trickster, the Artist, the beach's enemies, Gobshas's six, ability ranges
User's choices: one mark set off per weapon hit; the familiar is a real fighter with health; only magic abilities grow with Viscosity; the thief escapes with the item after a while.
- **Marks give no damage taken any more,** only their own burst and the streak: one thing to understand, and Call is worth saving for.
- **No limit on the streak,** only ten marks an enemy and 8 s: throwing cards costs gloop and time, which limits it.
- **Hits tell through `Records.hit_one`,** not through `Stats` knowing players: a direct reference made a cycle the parse check could not load (the class action's preload).
- **Familiars are `Enemy`s on the other side** rather than a class of their own: walking, paths, jumps, throws, stuns and being gone for come for free, at the price of targets being `Node3D` everywhere. Their hits belong to their painter (experience, records, lifesteal).
- **The Paintbrush may be better than S** (`top_tier`), or nobody could ever paint a bear.
- **Combining by the mean gear score plus 1.25 tiers** gives the user's 75% and 25% for six of F and works for any mix. A weapon scores by its damage, so six strong F weapons do a little better than six rings. Pets score double and are never given.
- **A combined item may land on the floor,** so a trade never fails; a barter still refuses.
- **Bartering waits for its NPC:** the code and the offers stay, tested with one of them, since he will need exactly that.
- **Ability range is a factor on a copy of the projectile's data** (`ranged`), so the flight, the arc and the cards cannot disagree. A throw flies further by more speed, its arc stays the same shape.
- **The melee hit sphere is swept from the body on,** one radius ahead of its middle: nobody behind is hit, and a Rapier (reach 1.5, radius 0.55) no longer misses who stands at its hilt.
- **Aim lines follow and then lock** for the last moment (0.25 s, the cannon 0.35 s): a hitscan shot that followed to the end could not be dodged.
- **The bombardier's blast belongs to its killer against enemies only:** setting off a row is worth something, and nobody is hurt by "their own" bomb.
- **M's last step goes back to the top right:** the list said top left, but the map has always been right.
- **Enemies can be put on any map with F9** until the beach exists.

## 2026-12-02, round 31: fixes from play, stagger by share, enemies that find their way
- **Melee models strike with their -Y side** (tip along -Z, grip at the origin). Until now the edge pointed along +X and the hand's code rolled it to the front, so everything else that held a raw model (the Brute, statues, the Blacksmith) showed it sideways, four times over. The scenes were turned, the roll is gone, and a test looks at the models.
- **One shadow map instead of splits:** the line across the lower screen was the end of the first split, 6 m from the camera, where shadows turn coarser; no setting of the splits hides it in hard, blocky shadows. One map over 45 m (60 in the estate) has the same grain everywhere.
- **The sea is still:** the swells repainted everything below the horizon four times a second. Only a few glints under the moon fade in and out now, each at its own time.
- **Stagger by a share of health** (the user's rule): any melee hit of 4% or more interrupts, heavier ones for longer, again and again without a guard. Weapon factors went: what a hit takes already says how heavy it is, and it makes a stun on the Morning Star needless. Big enemies (Brute, bull) are immune by `poise` 0 rather than by a health limit, so party scaling does not change who can be staggered.
- **A grid of heights per room, not a NavigationMesh:** rooms are drawn anew each run from scenes whose props are many small colliders. Feeling out 1 m cells with the physics the enemies really meet costs 60 casts a tick for about a second when someone enters, needs no baking and gives jumps and drops for free. Godot's `AStar3D` does the searching. Its limit is one height per cell.
- **Enemies of an awake room know where players are** (the user's wish); elsewhere they still need to see them.
- **Death stays where it happened:** perishing used to respawn the character at the spawn at once, behind the game over screen, where enemies went on hitting it. Now a `Player` that `is_gone` lies dead until another character starts. A respawn while gone makes a new character of the same class, so tests and the debug reset still work.
- **The puddle is the slime's own shader** on flat lumps, with `full_depth` and `near_tint` changed on a copy: the shader tints by thickness, and a puddle is thin.
- **The bull has no mark on the ground** (the user tried the red lane's idea and took it back): its pawing, now a second long, and its growl are the warning. `Telegraph` therefore only knows circles.
- **Gloves apply their status on critical hits,** of any attack and as strong as their own tier, and exist from C: it rewards critical chance instead of attack speed. `Hit.critical_status` stands beside `Hit.status`, so neither takes the other's place.
- **Throwing Knives are slow and hit three times as hard,** so their damage a second stays in the 10 to 18 every weapon has at F.
- **The Engineer's Manual keeps the Manual of Bolts' lines;** the campfire's command became down, down, right, since both were down, up, down.
- **Details live in the card, not in a second panel:** beside the inventory there is room for two cards at 640 x 360, and the second place belongs to the comparison. With Shift a card swaps its short texts for the long form.
- **Specials are 2x2 in the bag but small in their slot** (like pets): the ring has no free 48 px.
- **The camera's glide goes round the character,** since the pedestals are seen from the front and play from behind; straight on it would pass through the character.
- **Called pets fight only in combat too:** one rule for every pet, though a called pill bug now waits for a fight.

## 2026-12-02, round 30: fixes from play, relics, lowest tiers, the gear score, stagger
- **Everything in one batch** (the user's wish this round), not stage by stage.
- **Relics and legendary items:** the user merged artifacts and the boss's items into **relics**, dropped by bosses, mini-bosses and enemies; **legendary** items drop only from real bosses and are crazier. The Necromancer is a mini-boss, so his three items are relics (they keep `boss_tier` C: the field means the tier a boss of any size drops it at). Code keeps the names `ArtifactSkin` and `artifact_skin.gdshader`: they are about patterns, and renaming files with their `.uid`s from outside the editor risks broken references.
- **Lowest tiers re-pick instead of raising:** a Brimstone rolled at F would otherwise become an A one (making it common at A); picking another item of the table at the rolled tier keeps both drop rates right, and it costs no roll for tables without such items, so seeded drops stay as they were. `ItemInstance.create` raises asked-for tiers, like `boss_tier`, so nothing below the lowest tier exists anywhere.
- **Gear score (the user's choices):** an effect counts as the stat line it replaces, so effect trinkets equal plain items of their tier; relics' effects count 1.5 lines and legendary items' 2 (the user's sentence about legendary items was cut off; 2 is a placeholder). Weapons count by damage per second against the mean F weapon of their hold, measured once (14.6 and 13.6), so a weapon's score says whether it hits harder than most.
- **Stagger by damage times a weapon factor, against a share of health:** weapons deal about the same damage a second, so heavy weapons stagger in one blow and fast ones over a chain, with factors (0.8 to 1.5) giving heavy weapons the edge melee asked for; poise as a share of health grows with party scaling and tiers by itself. A guard after each stagger keeps a crowd of melee players from holding an enemy for good. Ranged attacks and spells never stagger. The Necromancer and future bosses have no poise.
- **Flame walls let players in:** a wall that shut out a friend who came late would break multiplayer (the user's point), so a lit wall excepts every player behind it until they are 0.8 m inside. Rooms also wake within 10 m of any door other than the way in, so a room cannot be skipped along its edge.
- **The ghastly room's fight is optional:** it never wakes by itself; its hut's chest is the trigger, so a silenced caster can walk through.
- **The mass grave's unused doors are filled** rather than walling the fence down to the ground: a wall under a fence on the terrace would leave a ramp leading into a hole; earth up to the terrace looks and plays like the rest of it.
- **The sea is painted in the sky:** any plane ends somewhere; the sky never does. Swells and glints step 4 times a second, like the rest of the PS1 look.
- **Airships instead of ghost ships:** the stippled see-through hulls looked poor; opaque toon airships (a gondola deck level with the pier, a long striped envelope above) keep the piers and the walkable decks, and only the envelope bobs so the deck stays a floor.
- **The area title was blurred** because its canvas used the project's default (linear) filter while scaling the 8 px font 4 times; every other screen box sets nearest.

## 2026-12-01, round 29 stage D: the sunken bog, gallows hill and the mausoleum maze
- **The bog's poison is a `StatZone`** that gives Poisoned to players only (its mask is the players' layer): the skeletons belong in it. It is 0.2 m deep and the dry ground 0.3 m high, so standing on a stone is safe.
- **Dry ground on a patch lies on 2 surfaces:** the bog is a patch drawn one depth step in front of the ground, and from about 10 m that step outweighs 0.3 m, so the stones vanished under the muck in the first stills.
- **The maze fills its room** (cells of 48/9 m): with 2.4 m of ground left between maze and fence, anyone could walk round it. Its roofs (3.4 m) are within a vault on purpose, a second way through like the urn shelves.
- **Gallows hill's upper ramps lie along the walls they climb:** laid across the 5 m bands their feet stood 0.5 m from the edge and could only be met from the side.

## 2026-12-01, round 29 stage C: the urn crypt and the mass grave
- **Lane ghosts are not enemies:** without `Stats` they cannot be hit, aimed at or counted, and a room opens when its real enemies are down, as the user chose (an unkillable hazard). They chase only along their lane, so turning a corner or climbing a shelf is the way out, as in Pac-Man.
- **Urns are dug graves that always give an item** (`DugGrave` with `item_chance` 1), not a new class.
- **The mass grave's terrace is 4.5 m:** a jump and a vault reach 3.7 m (`jump_height` 2.2 plus `vault_max_height` 1.5), more than the 3.4 m written before; a first try at 3.6 m was vaulted in the test. Wall jumps and class actions still get out: movement skill is part of the game, and the ramps are the way for everyone else.
- **A room may refuse to be first** (`can_be_first`), since the arrival spawn would stand inside the mass grave's south ramp.

## 2026-12-01, 12 poses a second for everything animated
- The Assassin's test was liked, so **every animation is shown at 12 poses a second** (user's choice), on one shared clock (`PoseClock`) rather than one per animator: everything changes pose on the same frames, as stop-motion does. Where bodies are, effects and the interface stay smooth, so moving and aiming feel as before. The per-class `pose_rate` is gone.
- **The pose is only what is shown:** smoothing and springs run every frame underneath, so the 12 a second never changes how fast anything settles, and nothing in the simulation depends on it. The enemy's turn moved from its model into `facing_yaw`, since the Necromancer aimed by the model's turn.

## 2026-12-01, stylisation pass
User's choices: outlines, dithered light bands, hard pixel shadows and rim highlights; a test of 12 poses a second on the Assassin only.
- **Outlines are one screen pass at 640 x 360,** not a second, inflated copy of every mesh: it costs no measurable time and catches every solid thing. Slimes are see-through and missing from the depth the pass reads, so they alone get a mesh outline (their material's next pass).
- **Stippled effects moved to the see-through pass,** otherwise every stipple dot was a depth edge and the haze and ghosts would turn into dark noise. Glowing materials are kept free of outlines by roughness 0 rather than a list of materials: what glows reads as light.
- **Shadows were already hard** (`Ps1Style`: 1024 and no filtering); the dithered bands now make their edges and the light's falloff steps instead of gradients.
- **Outlines fade with the fog,** from half the fog's end, so far silhouettes do not draw dark lines through it; the estate's clear night keeps them much further.
- **12 poses a second only change what is shown:** the pose and the hands' springs move on every frame underneath, and where the body is stays smooth, so movement and the camera feel the same; only the Assassin has it, as a test.

## 2026-12-01, generators in the repo and the glably skill
- **The scene generators moved from the session's scratchpad to `tools/generators/`**, since a cleanup would have lost the only way to rebuild the graveyard and the estate. Only the four that are still the source of truth came (the graveyard's two, the estate's, the scene writer); one-off scripts whose output was changed by hand afterwards stayed out, as rerunning them would undo work. Moved, they wrote all 684 scenes and resources byte for byte as before.
- **The room helper is its own module** (`room.py`) instead of being cut out of another script's text at run time, and the item helpers read their point values from `item_values.gd` instead of a copy that had already fallen behind.
- **A project skill holds how work is done and the mistakes made once** (`.claude/skills/glably/`), so a new session does not repeat them: the rotation sign behind the upside-down roofs, the stale caster section, the shell eating backslashes, measuring frame time uncapped, idle ticks, and so on. CLAUDE.md points to it; facts about the game stay in `docs/`.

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
