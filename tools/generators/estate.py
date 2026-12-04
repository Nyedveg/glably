"""Glably's Estate, a moored floating rock at night: the estate map, its room scenes, the catacombs, the
three chatty slimes, the airships. North is -Z, y is height. Run: python -I tools/generators/estate.py

Heights: dock shelf 0, graveyard shelf 2, courtyard bowl 3, plaza 6, castle rock 12, west terrace 19.
Movement sizes: chimney gap 3.2 m (ledge 8.5 m), vault ledge 3.4 m, stones about 1.3 m apart in height."""
import io, math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from tscn import ROOT, Scene, tr, turned, vec3, vec2, color, num, rot_x, rot_y, rot_z, mat_mul, scale
os.chdir(ROOT)


def write_material(name, rgb):
    io.open("resources/materials/%s.tres" % name, "w", encoding="utf-8", newline="").write("""[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/toon.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/base_color = Color(%s, %s, %s, 1)
shader_parameter/pattern = 1
""" % rgb)


# The big airship's cloth.
write_material("balloon_red", (0.62, 0.16, 0.14))
write_material("balloon_cream", (0.86, 0.8, 0.66))

ROOMS = "scenes/maps/estate/rooms/"
EST = "scenes/maps/estate/"
FIRE_LIGHT = "res://scripts/visuals/fire_light.gd"
FLAMES = "res://scripts/visuals/soul_flames.gd"
RAMP = "res://scripts/maps/blockout_ramp.gd"
WARM = color(1, 0.74, 0.45)
LAMP = "res://scenes/props/lamp_post.tscn"
GY = "res://scenes/props/graveyard/"


def light(s, name, parent, origin, energy=1.0, reach=12.0, tint=WARM, flicker=None):
    props = {"transform": tr(origin), "light_color": tint, "light_energy": num(energy), "omni_range": num(reach)}
    if flicker is not None:
        props["script"] = s.script(FIRE_LIGHT)
        props["flicker"] = num(flicker)
    s.node(name, "OmniLight3D", parent, props)


def mesh(s, name, parent, transform, kind, props):
    s.node(name, "MeshInstance3D", parent, {"transform": transform, "mesh": s.sub(kind, props)})


def ramp(s, name, parent, low_edge, yaw, angle, height, width, material):
    """A solid wedge: its low edge's middle at [low_edge], rising away along local -Z turned by [yaw]."""
    s.node(name, "StaticBody3D", parent, {"transform": turned(low_edge, yaw), "script": s.script(RAMP), "angle": num(angle),
                                          "height": num(height), "width": num(width), "material": s.material(material)})


def window(s, name, parent, origin, along_x, size=(1.2, 2.6)):
    """A lit window panel standing 5 cm out of a wall face."""
    w, h = size
    s.mesh(name, parent, tr(origin), s.box_mesh((w, h, 0.1) if along_x else (0.1, h, w), "window_glow"))


def flames(s, name, parent, origin, area=(0.3, 0.1, 0.3)):
    s.node(name, "CPUParticles3D", parent, {"transform": tr(origin), "script": s.script(FLAMES), "flame": s.material("flame"),
                                            "area": vec3(*area), "size": "0.08"})


# ---------------------------------------------------------------- the vault's chests: the character's own (iron) and shared ones (gold)

def vault_chest(file, bands, lock):
    vc = Scene("VaultChest", "StaticBody3D")
    vc.root({"script": vc.script("res://scripts/maps/vault_chest.gd")})
    vc.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 0.45, 0)), "shape": vc.sub("BoxShape3D", {"size": vec3(1.24, 0.9, 0.84)})})
    vc.mesh("Body", ".", tr((0, 0.3, 0)), vc.box_mesh((1.2, 0.6, 0.8), "wood"))
    vc.mesh("Lid", ".", tr((0, 0.72, 0)), vc.box_mesh((1.24, 0.26, 0.84), "wood"))
    for x in (-0.38, 0.38):
        vc.mesh("Band%s" % ("Left" if x < 0 else "Right"), ".", tr((x, 0.43, 0)), vc.box_mesh((0.1, 0.9, 0.88), bands))
    vc.mesh("Lock", ".", tr((0, 0.6, 0.44)), vc.box_mesh((0.16, 0.2, 0.06), lock))
    vc.save("scenes/props/" + file)
    return "res://scenes/props/" + file


VAULT_CHEST = vault_chest("vault_chest.tscn", "iron", "brass")
SHARED_CHEST = vault_chest("vault_chest_shared.tscn", "gold", "gold")


# ---------------------------------------------------------------- the three chatty slimes

def chatter(file, root_name, body, material, lines, build_extra, body_scale=1.0):
    s = Scene(root_name, "StaticBody3D")
    s.root({"script": s.script("res://scripts/interaction/remark.gd"), "lines": "PackedStringArray(%s)" % ", ".join('"%s"' % l for l in lines),
            "face": 'NodePath("Model/Face")', "speaker_name": '"%s"' % root_name, "reach": "2.6"}, paths=["face"])
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 0.6, 0)), "shape": s.sub("CylinderShape3D", {"radius": "0.55", "height": "1.2"})})
    s.node("Model", "Node3D", ".")
    s.node("Body", None, "Model", {"transform": tr((0, 0, 0), scale(body_scale, body_scale, body_scale))}, instance=s.scene("res://scenes/player/bodies/%s.tscn" % body))
    s.node("Body", None, "Model/Body", {"surface_material_override/0": s.material(material)})
    # What the remark box films: the middle of the body, turning with it.
    s.node("Face", "Node3D", "Model", {"transform": tr((0, 0.55 * body_scale, 0))})
    build_extra(s)
    s.node("Name", "Label3D", ".", {"transform": tr((0, 1.75, 0)), "layers": "4", "pixel_size": "0.016", "billboard": "1", "texture_filter": "0",
                                    "modulate": color(0.85, 0.95, 1.0), "text": '"%s"' % root_name, "font_size": "28", "outline_size": "8"})
    s.node("Visual", "Node", ".", {"script": s.script("res://scripts/npcs/merchant_visual.gd"), "model": 'NodePath("../Model")', "head": 'NodePath("../Model")',
                                   "bob_height": "0.05"}, paths=["model", "head"])
    s.save("scenes/npcs/%s.tscn" % file)
    return "res://scenes/npcs/%s.tscn" % file


def plop_extra(s):
    s.node("Hat", None, "Model", {"transform": tr((0, 1.02, 0))}, instance=s.scene("res://scenes/items/paper_boat.tscn"))


def thwap_extra(s):
    s.node("Hat", None, "Model", {"transform": tr((0, 0.94, 0))}, instance=s.scene("res://scenes/items/dented_bucket.tscn"))
    s.mesh("Stick", "Model", turned((0.62, 0.55, 0.15), 0, 0.5, -0.35), s.box_mesh((0.07, 1.0, 0.07), "wood"))


def sizzle_extra(s):
    s.mesh("Stick", "Model", turned((0.35, 0.75, 0.55), 0, 0.9, 0), s.box_mesh((0.04, 1.2, 0.04), "wood"))
    s.mesh("Marshmallow", "Model", tr((0.35, 1.08, 1.05)), s.box_mesh((0.14, 0.14, 0.18), "wax"))


PLOP = chatter("plop", "Plop", "sphere", "plop_slime", [
    "Every time I fall off the edge, the portal spits me back in here. I've stopped trying to leave.",
    "It heals, and it tickles. I'm not getting out.",
    "Don't drink it. Gobshas tried to sell it back to me."], plop_extra)
THWAP = chatter("thwap", "Thwap", "cube", "thwap_slime", [
    "I've hit this one four thousand times. It has never once gone down. I respect that.",
    "My form is perfect. The dummy disagrees.",
    "Hit it hard enough and it fills back up. Like a jelly. A sad jelly."], thwap_extra)
SIZZLE = chatter("sizzle", "Sizzle", "cone", "sizzle_slime", [
    "Slimes don't get cold. I just like the crackling.",
    "The airships never pay for anything. Neither do I.",
    "Toast it too long and it becomes an ooze. Ask me how I know."], sizzle_extra)


# ---------------------------------------------------------------- room scenes (origin: the slot's floor point)

def room(file, root_name, build):
    s = Scene(root_name, "Node3D")
    s.root()
    build(s)
    s.save(ROOMS + file)
    return "res://" + ROOMS + file


