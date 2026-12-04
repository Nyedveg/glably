"""The Undying Beach (round 34, stage 5): its materials, its props (palms, barrels, powder barrels, the rowing
boat's wreck, a sign, Xs in the sand, lanterns, huts, light shafts), the two ways between islands (the rope
bridge and the sandbar), the four islands (landing, crescent cove, palm hill, powder store) and the map. Run:
    python -I tools/generators/beach.py"""
import io, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import ROOT, Scene, tr, turned, vec3, vec2, color, num, rot_x, rot_y, rot_z, mat_mul, scale
from room import Room
os.chdir(ROOT)

PROPS = "scenes/props/beach/"
MAPS = "scenes/maps/beach/"
ISLANDS = MAPS + "islands/"
SAND_ISLAND = "res://scripts/maps/sand_island.gd"
# The sea's surface, 1.2 m under the sand; one drowns 0.9 m below it (Water.depth), so islands reach deeper.
LEVEL = -1.2
DEPTH = 2.4
RUN = 2.0
CELL_HALF = 22.0
WARM = color(1, 0.72, 0.42)
PIRATE = "res://scenes/enemies/skeleton_pirate.tscn"
MUSKETEER = "res://scenes/enemies/skeleton_musketeer.tscn"
BOMBARDIER = "res://scenes/enemies/skeleton_bombardier.tscn"
CANNONEER = "res://scenes/enemies/skeleton_cannoneer.tscn"
PARROT = "res://scenes/enemies/undead_parrot.tscn"
FIRE_LIGHT = "res://scripts/visuals/fire_light.gd"

for folder in (PROPS, ISLANDS):
    os.makedirs(folder, exist_ok=True)


def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


def toon(name, base, pattern=1, faceted=False):
    lines = ['[gd_resource type="ShaderMaterial" format=3]', "", '[ext_resource type="Shader" path="res://shaders/toon.gdshader" id="1"]', "",
             "[resource]", "render_priority = 0", 'shader = ExtResource("1")', "shader_parameter/base_color = %s" % color(*base)]
    if faceted:
        lines.append("shader_parameter/faceted = true")
    if pattern:
        lines.append("shader_parameter/pattern = %d" % pattern)
    write("resources/materials/%s.tres" % name, "\n".join(lines) + "\n")


toon("sand", (0.8, 0.7, 0.5))
toon("beach_grass", (0.38, 0.56, 0.34), faceted=True)
write("resources/materials/sea.tres", """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/sea.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
""")
# Moonlight falling through the cave's roof: the haze's stipple, pale, thick near the sand.
write("resources/materials/shaft.tres", """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/haze.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/color = Color(0.66, 0.86, 0.96, 1)
shader_parameter/coverage = 0.3
shader_parameter/drift = 0.25
shader_parameter/patch_size = 4.0
""")


def outline_text(points):
    return "PackedVector2Array(%s)" % ", ".join("%s, %s" % (num(x), num(z)) for x, z in points)


def sand(s, name, parent, origin, points, material="sand", depth=DEPTH, run=RUN, lies_on=0):
    props = {"transform": tr(origin), "script": s.script(SAND_ISLAND), "outline": outline_text(points), "depth": num(depth),
             "run": num(run), "material": s.material(material)}
    if lies_on:
        props["lies_on"] = str(lies_on)
    return s.node(name, "StaticBody3D", parent, props)


# --- Props ---

def palm():
    """A palm leaning a little, its fronds drooping; only its trunk's foot collides."""
    s = Scene("Palm", "StaticBody3D")
    s.root()
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0.15, 1.5, 0)), "shape": s.sub("CylinderShape3D", {"radius": "0.24", "height": "3.0"})})
    segment = s.sub("CylinderMesh", {"material": s.material("trunk"), "top_radius": "0.15", "bottom_radius": "0.2", "height": "0.9",
                                     "radial_segments": "6", "rings": "1"})
    x = y = 0.0
    for i in range(6):
        lean = 0.04 + 0.05 * i
        dx, dy = math.sin(lean), math.cos(lean)
        s.mesh("Trunk%d" % (i + 1), ".", tr((x + dx * 0.42, y + dy * 0.42, 0), rot_z(-lean)), segment)
        x, y = x + dx * 0.84, y + dy * 0.84
    frond = s.box_mesh((0.55, 0.05, 2.5), "leaf")
    for i in range(7):
        yaw = i * math.tau / 7 + 0.3
        droop = 0.32 + 0.12 * (i % 3)
        reach = 1.2
        origin = (x + math.sin(yaw) * math.cos(droop) * reach, y - math.sin(droop) * reach + 0.1, math.cos(yaw) * math.cos(droop) * reach)
        s.mesh("Frond%d" % (i + 1), ".", turned(origin, yaw, droop), frond)
    nut = s.sub("SphereMesh", {"material": s.material("leather"), "radius": "0.13", "height": "0.26", "radial_segments": "6", "rings": "3"})
    for i, (ox, oz) in enumerate([(0.16, 0.05), (-0.08, 0.14), (0.0, -0.15)]):
        s.mesh("Nut%d" % (i + 1), ".", tr((x + ox, y - 0.2, oz)), nut)
    s.save(PROPS + "palm.tscn")


