"""The Haunted Graveyard: its props (tombstones, graves, statues, lanterns...), the plain graveyard rooms
(regular, long, the L), the ritual, the passage and the map. Run before graveyard_rooms.py:
    python -I tools/generators/graveyard.py && python -I tools/generators/graveyard_rooms.py"""
import io, math, random, re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import ROOT, Scene, tr, turned, vec3, vec2, color, num, rot_x, rot_y, rot_z, mat_mul, scale
from room import Room, PROPS, ROOMS, FINDS
os.chdir(ROOT)
SKULL = "res://resources/projectiles/flaming_skull.tres"


def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


write("resources/materials/dirt.tres", """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/toon.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/base_color = Color(0.3, 0.24, 0.19, 1)
shader_parameter/faceted = true
shader_parameter/pattern = 1
""")


# --- Props ---

def tombstone():
    s = Scene("Tombstone", "StaticBody3D")
    shape = s.sub("BoxShape3D", {"size": vec3(0.75, 1.2, 0.22)})
    body = s.box_mesh((0.75, 0.85, 0.2), "slate")
    top = s.sub("CylinderMesh", {"material": s.material("slate"), "top_radius": "0.375", "bottom_radius": "0.375", "height": "0.2", "radial_segments": "10", "rings": "1"})
    line = s.box_mesh((0.36, 0.05, 0.05), "stone_dark")
    s.root({"collision_layer": "9", "collision_mask": "0", "script": s.script("res://scripts/maps/breakable.gd"),
            "record_name": '"Tombstone"', "piece_color": color(0.42, 0.42, 0.46), "piece_count": "12",
            "stray": s.resource(SKULL), "stray_damage": "18.0"})
    s.node("Stats", "Node", ".", {"script": s.script("res://scripts/components/stats.gd"), "team": '&"enemies"', "max_health": "30.0",
                                  "health_regen": "0.0", "gloop_regen": "0.0"})
    s.node("Statuses", "Node", ".", {"script": s.script("res://scripts/status/statuses.gd"), "stats": 'NodePath("../Stats")'}, paths=["stats"])
    s.node("CollisionShape3D", "CollisionShape3D", ".", {"transform": tr((0, 0.6, 0)), "shape": shape})
    s.node("Model", "Node3D", ".")
    s.mesh("Body", "Model", tr((0, 0.425, 0)), body)
    s.mesh("Top", "Model", tr((0, 0.85, 0), rot_x(math.pi / 2)), top)
    s.mesh("LineA", "Model", tr((0, 0.72, 0.11)), line)
    s.mesh("LineB", "Model", tr((0, 0.6, 0.11), scale(0.7, 1, 1)), line)
    s.node("DamageNumbers", "Node", ".", {"script": s.script("res://scripts/components/damage_numbers.gd")})
    s.node("HitSounds", "Node", ".", {"script": s.script("res://scripts/audio/hit_sounds.gd"), "death": s.resource("res://resources/sounds/smash.tres")})
    s.save(PROPS + "tombstone.tscn")


def static_prop(name, root_name, build, shape=None, shape_at=(0, 0, 0)):
    s = Scene(root_name, "StaticBody3D")
    s.root()
    if shape is not None:
        kind, props = shape
        s.node("Shape", "CollisionShape3D", ".", {"transform": tr(shape_at), "shape": s.sub(kind, props)})
    build(s)
    s.save(PROPS + name + ".tscn")


def mesh_prop(name, root_name, build, groups=None):
    s = Scene(root_name, "Node3D")
    s.root(groups=groups)
    build(s)
    s.save(PROPS + name + ".tscn")


def cross_grave(s):
    s.mesh("Upright", ".", tr((0, 0.7, 0)), s.box_mesh((0.18, 1.4, 0.14), "stone_wall"))
    s.mesh("Arm", ".", tr((0, 1.0, 0)), s.box_mesh((0.7, 0.16, 0.14), "stone_wall"))
    s.mesh("Mound", ".", tr((0, 0.06, 0.9)), s.box_mesh((0.8, 0.14, 1.6), "dirt"))