def great_hall(s):
    # Origin at the hall's middle (world -1, 12, -28): interior x -6.5..6.5 (world -7.5..5.5), z -12.5..12.5.
    s.patch("Floor", ".", (0, 0.02, 0), (13, 25), "stone_floor")
    s.nodes.append('[node name="Runner" type="MeshInstance3D" parent="."]\ntransform = %s\nscript = %s\nsize = Vector2(2.6, 18)\nmaterial = %s\nlies_on = 2'
                   % (tr((-1, 0.03, 3)), s.script("res://scripts/maps/blockout_patch.gd"), s.material("carpet")))
    s.box("Step1", ".", (-1, 0, -9.5), (9, 0.3, 6), "stone_dark")
    s.box("Step2", ".", (-1, 0.3, -10), (7, 0.3, 5), "stone_dark")
    s.node("Pedestals", "Node3D", ".")
    for i, x in enumerate([-4, -1, 2]):
        s.node("Pedestal%d" % (i + 1), None, "Pedestals", {"transform": tr((x, 0.6, -9.5))}, instance=s.scene("res://scenes/maps/pedestal.tscn"))
    s.node("Hearth", None, ".", {"transform": turned((-6.0, 0, 5.0), math.pi / 2)}, instance=s.scene("res://scenes/props/fireplace.tscn"))
    for i, (x, z) in enumerate([(-1.0, 6.0), (-1.0, -3.0)]):
        mesh(s, "Chandelier%d" % (i + 1), ".", tr((x, 11.5, z)), "TorusMesh", {"material": s.material("iron"), "inner_radius": "1.1", "outer_radius": "1.3", "rings": "12", "ring_segments": "4"})
        for k in range(6):
            a = k * math.tau / 6
            s.mesh("Candle%d_%d" % (i + 1, k + 1), ".", tr((x + math.cos(a) * 1.2, 11.75, z + math.sin(a) * 1.2)), s.box_mesh((0.1, 0.3, 0.1), "flame"))
        light(s, "ChandelierLight%d" % (i + 1), ".", (x, 11, z), 1.4, 16.0, WARM, 0.08)
    for i, z in enumerate([-6, 2, 9]):
        s.mesh("BannerEast%d" % (i + 1), ".", tr((6.42, 9.0, z)), s.box_mesh((0.1, 6.0, 1.6), "carpet"))
    light(s, "DaisLight", ".", (-1, 4, -9), 0.9, 9.0, color(0.75, 0.82, 1.0))


def gate_hall(s):
    # Origin at the west wing's ground middle (world -11.5, 12, -28): interior x -3..3, z -12.5..12.5, 6.5 high.
    for i, z in enumerate([-6.0, 0.0, 6.0]):
        s.box("Pillar%dA" % (i + 1), ".", (-2.6, 0, z - 2.3), (0.8, 5.0, 0.8), "stone_dark")
        s.box("Pillar%dB" % (i + 1), ".", (-2.6, 0, z + 2.3), (0.8, 5.0, 0.8), "stone_dark")
        s.box("Lintel%d" % (i + 1), ".", (-2.6, 5.0, z), (1.0, 0.8, 5.4), "stone_dark")
        if i > 1:
            s.mesh("Sealed%d" % (i + 1), ".", tr((-2.85, 2.2, z)), s.box_mesh((0.2, 4.4, 3.8), "pupil"))
            s.node("SealedSign%d" % (i + 1), "Label3D", ".", {"transform": tr((-2.3, 3.4, z)), "pixel_size": "0.016", "billboard": "1", "texture_filter": "0",
                                                                "modulate": color(0.7, 0.72, 0.85), "text": '"Sealed"', "font_size": "22", "outline_size": "8"})
    s.node("GraveyardDoor", None, ".", {"transform": turned((-2.2, 0, -6.0), math.pi / 2), "destination": '"res://scenes/maps/graveyard.tscn"',
                                         "sign_text": '"Haunted Graveyard"', "color": color(0.35, 1, 0.45), "challenge": "0", "levels": "Vector2i(1, 3)"},
           instance=s.scene("res://scenes/maps/teleport_door.tscn"))
    # Round 34, stage 5: the second arch opens onto the Undying Beach.
    s.node("BeachDoor", None, ".", {"transform": turned((-2.2, 0, 0.0), math.pi / 2), "destination": '"res://scenes/maps/beach.tscn"',
                                     "sign_text": '"Undying Beach"', "color": color(0.3, 0.95, 0.9), "challenge": "0", "levels": "Vector2i(2, 4)"},
           instance=s.scene("res://scenes/maps/teleport_door.tscn"))
    s.patch("Runes", ".", (-0.6, 0.02, -6.0), (2.4, 2.4), "soul_fire")
    light(s, "Light", ".", (0.5, 5.0, 0), 1.0, 12.0, color(0.6, 1.0, 0.7))


def quest_hall(s):
    # Upper floor of the west wing (world -11.5, 19, -28), 7 high: a map table, chairs, a quest board.
    s.box("Table", ".", (0.5, 0, 0), (2.0, 0.9, 6.0), "wood")
    s.mesh("Map", ".", tr((0.5, 0.92, -0.4), rot_y(0.08)), s.box_mesh((1.5, 0.02, 2.6), "paper"))
    for i, z in enumerate([-2.6, 2.2]):
        s.mesh("Candle%d" % (i + 1), ".", tr((0.9, 1.05, z)), s.box_mesh((0.08, 0.26, 0.08), "flame"))
    for i, (x, z) in enumerate([(-0.9, -1.5), (-0.9, 1.5), (1.9, -1.5), (1.9, 1.5)]):
        s.box("Chair%d" % (i + 1), ".", (x, 0, z), (0.6, 0.5, 0.6), "wood")
    s.box("Board", ".", (-2.85, 1.0, -7.0), (0.15, 2.0, 3.2), "wood")
    for i, (y, z) in enumerate([(2.4, -8.0), (2.1, -7.0), (2.5, -6.0), (1.5, -7.6), (1.6, -6.4)]):
        s.mesh("Note%d" % (i + 1), ".", tr((-2.74, y, z)), s.box_mesh((0.04, 0.45, 0.36), "paper"))
    light(s, "Light", ".", (0, 5, 0), 0.8, 10.0)