def barrel(name, root_name, powder):
    """A barrel to break like a pot. A powder barrel holds nothing and blows up for whoever breaks it."""
    s = Scene(root_name, "StaticBody3D")
    props = {"collision_layer": "9", "collision_mask": "0", "script": s.script("res://scripts/maps/breakable.gd"),
             "record_name": '"%s"' % ("Powder Barrel" if powder else "Barrel")}
    if powder:
        props.update({"blast_damage": "45.0", "blast_radius": "3.5", "piece_color": color(0.2, 0.18, 0.17)})
    else:
        props["piece_color"] = color(0.55, 0.38, 0.26)
    s.root(props)
    s.node("Stats", "Node", ".", {"script": s.script("res://scripts/components/stats.gd"), "max_health": "20.0" if powder else "40.0",
                                  "health_regen": "0.0", "gloop_regen": "0.0"})
    s.node("Statuses", "Node", ".", {"script": s.script("res://scripts/status/statuses.gd"), "stats": 'NodePath("../Stats")'}, paths=["stats"])
    s.node("CollisionShape3D", "CollisionShape3D", ".", {"transform": tr((0, 0.47, 0)), "shape": s.sub("CylinderShape3D", {"radius": "0.36", "height": "0.94"})})
    s.node("Model", "Node3D", ".")
    body = s.sub("CylinderMesh", {"material": s.material("stone_dark" if powder else "wood"), "top_radius": "0.31", "bottom_radius": "0.31",
                                  "height": "0.9", "radial_segments": "8", "rings": "1"})
    belly = s.sub("CylinderMesh", {"material": s.material("stone_dark" if powder else "wood"), "top_radius": "0.35", "bottom_radius": "0.35",
                                   "height": "0.4", "radial_segments": "8", "rings": "1"})
    hoop = s.sub("CylinderMesh", {"material": s.material("iron"), "top_radius": "0.335", "bottom_radius": "0.335", "height": "0.06",
                                  "radial_segments": "8", "rings": "1"})
    s.mesh("Body", "Model", tr((0, 0.45, 0)), body)
    s.mesh("Belly", "Model", tr((0, 0.45, 0)), belly)
    s.mesh("HoopLow", "Model", tr((0, 0.16, 0)), hoop)
    s.mesh("HoopHigh", "Model", tr((0, 0.74, 0)), hoop)
    if powder:
        # A pale band with a dark cross on it, and a fuse: plainly not something to stand beside.
        band = s.sub("CylinderMesh", {"material": s.material("paper"), "top_radius": "0.355", "bottom_radius": "0.355", "height": "0.16",
                                      "radial_segments": "8", "rings": "1"})
        s.mesh("Band", "Model", tr((0, 0.45, 0)), band)
        stroke = s.box_mesh((0.05, 0.15, 0.03), "pupil")
        for i, roll in enumerate([0.7, -0.7]):
            s.mesh("Cross%d" % (i + 1), "Model", turned((0, 0.45, 0.355), 0, 0, roll), stroke)
        s.mesh("Fuse", "Model", turned((0.08, 0.95, 0.0), 0, 0, -0.4), s.box_mesh((0.03, 0.14, 0.03), "straw"))
    else:
        s.mesh("Lid", "Model", tr((0, 0.9, 0)), s.sub("CylinderMesh", {"material": s.material("trunk"), "top_radius": "0.28", "bottom_radius": "0.28",
                                                                    "height": "0.03", "radial_segments": "8", "rings": "1"}))
    s.node("DamageNumbers", "Node", ".", {"script": s.script("res://scripts/components/damage_numbers.gd"), "height": "1.2"})
    s.node("HitSounds", "Node", ".", {"script": s.script("res://scripts/audio/hit_sounds.gd"),
                                      "death": s.resource("res://resources/sounds/%s.tres" % ("explosion" if powder else "smash"))})
    if not powder:
        s.node("LootDropper", "Node", ".", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/pot_loot.tres")})
    s.save(PROPS + name + ".tscn")


def rowing_boat():
    """The landing's wreck: a rowing boat lying on its side, half in the sand, an oar beside it."""
    s = Scene("RowingBoat", "StaticBody3D")
    s.root()
    s.node("Shape", "CollisionShape3D", ".", {"transform": turned((0, 0.3, 0), 0, 0, 0.35), "shape": s.sub("BoxShape3D", {"size": vec3(1.4, 0.6, 3.8)})})
    s.node("Hull", "Node3D", ".", {"transform": turned((0, 0.05, 0), 0, 0, 0.35)})
    s.mesh("Bottom", "Hull", tr((0, 0.05, 0)), s.box_mesh((1.0, 0.1, 3.4), "wood"))
    side = s.box_mesh((0.08, 0.55, 3.6), "wood")
    s.mesh("SideLeft", "Hull", turned((-0.6, 0.3, 0), 0, 0, 0.25), side)
    s.mesh("SideRight", "Hull", turned((0.6, 0.3, 0), 0, 0, -0.25), side)
    s.mesh("Stern", "Hull", tr((0, 0.3, 1.78)), s.box_mesh((1.2, 0.5, 0.08), "trunk"))
    s.mesh("Bow", "Hull", turned((0, 0.38, -1.95), 0, -0.3, 0), s.box_mesh((0.7, 0.55, 0.3), "trunk"))
    s.mesh("Seat", "Hull", tr((0, 0.35, 0.3)), s.box_mesh((1.1, 0.06, 0.32), "trunk"))
    # A broken plank sticking up out of the side, and a hole.
    s.mesh("Broken", "Hull", turned((0.45, 0.7, -0.6), 0.2, 0.3, -0.6), s.box_mesh((0.08, 0.5, 0.9), "wood"))
    s.mesh("Hole", "Hull", tr((0.64, 0.32, -0.6)), s.box_mesh((0.02, 0.3, 0.7), "pupil"))
    s.mesh("Oar", ".", turned((1.6, 0.06, 0.8), 0.5, 0, 1.5708), s.box_mesh((0.08, 2.4, 0.08), "wood"))
    s.mesh("Blade", ".", turned((1.6 + math.sin(0.5) * 1.3, 0.06, 0.8 + math.cos(0.5) * 1.3), 0.5, 0, 1.5708), s.box_mesh((0.04, 0.6, 0.2), "wood"))
    s.save(PROPS + "rowing_boat.tscn")


def sign():
    """A board on a post, read aloud with E (a Remark; its lines are set where it stands)."""
    s = Scene("Sign", "StaticBody3D")
    s.root({"script": s.script("res://scripts/interaction/remark.gd"), "reach": "2.6"})
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 0.8, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(0.2, 1.6, 0.2)})})
    s.mesh("Post", ".", tr((0, 0.8, 0)), s.box_mesh((0.12, 1.6, 0.12), "trunk"))
    s.mesh("Board", ".", turned((0, 1.35, 0.08), 0, 0, 0.06), s.box_mesh((1.2, 0.55, 0.06), "wood"))
    line = s.box_mesh((0.7, 0.05, 0.02), "pupil")
    for i, (y, w) in enumerate([(1.48, 1.0), (1.36, 0.8), (1.24, 0.9)]):
        s.mesh("Line%d" % (i + 1), ".", turned((-0.05, y, 0.115), 0, 0, 0.06, (w, 1, 1)), line)
    s.save(PROPS + "sign.tscn")


