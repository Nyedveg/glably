# Playing with friends

Up to six players in one map, peer to peer: one player's game is the host, the others connect to it. No rented server. Built in stages; **all five stages are done**: 1 (connect and move together), 2 (fight together), 3 (the dungeon together), 4 (Steam) and 5 (talking and trading). What may come later is at the end.

## Who decides what
1. **A player's own machine** decides about its character: movement, health, gloop, statuses, items, death, saving. So nobody's slime lags or is pulled back.
2. **The host** decides about the world: enemies, familiars, rooms, bosses, pots, dummies, crates, chests, graves, portals, everything that lies on the ground, experience, and when the party travels.
3. **What a player does to the world** is worked out on that player's machine, from what they see, and told to the host.
4. **What the world does to a player** is worked out on that player's machine. Dodged on your screen is dodged.

5. **What a player built** (sentry, campfire, banner) belongs to that player's machine.

`NetSession.decides(node)` answers all of this, and `Stats.mirrored` remembers it. Without friends everything is one's own.

This is for friends only (the user's choice): a cheater among them could cheat. Everything that arrives is still checked, so that nonsense does nothing.

## The parts (`scripts/net/`)
- **`NetSession`**: one game with friends. A node under the tree's root, so it outlasts maps; its name and place are the same on every machine, since RPCs find it by them. `NetSession.current` is null when nobody else is involved, and then nothing here runs. `open(shell)` hosts the game being played, `join(shell, address)` goes to another, `leave(reason)` ends either. No autoload: the tools and parse checks would not know it.
- **`PlayerLink`**: a child of the own player. Tells the others its motion 30 times a second, passes on the signals that looks and sounds listen to, its look whenever that changes, and its statuses. Only reads.
- **`PlayerMotion`**: the player at one moment in 46 to 66 bytes.
- **`PlayerMirror`**: in `scenes/player/remote_player.tscn`, a real `Player` without input that is never simulated. Shows everything 0.1 s late, so there is always a later motion to glide to.
- **`WorldLink`** (`NetSession.world`, the child "World"): everything but players. See "The world" below.
- **`Party`** (`NetSession.party`, the child "Party"): going from map to map together. See "Travelling together" below.
- **`Talk`** (`NetSession.talk`, the child "Talk"): chat, pings and the messages of trades. See "Talking and trading" below.
- **`NetClock`**: what moment of another machine is shown now. Used by `PlayerMirror` and `WorldLink`.
- **`NetCheck`**: whether arguments are what they should be (`fits`), and files told by their names.
- **`LanFinder`**: the host calls out once a second by UDP broadcast (port 24546), the title's Join page lists what it hears.
- **`RouterPort`**: asks the router to open the port (UPnP), in a thread.
- **`SteamLink`**: friends over Steam. See "Steam" below.

## Coming in and going
1. A guest chooses a character first, then joins with it (title screen, Join).
2. It sends `_greet` with the protocol number and a hash of the item files. The host answers `_refuse` ("different version", "full", "between two maps") or `_welcome` with its map, and in a dungeon the run's seed and the number of players it was rolled for, so both draw the same rooms and the same enemies.
3. The guest travels there like through a door (`Travel.go` with `with_session`): saved first, then played again at the arrival point. Its shell calls `NetSession.enter`, which sends `_arrive`.
4. The host tells everyone who is here (`_meet`), and everyone sends the newcomer their look and statuses. A mirror appears with its look and its first motion.
- Hosting only opens the solo game, so **everyone who comes is a late joiner** and there is no second way in.
- The game is opened from the escape menu or at the estate's crystal (round 34), which does the same: Steam first while Steam runs, else the network; the host's crystal closes it again.
- **Going elsewhere without the party** (`holds_map`) ends the game for whoever goes; if it is the host, for everyone.
- **The host is gone:** guests travel to their own estate with their saved character, or stay if they are in one; also out of the dark between two maps. On the way itself the journey ends where it was going, alone. A lost connection never kills a character, since nothing is saved while down.
- Those who say nothing for 5 s, or do not arrive within 60 s, are cut off.

## Messages
All are RPCs on `/root/NetSession`, its `World`, its `Party` or its `Talk`, sent through `NetSession.post` (tests delay and lose them there).

| Message | Who | How |
|---|---|---|
| `_greet`, `_arrive` (name, trip) | guest to host | reliable |
| `_refuse`, `_welcome`, `_meet` | host to guest | reliable |
| `_take_motion` (`PlayerMotion`) | everyone to everyone | unreliable, 30 a second |
| `_take_event` (time, kind, arguments) | everyone to everyone | reliable |
| `_take_look` (`CharacterSave.look_of`: class, level, oozes, worn items; never the bag, the vault, records or experience) | everyone to everyone | reliable, on change |
| `_take_statuses` | everyone to everyone | reliable, on change and once a second |
| `Party._take_ready` (where to, how many, of how many) | host to guests | reliable, on change |
| `Party._depart` (map, trip, seed, players), `_begin` | host to guests | reliable |
| `World._take_enemy` (scene, parent, birth, state) | host to guests | reliable, once per enemy |
| `World._take_enemies`, `_take_props` (states) | host to guests | unreliable, 20 a second |
| `World._take_statuses`, `_take_health` | host to guests | reliable, on change and twice a second |
| `World._take_state` (a thing of the group `net_state`) | host to guests | reliable, on change and to a newcomer |
| `World._take_moment` (time, thing, kind, arguments) | host to guests | reliable |
| `World._take_item` (number, parent, item, place, time left, where it comes flying from) | host to guests | reliable, once per item; "gone" is a moment |
| `World._take_thing` (scene, parent, name, place) | host to guests | reliable, for a portal or chest that comes during the game |
| `World._take_given` (item, worn), `_take_found`, `_take_xp` | host to one guest | reliable |
| `World._take_ask` (thing, what, arguments) | whoever wants it to whoever decides | reliable |
| `World._take_reward` (victim, hit, taken, killed) | who decides to the attacker's machine | reliable |
| `World._take_sight` (explosion, ring, bolt, sound) | everyone to everyone | reliable |
| `Talk._take_line` (text), `_take_ping` (spot, what) | everyone to everyone | reliable |
| `Talk._take_trade` (kind, arguments) | one trader to the other | reliable |

- Guests reach each other through the host (`SceneMultiplayer` relays).
- **Raise `NetSession.protocol` with every change of a message**, or old builds misunderstand new ones. `PlayerMotion.STATES` is a wire format: append only.
- Files are told by name and looked up in one folder (`NetCheck`): attacks, statuses (by id), projectiles, spells, sounds, enemies and familiars. A test checks that every one is found.
- **References:** a player is `p:<machine>`, an enemy `e:<number the host gave it>`, an item on the ground `i:<number>`, anything else its path from the map's root. So what two machines both have must have the same name on both: dungeon rooms are called `Room0`, `Room1`..., builds and raised skeletons get theirs from whoever made them.

## The world (stage 2)
**A hit** (`Stats.take_hit`) has two halves.
1. The victim's, on the machine that decides about it: dodge, resistances, armor, health, statuses, stagger, death.
2. The attacker's: lifesteal, records, marks, kill effects. Offline and for the host's own hits it follows at once; a friend's machine is told with `_take_reward` and does it there (`Stats.reward`).

On a machine that does not decide, `take_hit` sends the hit if the own player dealt it, and shows its number, impact and sound at once (`show_hit`). The host leaves that machine out when it tells of the hit (`Hit.shown_by`). Hits that enemies or friends deal there do nothing: they are worked out elsewhere.

**Pushes and statuses** (`Knockback.push`, `throw_to`, `Statuses.apply`, `use_up`) are sent the same way. An explosion of the world is worked out by every machine for what it decides about (`sends = false`).

**Shots** (`Projectile.launch`) are told to everyone, who fly a copy. A copy of a friend's shot only looks; a copy of a shot of the world hurts and throws the own player, so an arrow you step out of on your screen misses.

**Enemies** are made on a guest only when the host tells of them (`_take_enemy`); whatever else tries to make one there is freed (`WorldLink.meet`). Their physics is off; place, speed, facing, health and `net_values()` come 20 times a second and are shown 0.1 s late. What happens to them (a hit's number, a death, a strike) waits for the same moment. `follow(delta)` is their hook on a guest.
- **A strike** of the host's enemy is asked again on the victim's machine (`WorldLink.strike`, `Enemy.take_moment("strike")`): stepped back in time is not hit. The bull's ram and the thief's theft are checked there too.
- **The Necromancer's fireball** is a `fireball` moment for every spot it marks (with friends one for each player near him, round 34); each machine burns those it decides about.
- **Red circles and lines** are shown by every machine from the told values; what lands on them is worked out by each for its own player.
- **Familiars** are painted by asking the host, who runs them. Their painter's machine gets what their hits earn.

**Builds** are put up on every machine under the same name; only the builder's does anything with them (a sentry's shots are told like any other), but each machine lets a campfire or banner help its own player.

**Reviving:** whoever holds E asks the downed player's machine every few ticks (`help`); that one counts the time. Meanwhile the helper's machine taunts the enemies near the helper (round 34): `Statuses.apply` on a mirrored enemy goes to the host as any status does (`WorldLink.send_status`), so nothing new is sent. Melting and tempering at the Blacksmith change only the player's own bag, so they are not sent either.

**Crates and balls** are frozen on a guest and glide to where the host has them; a push is asked for.

**Rooms, bosses, pots, lane ghosts** are in the group `net_state`: `net_state()` says how they are (empty: as they came), `take_net_state()` takes it on. One pair of methods for every change and for the newcomer.

## The dungeon together (stage 3)
**What lies on the ground** is the host's. `WorldItem.spawn` asks the host when a guest calls it (`lay`) and returns null; `WorldItem.put` is the plain one, only here. Every item has a number (`told_id`).
- **Taking one** (E or Q): a guest first looks whether it fits (`Inventory.can_take`), then asks (`take`). The host gives it to whoever asks first (`WorldItem.take` works once) and sends it (`_take_given`). What does not fit any more falls to that player's feet.
- Items that lay in a map from the start are the host's too: a guest's own are freed when it comes in.

**Loot** is rolled once, by the host, with the killer's luck (`LootDropper`), and lies there for everyone. `DungeonScaling.drops_per_player` adds 35% per further player (`LootDropper.party_bonus`, set by the dungeon for its run). What somebody found goes into their own records (`WorldLink.found`).

**Chests, graves, portals**: a guest asks (`open`, `search`, `ready`), the host does it once, and `net_state` tells everyone. A guest knows only the best tier in a chest. What comes during the game, a boss's chest or a portal home, goes into the map with `WorldLink.bring`, so newcomers get it too.

**Experience** (`XpReward`): everyone who lives and is in the same room as the fallen enemy, or within 40 m, gets all of it. Kills and damage in the records stay with whoever did them.

**Travelling together** (`Party`):
1. Using a portal says that one is ready. The host counts who still stands at it (its reach and 2 m), and everyone sees "Haunted Graveyard: 2 of 4 ready". Walking away takes it back.
2. Once all who must be are at the same portal, all go. Whoever is gone for good is not asked, except at home, where they choose a character first. Someone on the way in counts.
3. The host draws the seed and sends `_depart` with the map, the number of the trip, the seed and the number of players. Everyone saves and travels.
4. **Travellers are newcomers.** `NetSession.set_out` forgets the guests, and in the next map each sends `_arrive` again, with the trip's number: so what comes from the old map does not count. Whoever is there before the host waits in `_early`.
5. The dark between the maps stays on every screen ("Waiting for friends") until all are there, 30 s at most. Enemies sleep until someone is near, so nothing is missed.
- **A warp stone** opens a portal home beside whoever used it, for everyone. Alone, or in an open game without friends, it goes home at once.
- **After death** the game over screen offers Watch: the camera and the map follow a friend, jump goes to the next, Escape back. One who leaves the game hands the view to the next at once (`GameOverScreen.is_watching`). Whoever is gone travels along and chooses a character in the estate.
- **Nobody lives any more:** after 6 s all go home.
- **A character gone for good** stays gone: a lost connection never kills one, but leaving while down does, as alone.

## The sea (round 34, stage 5)
Nothing new is sent; the protocol stays.
- **The sea** (`Water`) is worked out on every machine for what that machine decides about: a player's own machine washes it ashore (its hit and its move are its own, seen by the others as motion), the host drowns its enemies, and each familiar's machine sends it away. Mirrored bodies are left alone. A guest who throws an enemy in pushes it on the host as any push; the drowning is a hit with the guest as last attacker, so the kill and its loot are theirs.
- **A powder barrel** dies on every machine (`Stats` says so where it does not decide), and each blows it up for what it decides about, like an explosion of the world (`sends = false`).
- **The portal home** of the last island is the host's, opened when its room is cleared and brought into the map like a boss's (`WorldLink.bring`).

## Steam (stage 4)
Friends reach each other without an address or an open port. Only the way the packets take is different: `NetSession`, `World`, `Party` and every message stay the same (`protocol` did not change).

**The plugin:** GodotSteam 4.24 (GDExtension, MIT, Steamworks 1.65) in `addons/godotsteam/`, Windows 64-bit only, unchanged, without its editor part. From https://codeberg.org/godotsteam/godotsteam/releases (`v4.24-gde`). `SteamLink` is the only script that speaks to it, and only by name (`Engine.get_singleton`, `ClassDB.instantiate`, `call`): never write `Steam` or `SteamMultiplayerPeer` in a script, or the game no longer parses without the plugin. Without the plugin, or while Steam does not run, the buttons are not there and everything else works.

**Steam starts late:** when the Join page opens or a game is opened on Steam, not with the game. From then on until the game is closed, Steam shows it as being played. Tests and tools never start it (`NetSession.is_private`).

**Opening** (escape menu, Open on Steam): `createLobby` (friends only, six places), then a `SteamMultiplayerPeer` as host with `server_relay`, then `NetSession.host`. The lobby says what it is (`NetSession.description`: game, protocol, name, players), and follows `changed`. One game is open either to the network (Open to friends) or on Steam, not both.

**Joining:** a lobby is an address, `steam:<its number>`, for `StartMenu.join` and `NetSession.join`. `joinLobby`, then a connection to its owner, then `NetSession.visit` and `_greet` as always, with 20 s of patience instead of 8.
- **Found** under Join: every 3 s, the lobbies friends are in (`getFriendGamePlayed`) and those this machine was invited to; only those that call themselves Glably's.
- **Invited:** Invite in the escape menu lists the friends who are online, for the host and its guests (so a friend of a friend can come in). Whoever is asked reads a notice and finds the game under Join, if their Glably has started Steam already (Join opened once).
- **Accepted in Steam's own window** (`join_requested`): goes there from the title and out of one's own game, not out of another game with friends, nor while down or travelling.

**Who may come in:** besides the greeting, the host asks Steam who a machine is and lets in friends and members of the lobby (`SteamLink.knows`). A guest's peer takes no connections of its own (`refuse_new_connections`), since Steam's peers listen on every machine.

**The name:** whoever never set one (still "Slime") gets the one Steam knows, in letters the font has.

**Still Valve's test app** (`SteamLink.APP_ID` 480, "Spacewar"): friends see Spacewar being played, and accepting an invitation while Glably does not run would start Spacewar. With an own App ID (100 $ once at Steamworks): change the number, start Steam with the game, and read `+connect_lobby <number>` from the command line so that an invitation starts Glably.

## Talking and trading (stage 5)
None of it touches the simulation but the trade's last step, so nothing is in `InputFrame`. Lines and pings are on `Talk`, which outlasts maps; whoever says or shows more than 8 things in 4 s is not heard (`Talk.BURST`), and only letters the font has arrive (`PixelFont.readable`, 80 at most).

**Chat** (`ChatBox`, lower left, CanvasLayer 7): Enter opens a line, Enter sends it, Escape leaves it. While typing the keys are the chat's alone (`LocalInputSource.is_typing`), also while down and while watching. Lines stay 8 s and fade; while typing the last 11 rows are seen. Who comes and goes is written there too (`NetSession._announce`), and so is "Not so fast".

**Pings** (`PingMarks`, the action `ping`: middle mouse, or the left stick's press): what is under the crosshair within 60 m, else an item or an enemy near the line of sight, else nothing. One for each player at a time, 5 s, with the name on a plate (`PingMark`) and on the map; one on an item or an enemy follows it and goes with it. Told as a spot and a reference (`WorldLink.ref`): only items and enemies are followed.

**Emotes** (`EmoteWheel`, hold V, the mouse chooses: up wave, right hop, down sad, left dance). `Player.emoted` is a signal like `jumped`: `PlayerLink` tells it, the mirror plays it, `BlobVisual` and the hands pose by `Emote.at` on the `PoseClock`, `PlayerSounds` chirps. Moving, attacking or casting ends it.

**Trades between machines** (`RemoteTrade`, a `TradeSession` on each of the two machines: side 0 the own player, side 1 the friend's mirror). The host takes no part unless it trades.
1. `ask`, then `begin` from whoever agrees (both at once is one trade); `busy` if one already trades or is down.
2. Each machine tells its own offer whenever it changes (`offer`: a count and the items with their cells, as a save writes them) and whether it accepts (`accept` with both counts, `reconsider`). An acceptance counts only for the offers as both have them.
3. Both have accepted: the machine with the lower id (the host whenever it trades) takes its items out of the bag (`held`, saved with the character) and sends `swap`. The other swaps its whole side at once (`Inventory.trade`) and says `done`, or `no` (changed, or no room). The first then gets the new items, or its own back.
- **Cut off:** whoever waits gets its own items back when the friend's mirror leaves (`break_off`). Each bag is always as before or as after; if the connection breaks between the other's swap and its `done`, the first keeps its items and the other has them too: something may be doubled, nothing is lost.
- `Trading.hear` keeps what arrives for the next tick (`listen`, first in `Player.simulate`), at most 64. Nonsense from anyone but the partner is answered with `busy`, `end` or `no`, and does nothing else.

## Time
- Every machine counts its own physics ticks (`NetSession.time`). Motions and events carry the sender's time.
- A mirror guesses the sender's clock from the fastest motion so far (`_lag`), gives way by 1% so that a slower clock is followed, and starts anew when nothing came for 0.25 s past the last one.
- Events wait until the moment shown reaches them, so a swing is seen where it was made. Without a new motion a body coasts for 0.1 s and then stands.

## Making something work with friends
- **A new signal that a look or sound of a player listens to:** tell it in `PlayerLink`, play it in `PlayerMirror` with its types checked by `NetCheck.fits`.
- **A new value of a player that a look reads:** add it to `PlayerMotion` (`of`, `pack`, `unpack`, `_size`, `blend`) and set it in `PlayerMirror._show`.
- **A new effect that follows the player:** override `ItemEffect.follow`; `step` does not run on a mirror.
- **A new movement state:** append it to `PlayerMotion.STATES` (a test fails without).
- **Something that changes others:** go through `Stats.take_hit`, `Knockback`, `Statuses.apply` or `Projectile.launch`, and it works with friends. Heals and gloop do nothing to what one does not decide about: give a status, or let every machine do it for its own player.
- **A new enemy:** numbers its looks read go into `net_values` and `take_net_values` (call `super` first, at most 24), what it needs from birth into `net_birth`. An attack on a spot: let every machine work it out for what it decides about. Anything it spawns that fights goes into the tree on the host only.
- **A new moment of something in the world:** `WorldLink.tell(node, kind, args)` on the host, `take_moment(kind, args)` on the others.
- **A new lasting state of something in the map:** the group `net_state`, and `WorldLink.tell_state(self)` after every change.
- **An item for the ground:** `WorldItem.spawn`; do not rely on what it returns, a guest gets null.
- **Something like a portal or a chest that comes during the game:** `WorldLink.bring(node, parent)` on the host. `NetCheck.interactable_of` says which scenes are allowed.
- **Experience or a find for a player:** `WorldLink.give_xp`, `WorldLink.found`.
- **Leading the players elsewhere:** `Party.travel` on the host if `NetSession.is_shared()`, otherwise `Travel.go`.
- **A player using something the host decides about:** `WorldLink.ask(node, what, args)`, and `take_ask(by, what, args)` there.
- **A look or sound worked out on one machine only:** `WorldLink.explode`, `ring`, `bolt`, `sound` instead of the plain ones.

## Trying it
- `tools/net_test.sh` starts several headless games here that join each other with 80 ms delay and 5% of the motions lost (`tests/net_play.gd`), and adds up what is wrong. `tests/net_tests.gd` (in the normal suite) needs no network.
- Two windows on one machine: start the game twice, open one to friends, join `127.0.0.1` from the other. Both use the same `characters.json`, so play different slots.
- Two machines at home: the Join page lists the game, or type the address the escape menu shows. Windows asks once whether Godot may be reached; say yes for private networks.
- Over the internet: the escape menu shows the address if the router agreed. Otherwise forward UDP port 24545 in the router, or use a VPN like Tailscale, or Steam.
- **Over Steam: two accounts on two machines,** both with Steam running, friends of each other, on the same state of the project. One opens the escape menu and chooses Open on Steam; the other opens Join and waits a few seconds for "...'s game on Steam". One account cannot join itself: the plugin refuses it.
- `tests/steam_tests.gd` (in the normal suite) has a double in Steam's place.

## Later, not planned yet
Parties split over several maps, a new host when the old one leaves, strangers and public games, playing against each other, voice, saving the world, an own Steam App ID.