def forge(s):
    # The catacombs under the keep's east part (world 7, 4, -30): x -7..7, z -10..10, 7.5 high.
    for name, (x, z, w, d) in {"LiningWest": (-6.75, 0, 0.5, 20), "LiningEast": (6.75, 0, 0.5, 20), "LiningNorth": (0, -9.75, 14, 0.5), "LiningSouth": (0, 9.75, 14, 0.5)}.items():
        s.box(name, ".", (x, 0, z), (w, 7.5, d), "stone_dark")
    s.box("VaultWallNorth", ".", (-2.0, 0, -3.225), (0.6, 7.5, 13.05), "stone_wall")
    s.box("VaultWallSouth", ".", (-2.0, 0, 7.725), (0.6, 7.5, 4.05), "stone_wall")
    # The vault's gate of bars stands open into the forge, hinged at the north side of its doorway (z 3.3 to 5.7).
    s.node("VaultGate", "Node3D", ".")
    for i in range(8):
        s.box("Bar%d" % (i + 1), "VaultGate", (-1.6 + i * 0.3, 0, 3.25), (0.1, 3.2, 0.1), "iron")
    s.box("GateTop", "VaultGate", (-0.55, 3.2, 3.25), (2.3, 0.2, 0.1), "iron")
    s.box("GateFoot", "VaultGate", (-0.55, 0.1, 3.25), (2.3, 0.12, 0.1), "iron")
    # The character's own chests along the west wall, the shared ones in gold facing them (chests 4 to 7: four of
    # each, Inventory.chests_each).
    s.node("Chests", "Node3D", ".")
    for i, z in enumerate([-8.0, -5.4, -2.8, -0.2]):
        s.node("Chest%d" % (i + 1), None, "Chests", {"transform": turned((-5.9, 0, z), math.pi / 2), "prompt": '"Open your chest %d"' % (i + 1),
                                                     "chest": str(i)}, instance=s.scene(VAULT_CHEST))
        s.node("SharedChest%d" % (i + 1), None, "Chests", {"transform": turned((-2.9, 0, z), -math.pi / 2), "prompt": '"Open shared chest %d"' % (i + 1),
                                                           "chest": str(i + 4)}, instance=s.scene(SHARED_CHEST))
    s.box("Shelf", ".", (-6.25, 1.6, 6.5), (0.5, 0.1, 5.0), "wood")
    for i, z in enumerate([4.6, 5.4, 6.4, 7.6, 8.4]):
        mesh(s, "Jar%d" % (i + 1), ".", tr((-6.25, 1.85, z)), "CylinderMesh", {"material": s.material("brass" if i % 2 else "clay"), "top_radius": "0.12", "bottom_radius": "0.16", "height": "0.4", "radial_segments": "6", "rings": "1"})
    s.node("Forge", None, ".", {"transform": tr((3.0, 0, -9.0), scale(1.25, 1.25, 1.25))}, instance=s.scene("res://scenes/props/fireplace.tscn"))
    s.node("Blacksmith", None, ".", {"transform": tr((1.3, 0, -7.4))}, instance=s.scene("res://scenes/npcs/blacksmith.tscn"))
    s.mesh("AnvilFoot", ".", tr((4.6, 0.3, -6.4)), s.box_mesh((0.5, 0.6, 0.4), "iron"))
    s.mesh("AnvilTop", ".", tr((4.6, 0.72, -6.4)), s.box_mesh((1.1, 0.24, 0.42), "iron"))
    s.box("Trough", ".", (5.6, 0, -2.5), (0.9, 0.5, 2.0), "wood")
    s.mesh("TroughWater", ".", tr((5.6, 0.525, -2.5)), s.box_mesh((0.7, 0.05, 1.8), "water"))
    s.box("Rack", ".", (6.2, 0, 3.0), (0.4, 2.2, 3.4), "wood")
    for i, (weapon, z) in enumerate([("short_sword", 1.8), ("greatsword", 2.6), ("battle_axe", 3.4), ("maul", 4.2)]):
        s.node("Weapon%d" % (i + 1), None, ".", {"transform": tr((5.8, 0.3, z), mat_mul(rot_x(math.pi / 2), rot_z(math.pi / 2)))}, instance=s.scene("res://scenes/items/%s.tscn" % weapon))
    for i, (x, z) in enumerate([(-1.0, -9.0), (0.0, -8.7)]):
        mesh(s, "Coal%d" % (i + 1), ".", tr((x, 0.1, z)), "SphereMesh", {"material": s.material("pupil"), "radius": "0.5", "height": "0.6", "radial_segments": "6", "rings": "3"})
    for i, (x, z) in enumerate([(0.0, 6.0), (4.5, 7.5), (-5.6, -8.0)]):
        s.mesh("Torch%d" % (i + 1), ".", tr((x, 3.2, z)), s.box_mesh((0.14, 0.3, 0.14), "flame"))
        light(s, "TorchLight%d" % (i + 1), ".", (x, 3.5, z), 0.9, 9.0, WARM, 0.25)
    s.node("MapCatacombs", "Node3D", ".", {"script": s.script("res://scripts/maps/map_floor.gd"), "size": vec3(14, 7.2, 20)})


def vault(s):
    # Behind the forge's barred wall (world 2.5, 4, -30): x -2.5..2.5 room. Empty until stage 2.
    light(s, "Light", ".", (0, 4, 0), 0.6, 8.0, color(0.9, 0.8, 0.55))


def stylist(s):
    # The Round Tower's balcony (world 24, 18, -2.5): only by the rune stones.
    s.box("Balcony", ".", (0, -0.5, 0), (6, 0.5, 3), "stone_dark")
    s.box("RailSouth", ".", (0, 0, 1.35), (6, 0.9, 0.3), "stone_dark")
    s.box("RailWest", ".", (-2.85, 0, 0), (0.3, 0.9, 3), "stone_dark")
    s.mesh("Doorway", ".", tr((0, 1.3, -1.45)), s.box_mesh((1.6, 2.6, 0.1), "window_glow"))
    s.mesh("Awning", ".", turned((0, 3.1, -0.9), 0, 0.35, 0), s.box_mesh((3.0, 0.1, 1.4), "carpet"))
    s.mesh("MirrorFrame", ".", tr((-1.9, 1.2, -1.3)), s.box_mesh((1.1, 2.0, 0.08), "brass"))
    s.mesh("Mirror", ".", tr((-1.9, 1.2, -1.25)), s.box_mesh((0.9, 1.8, 0.04), "frost"))
    s.box("Wardrobe", ".", (2.0, 0, -0.9), (1.3, 2.3, 0.8), "wood")
    s.mesh("WardrobeSeam", ".", tr((2.0, 1.15, -0.48)), s.box_mesh((0.04, 2.0, 0.04), "pupil"))
    s.mesh("HatStand", ".", tr((-2.3, 0.75, 0.7)), s.box_mesh((0.08, 1.5, 0.08), "iron"))
    s.node("Hat", None, ".", {"transform": tr((-2.3, 1.5, 0.7), scale(0.7, 0.7, 0.7))}, instance=s.scene("res://scenes/items/mushroom_cap.tscn"))
    light(s, "Light", ".", (0, 2.4, -0.5), 0.7, 6.0, color(1, 0.7, 0.85))


def crystal(s):
    # The Spire's top (world -22.2, 46, -31): open pavilion with the crystal; only by the stones.
    for i, (x, z) in enumerate([(-2.6, -2.6), (2.6, -2.6), (-2.6, 2.6), (2.6, 2.6)]):
        s.box("Pillar%d" % (i + 1), ".", (x, 0, z), (0.6, 4.0, 0.6), "stone_dark")
    s.box("Roof", ".", (0, 4.0, 0), (6.6, 0.4, 6.6), "slate")
    mesh(s, "Cap", ".", tr((0, 7.4, 0), rot_y(math.pi / 4)), "CylinderMesh", {"material": s.material("slate"), "top_radius": "0.0", "bottom_radius": "4.4", "height": "6.0", "radial_segments": "4", "rings": "1"})
    s.node("Crystal", "Node3D", ".", {"transform": tr((0, 1.8, 0)), "script": s.script("res://scripts/visuals/hover.gd")})
    mesh(s, "Upper", "Crystal", tr((0, 0.55, 0)), "CylinderMesh", {"material": s.material("rune_glow"), "top_radius": "0.0", "bottom_radius": "0.45", "height": "1.1", "radial_segments": "6", "rings": "1"})
    mesh(s, "Lower", "Crystal", tr((0, -0.45, 0), rot_x(math.pi)), "CylinderMesh", {"material": s.material("rune_glow"), "top_radius": "0.0", "bottom_radius": "0.45", "height": "0.9", "radial_segments": "6", "rings": "1"})
    light(s, "Beacon", ".", (0, 2.0, 0), 2.0, 14.0, color(0.5, 0.82, 1.0))
    # Opens the game to friends and closes it; shines brighter while it is open.
    s.node("Switch", "StaticBody3D", ".", {"script": s.script("res://scripts/maps/crystal_switch.gd"), "collision_layer": "0", "collision_mask": "0",
                                          "prompt": '"Open to friends"', "reach": "3.0", "beacon": 'NodePath("../Beacon")'}, paths=["beacon"])


def stair(s):
    # The stairwell's rails in the keep's east wing (world 10, 12, -27): hole x -1.5..1.5, z -7.4..7. The
    # stairs go down northwards from its south edge, which stays open; the north edge is the drop.
    s.box("RailWest", ".", (-1.65, 0, -0.2), (0.3, 1.0, 14.4), "stone_dark")
    s.box("RailEast", ".", (1.65, 0, -0.2), (0.3, 1.0, 14.4), "stone_dark")
    s.box("RailNorth", ".", (0, 0, -7.55), (3.6, 1.0, 0.3), "stone_dark")
    light(s, "Light", ".", (0, 4, -6), 0.7, 9.0)