def obelisk(s):
    s.mesh("Base", ".", tr((0, 0.2, 0)), s.box_mesh((0.9, 0.4, 0.9), "stone_dark"))
    shaft = s.sub("CylinderMesh", {"material": s.material("stone_wall"), "top_radius": "0.16", "bottom_radius": "0.34", "height": "2.6", "radial_segments": "4", "rings": "1"})
    tip = s.sub("CylinderMesh", {"material": s.material("stone_wall"), "top_radius": "0.0", "bottom_radius": "0.16", "height": "0.32", "radial_segments": "4", "rings": "1"})
    s.mesh("Shaft", ".", tr((0, 1.7, 0), rot_y(math.pi / 4)), shaft)
    s.mesh("Tip", ".", tr((0, 3.16, 0), rot_y(math.pi / 4)), tip)


def broken_grave(s):
    s.mesh("Stump", ".", turned((0, 0.22, 0), 0, 0.12, 0.05), s.box_mesh((0.75, 0.48, 0.2), "slate"))
    s.mesh("Piece", ".", turned((0.25, 0.06, 0.55), 0.6, math.pi / 2 - 0.08, 0), s.box_mesh((0.7, 0.45, 0.18), "slate"))
    s.mesh("Shard", ".", turned((-0.4, 0.04, 0.35), 1.3, 0.3, 0.2), s.box_mesh((0.22, 0.08, 0.16), "slate"))


def coffin(s):
    # Open: four walls round a dark floor, so no two faces lie on top of each other (PS1 snapping makes
    # those flicker).
    side = s.box_mesh((0.07, 0.35, 1.9), "wood")
    end = s.box_mesh((0.56, 0.35, 0.07), "wood")
    s.mesh("WallLeft", ".", tr((-0.315, 0.175, 0)), side)
    s.mesh("WallRight", ".", tr((0.315, 0.175, 0)), side)
    s.mesh("WallHead", ".", tr((0, 0.175, -0.915)), end)
    s.mesh("WallFoot", ".", tr((0, 0.175, 0.915)), end)
    s.mesh("Inside", ".", tr((0, 0.04, 0)), s.box_mesh((0.56, 0.08, 1.76), "pupil"))
    s.mesh("Lid", ".", turned((0.62, 0.32, 0.1), 0.05, 0, 1.2), s.box_mesh((0.72, 0.06, 1.95), "wood"))


def bones(s):
    rng = random.Random(3)
    bone = s.box_mesh((0.05, 0.05, 0.34), "bone")
    for i in range(6):
        s.mesh("Bone%d" % i, ".", turned((rng.uniform(-0.5, 0.5), 0.03, rng.uniform(-0.5, 0.5)), rng.uniform(0, 6.28), 0, rng.uniform(-0.1, 0.1)), bone)
    skull = s.sub("SphereMesh", {"material": s.material("bone"), "radius": "0.12", "height": "0.22", "radial_segments": "8", "rings": "4"})
    s.mesh("Skull", ".", tr((0.15, 0.1, -0.1)), skull)


def dead_bush(s):
    rng = random.Random(5)
    twig = s.box_mesh((0.05, 0.7, 0.05), "trunk")
    for i in range(7):
        yaw = i / 7.0 * 6.28 + rng.uniform(-0.3, 0.3)
        lean = rng.uniform(0.35, 0.8)
        length = rng.uniform(0.7, 1.1)
        up = (math.sin(lean) * math.cos(yaw), math.cos(lean), math.sin(lean) * math.sin(yaw))
        s.mesh("Twig%d" % i, ".", turned((up[0] * 0.35 * length, 0.35 * length * up[1], up[2] * 0.35 * length), -yaw, 0, -lean, (1, length, 1)), twig)


def lantern_post(s):
    s.mesh("Post", ".", tr((0, 1.1, 0)), s.box_mesh((0.08, 2.2, 0.08), "iron"))
    s.mesh("Arm", ".", tr((0.2, 2.15, 0)), s.box_mesh((0.42, 0.05, 0.05), "iron"))
    s.mesh("Cage", ".", tr((0.38, 1.92, 0)), s.box_mesh((0.2, 0.28, 0.2), "pupil"))
    s.mesh("Core", ".", tr((0.38, 1.92, 0)), s.box_mesh((0.1, 0.16, 0.1), "soul_fire"))
    s.node("Flames", "CPUParticles3D", ".", {"transform": tr((0.38, 2.0, 0)), "script": s.script("res://scripts/visuals/soul_flames.gd"),
                                             "area": vec3(0.12, 0.12, 0.12), "size": "0.05"})
    s.node("Light", "OmniLight3D", ".", {"transform": tr((0.38, 1.9, 0)), "light_color": color(0.35, 1, 0.45), "light_energy": "1.1",
                                         "omni_range": "6.0", "script": s.script("res://scripts/visuals/fire_light.gd"), "flicker": "0.15"})