def x_mark():
    """An X in the sand to dig up with E, once: an item, or a pirate who was waiting. The X and the sand over
    the hole sink once it is dug, and the hole shows: a rim of dirt round a dark middle."""
    s = Scene("XMark", "StaticBody3D")
    s.root({"collision_layer": "0", "collision_mask": "0", "script": s.script("res://scripts/maps/dug_grave.gd"), "item_chance": "0.6",
            "loot": s.resource("res://resources/loot/dummy_loot.tres"), "pool": "Array[PackedScene]([%s])" % s.scene(PIRATE),
            "out_distance": "1.1", "lid": 'NodePath("Lid")', "lid_moved": vec3(0, -0.4, 0)}, paths=["lid"])
    # Each lies a step in front of the last (depth_layer). The material is an override: an instance parameter
    # beside a mesh's own material is lost when the export packs the scene again.
    def flat(name, parent, mesh, mat, layer, transform=None):
        props = {"mesh": mesh, "surface_material_override/0": s.material(mat), "instance_shader_parameters/depth_layer": layer}
        if transform:
            props["transform"] = transform
        s.node(name, "MeshInstance3D", parent, props)
    for name, radius, mat, layer in [("Rim", "0.5", "dirt", "1.0"), ("Hole", "0.33", "pupil", "2.0")]:
        flat(name, ".", s.sub("CylinderMesh", {"top_radius": radius, "bottom_radius": radius, "height": "0.02", "radial_segments": "8", "rings": "1"}),
             mat, layer)
    s.node("Lid", "Node3D", ".")
    flat("Cover", "Lid", s.sub("BoxMesh", {"size": vec3(1.05, 0.02, 1.05)}), "sand", "3.0")
    stroke = s.sub("BoxMesh", {"size": vec3(0.18, 0.02, 1.25)})
    for i, yaw in enumerate([0.785, -0.785]):
        flat("Stroke%d" % (i + 1), "Lid", stroke, "pupil", "4.0", tr((0, 0, 0), rot_y(yaw)))
    s.save(PROPS + "x_mark.tscn")