ROOM = {
    "GateHall": (room("gate_hall.tscn", "GateHall", gate_hall), (-11.5, 12, -28)),
    "QuestHall": (room("quest_hall.tscn", "QuestHall", quest_hall), (-11.5, 19, -28)),
    "Forge": (None, (7, 4, -30)),
    "Vault": (room("vault.tscn", "Vault", vault), (2.5, 4, -30)),
    "Stylist": (room("stylist.tscn", "Stylist", stylist), (24, 18, -2.5)),
    "Crystal": (room("crystal_chamber.tscn", "CrystalChamber", crystal), (-22.2, 46, -31)),
    "Stair": (room("forge_stair.tscn", "ForgeStair", stair), (10, 12, -27)),
}
GREAT_HALL = room("great_hall.tscn", "GreatHall", great_hall)
# The catacombs keep the dungeon's file: the forge with the Blacksmith, and the vault behind bars.
_dungeon = Scene("Dungeon", "Node3D")
_dungeon.root()
forge(_dungeon)
_dungeon.save(EST + "dungeon.tscn")
ROOM["Forge"] = ("res://" + EST + "dungeon.tscn", ROOM["Forge"][1])


# ---------------------------------------------------------------- the estate

e = Scene("Estate", "Node3D")
e.root()
sky = e.sub("ShaderMaterial", {"shader": e.res("Shader", "res://shaders/ps1_night_sky.gdshader"),
                               "shader_parameter/moon_direction": vec3(0.5, 0.42, -0.76), "shader_parameter/glow_direction": vec3(-1.0, 0.0, -0.3)})
# No reflections: the glints use TIME, and the sky would be drawn into its cubemap again every frame.
env = e.sub("Environment", {"background_mode": "2", "sky": e.sub("Sky", {"sky_material": sky}), "ambient_light_source": "2",
                            "ambient_light_color": color(0.32, 0.36, 0.6), "ambient_light_energy": "0.55", "reflected_light_source": "1", "fog_enabled": "true", "fog_mode": "1",
                            "fog_light_color": color(0.07, 0.08, 0.17), "fog_density": "0.85", "fog_sky_affect": "0.0",
                            "fog_depth_begin": "35.0", "fog_depth_end": "170.0"})
e.node("WorldEnvironment", "WorldEnvironment", ".", {"environment": env})


def facing(direction):
    """A basis whose +Z points along [direction] (a directional light shines along its -Z)."""
    zx, zy, zz = direction
    n = math.sqrt(zx * zx + zy * zy + zz * zz)
    z = (zx / n, zy / n, zz / n)
    x = (z[2], 0.0, -z[0])
    nx = math.sqrt(x[0] ** 2 + x[2] ** 2)
    x = (x[0] / nx, 0.0, x[2] / nx)
    y = (z[1] * x[2] - z[2] * x[1], z[2] * x[0] - z[0] * x[2], z[0] * x[1] - z[1] * x[0])
    return [[x[0], y[0], z[0]], [x[1], y[1], z[1]], [x[2], y[2], z[2]]]


e.node("Moon", "DirectionalLight3D", ".", {"transform": tr((0, 40, 0), facing((0.5, 0.42, -0.76))), "light_color": color(0.6, 0.72, 1.0),
                                            "light_energy": "0.6", "shadow_enabled": "true", "shadow_blur": "0.6",
                                            "directional_shadow_mode": "0", "directional_shadow_max_distance": "60.0"})
e.node("Ember", "DirectionalLight3D", ".", {"transform": tr((0, 40, 0), facing((-1.0, 0.18, -0.3))), "light_color": color(1, 0.25, 0.12), "light_energy": "0.28"})

# --- The rock: terraces, its underside, the chains it is moored by (the sea far below is the sky's).
e.node("Rock", "Node3D", ".")
r = "Rock"
TERRACES = {
    # name: (x0, x1, z0, z1, top, material)
    "Plaza": (-15, 15, -12, 12, 6, "stone_floor"),
    "CastleWest": (-18, 0, -46, -12, 12, "stone_wall"),
    "CastleEast": (14, 20, -46, -12, 12, "stone_wall"),
    "CastleNorth": (0, 14, -46, -40, 12, "stone_wall"),
    "CastleSouth": (0, 14, -20, -12, 12, "stone_wall"),
    "CatacombFloor": (0, 14, -40, -20, 4, "stone_dark"),
    "Terrace": (-30, -16, -42, -12, 19, "stone_wall"),
    "GraveShelf": (-34, -16, -8, 22, 2, "grave_grass"),
    "Dock": (-32, 32, 12, 46, 0, "stone_floor"),
    "Bowl": (15, 44, -12, 24, 3, "grass"),
}
for name, (x0, x1, z0, z1, top, mat) in TERRACES.items():
    bottom = -16
    e.box(name, r, ((x0 + x1) / 2, bottom, (z0 + z1) / 2), (x1 - x0, top - bottom, z1 - z0), mat)
# The slab over the catacombs, with the stairwell (x 7.5..11.5, z -34.4..-20) left open.
for name, (x0, x1, z0, z1) in {"SlabA": (0, 8.5, -40, -20), "SlabB": (11.5, 14, -40, -20), "SlabC": (8.5, 11.5, -40, -34.4)}.items():
    e.box(name, r, ((x0 + x1) / 2, 11.5, (z0 + z1) / 2), (x1 - x0, 0.5, z1 - z0), "stone_floor")
# Down northwards: the foot by the forge at the north end, the head at the stairwell's south edge.
ramp(e, "CatacombStair", r, (10, 4, -34.4), math.pi, math.degrees(math.atan(8.0 / 14.4)), 8, 3, "stone_dark")
# The underside: rough tapering rock down into the fog.
rng = random.Random(28)
under = 0
for name, (x0, x1, z0, z1, top, mat) in TERRACES.items():
    if name in ("CatacombFloor",):
        continue
    cx, cz, w, d = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
    y = -16.0
    for k in range(3):
        w, d = w * rng.uniform(0.62, 0.78), d * rng.uniform(0.62, 0.78)
        h = rng.uniform(7, 11)
        y -= h
        under += 1
        e.box("Under%d" % under, r, (cx + rng.uniform(-2, 2), y, cz + rng.uniform(-2, 2)), (w, h, d), "rock")
for i, (x, z) in enumerate([(-24, -36), (36, 16), (-10, 38)]):
    for k in range(16):
        e.mesh("Chain%dLink%d" % (i + 1, k + 1), r, tr((x, -40 - k * 4.6, z), rot_y(0 if k % 2 else math.pi / 2)), e.box_mesh((0.5, 5.0, 1.4), "iron"))
# No sea down there: the sky paints it (ps1_night_sky), so it never ends at an edge.

# --- The keep: walls of three heights round the Great Hall (tallest), the west wing, the east wing.
e.node("Castle", "Node3D", ".")
k = "Castle/Keep"
e.node("Keep", "Node3D", "Castle")
T = 1.5
# Outer walls by part: west x -16..-8 to 27, middle -8..6 to 30, east 6..14 to 22.
parts = [("West", -16, -8, 27), ("Middle", -8, 6, 30), ("East", 6, 14, 22)]
for tag, x0, x1, top in parts:
    h = top - 12
    e.box("North" + tag, k, ((x0 + x1) / 2, 12, -42 + T / 2), (x1 - x0, h, T), "stone_wall")
    if tag == "Middle":
        # The gate (x 1..5, up to y 18) and the door to the south balcony (x -7..-5, y 19..23).
        e.box("SouthMiddleA", k, ((-8 + -7) / 2, 12, -14 - T / 2), (1, h, T), "stone_wall")
        e.box("SouthMiddleB", k, ((-5 + 1) / 2, 12, -14 - T / 2), (6, h, T), "stone_wall")
        e.box("SouthMiddleC", k, ((5 + 6) / 2, 12, -14 - T / 2), (1, h, T), "stone_wall")
        e.box("GateLintel", k, (3, 18, -14 - T / 2), (4, top - 18, T), "stone_wall")
        e.box("BalconyDoorSill", k, (-6, 12, -14 - T / 2), (2, 7, T), "stone_wall")
        e.box("BalconyDoorTop", k, (-6, 23, -14 - T / 2), (2, top - 23, T), "stone_wall")
    else:
        e.box("South" + tag, k, ((x0 + x1) / 2, 12, -14 - T / 2), (x1 - x0, h, T), "stone_wall")