def broken_fence(s):
    bar = s.box_mesh((0.08, 2.0, 0.08), "iron")
    s.mesh("BarA", ".", turned((0, 0.05, 0), 0.2, math.pi / 2, 0), bar)
    s.mesh("BarB", ".", turned((0.5, 0.05, 0.3), -0.5, math.pi / 2, 0), bar)
    s.mesh("BarC", ".", turned((-0.6, 0.75, 0), 0, 0, 0.5), bar)
    s.mesh("Rail", ".", turned((0.1, 0.05, -0.4), 1.2, math.pi / 2, 0, (1, 1.4, 1)), bar)


def angel(s):
    s.mesh("Pedestal", ".", tr((0, 0.5, 0)), s.box_mesh((1.0, 1.0, 1.0), "stone_dark"))
    robe = s.sub("CylinderMesh", {"material": s.material("stone_wall"), "top_radius": "0.16", "bottom_radius": "0.36", "height": "1.25", "radial_segments": "8", "rings": "1"})
    head = s.sub("SphereMesh", {"material": s.material("stone_wall"), "radius": "0.16", "height": "0.3", "radial_segments": "8", "rings": "4"})
    wing = s.box_mesh((0.62, 1.0, 0.07), "stone_wall")
    s.mesh("Robe", ".", tr((0, 1.62, 0)), robe)
    s.mesh("Head", ".", tr((0, 2.4, 0.02)), head)
    s.mesh("WingLeft", ".", turned((-0.32, 1.95, -0.2), 0.45, 0.15, 0.3), wing)
    s.mesh("WingRight", ".", turned((0.32, 1.95, -0.2), -0.45, 0.15, -0.3), wing)
    s.mesh("Arms", ".", turned((0, 1.95, 0.16), 0, 0.5, 0), s.box_mesh((0.36, 0.12, 0.3), "stone_wall"))


def mausoleum(s):
    s.box("Walls", ".", (0, 0, 0), (3.0, 2.8, 3.2), "stone_wall")
    s.box("Roof", ".", (0, 2.8, 0), (3.5, 0.3, 3.7), "stone_dark")
    s.box("Ridge", ".", (0, 3.1, 0), (3.5, 0.4, 1.6), "stone_dark")
    s.box("Step", ".", (0, 0, 1.9), (1.6, 0.16, 0.6), "stone_dark")
    s.mesh("Door", ".", tr((0, 1.05, 1.61)), s.box_mesh((1.1, 2.1, 0.04), "pupil"))
    candle = s.box_mesh((0.08, 0.16, 0.08), "soul_fire")
    s.mesh("CandleLeft", ".", tr((-0.75, 0.24, 2.0)), candle)
    s.mesh("CandleRight", ".", tr((0.75, 0.24, 2.0)), candle)


def well(s):
    ring = s.sub("CylinderMesh", {"material": s.material("stone_wall"), "top_radius": "0.9", "bottom_radius": "0.95", "height": "0.8", "radial_segments": "8", "rings": "1"})
    hole = s.sub("CylinderMesh", {"material": s.material("pupil"), "top_radius": "0.7", "bottom_radius": "0.7", "height": "0.02", "radial_segments": "8", "rings": "1"})
    s.mesh("Ring", ".", tr((0, 0.4, 0)), ring)
    s.mesh("Hole", ".", tr((0, 0.81, 0)), hole)
    post = s.box_mesh((0.12, 1.9, 0.12), "wood")
    s.mesh("PostLeft", ".", tr((-0.8, 0.95, 0)), post)
    s.mesh("PostRight", ".", tr((0.8, 0.95, 0)), post)
    s.mesh("Bar", ".", tr((0, 1.7, 0)), s.box_mesh((1.7, 0.08, 0.08), "wood"))
    s.mesh("RoofA", ".", turned((0, 2.0, 0.32), 0, 0.6, 0), s.box_mesh((2.0, 0.06, 0.8), "wood"))
    s.mesh("RoofB", ".", turned((0, 2.0, -0.32), 0, -0.6, 0), s.box_mesh((2.0, 0.06, 0.8), "wood"))