def lantern():
    """A warm lantern hanging from a post's arm."""
    s = Scene("Lantern", "StaticBody3D")
    s.root()
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 1.3, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(0.2, 2.6, 0.2)})})
    s.mesh("Post", ".", tr((0, 1.3, 0)), s.box_mesh((0.14, 2.6, 0.14), "trunk"))
    s.mesh("Arm", ".", tr((0.3, 2.5, 0)), s.box_mesh((0.6, 0.08, 0.08), "trunk"))
    s.mesh("Hook", ".", tr((0.52, 2.38, 0)), s.box_mesh((0.03, 0.18, 0.03), "iron"))
    # An open frame round the flame: a cap, a floor and four thin corners.
    s.mesh("Glow", ".", tr((0.52, 2.1, 0)), s.box_mesh((0.16, 0.24, 0.16), "flame"))
    s.mesh("Cap", ".", tr((0.52, 2.27, 0)), s.box_mesh((0.3, 0.06, 0.3), "iron"))
    s.mesh("Floor", ".", tr((0.52, 1.95, 0)), s.box_mesh((0.26, 0.04, 0.26), "iron"))
    corner = s.box_mesh((0.03, 0.3, 0.03), "iron")
    for i, (cx, cz) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]):
        s.mesh("Corner%d" % (i + 1), ".", tr((0.52 + cx * 0.115, 2.1, cz * 0.115)), corner)
    s.node("Light", "OmniLight3D", ".", {"transform": tr((0.52, 2.05, 0)), "light_color": WARM, "light_energy": "1.2", "omni_range": "9.0",
                                         "script": s.script(FIRE_LIGHT), "flicker": "0.2"})
    s.save(PROPS + "lantern.tscn")


def hut():
    """A plank hut for the powder: walls of boxes, a door on +Z, a gabled straw roof."""
    s = Scene("Hut", "Node3D")
    s.root()
    s.box("Back", ".", (0, 0, -1.5), (4.2, 2.3, 0.2), "wood")
    s.box("SideWest", ".", (-2.0, 0, 0), (0.2, 2.3, 3.0), "wood")
    s.box("SideEast", ".", (2.0, 0, 0), (0.2, 2.3, 3.0), "wood")
    s.box("FrontWest", ".", (-1.35, 0, 1.5), (1.5, 2.3, 0.2), "wood")
    s.box("FrontEast", ".", (1.35, 0, 1.5), (1.5, 2.3, 0.2), "wood")
    s.box("Lintel", ".", (0, 1.9, 1.5), (1.2, 0.4, 0.2), "wood")
    s.mesh("Dark", ".", tr((0, 1.0, 1.38)), s.box_mesh((1.2, 1.9, 0.02), "pupil"))
    pitch, ridge, half = 0.55, 3.25, 1.1
    for name, sign_ in [("RoofSouth", 1), ("RoofNorth", -1)]:
        origin = (0, ridge - math.sin(pitch) * half - 0.06, sign_ * math.cos(pitch) * half)
        s.box(name, ".", origin, (4.8, 0.12, half * 2), "straw", m=rot_x(sign_ * pitch))
    s.save(PROPS + "hut.tscn")


def shaft(s, name, parent, x, z):
    """Moonlight through a hole in the cave's roof: a stippled column and a pale spot on the sand."""
    column = s.sub("CylinderMesh", {"material": s.material("shaft"), "top_radius": "1.8", "bottom_radius": "2.8", "height": "26.0",
                                    "radial_segments": "10", "rings": "1", "cap_top": "false", "cap_bottom": "false"})
    s.node(name, "Node3D", parent, {"transform": tr((x, 0, z))})
    s.mesh("Column", parent + "/" + name, tr((0, 13.0, 0)), column, shadow=False)
    s.node("Spot", "SpotLight3D", parent + "/" + name, {"transform": tr((0, 20, 0), rot_x(-math.pi / 2)), "light_color": color(0.66, 0.86, 1.0),
                                                        "light_energy": "6.0", "spot_range": "26.0", "spot_angle": "9.0", "spot_attenuation": "0.5"})


palm()
barrel("barrel", "Barrel", False)
barrel("powder_barrel", "PowderBarrel", True)
rowing_boat()
sign()
x_mark()
lantern()
hut()


# --- The ways between islands: 14 m along -Z from the door they leave ---

LENGTH = 14.0
b = Scene("RopeBridge", "Node3D")
b.root()
b.node("Deck", "StaticBody3D", ".")
b.node("Shape", "CollisionShape3D", "Deck", {"transform": tr((0, -0.11, -LENGTH / 2)), "shape": b.sub("BoxShape3D", {"size": vec3(2.5, 0.3, LENGTH + 1.0)})})
plank = b.box_mesh((2.6, 0.08, 0.36), "wood")
rng = random.Random(51)
z = 0.3
i = 0
while z > -LENGTH - 0.35:
    i += 1
    b.mesh("Plank%d" % i, ".", turned((rng.uniform(-0.06, 0.06), 0.0 + rng.uniform(-0.01, 0.01), z), rng.uniform(-0.04, 0.04)), plank)
    z -= 0.46