e.box("WestA", k, (-16 + T / 2, 12, (-42 + -22) / 2), (T, 15, 20), "stone_wall")
e.box("WestB", k, (-16 + T / 2, 12, (-19 + -14) / 2), (T, 15, 5), "stone_wall")
e.box("WestDoorSill", k, (-16 + T / 2, 12, -20.5), (T, 7, 3), "stone_wall")
e.box("WestDoorTop", k, (-16 + T / 2, 23, -20.5), (T, 4, 3), "stone_wall")
e.box("EastWall", k, (14 - T / 2, 12, -28), (T, 10, 28), "stone_wall")
# Inner walls: x -8 (archway to the Gate Hall below, doorway to the Quest Hall above), x 6 (archway to the stair).
for tag, x, ground, upper, top in [("Inner West", -8, (-30, -26), (-24, -20), 28), ("Inner East", 6, (-19, -16), None, 28)]:
    name = tag.replace(" ", "")
    cuts = sorted([ground] + ([upper] if upper else []))
    edges = [-40.5] + [c for pair in cuts for c in pair] + [-15.5]
    # Full-height pieces between openings, then fill above/below each opening.
    full = [(edges[0], cuts[0][0])] + [(cuts[i][1], cuts[i + 1][0]) for i in range(len(cuts) - 1)] + [(cuts[-1][1], edges[-1])]
    for j, (z0, z1) in enumerate(full):
        e.box("%s%d" % (name, j + 1), k, (x, 12, (z0 + z1) / 2), (1, top - 12, z1 - z0), "stone_wall")
    gz0, gz1 = ground
    e.box(name + "ArchTop", k, (x, 17, (gz0 + gz1) / 2), (1, (top - 17) if not upper or upper != ground else 2, gz1 - gz0), "stone_wall")
    if upper:
        uz0, uz1 = upper
        e.box(name + "DoorSill", k, (x, 12, (uz0 + uz1) / 2), (1, 7, uz1 - uz0), "stone_wall")
        e.box(name + "DoorTop", k, (x, 23, (uz0 + uz1) / 2), (1, top - 23, uz1 - uz0), "stone_wall")
# Floors and roofs at three heights.
e.box("UpperFloor", k, (-11.5, 18.5, -28), (6, 0.5, 25), "wood")
e.box("Mezzanine", k, (-6, 18.5, -28), (3, 0.5, 25), "wood")
e.box("MezzanineNorth", k, (0.5, 18.5, -37.45), (10, 0.5, 6.1), "wood")
e.box("RailMezzanine", k, (-4.35, 19, -24.95), (0.3, 1.0, 18.9), "wood")
e.box("RailMezzanineNorth", k, (0.5, 19, -34.25), (10, 1.0, 0.3), "wood")
ramp(e, "HallStair", k, (4, 12, -22.3), 0.0, 30.0, 7, 3, "wood")
e.box("RoofWest", k, (-11.75, 26, -28), (8.5, 0.5, 28), "slate")
e.box("RoofHall", k, (-1, 28, -28), (15, 0.6, 28), "slate")
e.box("RoofEast", k, (10, 21.5, -28), (8, 0.5, 28), "slate")
e.node("MapHall", "Node3D", "Castle", {"transform": tr((-1, 12, -28)), "script": e.script("res://scripts/maps/map_floor.gd"), "size": vec3(30, 6.3, 28)})
e.node("MapUpper", "Node3D", "Castle", {"transform": tr((-1, 19, -28)), "script": e.script("res://scripts/maps/map_floor.gd"), "size": vec3(30, 6.8, 28)})
# Battlements at each wall's own height; lit windows.
m = 0
for tag, x0, x1, top in parts:
    for x in range(x0 + 1, x1, 2):
        for z, off in [(-42, -0.35), (-14, 0.35)]:
            if tag == "Middle" and z == -14 and 0 < x < 6:
                continue
            m += 1
            e.box("Merlon%d" % m, k, (x, top, z + off), (0.9, 1.0, 0.7), "stone_wall")
for z in range(-41, -14, 2):
    m += 1
    e.box("Merlon%d" % m, k, (-16 + 0.35, 27, z), (0.7, 1.0, 0.9), "stone_wall")
    m += 1
    e.box("Merlon%d" % m, k, (14 - 0.35, 22, z), (0.7, 1.0, 0.9), "stone_wall")
w = 0
for z in (-37, -31, -25):
    w += 1
    window(e, "Window%d" % w, k, (14.05, 17, z), False)
for x in (-12, -4, 2):
    w += 1
    window(e, "Window%d" % w, k, (x, 22 if x != -12 else 21, -42.05), True)
for x in (-12, 9):
    w += 1
    window(e, "Window%d" % w, k, (x, 15.5, -13.95), True)
w += 1
window(e, "Window%d" % w, k, (-3, 24.5, -13.95), True, (2.0, 3.4))
# The south balcony over the gate, off the mezzanine (y 19).
e.box("SouthBalcony", k, (-9.5, 18.5, -12.25), (9, 0.5, 2.5), "stone_dark")
e.box("SouthBalconyRail", k, (-9.5, 19, -11.15), (9, 1.0, 0.3), "stone_dark")
e.node("GreatHall", None, "Castle", {"transform": tr((-1, 12, -28))}, instance=e.scene(GREAT_HALL))

# --- The Spire (west, top 46 with the crystal) and its chimney against the keep; the Round Tower (east).
sp = "Castle/Spire"
e.node("Spire", "Node3D", "Castle")
e.box("Shaft", sp, (-22.2, 19, -31), (6, 27, 6), "stone_wall")
e.box("Ledge", sp, (-17.6, 19, -35.5), (3.2, 8.5, 3), "stone_dark")
for i, y in enumerate([24, 31, 38]):
    window(e, "Window%d" % (i + 1), sp, (-25.25, y, -31), False, (1.0, 2.2))
# Round the shaft from its north side, beside the ledge, westwards.
SPIRE_STEPS = [(0, -4.4), (-4.4, -4.4), (-4.4, 0), (-4.4, 4.4), (0, 4.4), (4.4, 4.4), (4.4, 0), (4.4, -4.4)]
for i in range(14):
    dx, dz = SPIRE_STEPS[i % 8]
    top = 27.5 + (i + 1) * 1.3
    e.box("Stone%02d" % (i + 1), sp, (-22.2 + dx, top - 0.6, -31 + dz), (2.4, 0.6, 2.4), "stone_dark")
    e.mesh("Stone%02dRunes" % (i + 1), sp, tr((-22.2 + dx, top - 0.65, -31 + dz)), e.box_mesh((2.0, 0.05, 2.0), "rune_glow"))
rt = "Castle/RoundTower"
e.node("RoundTower", "StaticBody3D", "Castle", {"transform": tr((24, 3, -8))})
e.node("Shape", "CollisionShape3D", rt, {"transform": tr((0, 10.5, 0)), "shape": e.sub("CylinderShape3D", {"radius": "4.0", "height": "21.0"})})
mesh(e, "Wall", rt, tr((0, 10.5, 0)), "CylinderMesh", {"material": e.material("stone_wall"), "top_radius": "4.0", "bottom_radius": "4.0", "height": "21.0", "radial_segments": "12", "rings": "1"})
cone = [vec3(0, 25.3, 0)] + [vec3(math.cos(a * math.tau / 10) * 4.3, 21.0, math.sin(a * math.tau / 10) * 4.3) for a in range(10)]
e.node("RoofShape", "CollisionShape3D", rt, {"shape": e.sub("ConvexPolygonShape3D", {"points": "PackedVector3Array(%s)" % ", ".join(p[8:-1] for p in cone)})})
mesh(e, "Roof", rt, tr((0, 23.15, 0)), "CylinderMesh", {"material": e.material("slate"), "top_radius": "0.0", "bottom_radius": "4.3", "height": "4.3", "radial_segments": "10", "rings": "1"})
for i, (a, y) in enumerate([(2.2, 8), (3.6, 12), (0.9, 16)]):
    e.mesh("Window%d" % (i + 1), rt, turned((math.cos(a) * 4.03, y, math.sin(a) * 4.03), -a + math.pi / 2), e.box_mesh((1.0, 2.2, 0.1), "window_glow"))
# The gutter: a 20° chute from the terrace (y 19, z -12) down the west cliff to the dock (y 0, z 40.2).
gt = "Castle/Gutter"
e.node("Gutter", "Node3D", "Castle")
slope = math.radians(20)
run = 19.0 / math.tan(slope)
length = 19.0 / math.sin(slope)
tilt = rot_x(slope)
e.box("Chute", gt, (-24, 9.5, -12 + run / 2), (4, 0.4, length), "stone_floor", m=tilt)
for side in (-1, 1):
    e.box("Side" + ("West" if side < 0 else "East"), gt, (-24 + side * 2.15, 9.5, -12 + run / 2), (0.3, 1.0, length), "stone_dark", m=tilt)