def iron_gate(s):
    s.box("PillarLeft", ".", (-2.55, 0, 0), (0.55, 3.0, 0.55), "stone_dark")
    s.box("PillarRight", ".", (2.55, 0, 0), (0.55, 3.0, 0.55), "stone_dark")
    s.mesh("Arch", ".", tr((0, 3.05, 0)), s.box_mesh((5.6, 0.14, 0.14), "iron"))
    spike = s.box_mesh((0.06, 0.3, 0.06), "iron")
    for i in range(7):
        s.mesh("Spike%d" % i, ".", tr((-1.8 + i * 0.6, 3.27, 0)), spike)


def dead_tree(s):
    s.box("Trunk", ".", (0, 0, 0), (0.38, 3.4, 0.38), "trunk")
    branch = s.box_mesh((0.14, 1.3, 0.14), "trunk")
    twig = s.box_mesh((0.08, 0.7, 0.08), "trunk")
    s.mesh("BranchA", ".", "Transform3D(0.7071, 0.7071, 0, -0.7071, 0.7071, 0, 0, 0, 1, 0.45, 2.7, 0)", branch)
    s.mesh("BranchB", ".", "Transform3D(0.6634, -0.5567, 0.5, 0.6428, 0.766, 0, -0.383, 0.3214, 0.866, -0.4, 3.1, 0.1)", branch)
    s.mesh("TwigA", ".", "Transform3D(0.9659, 0.2588, 0, -0.2588, 0.9659, 0, 0, 0, 1, 0.95, 3.35, 0)", twig)
    s.mesh("TwigB", ".", "Transform3D(0.4698, -0.171, 0.866, 0.342, 0.9397, 0, -0.8138, 0.2962, 0.5, -0.15, 3.75, 0.2)", twig)


def tomb(s):
    s.box("Base", ".", (0, 0, 0), (1.3, 0.7, 2.3), "stone_wall")
    s.box("Lid", ".", (0, 0.7, 0), (1.45, 0.14, 2.45), "stone_dark")
    candle = s.box_mesh((0.08, 0.16, 0.08), "soul_fire")
    s.mesh("Candle", ".", tr((0.45, 0.92, 0.9)), candle)


tombstone()
static_prop("cross_grave", "CrossGrave", cross_grave, ("BoxShape3D", {"size": vec3(0.2, 1.4, 0.2)}), (0, 0.7, 0))
static_prop("obelisk", "Obelisk", obelisk, ("BoxShape3D", {"size": vec3(0.9, 3.3, 0.9)}), (0, 1.65, 0))
static_prop("broken_grave", "BrokenGrave", broken_grave, ("BoxShape3D", {"size": vec3(0.75, 0.48, 0.24)}), (0, 0.24, 0))
static_prop("coffin", "Coffin", coffin, ("BoxShape3D", {"size": vec3(0.7, 0.36, 1.9)}), (0, 0.18, 0))
mesh_prop("bones", "Bones", bones)
mesh_prop("dead_bush", "DeadBush", dead_bush)
static_prop("lantern_post", "LanternPost", lantern_post, ("BoxShape3D", {"size": vec3(0.14, 2.2, 0.14)}), (0, 1.1, 0))
mesh_prop("broken_fence", "BrokenFence", broken_fence)
static_prop("angel_statue", "AngelStatue", angel, ("BoxShape3D", {"size": vec3(1.0, 2.6, 1.0)}), (0, 1.3, 0))
mesh_prop("mausoleum", "Mausoleum", mausoleum)
static_prop("well", "Well", well, ("CylinderShape3D", {"radius": "0.95", "height": "0.8"}), (0, 0.4, 0))
mesh_prop("iron_gate", "IronGate", iron_gate, groups=["map_gates"])
mesh_prop("dead_tree", "DeadTree", dead_tree)
mesh_prop("tomb", "Tomb", tomb)