beam = b.box_mesh((0.18, 0.18, LENGTH + 1.0), "trunk")
for x in (-1.0, 1.0):
    b.mesh("Beam%s" % ("West" if x < 0 else "East"), ".", tr((x, -0.14, -LENGTH / 2)), beam)
post = b.box_mesh((0.16, 1.7, 0.16), "trunk")
rope = b.box_mesh((0.05, 0.05, 1.0), "straw")
for side, x in [("West", -1.38), ("East", 1.38)]:
    for end, zp in [("Near", 0.0), ("Far", -LENGTH)]:
        b.mesh("Post%s%s" % (side, end), ".", tr((x, 0.55, zp)), post)
    # A rope sagging from post to post in four straight pieces; only looks.
    points = [(x, 1.25 - 0.45 * math.sin(math.pi * k / 4), -LENGTH * k / 4) for k in range(5)]
    for k in range(4):
        (x0, y0, z0), (x1, y1, z1) = points[k], points[k + 1]
        length = math.hypot(y1 - y0, z1 - z0)
        pitch = math.atan2(y0 - y1, z0 - z1)
        b.mesh("Rope%s%d" % (side, k + 1), ".", turned((x, (y0 + y1) / 2, (z0 + z1) / 2), 0, pitch, 0, (1, 1, length)), rope, shadow=False)
b.node("LanternNear", None, ".", {"transform": tr((1.75, 0, 0.6))}, instance=b.scene("res://" + PROPS + "lantern.tscn"))
b.node("LanternFar", None, ".", {"transform": tr((-1.75, 0, -LENGTH - 0.6), rot_y(math.pi))}, instance=b.scene("res://" + PROPS + "lantern.tscn"))
b.save(MAPS + "rope_bridge.tscn")

b = Scene("Sandbar", "Node3D")
b.root()
rng = random.Random(52)
west = [(-2.2 + rng.uniform(-0.3, 0.3), -LENGTH * k / 5) for k in range(1, 5)]
east = [(2.2 + rng.uniform(-0.3, 0.3), -LENGTH * k / 5) for k in range(1, 5)]
points = [(-2.0, 1.5), (2.0, 1.5)] + east + [(2.0, -LENGTH - 1.5), (-2.0, -LENGTH - 1.5)] + list(reversed(west))
# Drawn in front of the islands' sand where it lies on it.
sand(b, "Sand", ".", (0, 0, 0), points, lies_on=1)
b.save(MAPS + "sandbar.tscn")


# --- Islands ---

def inside_polygon(points, x, z):
    hit = False
    for i in range(len(points)):
        (x0, z0), (x1, z1) = points[i], points[(i + 1) % len(points)]
        if (z0 > z) != (z1 > z) and x < x0 + (z - z0) * (x1 - x0) / (z1 - z0):
            hit = not hit
    return hit


def edge_distance(points, x, z):
    best = float("inf")
    for i in range(len(points)):
        (x0, z0), (x1, z1) = points[i], points[(i + 1) % len(points)]
        dx, dz = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((x - x0) * dx + (z - z0) * dz) / max(dx * dx + dz * dz, 1e-9)))
        best = min(best, math.hypot(x - x0 - t * dx, z - z0 - t * dz))
    return best


DOOR_ANGLES = {1: 270, 2: 0, 4: 90, 8: 180}


def shore(rng, base, wobble, sides, arc=(0, 360), step=4, tip=6.0, flare=20.0):
    """A round shore (x, z) of [base] metres give or take [wobble] over the angles of [arc] (0 east, 90
    south), reaching out to the cell's edge in a tongue at the door of every side allowed."""
    phases = [rng.uniform(0, math.tau) for _ in range(3)]
    doors = [angle for side, angle in DOOR_ANGLES.items() if sides & side]
    found = []
    for degrees in range(arc[0], arc[1] + (1 if arc[1] - arc[0] < 360 else 0), step):
        a = math.radians(degrees)
        r = base + wobble * (0.5 * math.sin(2 * a + phases[0]) + 0.3 * math.sin(3 * a + phases[1]) + 0.2 * math.sin(5 * a + phases[2]))
        for door in doors:
            off = abs((degrees - door + 180) % 360 - 180)
            edge = CELL_HALF / math.cos(math.radians(min(off, 45)))
            if off <= tip:
                r = edge
            elif off < flare:
                t = (flare - off) / (flare - tip)
                r = r + (edge - r) * t * t
        found.append((r * math.cos(a), r * math.sin(a)))
    return found


