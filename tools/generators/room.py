"""The Room helper of the Haunted Graveyard's generators: a DungeonRoom scene with its fence, props,
spawns and lanes kept clear in from every door. Used by graveyard.py and graveyard_rooms.py."""
import math
import random

from tscn import Scene, tr, turned, vec2, num, rot_y

PROPS = "scenes/props/graveyard/"
ROOMS = "scenes/maps/graveyard/rooms/"
POT = "res://scenes/maps/pot.tscn"
FINDS = "res://resources/loot/graveyard_finds.tres"


class Room:
    """A dungeon room: its cells (x, z, width, depth), a door in the middle of every cell edge on the
    outline (on the sides allowed: 1 north, 2 east, 4 south, 8 west), and a lane kept free 10 m in from
    every door, even of landmarks, since the layout decides which doors are used."""
    def __init__(self, file, root_name, kind, size, final=False, seed=1, cells=None, sides=15, first=True, fence=True):
        self.s = Scene(root_name, "Node3D")
        self.file = file
        self.size = size
        self.rng = random.Random(seed)
        self.cells = cells or [(-size[0] / 2, -size[1] / 2, size[0], size[1])]
        self.sides = sides
        s = self.s
        root = {"script": s.script("res://scripts/maps/dungeon_room.gd"), "kind": '&"%s"' % kind, "size": vec2(*size)}
        if cells:
            root["cells"] = "Array[Rect2]([%s])" % ", ".join("Rect2(%s, %s, %s, %s)" % tuple(num(v) for v in c) for c in cells)
        if sides != 15:
            root["door_sides"] = str(sides)
        root["is_final"] = num(final)
        if not first:
            root["can_be_first"] = "false"
        # Written when saved, so a room may add to it (see the ghastly room's trigger).
        self.root_props = root
        self.root_paths = []
        if fence:
            s.node("Fence", "Node3D", ".", {"script": s.script("res://scripts/maps/grave_fence.gd"), "size": vec2(*size), "south": "1", "north": "0" if final else "1"})
        s.node("Props", "Node3D", ".")
        s.node("Enemies", "Node3D", ".")
        self.taken = []
        self.counts = {}
        self.lanes = []
        for px, pz, ox, oz in self.doors():
            for k in range(0, 11, 2):
                self.lanes.append((px - ox * k, pz - oz * k, 2.2))

    def doors(self):
        """Like DungeonRoom.doors_of: (x, z, out x, out z) for every door."""
        found = []
        for x0, z0, w, d in self.cells:
            mx, mz = x0 + w / 2, z0 + d / 2
            for px, pz, ox, oz, side in [(mx, z0, 0, -1, 1), (x0 + w, mz, 1, 0, 2), (mx, z0 + d, 0, 1, 4), (x0, mz, -1, 0, 8)]:
                bx, bz = px + ox * 0.5, pz + oz * 0.5
                if self.sides & side and not any(cx <= bx < cx + cw and cz <= bz < cz + cd for cx, cz, cw, cd in self.cells):
                    found.append((px, pz, ox, oz))
        return found

    def inside(self, x, z, margin):
        return any(cx + margin <= x <= cx + cw - margin and cz + margin <= z <= cz + cd - margin for cx, cz, cw, cd in self.cells)

    def on_lane(self, x, z, room):
        return any(math.hypot(x - a, z - b) < room + r for a, b, r in self.lanes)

    def area(self):
        return sum(w * d for _, _, w, d in self.cells)

    def free(self, x, z, room=1.4):
        if not self.inside(x, z, 1.5) or self.on_lane(x, z, room):
            return False
        return all(math.hypot(x - a, z - b) >= room + r for a, b, r in self.taken)

    def take(self, x, z, room):
        self.taken.append((x, z, room))

    def prop(self, kind, x, z, yaw=0.0, room=0.8, force=False, y=0.0):
        if not force and not self.free(x, z, room):
            return False
        assert not self.on_lane(x, z, room), (self.file, kind, x, z)
        self.take(x, z, room)
        n = self.counts.get(kind, 0) + 1
        self.counts[kind] = n
        name = "".join(part.capitalize() for part in kind.split("_")) + str(n)
        self.s.node(name, None, "Props", {"transform": tr((x, y, z), rot_y(yaw))}, instance=self.s.scene("res://" + PROPS + kind + ".tscn"))
        return True

    def thing(self, path, base, x, z, yaw=0.0, room=0.8, force=False, props=None, y=0.0):
        """An instance of any scene among the props, named [base] and a number; None if no room."""
        if not force and not self.free(x, z, room):
            return None
        assert not self.on_lane(x, z, room), (self.file, base, x, z)
        self.take(x, z, room)
        n = self.counts.get(base, 0) + 1
        self.counts[base] = n
        name = base + str(n)
        values = {"transform": tr((x, y, z), rot_y(yaw))}
        values.update(props or {})
        self.s.node(name, None, "Props", values, instance=self.s.scene(path))
        return "Props/" + name

    def pot(self, x, z, yaw=0.0, force=False, y=0.0):
        """A pot to break for its loot, now and then one of the graveyard's finds too."""
        pot = self.thing(POT, "Pot", x, z, yaw, 0.9, force, y=y)
        if pot:
            self.s.node("RareDropper", "Node", pot, {"script": self.s.script("res://scripts/loot/loot_dropper.gd"), "table": self.s.resource(FINDS), "random_seed": "7"})
        return pot

    def loot(self, pots, coffins=0):
        """Something to break or search in every room: [pots] pots and [coffins] sealed coffins on free
        ground, after everything else (so the rest keeps its places)."""
        x0 = min(c[0] for c in self.cells) + 3.0
        x1 = max(c[0] + c[2] for c in self.cells) - 3.0
        z0 = min(c[1] for c in self.cells) + 3.0
        z1 = max(c[1] + c[3] for c in self.cells) - 3.0
        placed = tries = 0
        while placed < pots + coffins and tries < 600:
            tries += 1
            x, z, yaw = self.rng.uniform(x0, x1), self.rng.uniform(z0, z1), self.rng.uniform(0, 6.28)
            if not self.free(x, z, 1.3):
                continue
            if placed < coffins:
                self.prop("sealed_coffin", x, z, yaw, 1.3)
            else:
                self.pot(x, z, yaw)
            placed += 1
        assert placed == pots + coffins, (self.file, placed)

    def tilted(self, kind, x, z, yaw, lean, y=0.0):
        self.take(x, z, 0.5)
        n = self.counts.get(kind, 0) + 1
        self.counts[kind] = n
        name = "".join(part.capitalize() for part in kind.split("_")) + str(n)
        self.s.node(name, None, "Props", {"transform": turned((x, y, z), yaw, lean, self.rng.uniform(-0.06, 0.06))}, instance=self.s.scene("res://" + PROPS + kind + ".tscn"))

    def path(self, to_z=None):
        length = self.size[1] if to_z is None else self.size[1] / 2 - to_z
        centre = self.size[1] / 2 - length / 2
        self.s.patch("Path", ".", (0, 0.02, centre), (3.6, length), "slate")
        # Keep the path itself clear.
        for z in range(int(-self.size[1] / 2), int(self.size[1] / 2) + 1, 2):
            if to_z is None or z >= to_z:
                self.take(0, z, 1.6)

    def grave_rows(self, x_from, x_to, z_from, z_to, row_gap=4.5, step=3.0, skip=0.2):
        z = z_from
        while z >= z_to:
            x = x_from
            while x <= x_to:
                for side in (-1, 1):
                    gx = side * x + self.rng.uniform(-0.25, 0.25)
                    if self.rng.random() > skip and self.free(gx, z, 0.6):
                        kind = "tombstone" if self.rng.random() < 0.78 else self.rng.choice(["cross_grave", "broken_grave"])
                        if kind == "tombstone":
                            self.tilted(kind, gx, z, self.rng.uniform(-0.12, 0.12), self.rng.uniform(-0.12, 0.08))
                        else:
                            self.prop(kind, gx, z, self.rng.uniform(-0.2, 0.2), 0.6)
                x += step
            z -= row_gap

    def spawns(self, count, x_range, z_range, pool=None, dormant=True, posted=False, parent="Enemies"):
        made = 0
        tries = 0
        while made < count and tries < 400:
            tries += 1
            x = self.rng.uniform(*x_range) * self.rng.choice([-1, 1])
            z = self.rng.uniform(*z_range)
            if self.free(x, z, 1.6):
                self.take(x, z, 1.6)
                self.spawn_at(parent, "Spawn%d" % (made + 1), x, z, pool, dormant, posted)
                # Every other one climbs out at its own tombstone, which bursts into a skull.
                if made % 2 == 0 and not self.on_lane(x, z - 1.0, 0.5):
                    self.tilted("tombstone", x, z - 1.0, self.rng.uniform(-0.12, 0.12), self.rng.uniform(-0.12, 0.08))
                made += 1
        assert made == count, (self.file, made, count)

    def spawn_at(self, parent, name, x, z, pool=None, dormant=True, posted=False, y=0.0):
        props = {"transform": tr((x, y + 0.05, z)), "script": self.s.script("res://scripts/maps/enemy_spawn.gd")}
        if pool:
            props["pool"] = "Array[PackedScene]([%s])" % ", ".join(self.s.scene(path) for path in pool)
        props["dormant"] = num(dormant)
        props["posted"] = num(posted)
        self.s.node(name, "Marker3D", parent, props)

    def awakening(self):
        self.s.node("Awakening", "Node3D", ".", {"script": self.s.script("res://scripts/maps/awakening.gd"),
                                                 "sleepers": 'NodePath("../Enemies")'}, paths=["sleepers"])

    def scatter(self, kinds, count, room=1.0):
        hx, hz = self.size[0] / 2 - 2.5, self.size[1] / 2 - 2.5
        placed = 0
        tries = 0
        while placed < count and tries < 300:
            tries += 1
            kind = self.rng.choice(kinds)
            if self.prop(kind, self.rng.uniform(-hx, hx), self.rng.uniform(-hz, hz), self.rng.uniform(0, 6.28), room):
                placed += 1

    def save(self):
        self.s.root(self.root_props, self.root_paths or None)
        self.s.save(ROOMS + self.file)