def sealed_coffin():
    """A closed coffin to search with E, once: 60% an item (the graveyard's finds first, else the common
    table at the dungeon's rank), else a skeleton climbs out of it. Its lid slides aside."""
    s = Scene("SealedCoffin", "StaticBody3D")
    s.root({"script": s.script("res://scripts/maps/dug_grave.gd"), "item_chance": "0.6", "loot": s.resource("res://resources/loot/dummy_loot.tres"),
            "rares": s.resource(FINDS), "out_distance": "1.5", "lid": 'NodePath("Lid")', "lid_moved": vec3(0.62, -0.3, 0.1)}, paths=["lid"])
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 0.25, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(0.72, 0.5, 1.95)})})
    side = s.box_mesh((0.08, 0.44, 1.9), "wood")
    end = s.box_mesh((0.56, 0.44, 0.08), "wood")
    s.mesh("WallLeft", ".", tr((-0.32, 0.22, 0)), side)
    s.mesh("WallRight", ".", tr((0.32, 0.22, 0)), side)
    s.mesh("WallHead", ".", tr((0, 0.22, -0.91)), end)
    s.mesh("WallFoot", ".", tr((0, 0.22, 0.91)), end)
    s.mesh("Inside", ".", tr((0, 0.04, 0)), s.box_mesh((0.56, 0.08, 1.74), "pupil"))
    s.node("Lid", "Node3D", ".", {"transform": tr((0, 0.47, 0))})
    s.mesh("Board", "Lid", tr((0, 0, 0)), s.box_mesh((0.76, 0.07, 2.0), "wood"))
    s.mesh("Cross", "Lid", tr((0, 0.045, -0.35)), s.box_mesh((0.08, 0.03, 0.8), "iron"))
    s.mesh("CrossBar", "Lid", tr((0, 0.045, -0.5)), s.box_mesh((0.42, 0.03, 0.08), "iron"))
    s.save(PROPS + "sealed_coffin.tscn")


sealed_coffin()


# The Skeleton Caster and the bull's weight were made here once; their scenes are kept by hand now.


# --- The passage between rooms ---

p = Scene("Passage", "Node3D")
p.root()
p.node("Fence", "Node3D", ".", {"transform": tr((0, 0, -3)), "script": p.script("res://scripts/maps/grave_fence.gd"),
                                "size": vec2(4.5, 6), "south": "2", "north": "2"})
p.patch("Path", ".", (0, 0.02, -3), (3.6, 6), "slate")
p.node("Gate", None, ".", {"transform": tr((0, 0, -3))}, instance=p.scene("res://" + PROPS + "iron_gate.tscn"))
p.node("LanternLeft", None, ".", {"transform": tr((-1.9, 0, -0.8), rot_y(math.pi))}, instance=p.scene("res://" + PROPS + "lantern_post.tscn"))
p.node("LanternRight", None, ".", {"transform": tr((1.9, 0, -5.2))}, instance=p.scene("res://" + PROPS + "lantern_post.tscn"))
p.save("scenes/maps/graveyard/passage.tscn")


# --- Rooms ---

def graveyard_room(file, root_name, kind, size, spawn_count, seed, extras, loot, cells=None):
    r = Room(file, root_name, kind, size, seed=seed, cells=cells)
    hx, hz = size[0] / 2, size[1] / 2
    # Landmarks first, so the graves keep clear of them.
    for kind_, x, z, yaw, room in extras:
        r.prop(kind_, x, z, yaw, room, force=True)
    for i in range(max(2, int(r.area() / 500))):
        r.prop("tomb", r.rng.uniform(4, hx - 4) * r.rng.choice([-1, 1]), r.rng.uniform(-hz + 6, hz - 6), r.rng.choice([0, math.pi / 2]), 1.9)
    for i in range(4 if not cells else 6):
        r.prop("dead_tree", r.rng.choice([-1, 1]) * (hx - 3.5), r.rng.uniform(-hz + 4, hz - 4), r.rng.uniform(0, 6.28), 1.2)
    r.spawns(spawn_count, (4.0, hx - 4.0), (-hz + 6.0, hz - 7.0))
    r.grave_rows(4.5, hx - 2.5, hz - 5.5, -hz + 6.0)
    r.scatter(["bones", "dead_bush", "broken_fence", "coffin", "bones", "dead_bush"], int(r.area() / 160), 0.8)
    r.loot(*loot)
    r.awakening()
    r.save()


graveyard_room("graveyard.tscn", "GraveyardRoom", "graveyard", (40, 40), 6, 11,
               [("angel_statue", -9, 7, 0.3, 1.6), ("obelisk", 10, -6, 0.2, 1.2)], (3, 1))
graveyard_room("graveyard_long.tscn", "LongGraveyardRoom", "graveyard_long", (30, 64), 7, 12,
               [("angel_statue", 7, 10, -0.4, 1.6), ("obelisk", -7, -14, 0.5, 1.2), ("coffin", 5, -22, 1.2, 1.2)], (4, 1))