class Island(Room):
    """A DungeonRoom on the sea: no fence, its land a SandIsland of [outline], things only on dry land."""
    def __init__(self, file, root_name, kind, outline, seed, sides=15, first=False, portal=None, shafts=1):
        super().__init__(file, root_name, kind, (CELL_HALF * 2, CELL_HALF * 2), seed=seed, sides=sides, first=first, fence=False)
        self.outline = outline
        # Over the tongue and the shallows beside it, where one could wade round a narrower one.
        self.root_props["wall_width"] = "14.0"
        self.ground = []
        sand(self.s, "Land", ".", (0, 0, 0), outline)
        # Chosen first, while there is room: where the portal home opens if it is the last, and the moonlight.
        if portal is None:
            at = self.spot(2.5)
            assert at, (file, "portal")
            portal = (at[0], 0.0, at[1])
        self.take(portal[0], portal[2], 2.5)
        self.portal = portal
        self.shafts = []
        for i in range(shafts):
            at = self.spot(2.0)
            assert at, (file, "shaft")
            self.take(at[0], at[1], 2.0)
            self.shafts.append(at)

    def free(self, x, z, room=1.4):
        return (super().free(x, z, room) and inside_polygon(self.outline, x, z) and edge_distance(self.outline, x, z) >= room + 1.2
                and not any(inside_polygon(area, x, z) or edge_distance(area, x, z) < room for area in self.ground))

    def spot(self, room, tries=600):
        """A free place on dry land, or None."""
        for i in range(tries):
            x, z = self.rng.uniform(-CELL_HALF, CELL_HALF), self.rng.uniform(-CELL_HALF, CELL_HALF)
            if self.free(x, z, room):
                return x, z
        return None

    def spawns(self, count, pool=None, near=None):
        for i in range(count):
            at = None
            for attempt in range(400):
                x, z = self.spot(1.6) if near is None else (near[0] + self.rng.uniform(-5, 5), near[1] + self.rng.uniform(-5, 5))
                if self.free(x, z, 1.6):
                    at = (x, z)
                    break
            assert at, (self.file, i)
            self.take(at[0], at[1], 1.6)
            self.spawn_at("Enemies", "Spawn%d" % (len([n for n in self.s.nodes if 'parent="Enemies"' in n]) + 1), at[0], at[1], pool)

    def scatter_things(self, path, base, count, room):
        for i in range(count):
            at = self.spot(room)
            assert at, (self.file, base)
            self.thing(path, base, at[0], at[1], self.rng.uniform(0, math.tau), room)

    def palms(self, count):
        self.scatter_things("res://" + PROPS + "palm.tscn", "Palm", count, 1.3)

    def lanterns(self):
        """One beside every door's tongue, where the lane meets the island."""
        for i, (px, pz, ox, oz) in enumerate(self.doors()):
            x, z = px - ox * 9.0 + oz * 3.2, pz - oz * 9.0 - ox * 3.2
            if inside_polygon(self.outline, x, z):
                self.thing("res://" + PROPS + "lantern.tscn", "Lantern", x, z, math.atan2(-ox, -oz), 0.5, force=True)

    def loot(self, barrels, marks):
        for i in range(barrels):
            at = self.spot(1.0)
            assert at, (self.file, "barrel")
            self.thing("res://" + PROPS + "barrel.tscn", "Barrel", at[0], at[1], self.rng.uniform(0, math.tau), 0.9)
        for i in range(marks):
            at = self.spot(1.4)
            assert at, (self.file, "x")
            self.thing("res://" + PROPS + "x_mark.tscn", "XMark", at[0], at[1], self.rng.uniform(0, math.tau), 1.4)

    def finish(self):
        for i, (x, z) in enumerate(self.shafts):
            shaft(self.s, "Shaft%d" % (i + 1), "Props", x, z)
        self.s.node("PortalSpot", "Marker3D", ".", {"transform": tr(self.portal)})
        self.awakening()
        self.s.root(self.root_props, self.root_paths or None)
        self.s.save(ISLANDS + self.file)


def rectangle(x, z, w, d, cut=1.0):
    """A rectangle (x, z middle) with its corners cut."""
    x0, x1, z0, z1 = x - w / 2, x + w / 2, z - d / 2, z + d / 2
    return [(x0 + cut, z0), (x1 - cut, z0), (x1, z0 + cut), (x1, z1 - cut), (x1 - cut, z1), (x0 + cut, z1), (x0, z1 - cut), (x0, z0 + cut)]


# The landing: always first, quiet. A wrecked rowing boat, a sign, two pirates.
r = Island("landing.tscn", "LandingIsland", "landing", shore(random.Random(61), 14.5, 3.0, 15), seed=61, first=True)
s = r.s
r.thing("res://" + PROPS + "rowing_boat.tscn", "RowingBoat", 9.5, 7.0, 0.9, 2.4, force=True)
r.thing("res://" + PROPS + "sign.tscn", "Sign", 4.0, 12.5, 0.15, 0.6, force=True,
        props={"lines": 'PackedStringArray("\\"Turn back.\\" Signed, the Captain.", "Somebody drew a skull under it. A good skull.")'})
r.lanterns()
r.palms(5)
r.spawns(2, [PIRATE])
r.loot(2, 1)
r.finish()