for i, (z, ground) in enumerate([(0, 2), (12, 2), (26, 0)]):
    top = 19 - (z + 12) * math.tan(slope)
    e.box("Pier%d" % (i + 1), gt, (-24, ground, z), (0.8, top - ground - 0.2, 0.8), "stone_wall")

# --- Room slots.
e.node("Rooms", "Node3D", "Castle")
for name, (path, origin) in ROOM.items():
    e.node(name, None, "Castle/Rooms", {"transform": tr(origin)}, instance=e.scene(path))

# --- The plaza: the grand stair (35°) to the gate, the fountain under the portal, lamps.
e.node("Plaza", "Node3D", ".")
ramp(e, "GrandStair", "Plaza", (3, 6, -12 + 6 / math.tan(math.radians(35))), 0.0, 35.0, 6, 4, "stone_floor")
f = "Plaza/Fountain"
e.node("Fountain", "Node3D", "Plaza", {"transform": tr((-5, 6, 2))})
e.node("Basin", "StaticBody3D", f, {})
e.node("BasinShape", "CollisionShape3D", f + "/Basin", {"transform": tr((0, 0.15, 0)), "shape": e.sub("CylinderShape3D", {"radius": "4.5", "height": "0.3"})})
mesh(e, "BasinFloor", f + "/Basin", tr((0, 0.15, 0)), "CylinderMesh", {"material": e.material("stone_dark"), "top_radius": "4.5", "bottom_radius": "4.5", "height": "0.3", "radial_segments": "14", "rings": "1"})
for i in range(14):
    a = i * math.tau / 14
    e.box("Rim%d" % (i + 1), f, (math.sin(a) * 4.5, 0, math.cos(a) * 4.5), (2.1, 0.8, 0.45), "stone_wall", m=rot_y(a))
mesh(e, "Water", f, tr((0, 0.6, 0)), "CylinderMesh", {"material": e.material("water"), "top_radius": "4.3", "bottom_radius": "4.3", "height": "0.04", "radial_segments": "14", "rings": "1"})
e.node("Pillar", "StaticBody3D", f, {})
e.node("PillarShape", "CollisionShape3D", f + "/Pillar", {"transform": tr((0, 1.2, 0)), "shape": e.sub("CylinderShape3D", {"radius": "0.6", "height": "2.4"})})
mesh(e, "PillarMesh", f + "/Pillar", tr((0, 1.2, 0)), "CylinderMesh", {"material": e.material("stone_wall"), "top_radius": "0.45", "bottom_radius": "0.6", "height": "2.4", "radial_segments": "10", "rings": "1"})
mesh(e, "Statue", f, tr((0, 2.9, 0), scale(1, 0.8, 1)), "SphereMesh", {"material": e.material("stone_wall"), "radius": "0.6", "height": "1.2", "radial_segments": "12", "rings": "6"})
e.node("Healing", "Area3D", f, {"collision_layer": "4", "collision_mask": "2", "script": e.script("res://scripts/components/stat_zone.gd"),
                                 "health_per_second": "15.0", "gloop_per_second": "10.0"})
e.node("HealingShape", "CollisionShape3D", f + "/Healing", {"transform": tr((0, 1.5, 0)), "shape": e.sub("CylinderShape3D", {"radius": "4.6", "height": "3.0"})})
mote = e.sub("BoxMesh", {"material": e.material("rune_glow"), "size": vec3(0.12, 0.12, 0.12)})
e.node("RisingWater", "CPUParticles3D", f, {"transform": tr((0, 0.7, 0)), "amount": "60", "lifetime": "2.6", "mesh": mote,
                                             "emission_shape": "3", "emission_box_extents": vec3(1.2, 0.1, 1.2),
                                             "direction": vec3(0, 1, 0), "spread": "4.0", "gravity": vec3(0, 0, 0),
                                             "initial_velocity_min": "3.0", "initial_velocity_max": "3.6", "scale_amount_min": "0.6", "scale_amount_max": "1.3"})
heal = e.sub("BoxMesh", {"material": e.material("gloop"), "size": vec3(0.1, 0.1, 0.1)})
e.node("HealMotes", "CPUParticles3D", f, {"transform": tr((0, 0.7, 0)), "amount": "40", "lifetime": "1.8", "mesh": heal,
                                           "emission_shape": "3", "emission_box_extents": vec3(4.0, 0.1, 4.0),
                                           "direction": vec3(0, 1, 0), "spread": "10.0", "gravity": vec3(0, 0, 0),
                                           "initial_velocity_min": "0.6", "initial_velocity_max": "1.2"})
e.node("Portal", "Node3D", f, {"transform": tr((0, 9.0, 0))})
p = f + "/Portal"
e.node("Swirl", "MeshInstance3D", p, {"cast_shadow": "0", "mesh": e.sub("QuadMesh", {"size": vec2(6.0, 6.0)}),
                                       "surface_material_override/0": e.material("portal_swirl"), "instance_shader_parameters/swirl_color": color(0.45, 0.85, 1.0)})
for i in range(4):
    a = i * math.tau / 4 + 0.4
    e.mesh("Shard%d" % (i + 1), p, turned((math.sin(a) * 4.0, rng.uniform(-1.5, 1.5), math.cos(a) * 4.0), rng.uniform(0, 6.28), rng.uniform(-0.5, 0.5), 0.3),
           e.box_mesh((0.7, 1.5, 0.6), "stone_dark"))
light(e, "Glow", p, (0, 0, 0), 2.0, 16.0, color(0.5, 0.85, 1.0))
e.node("Catch", "Marker3D", f, {"transform": tr((0, 7.0, 2.5))})
e.node("Plop", None, "Plaza", {"transform": turned((-7.4, 6.3, 3.4), 0.7)}, instance=e.scene(PLOP))
for i, (x, z) in enumerate([(-13, -10), (13, -10), (-13, 10), (13, 10), (8, 4)]):
    e.node("Lamp%d" % (i + 1), None, "Plaza", {"transform": tr((x, 6, z))}, instance=e.scene(LAMP))
e.box("Bench1", "Plaza", (8, 6, -4), (2.8, 0.45, 0.8), "wood")
# Ramps down to the graveyard shelf (west) and the courtyard bowl (east).
ramp(e, "ToGraves", "Plaza", (-15 - 4 / math.tan(math.radians(30)), 2, 6), -math.pi / 2, 30.0, 4, 4, "stone_floor")
ramp(e, "ToBowl", "Plaza", (15 + 3 / math.tan(math.radians(30)), 3, 2), math.pi / 2, 30.0, 3, 4, "stone_floor")

# --- The courtyard bowl: dummies, pots, Pudding, Thwap, the toppled tower (25°) to the lookout, the
# lone doorway (wall jump), rune stones up to the Stylist's balcony. No labels anywhere here.
cy = "Courtyard"
e.node("Courtyard", "Node3D", ".")
ramp(e, "ToppledTower", cy, (38.0 - 6 / math.tan(math.radians(25)), 3, 20), -math.pi / 2, 25.0, 6, 3.5, "stone_dark")
e.box("Lookout", cy, (40.75, 3, 19.75), (5.5, 6, 7.5), "stone_wall")
for i, z in enumerate([16.6, 19.0, 21.4, 23.2]):
    e.box("LookoutMerlon%d" % (i + 1), cy, (43.3, 9, z), (0.6, 0.9, 0.9), "stone_wall")
e.box("LoneDoorway", cy, (26, 3, 7), (1, 6, 5), "stone_wall")
e.mesh("LoneDoorwayDark", cy, tr((26.55, 1.5, 7)), e.box_mesh((0.1, 3.0, 1.6), "pupil"))
e.box("BehindTheDoor", cy, (23.4, 5.8, 7), (2.4, 0.6, 2.4), "stone_dark")
EASY = [(38, 4.0, 2.0), (35.5, 5.0, 3.0), (33, 6.5, 3.5), (30.5, 8.0, 3.0), (28.5, 9.3, 1.0), (30.5, 10.6, -1.0), (33, 11.9, -2.0),
        (35, 13.2, -3.8), (33, 14.5, -5.8), (30.5, 15.8, -5.0), (28.5, 17.1, -3.2)]
