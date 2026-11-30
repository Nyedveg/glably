# Decisions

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
- **The body leans around world up,** not the floor normal: the capsule on box edges gave normals of up to 50°, which caused the random slant.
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