# Crescent cove: a half moon round a lagoon that opens east; run round, or throw yourself across its mouth.
rng = random.Random(62)
outer = shore(rng, 18.5, 1.5, 13, arc=(16, 344))
lagoon = [(5.0 + 9.0 * math.cos(math.radians(d)), 9.0 * math.sin(math.radians(d))) for d in range(328, 31, -8)]
r = Island("cove.tscn", "CoveIsland", "cove", outer + lagoon, seed=62, sides=13)
r.lanterns()
r.palms(6)
for x, z in [(-12.0, 9.0), (-13.0, -8.0)]:
    r.thing("res://scenes/props/rock.tscn", "Rock", x, z, r.rng.uniform(0, 6.28), 1.4, props={"transform": tr((x, -0.2, z), scale(1.4, 1.2, 1.4))})
r.spawns(6)
r.loot(3, 1)
r.finish()

# Palm hill: two grass terraces with ramps; musketeers posted on top shoot down at the shore.
r = Island("palm_hill.tscn", "PalmHillIsland", "palm_hill", shore(random.Random(63), 18.5, 1.5, 15), seed=63, portal=(1.0, 3.0, -2.5))
s = r.s
low = rectangle(0, -1, 18, 14, 2.0)
high = rectangle(1, -2.5, 9, 7, 1.0)
sand(s, "Terrace", ".", (0, 1.5, 0), low, material="beach_grass", depth=1.9, run=0.35)
sand(s, "Top", ".", (0, 3.0, 0), high, material="beach_grass", depth=1.9, run=0.35)
r.ground.append(low)
# Ramps rise towards -Z, 1.5 m over 4 m, their edges on whole metres.
angle = math.degrees(math.atan2(1.5, 4.0))
for name, x, y, z in [("RampLow", -5.0, 0.0, 10.0), ("RampHigh", 2.0, 1.5, 5.0)]:
    s.node(name, "StaticBody3D", ".", {"transform": tr((x, y, z)), "script": s.script("res://scripts/maps/blockout_ramp.gd"), "angle": num(angle),
                                       "height": "1.5", "width": "3.0", "material": s.material("sand" if y == 0 else "beach_grass")})
    for k in range(0, 5):
        r.take(x, z - k, 2.0)
    r.take(x, z + 1.5, 2.0)
for i, (x, z) in enumerate([(-1.0, -3.5), (3.0, -1.0)]):
    r.spawn_at("Enemies", "Posted%d" % (i + 1), x, z, [MUSKETEER], posted=True, y=3.0)
for i, (x, z) in enumerate([(-7.0, -5.5), (7.0, 3.5), (-7.5, 3.0)]):
    r.thing("res://" + PROPS + "palm.tscn", "Palm", x, z, r.rng.uniform(0, 6.28), 1.0, force=True, y=1.5)
for i, (x, z) in enumerate([(-2.0, -5.0)]):
    r.thing("res://" + PROPS + "palm.tscn", "Palm", x, z, r.rng.uniform(0, 6.28), 1.0, force=True, y=3.0)
for x, z in [(-13.0, 3.0), (12.0, -9.0), (2.0, 14.0)]:
    if r.free(x, z, 1.4):
        r.thing("res://scenes/props/rock.tscn", "Rock", x, z, 0.0, 1.4, props={"transform": tr((x, -0.2, z), scale(1.4, 1.2, 1.4))})
r.lanterns()
r.palms(4)
r.spawns(4)
r.loot(3, 1)
r.finish()

# Powder store: huts, stacks of powder barrels that blow up for anyone who hits them, bombardiers beside them.
r = Island("powder_store.tscn", "PowderStoreIsland", "powder_store", shore(random.Random(64), 17.0, 2.0, 15), seed=64)
s = r.s
huts = [(-9.0, -8.0, 0.3), (8.5, -9.0, -0.25), (-7.0, 10.5, math.pi + 0.1)]
for i, (x, z, yaw) in enumerate(huts):
    s.node("Hut%d" % (i + 1), None, "Props", {"transform": tr((x, 0, z), rot_y(yaw))}, instance=s.scene("res://" + PROPS + "hut.tscn"))
    r.take(x, z, 3.0)
stacks = [(-5.0, -3.0), (5.0, -3.0), (-9.0, 4.0), (10.0, 5.0)]
for x, z in stacks:
    placed = 0
    for attempt in range(60):
        px, pz = x + r.rng.uniform(-1.6, 1.6), z + r.rng.uniform(-1.6, 1.6)
        if r.free(px, pz, 0.5):
            r.thing("res://" + PROPS + "powder_barrel.tscn", "PowderBarrel", px, pz, r.rng.uniform(0, math.tau), 0.5)
            placed += 1
            if placed == 3:
                break
    assert placed >= 2, ("powder stack", x, z, placed)
r.lanterns()
r.palms(3)
for x, z in stacks[:3]:
    r.spawns(1, [BOMBARDIER], near=(x, z))
r.spawns(2, [PIRATE, MUSKETEER])
r.loot(3, 1)
r.finish()


# --- The map ---