e.node("RuneStones", "Node3D", cy)
for i, (x, top, z) in enumerate(EASY):
    e.box("Stone%02d" % (i + 1), cy + "/RuneStones", (x, top - 0.6, z), (2.4, 0.6, 2.4), "stone_dark")
    e.mesh("Stone%02dRunes" % (i + 1), cy + "/RuneStones", tr((x, top - 0.65, z)), e.box_mesh((2.0, 0.05, 2.0), "rune_glow"))
    if i % 3 == 0:
        light(e, "Stone%02dGlow" % (i + 1), cy + "/RuneStones", (x, top - 1.2, z), 0.6, 5.0, color(0.45, 0.78, 1.0))
e.node("Dummies", "Node3D", cy)
for i, x in enumerate([33, 36, 39]):
    e.node("Dummy%d" % (i + 1), None, cy + "/Dummies", {"transform": turned((x, 3, 12), math.pi)}, instance=e.scene("res://scenes/maps/training_dummy.tscn"))
e.node("Thwap", None, cy, {"transform": turned((36, 3, 15.2), math.pi)}, instance=e.scene(THWAP))
e.node("Pudding", None, cy, {"transform": turned((20, 3, 15), 2.4)}, instance=e.scene("res://scenes/maps/test_player.tscn"))
e.node("Breakables", "Node3D", cy)
for i, (x, y, z) in enumerate([(17, 3, 21), (18.4, 3, 22.4), (42, 9, 22), (30, 3, 21.5), (41, 3, 0), (40, 3, -3), (23.4, 6.4, 7)]):
    e.node("Pot%d" % (i + 1), None, cy + "/Breakables", {"transform": tr((x, y, z))}, instance=e.scene("res://scenes/maps/pot.tscn"))
for i, (x, z) in enumerate([(17, -2), (42, 6), (28, 22.5)]):
    e.node("Lamp%d" % (i + 1), None, cy, {"transform": tr((x, 3, z))}, instance=e.scene(LAMP))
for name, (x, z, w, d) in {"ParapetEast": (43.75, 6, 0.5, 18), "ParapetSouth": (29, 23.75, 18, 0.5)}.items():
    e.box(name, cy, (x, 3, z), (w, 1.0, d), "stone_wall")

# --- The graveyard shelf: a piece of the Haunted Graveyard grafted on, with Sizzle's campfire.
gs = "GraveShelf"
e.node("GraveShelf", "Node3D", ".")
for i, (kind, x, z, yaw) in enumerate([("dead_tree", -31, -5, 0.4), ("dead_tree", -19, 18, 2.0), ("cross_grave", -30, 3, 0.1), ("broken_grave", -27.5, 3.4, -0.2),
                                       ("cross_grave", -25, 2.6, 0.2), ("broken_grave", -31, 13, 0.6), ("bones", -21, -4, 1.0), ("bones", -32, 18, 2.2),
                                       ("lantern_post", -18, -6, math.pi), ("lantern_post", -32.5, 8, 0.0), ("tomb", -29, -2.5, math.pi / 2)]):
    e.node("%s%d" % ("".join(p.capitalize() for p in kind.split("_")), i + 1), None, gs, {"transform": turned((x, 2, z), yaw)}, instance=e.scene(GY + kind + ".tscn"))
cf = gs + "/Campfire"
e.node("Campfire", "Node3D", gs, {"transform": tr((-29, 2, 15))})
for i in range(7):
    a = i * math.tau / 7
    e.mesh("Stone%d" % (i + 1), cf, turned((math.cos(a) * 0.7, 0.1, math.sin(a) * 0.7), a, 0.2, 0.1), e.box_mesh((0.3, 0.2, 0.25), "stone_dark"))
e.mesh("LogA", cf, turned((0, 0.12, 0), 0.5, 0, math.pi / 2), e.box_mesh((0.16, 0.8, 0.16), "trunk"))
e.mesh("LogB", cf, turned((0, 0.2, 0), -0.6, 0, math.pi / 2), e.box_mesh((0.16, 0.8, 0.16), "trunk"))
flames(e, "Fire", cf, (0, 0.3, 0), (0.25, 0.1, 0.25))
light(e, "Light", cf, (0, 0.9, 0), 1.3, 9.0, WARM, 0.3)
e.node("Sizzle", None, gs, {"transform": turned((-30.2, 2, 16.1), 2.5)}, instance=e.scene(SIZZLE))
e.box("Log", gs, (-27.6, 2, 16.0), (1.6, 0.35, 0.35), "trunk", m=rot_y(0.5))

# --- The dock shelf: two piers into the void with an airship moored at each, the causeway (15°) up.
hb = "Harbour"
e.node("Harbour", "Node3D", ".")
ramp(e, "Causeway", hb, (9, 0, 12 + 6 / math.tan(math.radians(15))), 0.0, 15.0, 6, 6, "stone_floor")
for name, (x, z0, z1) in {"PierWest": (-18, 46, 64), "PierEast": (18, 46, 58)}.items():
    e.box(name, hb, (x, -0.4, (z0 + z1) / 2), (4, 0.4, z1 - z0), "wood")
    for j, z in enumerate(range(z0 + 3, z1, 5)):
        for dx in (-1.8, 1.8):
            e.box("%sPost%d%s" % (name, j + 1, "a" if dx < 0 else "b"), hb, (x + dx, -0.4, z), (0.25, 1.4, 0.25), "trunk")
for i, (x, z) in enumerate([(-24, 20), (24, 20), (-14, 44), (14, 44), (0, 30)]):
    e.node("Lamp%d" % (i + 1), None, hb, {"transform": tr((x, 0, z))}, instance=e.scene(LAMP))
for i, (x, z, yaw) in enumerate([(26, 30, 0.3), (27.2, 31.4, 1.1), (25.6, 32.0, 0.6)]):
    e.node("Crate%d" % (i + 1), None, hb, {"transform": turned((x, 0, z), yaw)}, instance=e.scene("res://scenes/props/crate.tscn"))