graveyard_room("graveyard_xl.tscn", "XLGraveyardRoom", "graveyard_l", (72, 72), 10, 13,
               [("mausoleum", -24, -24, math.pi / 2, 3.2), ("well", -20, 20, 0.0, 1.6), ("angel_statue", 22, 22, -0.4, 1.6),
                ("angel_statue", -8, -8, 0.6, 1.6), ("obelisk", -10, 12, 0.0, 1.2), ("obelisk", 10, 26, 0.3, 1.2)], (6, 2),
               cells=[(-36, -36, 36, 36), (-36, 0, 36, 36), (0, 0, 36, 36)])


# --- The ritual: the boss's room ---

r = Room("ritual.tscn", "RitualRoom", "ritual", (50, 50), final=True, seed=21, sides=4)
s = r.s
s.node("Crypt", "Node3D", ".")
s.box("Walls", "Crypt", (0, 0, -19), (8, 4, 6), "stone_wall")
s.box("Roof", "Crypt", (0, 4, -19), (8.8, 0.5, 6.8), "stone_dark")
s.box("Ridge", "Crypt", (0, 4.5, -19), (8.8, 0.6, 3.4), "stone_dark")
s.box("StepLow", "Crypt", (0, 0, -15.5), (3.2, 0.2, 1), "stone_dark")
s.mesh("Doorway", "Crypt", tr((0, 1.3, -15.98)), s.box_mesh((1.8, 2.6, 0.06), "pupil"))
s.node("Doors", "Node3D", "Crypt", {"transform": tr((0, 0, -15.94))})
leaf = s.box_mesh((0.88, 2.5, 0.08), "wood")
s.node("Left", "Node3D", "Crypt/Doors", {"transform": tr((-0.9, 0, 0))})
s.mesh("Leaf", "Crypt/Doors/Left", tr((0.44, 1.25, 0)), leaf)
s.node("Right", "Node3D", "Crypt/Doors", {"transform": tr((0.9, 0, 0))})
s.mesh("Leaf", "Crypt/Doors/Right", tr((-0.44, 1.25, 0)), leaf)
s.node("DoorGlow", "OmniLight3D", "Crypt", {"transform": tr((0, 1.6, -15.2)), "light_color": color(0.35, 1, 0.45), "light_energy": "1.2", "omni_range": "7.0"})
candle = s.box_mesh((0.08, 0.16, 0.08), "soul_fire")
s.mesh("Candle1", "Crypt", tr((-3.4, 0.08, -15.6)), candle)
s.mesh("Candle2", "Crypt", tr((3.4, 0.08, -15.6)), candle)
for x, z, room in [(0, -19, 5.5), (0, -15.5, 2.5)]:
    r.take(x, z, room)
# From where the layout's path in from the door ends (10 m in) to the crypt.
s.patch("Path", ".", (0, 0.02, 0), (3.6, 30), "slate")
for z in range(-15, 16, 2):
    r.take(0, z, 1.6)
# The ritual circle in the middle, on a dais above the path (round 32: the path covered it): low, its rim
# sloped so that enemies walk up, who cannot step.
centre = (0, 0, -1)
DAIS, TOP, FOOT = 0.3, 5.4, 6.2
s.node("Ritual", "Node3D", ".", {"transform": tr(centre)})
disc = s.sub("CylinderMesh", {"material": s.material("stone_dark"), "top_radius": num(TOP), "bottom_radius": num(FOOT), "height": num(DAIS), "radial_segments": "16", "rings": "1"})
rim = []
for i in range(16):
    angle = i * math.tau / 16
    rim += [math.sin(angle) * FOOT, 0, math.cos(angle) * FOOT, math.sin(angle) * TOP, DAIS, math.cos(angle) * TOP]