m = Scene("UndyingBeach", "Node3D")
fog = color(0.04, 0.15, 0.17)
environment = m.sub("Environment", {"background_mode": "1", "background_color": fog, "ambient_light_source": "2",
                                    "ambient_light_color": color(0.42, 0.62, 0.66), "ambient_light_energy": "0.55", "fog_enabled": "true",
                                    "fog_mode": "1", "fog_light_color": fog, "fog_density": "1.0", "fog_sky_affect": "1.0",
                                    "fog_depth_begin": "10.0", "fog_depth_end": "52.0"}, "environment")
m.root()
m.node("WorldEnvironment", "WorldEnvironment", ".", {"environment": environment})
m.node("Moon", "DirectionalLight3D", ".", {"transform": "Transform3D(0.766, 0.545, -0.341, 0, 0.53, 0.848, 0.643, -0.65, 0.406, 0, 20, 0)",
                                           "light_color": color(0.62, 0.84, 1.0), "light_energy": "0.45", "shadow_enabled": "true", "shadow_blur": "0.6",
                                           "directional_shadow_mode": "0", "directional_shadow_max_distance": "45.0"})
# The way in: a strip of sand south of the landing's south door, the portal home on it and a wall behind.
sand(m, "Arrival", ".", (0, 0, 0), [(-3.4, -1.0), (3.4, -1.0), (3.0, 2.0), (-3.0, 2.0)], lies_on=1)
m.node("EntranceWall", "StaticBody3D", ".", {"collision_layer": "32", "collision_mask": "0"})
m.node("Shape", "CollisionShape3D", "EntranceWall", {"transform": tr((0, 20, 1.4)), "shape": m.sub("BoxShape3D", {"size": vec3(7, 40, 0.4)})})
side = m.sub("BoxShape3D", {"size": vec3(0.4, 40, 2.4)})
m.node("SideWest", "CollisionShape3D", "EntranceWall", {"transform": tr((-3.3, 20, 0.6)), "shape": side})
m.node("SideEast", "CollisionShape3D", "EntranceWall", {"transform": tr((3.3, 20, 0.6)), "shape": side})
m.node("EstateDoor", None, ".", {"transform": tr((0, 0, 0.4), rot_y(math.pi)), "destination": '"res://scenes/maps/estate.tscn"',
                                 "sign_text": '"Glably\'s Estate"'}, instance=m.scene("res://scenes/maps/teleport_door.tscn"))
m.node("Spawn", "Marker3D", ".", {"transform": tr((0, 0.6, -6))})
m.node("Water", "Node3D", ".", {"transform": tr((0, LEVEL, 0)), "script": m.script("res://scripts/maps/water.gd")})
plane = m.sub("PlaneMesh", {"material": m.material("sea"), "size": vec2(600, 600), "subdivide_width": "199", "subdivide_depth": "199"})
m.node("Surface", "MeshInstance3D", "Water", {"transform": tr((0, 0, -100)), "cast_shadow": "0", "mesh": plane})
scenes = lambda paths: "Array[PackedScene]([%s])" % ", ".join(m.scene(p) for p in paths)
bridge = "res://" + MAPS + "rope_bridge.tscn"
m.node("Dungeon", "Node3D", ".", {"script": m.script("res://scripts/maps/dungeon_layout.gd"),
                                  "rooms": scenes(["res://" + ISLANDS + f for f in ["landing.tscn", "cove.tscn", "palm_hill.tscn", "powder_store.tscn"]]),
                                  "min_rooms": "4", "max_rooms": "4", "min_branch": "0", "max_branch": "0",
                                  "pool": scenes([PIRATE, BOMBARDIER, MUSKETEER, CANNONEER, PARROT]),
                                  "scaling": m.resource("res://resources/dungeons/graveyard_scaling.tres"),
                                  # A sandbar one time in three.
                                  "passages": scenes([bridge, bridge, "res://" + MAPS + "sandbar.tscn"]),
                                  "passage_length": num(LENGTH), "spacing": num(LENGTH), "path_length": "0.0", "tree_density": "0.0",
                                  "map_display": 'NodePath("../Shell/MapDisplay")'}, paths=["map_display"])
m.node("KillPlane", "Area3D", ".", {"transform": tr((0, -25, 0)), "collision_layer": "4", "collision_mask": "2",
                                    "script": m.script("res://scripts/components/kill_plane.gd")})
m.node("CollisionShape3D", "CollisionShape3D", "KillPlane", {"shape": m.sub("BoxShape3D", {"size": vec3(800, 10, 800)})})
m.node("Shell", None, ".", {"spawn": 'NodePath("../Spawn")', "area_name": '"Undying Beach"'}, instance=m.scene("res://scenes/maps/game_shell.tscn"), paths=["spawn"])
m.node("Ambience", "Node", ".", {"script": m.script("res://scripts/audio/ambience.gd"), "sound": m.resource("res://resources/sounds/wind.tres"),
                                 "volume_db": "-14.0"})
m.save("scenes/maps/beach.tscn")
print("ok")