def balloon(name, cx, z0, z1, width, rise, radius, colors, door=None, pier_side=1):
    """An airship moored beside a pier with its gondola's deck level with it (y 0): a wicker gondola
    with rails and a plank to the pier, a stern propeller, ropes up to a long striped envelope of
    eight-sided rings [rise] m above the deck, with fins at its tail (towards the rock, -Z). The envelope
    bobs a little (Hover); the deck, which players walk on, stays still. All opaque."""
    sh = hb + "/" + name
    e.node(name, "Node3D", hb)
    length = z1 - z0
    cz = (z0 + z1) / 2
    e.box("Deck", sh, (cx, -0.5, cz), (width, 0.5, length), "wood")
    e.box("Gondola", sh, (cx, -1.9, cz), (width * 0.92, 1.4, length * 0.94), "straw")
    e.box("Keel", sh, (cx, -2.4, cz), (width * 0.5, 0.5, length * 0.8), "wood")
    gangway = cz - length * 0.08
    for side in (-1, 1):
        rail_x = cx + side * (width / 2 - 0.12)
        if side == pier_side:
            e.box("RailNear", sh, (rail_x, 0, (z0 + gangway - 1.2) / 2), (0.2, 1.0, gangway - 1.2 - z0), "wood")
            e.box("RailNearBow", sh, (rail_x, 0, (gangway + 1.2 + z1) / 2), (0.2, 1.0, z1 - gangway - 1.2), "wood")
        else:
            e.box("RailFar", sh, (rail_x, 0, cz), (0.2, 1.0, length), "wood")
            for k in range(3):
                e.mesh("Sandbag%d" % (k + 1), sh, tr((rail_x + side * 0.25, 0.55, z0 + length * (0.25 + 0.25 * k))),
                       e.sub("SphereMesh", {"material": e.material("sack"), "radius": "0.22", "height": "0.4", "radial_segments": "6", "rings": "3"}))
    for end_z, end_name in ((z0, "RailStern"), (z1, "RailBow")):
        e.box(end_name, sh, (cx, 0, end_z + (0.12 if end_z == z0 else -0.12)), (width, 1.0, 0.2), "wood")
    edge = cx + pier_side * width / 2
    e.box("Gangplank", sh, ((edge + (edge + pier_side * 1.6)) / 2, -0.12, gangway), (1.6, 0.12, 1.8), "wood")
    # A propeller at the stern.
    e.mesh("Hub", sh, tr((cx, 1.6, z0 - 0.5), rot_x(math.pi / 2)), e.sub("CylinderMesh", {"material": e.material("iron"), "top_radius": "0.2",
                                                                                          "bottom_radius": "0.25", "height": "0.6", "radial_segments": "6", "rings": "1"}))
    e.mesh("Strut", sh, tr((cx, 0.8, z0 - 0.3)), e.box_mesh((0.15, 1.6, 0.15), "iron"))
    for k in range(2):
        e.mesh("Blade%d" % (k + 1), sh, tr((cx, 1.6, z0 - 0.85), rot_z(k * math.pi / 2 + 0.4)), e.box_mesh((2.2, 0.2, 0.06), "wood"))
    # The envelope: rings along Z, widest in the middle, in two colours by turns.
    env = sh + "/Envelope"
    e.node("Envelope", "Node3D", sh, {"transform": tr((cx, rise, cz)), "script": e.script("res://scripts/visuals/hover.gd"),
                                      "turn_speed": "0.0", "bob_height": "0.12", "bob_speed": "0.5"})
    span = length + 4.0
    profile = [(0.0, 0.2), (0.07, 0.62), (0.18, 0.88), (0.35, 1.0), (0.6, 1.0), (0.8, 0.9), (0.93, 0.62), (1.0, 0.24)]
    for k in range(len(profile) - 1):
        (t0, r0), (t1, r1) = profile[k], profile[k + 1]
        ring = e.sub("CylinderMesh", {"material": e.material(colors[k % 2]), "bottom_radius": num(r0 * radius), "top_radius": num(r1 * radius),
                                      "height": num((t1 - t0) * span), "radial_segments": "8", "rings": "1"})
        e.mesh("Ring%d" % (k + 1), env, tr((0, 0, -span / 2 + (t0 + t1) / 2 * span), rot_x(math.pi / 2)), ring)
    for cap, z, top, bottom in (("CapStern", -span / 2 - 0.3, profile[0][1], 0.0), ("CapBow", span / 2 + 0.3, 0.0, profile[-1][1])):
        e.mesh(cap, env, tr((0, 0, z), rot_x(math.pi / 2)), e.sub("CylinderMesh", {"material": e.material(colors[0]), "bottom_radius": num(bottom * radius),
                                                                                   "top_radius": num(top * radius), "height": "0.6", "radial_segments": "8", "rings": "1"}))
    fin = e.box_mesh((0.12, radius * 0.9, radius * 0.9), colors[1])
    for k, roll in enumerate((0.0, math.pi / 2, math.pi, -math.pi / 2)):
        offset = (math.sin(roll) * radius * 0.55, math.cos(roll) * radius * 0.55)
        e.mesh("Fin%d" % (k + 1), env, tr((offset[0], offset[1], -span / 2 + 1.6), rot_z(-roll)), fin)
    # Ropes from the rails up to the envelope's belly.
    rope = rise - radius * 0.9 - 1.0
    for k, (dx, dz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1), (-1, 0), (1, 0)]):
        x, z = cx + dx * (width / 2 - 0.2), cz + dz * (length / 2 - 1.5)
        lean_x = dx * (radius * 0.45 - (width / 2 - 0.2))
        lean = math.atan2(-lean_x, rope)
        e.mesh("Rope%d" % (k + 1), sh, tr((x + lean_x / 2, 1.0 + rope / 2, z), rot_z(lean)), e.box_mesh((0.05, math.hypot(rope, lean_x), 0.05), "sack"))
    light(e, "Lantern", sh, (cx, 2.2, z0 + 1.2), 1.1, 11.0)
    light(e, "BowLantern", sh, (cx, 1.6, z1 - 1.0), 0.8, 9.0)
    if door:
        e.node("WildernessDoor", None, sh, {"transform": turned((cx, 0, cz + 2.0), pier_side * math.pi / 2), "destination": '""', "sign_text": '"%s"' % door,
                                             "color": color(0.95, 0.8, 0.5)}, instance=e.scene("res://scenes/maps/teleport_door.tscn"))


balloon("BigBalloon", -25.0, 48, 74, 7.0, 9.5, 4.4, ("balloon_red", "balloon_cream"), "The Wilderness (not open yet)", 1)
balloon("SmallBalloon", 23.5, 47, 61, 5.0, 7.5, 3.3, ("scales", "belly"), None, -1)
e.node("Gobshas", None, hb, {"transform": turned((24.6, 0, 55.5), -math.pi / 2)}, instance=e.scene("res://scenes/npcs/gobshas.tscn"))
e.node("Wares", None, hb + "/Gobshas", {"visible": "false"})
# Melee models have their striking side at -Y; on display they lie on their flat.
MELEE = ("short_sword", "greatsword", "maul", "spear", "dagger")
wares = [("short_sword", 22.2, 58.6, 0.3, 1.2), ("greatsword", 22.6, 59.4, 0.2, 1.3), ("staff", 25.0, 59.0, -0.4, 1.4), ("shield", 25.4, 57.7, 0.0, 0.0),
         ("crossbow", 22.4, 49.6, 1.0, 0.0), ("maul", 25.2, 50.4, -0.6, 1.2), ("mushroom_cap", 22.4, 50.2, 0.0, 0.0), ("dented_bucket", 25.3, 52.2, 0.0, 0.0),
         ("frying_pan", 25.6, 51.2, 0.7, 0.0), ("oven_mitts", 25.1, 53.4, 0.5, 0.0), ("spear", 22.2, 60.2, -0.2, 1.3), ("flower_pot", 24.6, 60.0, 0.0, 0.0),
         ("twig_bow", 25.4, 58.6, 0.9, 1.1), ("dagger", 22.7, 57.4, 1.2, 0.0)]
for i, (item, x, z, yaw, lean) in enumerate(wares):
    e.node("Ware%d" % (i + 1), None, hb + "/SmallBalloon", {"transform": turned((x, 0.3, z), yaw, lean, math.pi / 2 if item in MELEE else 0)},
           instance=e.scene("res://scenes/items/%s.tscn" % item))
for i, (x, z, yaw) in enumerate([(25.2, 49.0, 0.3), (22.4, 48.6, 1.0)]):
    e.node("Crate%d" % (i + 1), None, hb + "/SmallBalloon", {"transform": turned((x, 0, z), yaw)}, instance=e.scene("res://scenes/props/crate.tscn"))

# --- The rest: the catch, wind, the view of the pedestals, markers, the shell.
e.node("KillPlane", "Area3D", ".", {"transform": tr((0, -60, 0)), "collision_layer": "4", "collision_mask": "2",
                                     "script": e.script("res://scripts/components/kill_plane.gd"), "catch_at": 'NodePath("../Plaza/Fountain/Catch")'}, paths=["catch_at"])
e.node("CollisionShape3D", "CollisionShape3D", "KillPlane", {"shape": e.sub("BoxShape3D", {"size": vec3(800, 10, 800)})})
e.node("Ambience", "Node", ".", {"script": e.script("res://scripts/audio/ambience.gd"), "sound": e.resource("res://resources/sounds/wind.tres"), "volume_db": "-12.0"})
e.node("SelectionView", "Camera3D", ".", {"transform": "Transform3D(1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, -2, 14.2, -31.1)", "fov": "50.0"})
e.node("Spawn", "Marker3D", ".", {"transform": tr((-2, 12.1, -22), rot_y(math.pi))})
e.node("Arrival", "Marker3D", ".", {"transform": tr((-5, 6.1, 9))})
e.node("Shell", None, ".", {"spawn": 'NodePath("../Spawn")', "arrival": 'NodePath("../Arrival")', "selection_view": 'NodePath("../SelectionView")',
                            "pedestals": "[%s]" % ", ".join('NodePath("../Castle/GreatHall/Pedestals/Pedestal%d")' % i for i in (1, 2, 3)),
                            "map_bounds": "Rect2(-50, -60, 110, 130)", "area_name": '"Glably\'s Estate"'},
       paths=["spawn", "arrival", "selection_view", "pedestals"], instance=e.scene("res://scenes/maps/game_shell.tscn"))
e.save("scenes/maps/estate.tscn")
print("ok", len(e.nodes), "nodes")