s.node("Dais", "StaticBody3D", "Ritual")
s.node("Shape", "CollisionShape3D", "Ritual/Dais", {"shape": s.sub("ConvexPolygonShape3D", {"points": "PackedVector3Array(%s)" % ", ".join(num(v) for v in rim)})})
ring = s.sub("TorusMesh", {"material": s.material("soul_fire"), "inner_radius": "4.55", "outer_radius": "4.75", "rings": "24", "ring_segments": "3"})
s.node("Circle", "MeshInstance3D", "Ritual", {"transform": tr((0, DAIS / 2, 0)), "mesh": disc})
s.node("Ring", "MeshInstance3D", "Ritual", {"transform": tr((0, DAIS + 0.02, 0), scale(1, 0.15, 1)), "mesh": ring})
star = [(math.sin(i * math.tau / 5) * 3.6, math.cos(i * math.tau / 5) * 3.6) for i in range(5)]
line = s.box_mesh((0.08, 0.02, 1.0), "soul_fire")
for i in range(5):
    a, b = star[i], star[(i + 2) % 5]
    length = math.hypot(b[0] - a[0], b[1] - a[1])
    yaw = math.atan2(b[0] - a[0], b[1] - a[1])
    s.node("Line%d" % (i + 1), "MeshInstance3D", "Ritual", {"transform": tr(((a[0] + b[0]) / 2, DAIS + 0.03, (a[1] + b[1]) / 2), mat_mul(rot_y(yaw), scale(1, 1, length))), "mesh": line})
for i in range(10):
    angle = i * math.tau / 10 + 0.31
    s.node("Candle%d" % (i + 1), "MeshInstance3D", "Ritual", {"transform": tr((math.sin(angle) * 5.1, DAIS + 0.08, math.cos(angle) * 5.1)), "mesh": candle})
s.node("Glow", "OmniLight3D", "Ritual", {"transform": tr((0, 1.2, 0)), "light_color": color(0.35, 1, 0.45), "light_energy": "1.6", "omni_range": "10.0",
                                         "script": s.script("res://scripts/visuals/fire_light.gd"), "flicker": "0.3", "speed": "3.0"})
caster_scene = "res://scenes/enemies/skeleton_caster.tscn"
for i in range(5):
    angle = i * math.tau / 5
    r.spawn_at("Ritual", "Caster%d" % (i + 1), math.sin(angle) * 4.3, math.cos(angle) * 4.3, [caster_scene], dormant=False, posted=True, y=DAIS)
r.take(0, -1, 6.2)
# On the step in front of the doors; the entrance is filmed from low beside the dais, looking up at them.
s.node("EntranceView", "Node3D", ".", {"transform": tr((4.2, 1.1, -6.2), mat_mul(rot_y(0.42), rot_x(0.04)))})
s.node("BossEncounter", "Node3D", ".", {"transform": tr((0, 0.2, -15.4)), "script": s.script("res://scripts/maps/boss_encounter.gd"),
                                        "boss_scene": s.scene("res://scenes/enemies/necromancer.tscn"), "watched": 'NodePath("../Ritual")',
                                        "doors": 'NodePath("../Crypt/Doors")', "glow": 'NodePath("../Crypt/DoorGlow")', "view": 'NodePath("../EntranceView")'}, paths=["watched", "doors", "glow", "view"])
r.prop("angel_statue", -6, -16, 0.4, 1.4, force=True)
r.prop("angel_statue", 6, -16, -0.4, 1.4, force=True)
for side in (-1, 1):
    r.prop("lantern_post", side * 2.6, 22, math.pi if side < 0 else 0.0, 0.4, force=True)
    r.prop("lantern_post", side * 2.6, 9, math.pi if side < 0 else 0.0, 0.4, force=True)
for x, z in [(-21, 21), (21, 21), (-21, -12), (21, -12)]:
    r.prop("dead_tree", x, z, r.rng.uniform(0, 6.28), 1.2, force=True)
for i in range(4):
    r.prop("tomb", r.rng.uniform(13, 20) * r.rng.choice([-1, 1]), r.rng.uniform(-10, 18), r.rng.choice([0, math.pi / 2]), 1.9)
r.grave_rows(12.0, 22.5, 20.0, -12.0, row_gap=5.0)
r.scatter(["bones", "dead_bush", "broken_fence", "bones"], 14, 0.8)
r.loot(4)
r.save()


# --- The map: the run around the rooms ---

old = io.open("scenes/maps/graveyard.tscn", encoding="utf-8").read()
env_start = old.index('[sub_resource type="ShaderMaterial" id="sky_material"]')
env_end = old.index('[sub_resource type="BoxShape3D" id="fence_long"]') if 'id="fence_long"' in old else old.index('[sub_resource type="BoxShape3D" id="entrance_wall"]')
environment = old[env_start:env_end].strip()
moon = re.search(r'\[node name="Moon" type="DirectionalLight3D" parent="\."\]\n(?:[^\[\n].*\n)*', old).group(0).strip()
g = []
g.append("[gd_scene format=3]\n")
g.append("""[ext_resource type="Script" path="res://scripts/maps/blockout_box.gd" id="box"]
[ext_resource type="Script" path="res://scripts/components/kill_plane.gd" id="kill"]
[ext_resource type="Script" path="res://scripts/audio/ambience.gd" id="ambience"]
[ext_resource type="Resource" path="res://resources/sounds/wind.tres" id="wind"]
[ext_resource type="Shader" path="res://shaders/ps1_sky.gdshader" id="sky_shader"]
[ext_resource type="Material" path="res://resources/materials/grave_grass.tres" id="m_grass"]
[ext_resource type="PackedScene" path="res://scenes/maps/game_shell.tscn" id="shell"]
[ext_resource type="PackedScene" path="res://scenes/maps/teleport_door.tscn" id="door"]
[ext_resource type="Script" path="res://scripts/maps/dungeon_layout.gd" id="layout"]
[ext_resource type="Resource" path="res://resources/dungeons/graveyard_scaling.tres" id="scaling"]
[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/passage.tscn" id="passage"]
[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/graveyard.tscn" id="room_graveyard"]
[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/graveyard_long.tscn" id="room_long"]
[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/graveyard_xl.tscn" id="room_xl"]
[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ritual.tscn" id="room_ritual"]
[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton.tscn" id="skeleton"]
[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton_archer.tscn" id="archer"]
[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton_bull.tscn" id="bull"]
[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton_caster.tscn" id="caster"]
[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton_brute.tscn" id="brute"]
""")
g.append(environment + "\n")
g.append("""[sub_resource type="BoxShape3D" id="entrance_wall"]
size = Vector3(7, 40, 0.4)

[sub_resource type="BoxShape3D" id="entrance_side"]
size = Vector3(0.4, 40, 2.4)

[sub_resource type="BoxShape3D" id="kill_shape"]
size = Vector3(800, 10, 800)

[node name="Graveyard" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("environment")
""")
g.append(moon + "\n")
g.append("""[node name="Ground" type="StaticBody3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -2, 0)
script = ExtResource("box")
size = Vector3(160, 2, 160)
material = ExtResource("m_grass")

[node name="EntranceWall" type="StaticBody3D" parent="."]
collision_layer = 32
collision_mask = 0

[node name="Shape" type="CollisionShape3D" parent="EntranceWall"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 20, 1.4)
shape = SubResource("entrance_wall")

[node name="SideWest" type="CollisionShape3D" parent="EntranceWall"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -3.3, 20, 0.6)
shape = SubResource("entrance_side")

[node name="SideEast" type="CollisionShape3D" parent="EntranceWall"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 3.3, 20, 0.6)
shape = SubResource("entrance_side")

[node name="EstateDoor" parent="." instance=ExtResource("door")]
transform = Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0.4)
destination = "res://scenes/maps/estate.tscn"
sign_text = "Glably's Estate"

[node name="Spawn" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.6, -6)

[node name="Dungeon" type="Node3D" parent="." node_paths=PackedStringArray("ground", "map_display")]
script = ExtResource("layout")
rooms = Array[PackedScene]([ExtResource("room_graveyard"), ExtResource("room_long"), ExtResource("room_xl")])
final_room = ExtResource("room_ritual")
pool = Array[PackedScene]([ExtResource("skeleton"), ExtResource("archer"), ExtResource("bull"), ExtResource("caster"), ExtResource("brute")])
scaling = ExtResource("scaling")
passage = ExtResource("passage")
ground = NodePath("../Ground")
map_display = NodePath("../Shell/MapDisplay")

[node name="KillPlane" type="Area3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -25, 0)
collision_layer = 4
collision_mask = 2
script = ExtResource("kill")

[node name="CollisionShape3D" type="CollisionShape3D" parent="KillPlane"]
shape = SubResource("kill_shape")

[node name="Shell" parent="." node_paths=PackedStringArray("spawn") instance=ExtResource("shell")]
spawn = NodePath("../Spawn")
area_name = "Haunted Graveyard"

[node name="Ambience" type="Node" parent="."]
script = ExtResource("ambience")
sound = ExtResource("wind")
volume_db = -10.0
""")
write("scenes/maps/graveyard.tscn", "\n".join(g))
print("ok")
