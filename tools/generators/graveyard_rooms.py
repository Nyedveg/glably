"""The Haunted Graveyard's special rooms (graverobber, church, ghastly, giant graveyard) and their props
(dug grave, giant grave, spirit, the ruined chapel), and the map's list of rooms. Run after graveyard.py."""
import io, math, os, re, sys, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from tscn import ROOT, Scene, tr, turned, vec3, vec2, color, num, rot_x, rot_y, rot_z, mat_mul, scale
from room import Room, PROPS, ROOMS
os.chdir(ROOT)
POT = "res://scenes/maps/pot.tscn"
CHEST = "res://scenes/props/loot_chest.tscn"
CASTER = "res://scenes/enemies/skeleton_caster.tscn"
SKULL = "res://resources/projectiles/flaming_skull.tres"
TOWER_SKULL = "res://resources/projectiles/tower_skull.tres"
FINDS = "res://resources/loot/graveyard_finds.tres"



def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


write("resources/materials/ghost.tres", """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/spectral.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/color = Color(0.62, 0.95, 0.88, 1)
shader_parameter/coverage = 0.55
""")


# --- Props ---

def dug_grave():
    s = Scene("DugGrave", "StaticBody3D")
    s.root({"script": s.script("res://scripts/maps/dug_grave.gd"), "loot": s.resource("res://resources/loot/dummy_loot.tres"), "rares": s.resource(FINDS)})
    s.node("HeapShape", "CollisionShape3D", ".", {"transform": tr((1.15, 0.22, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(0.9, 0.44, 1.7)})})
    s.node("StoneShape", "CollisionShape3D", ".", {"transform": tr((0, 0.45, -1.25)), "shape": s.sub("BoxShape3D", {"size": vec3(0.7, 0.9, 0.2)})})
    s.patch("Dirt", ".", (0, 0.02, 0), (1.4, 2.3), "dirt")
    pit = s.patch("Pit", ".", (0, 0.03, 0), (0.85, 1.8), "pupil")
    s.nodes[-1] += "\nlies_on = 2"
    heap = s.sub("SphereMesh", {"material": s.material("dirt"), "radius": "0.55", "height": "0.9", "radial_segments": "8", "rings": "4"})
    s.mesh("Heap", ".", tr((1.15, 0.0, 0), scale(0.95, 1.0, 1.65)), heap)
    s.mesh("Stone", ".", turned((0, 0.42, -1.25), 0.1, -0.12, 0.08), s.box_mesh((0.66, 0.84, 0.16), "slate"))
    s.mesh("Handle", ".", turned((1.25, 0.95, 0.25), 0.3, 0.25, -0.2), s.box_mesh((0.05, 1.05, 0.05), "wood"))
    s.mesh("Blade", ".", turned((1.14, 0.42, 0.13), 0.3, 0.25, -0.2), s.box_mesh((0.24, 0.3, 0.03), "iron"))
    s.mesh("Lid", ".", turned((-0.95, 0.06, 0.2), 0.25, 0, 0.12), s.box_mesh((0.62, 0.05, 1.7), "wood"))
    s.save(PROPS + "dug_grave.tscn")


def giant_grave():
    s = Scene("GiantGrave", "StaticBody3D")
    s.root({"script": s.script("res://scripts/interaction/remark.gd"), "reach": "3.6"})
    s.node("StoneShape", "CollisionShape3D", ".", {"transform": tr((0, 2.0, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(3.0, 4.0, 0.7)})})
    s.node("MoundShape", "CollisionShape3D", ".", {"transform": tr((0, 0.15, 4.55)), "shape": s.sub("BoxShape3D", {"size": vec3(3.2, 0.3, 8.0)})})
    s.mesh("Stone", ".", tr((0, 1.3, 0)), s.box_mesh((3.0, 2.6, 0.7), "slate"))
    top = s.sub("CylinderMesh", {"material": s.material("slate"), "top_radius": "1.5", "bottom_radius": "1.5", "height": "0.7", "radial_segments": "12", "rings": "1"})
    s.mesh("Top", ".", tr((0, 2.6, 0), rot_x(math.pi / 2)), top)
    s.mesh("Base", ".", tr((0, 0.2, 0.05)), s.box_mesh((3.5, 0.4, 1.1), "stone_dark"))
    line = s.box_mesh((1.5, 0.12, 0.04), "stone_dark")
    s.mesh("LineA", ".", tr((0, 2.75, 0.36)), line)
    s.mesh("LineB", ".", tr((0, 2.35, 0.36), scale(0.75, 1, 1)), line)
    s.mesh("LineC", ".", tr((0, 1.95, 0.36), scale(0.9, 1, 1)), line)
    s.mesh("Crack", ".", turned((0.7, 1.2, 0.36), 0, 0, 0.5), s.box_mesh((0.06, 1.1, 0.04), "pupil"))
    s.mesh("Mound", ".", tr((0, 0.15, 4.55)), s.box_mesh((3.2, 0.3, 8.0), "dirt"))
    s.mesh("MoundTop", ".", tr((0, 0.33, 4.55)), s.box_mesh((2.4, 0.06, 7.2), "grave_grass"))
    candle = s.box_mesh((0.16, 0.34, 0.16), "soul_fire")
    s.mesh("CandleLeft", ".", tr((-1.55, 0.57, 0.5)), candle)
    s.mesh("CandleRight", ".", tr((1.55, 0.57, 0.5)), candle)
    s.save(PROPS + "giant_grave.tscn")


def spirit():
    s = Scene("Spirit", "Node3D")
    s.root({"script": s.script("res://scripts/visuals/spirit.gd")})
    head = s.sub("SphereMesh", {"material": s.material("ghost"), "radius": "0.3", "height": "0.6", "radial_segments": "8", "rings": "4"})
    tail = s.sub("CylinderMesh", {"material": s.material("ghost"), "top_radius": "0.28", "bottom_radius": "0.02", "height": "1.0", "radial_segments": "8", "rings": "1"})
    eye = s.box_mesh((0.08, 0.12, 0.04), "pupil")
    s.mesh("Head", ".", tr(), head, shadow=False)
    # The tail trails behind (-Z) and down: its axis tilted back from straight down.
    s.mesh("Tail", ".", tr((0, -0.42, -0.3), rot_x(-0.6)), tail, shadow=False)
    s.mesh("EyeLeft", ".", tr((-0.1, 0.04, 0.27)), eye, shadow=False)
    s.mesh("EyeRight", ".", tr((0.1, 0.04, 0.27)), eye, shadow=False)
    s.node("Light", "OmniLight3D", ".", {"light_color": color(0.6, 1, 0.9), "light_energy": "0.6", "omni_range": "3.5", "shadow_enabled": "false"})
    s.save(PROPS + "spirit.tscn")


def church():
    """A ruined chapel of 18 x 32 m, walls 8 m high with holes and a broken doorway (+Z). Its roof stands
    only at the north end (z -15..-5) and over the door (z 8..15); the nave between is open to the sky,
    and rubble inside climbs in steps of 1.2 m to the north roof's edge. A bell tower at the front west
    corner glows green and casts flaming skulls at players in range (an unhittable practice turret)."""
    s = Scene("Church", "Node3D")
    s.root()
    s.patch("Floor", ".", (0, 0.02, 0), (16, 30), "stone_floor")
    walls = [
        ("North", (0, -15.5), (18, 1), 8.0),
        ("SouthWest", (-5.75, 15.5), (6.5, 1), 8.0), ("SouthEast", (5.75, 15.5), (6.5, 1), 6.4),
        ("WestNorth", (-8.5, -11), (1, 10), 8.0), ("WestMiddle", (-8.5, 0.5), (1, 7), 8.0), ("WestSouth", (-8.5, 11.5), (1, 9), 5.5),
        ("EastNorth", (8.5, -9), (1, 14), 8.0), ("EastSouth", (8.5, 9.5), (1, 13), 6.0),
    ]
    for name, (x, z), (w, d), h in walls:
        s.box("Wall" + name, ".", (x, 0, z), (w, h, d), "stone_wall")
    # Broken tops: stubs on the lower walls.
    for i, (x, z, w, d, y, h) in enumerate([(8.5, 6.0, 1, 2.5, 6.0, 1.4), (8.5, 12.5, 1, 2.0, 6.0, 0.8), (-8.5, 9.0, 1, 2.2, 5.5, 1.6), (4.0, 15.5, 2.0, 1, 6.4, 1.2)]):
        s.box("Jag%d" % (i + 1), ".", (x, y, z), (w, h, d), "stone_wall")
    # The roof that is left, with parapets on its outer edges.
    for name, (z0, z1) in {"RoofNorth": (-15, -5), "RoofFront": (8, 15)}.items():
        s.box(name, ".", (0, 8.0, (z0 + z1) / 2), (16, 0.4, z1 - z0), "slate")
        s.box(name + "ParapetWest", ".", (-7.75, 8.4, (z0 + z1) / 2), (0.5, 0.6, z1 - z0), "stone_dark")
        s.box(name + "ParapetEast", ".", (7.75, 8.4, (z0 + z1) / 2), (0.5, 0.6, z1 - z0), "stone_dark")
    s.box("RoofNorthParapetBack", ".", (0, 8.4, -14.75), (16, 0.6, 0.5), "stone_dark")
    s.box("RoofFrontParapetFront", ".", (0, 8.4, 14.75), (16, 0.6, 0.5), "stone_dark")
    # The roof's broken middle: beam stubs hanging over the nave.
    for i, (x, z, pitch) in enumerate([(-5, -4.0, 0.5), (3.5, -4.2, 0.7), (-2, 7.2, -0.6), (5.5, 7.4, -0.4)]):
        s.mesh("Beam%d" % (i + 1), ".", turned((x, 7.4, z), 0, pitch, 0), s.box_mesh((0.4, 0.4, 3.0), "wood"))
    # Rubble climbing to the north roof (top 8.4): steps of 1.2 m.
    s.node("Debris", "Node3D", ".")
    for i, (x, z, yaw) in enumerate([(2.5, 6.0, 0.1), (0.5, 3.8, -0.15), (-2.0, 2.3, 0.2), (-3.6, 0.0, -0.1), (-2.0, -1.9, 0.15), (-0.2, -3.4, -0.05)]):
        top = 1.2 * (i + 1)
        s.box("Step%d" % (i + 1), "Debris", (x, 0, z), (2.4, top, 2.4), "stone_dark", m=rot_y(yaw))
    s.mesh("FallenBeam", "Debris", turned((4.6, 1.2, 1.5), 0.6, 0.45, 0), s.box_mesh((0.45, 0.45, 6.0), "wood"))
    stone = s.box_mesh((0.5, 0.35, 0.4), "stone_dark")
    for i, (x, z, yaw) in enumerate([(4.2, 7.8, 0.4), (-4.8, 3.5, 1.1), (1.2, -0.5, 2.0), (-5.5, -2.6, 0.7), (5.6, -1.0, 1.4)]):
        s.mesh("Stone%d" % (i + 1), "Debris", turned((x, 0.17, z), yaw, 0.1, 0.2), stone)
    # Pews, some toppled, and the altar under the north roof.
    for i, (x, z, yaw, roll) in enumerate([(-4.0, 11.0, 0.0, 0.0), (4.0, 11.0, 0.1, 0.0), (-4.5, 8.5, 0.3, 1.4), (5.0, 3.5, -0.4, 1.5), (-5.8, -8.0, 0.0, 0.0), (5.2, -8.4, 0.2, 0.0)]):
        s.mesh("Pew%d" % (i + 1), ".", turned((x, 0.45 if roll == 0 else 0.3, z), yaw, 0, roll), s.box_mesh((3.0, 0.9, 0.7), "wood"))
    s.box("Altar", ".", (0, 0, -13.2), (3.0, 1.1, 1.4), "stone_dark")
    for i, x in enumerate([-1.0, 0.0, 1.0]):
        s.mesh("AltarCandle%d" % (i + 1), ".", tr((x, 1.25, -13.2)), s.box_mesh((0.1, 0.3, 0.1), "soul_fire"))
    s.node("AltarLight", "OmniLight3D", ".", {"transform": tr((0, 2.2, -12.6)), "light_color": color(0.35, 1, 0.45), "light_energy": "0.9", "omni_range": "8.0"})
    # The bell tower outside the front west corner, its belfry glowing green.
    s.box("Tower", ".", (-11.5, 0, 13.5), (5, 15, 5), "stone_wall")
    s.node("Belfry", "Node3D", ".", {"transform": tr((-11.5, 15, 13.5))})
    for i, (x, z) in enumerate([(-2.2, -2.2), (2.2, -2.2), (-2.2, 2.2), (2.2, 2.2)]):
        s.box("Pillar%d" % (i + 1), "Belfry", (x, 0, z), (0.6, 3.5, 0.6), "stone_dark")
    s.box("Roof", "Belfry", (0, 3.5, 0), (5.4, 0.4, 5.4), "slate")
    s.mesh("Cap", "Belfry", tr((0, 5.45, 0), rot_y(math.pi / 4)), s.sub("CylinderMesh", {"material": s.material("slate"), "top_radius": "0.0", "bottom_radius": "3.7", "height": "3.5", "radial_segments": "4", "rings": "1"}))
    # The belfry's green core, which the skulls come from, hung like a bell so that it shows over the tower's
    # top from 17 m away on the ground and from the chapel's front roof. Broken, the skulls stop, and it bursts
    # into loot that falls to the ground south of the tower.
    s.mesh("Chain", "Belfry", tr((0, 3.27, 0)), s.box_mesh((0.08, 0.45, 0.08), "stone_dark"))
    core = "Belfry/Core"
    s.node("Core", "StaticBody3D", "Belfry", {"transform": tr((0, 2.6, 0)), "collision_layer": "9", "collision_mask": "0",
           "script": s.script("res://scripts/maps/breakable.gd"), "record_name": '"Belfry Core"', "piece_color": color(0.35, 1, 0.45), "piece_count": "20"})
    s.node("Stats", "Node", core, {"script": s.script("res://scripts/components/stats.gd"), "team": '&"enemies"', "max_health": "150.0",
                                   "health_regen": "0.0", "gloop_regen": "0.0"})
    s.node("Statuses", "Node", core, {"script": s.script("res://scripts/status/statuses.gd"), "stats": 'NodePath("../Stats")'}, paths=["stats"])
    s.node("CollisionShape3D", "CollisionShape3D", core, {"shape": s.sub("BoxShape3D", {"size": vec3(0.9, 0.9, 0.9)})})
    s.node("Model", "Node3D", core)
    s.mesh("Heart", core + "/Model", tr((0, 0, 0)), s.box_mesh((0.9, 0.9, 0.9), "soul_fire"))
    s.node("Flames", "CPUParticles3D", core + "/Model", {"transform": tr((0, 0.5, 0)), "script": s.script("res://scripts/visuals/soul_flames.gd"), "area": vec3(0.5, 0.2, 0.5), "size": "0.1"})
    s.node("Glow", "OmniLight3D", core + "/Model", {"transform": tr((0, 0.2, 0)), "light_color": color(0.35, 1, 0.45), "light_energy": "2.0", "omni_range": "16.0",
                                                    "script": s.script("res://scripts/visuals/fire_light.gd"), "flicker": "0.25"})
    s.node("DamageNumbers", "Node", core, {"script": s.script("res://scripts/components/damage_numbers.gd"), "height": "0.8"})
    s.node("HitSounds", "Node", core, {"script": s.script("res://scripts/audio/hit_sounds.gd"), "death": s.resource("res://resources/sounds/smash.tres")})
    s.node("Spill", "Marker3D", core, {"transform": tr((0, 0, 4.5))})
    for i, (name, table, extra) in enumerate([("LootDropper", "res://resources/loot/pot_loot.tres", {"rolls": "2"}),
                                              ("Gear", "res://resources/loot/dummy_loot.tres", {}), ("Rares", FINDS, {})]):
        s.node(name, "Node", core, dict({"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource(table), "random_seed": str(11 + i),
                                         "spill": 'NodePath("../Spill")'}, **extra), paths=["spill"])
    # The caster stands just outside the belfry's corner toward the chapel: from the middle, the tower's
    # own top would hide everyone below.
    s.node("Skulls", None, "Belfry", {"transform": tr((2.75, 0, -2.75)), "collision_layer": "0", "projectile": s.resource(TOWER_SKULL), "interval": "5.0", "reach": "34.0", "muzzle_height": "1.4",
                                      "marked": "false", "power": 'NodePath("../Core")'},
           instance=s.scene("res://scenes/maps/practice_turret.tscn"), paths=["power"])
    s.node("Stats", None, "Belfry/Skulls", {"undying": "true"})
    for hidden in ["Base", "Head/Barrel", "Label"]:
        parent, _, leaf = ("Belfry/Skulls/" + hidden).rpartition("/")
        s.node(leaf, None, parent, {"visible": "false"})
    s.save(PROPS + "church.tscn")

dug_grave()
giant_grave()
spirit()
church()


# --- Rooms ---

class SpecialRoom(Room):
    def trees(self, count):
        hx, hz = self.size[0] / 2, self.size[1] / 2
        for i in range(count):
            self.prop("dead_tree", self.rng.choice([-1, 1]) * (hx - 3.5), self.rng.uniform(-hz + 4, hz - 4), self.rng.uniform(0, 6.28), 1.2)


# Graverobber: dug graves to search among the rows.
r = SpecialRoom("graverobber.tscn", "GraverobberRoom", "graverobber", (40, 44), seed=31)
for x, z in [(-6, 14), (7, 12), (-10, 5), (5, 3), (-6, -5), (11, -6), (-12, -14), (7, -15)]:
    x += r.rng.uniform(-0.6, 0.6)
    r.thing("res://" + PROPS + "dug_grave.tscn", "DugGrave", x, z, r.rng.uniform(-0.25, 0.25), 2.0, force=True)
r.prop("mausoleum", 14, 9, -math.pi / 2, 3.2, force=True)
r.prop("well", -14, 9, 0.0, 1.6, force=True)
for i in range(3):
    r.prop("tomb", r.rng.uniform(5, 15) * r.rng.choice([-1, 1]), r.rng.uniform(-16, 16), r.rng.choice([0, math.pi / 2]), 1.9)
r.trees(4)
r.spawns(5, (4.0, 16.0), (-15.0, 15.0))
r.grave_rows(4.5, 17.5, 16.5, -17.0, skip=0.35)
r.scatter(["bones", "coffin", "dead_bush", "bones", "broken_fence"], 10, 0.8)
r.awakening()
r.save()


# Haunted church: a ruined chapel; casters posted on its two roofs, the boss's chest on the north roof,
# reached only by climbing the rubble inside; its bell tower casts skulls at whoever comes near.
# No west door: the church stands in its way.
r = SpecialRoom("haunted_church.tscn", "HauntedChurchRoom", "church", (60, 68), seed=32, sides=7)
s = r.s
church_at = (-14.0, -6.0)
s.node("Church", None, ".", {"transform": tr((church_at[0], 0, church_at[1]))}, instance=s.scene("res://" + PROPS + "church.tscn"))
for dx in range(-15, 11, 2):
    for dz in range(-17, 18, 2):
        r.take(church_at[0] + dx, church_at[1] + dz, 1.2)
roof = 8.45
for i, (x, z) in enumerate([(-5.0, -8.0), (5.0, -12.0), (-4.0, 11.5)]):
    s.node("RoofCaster%d" % (i + 1), "Marker3D", "Enemies", {"transform": tr((church_at[0] + x, roof, church_at[1] + z)),
           "script": s.script("res://scripts/maps/enemy_spawn.gd"), "pool": "Array[PackedScene]([%s])" % s.scene(CASTER),
           "dormant": "false", "posted": "true"})
s.node("RoofChest", None, ".", {"transform": tr((church_at[0], 8.4, church_at[1] - 11.0))}, instance=s.scene(CHEST))
s.node("Gear", "Node", "RoofChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/dummy_loot.tres"),
                                     "rolls": "2", "highest_tier": "2", "lowest_tier": "1"})
s.node("Oozes", "Node", "RoofChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/ooze_drops.tres")})
s.node("Rares", "Node", "RoofChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/necromancer_rares.tres"),
                                      "highest_tier": "2"})
r.prop("angel_statue", 10, -20, -0.4, 1.6, force=True)
r.prop("obelisk", 16, 12, 0.2, 1.2, force=True)
r.prop("mausoleum", 20, -6, -math.pi / 2, 3.2, force=True)
for i in range(4):
    r.prop("tomb", r.rng.uniform(6, 25), r.rng.uniform(-28, 28), r.rng.choice([0, math.pi / 2]), 1.9)
r.trees(6)
r.spawns(6, (4.0, 26.0), (-28.0, 26.0))
r.grave_rows(4.5, 27.5, 29.0, -29.0, skip=0.3)
r.scatter(["bones", "dead_bush", "broken_fence", "coffin"], 16, 0.8)
r.loot(2)
r.awakening()
r.save()


# Ghastly: spirits, silence everywhere inside, pots to break.
r = SpecialRoom("ghastly.tscn", "GhastlyRoom", "ghastly", (44, 44), seed=33)
s = r.s
shape = s.sub("BoxShape3D", {"size": vec3(44, 8, 44)})
s.node("Silence", "Area3D", ".", {"collision_layer": "4", "collision_mask": "2", "script": s.script("res://scripts/components/stat_zone.gd"),
                                  "status": s.resource("res://resources/statuses/silenced.tres")})
s.node("Shape", "CollisionShape3D", "Silence", {"transform": tr((0, 4, 0)), "shape": shape})
# Green haze along the fence, so the silence shows from outside, and motes drifting low inside.
s.node("Haze", "Node3D", ".")
curtain = s.sub("QuadMesh", {"material": s.material("haze"), "size": vec2(44, 4.5)})
for name, (x, z, yaw) in {"North": (0, -22, 0.0), "South": (0, 22, math.pi), "West": (-22, 0, math.pi / 2), "East": (22, 0, -math.pi / 2)}.items():
    s.node(name, "MeshInstance3D", "Haze", {"transform": tr((x, 2.25, z), rot_y(yaw)), "mesh": curtain, "cast_shadow": "0"})
mote = s.sub("BoxMesh", {"material": s.material("soul_fire"), "size": vec3(0.07, 0.07, 0.07)})
s.node("Motes", "CPUParticles3D", "Haze", {"transform": tr((0, 0.3, 0)), "amount": "90", "lifetime": "5.0", "mesh": mote,
                                          "emission_shape": "3", "emission_box_extents": vec3(21, 0.2, 21),
                                          "direction": vec3(0, 1, 0), "spread": "60.0", "gravity": vec3(0, 0, 0),
                                          "initial_velocity_min": "0.15", "initial_velocity_max": "0.45", "scale_amount_min": "0.6", "scale_amount_max": "1.4"})
# A crypt hut with a chest inside: opening it is what starts the fight here (the room never wakes by
# itself), so a silenced caster may just walk through.
HUT = (-13.0, 9.0)
W, T, H, GAP = 4.4, 0.3, 3.0, 1.6
s.node("Hut", "Node3D", ".", {"transform": tr((HUT[0], 0, HUT[1]))})
side = (W - GAP) / 2
for name, origin, size in [("WallWest", (-W / 2 + T / 2, 0, 0), (T, H, W)), ("WallNorth", (0, 0, -W / 2 + T / 2), (W, H, T)),
                           ("WallSouth", (0, 0, W / 2 - T / 2), (W, H, T)), ("WallEastNorth", (W / 2 - T / 2, 0, -(GAP + side) / 2), (T, H, side)),
                           ("WallEastSouth", (W / 2 - T / 2, 0, (GAP + side) / 2), (T, H, side)), ("Lintel", (W / 2 - T / 2, 2.4, 0), (T, H - 2.4, GAP))]:
    s.box(name, "Hut", origin, size, "stone_wall")
s.box("Roof", "Hut", (0, H, 0), (W + 0.5, 0.3, W + 0.5), "stone_dark")
s.box("Ridge", "Hut", (0, H + 0.3, 0), (W + 0.5, 0.4, 2.0), "stone_dark")
s.box("Step", "Hut", (W / 2 + 0.3, 0, 0), (0.6, 0.16, GAP), "stone_dark")
candle = s.box_mesh((0.08, 0.16, 0.08), "soul_fire")
for k, dz in enumerate((-1.1, 1.1)):
    s.mesh("Candle%d" % (k + 1), "Hut", tr((W / 2 + 0.45, 0.24, dz)), candle)
s.node("Chest", None, "Hut", {"transform": tr((-0.9, 0, 0), rot_y(math.pi / 2))}, instance=s.scene(CHEST))
s.node("Gear", "Node", "Hut/Chest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/dummy_loot.tres"),
                                     "rolls": "2", "highest_tier": "2", "lowest_tier": "1"})
s.node("Oozes", "Node", "Hut/Chest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/ooze_drops.tres")})
s.node("Rares", "Node", "Hut/Chest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/necromancer_rares.tres"),
                                      "highest_tier": "2"})
r.take(HUT[0], HUT[1], 3.4)
r.root_props["wakes_by_itself"] = "false"
r.root_props["trigger"] = 'NodePath("Hut/Chest")'
r.root_paths.append("trigger")
r.prop("angel_statue", 12, -10, -0.5, 1.6, force=True)
r.prop("angel_statue", -10, -12, 0.5, 1.6, force=True)
r.prop("well", 12, 10, 0.0, 1.6, force=True)
r.trees(5)
for i in range(8):
    for tries in range(60):
        x = r.rng.uniform(3.5, 19) * r.rng.choice([-1, 1])
        z = r.rng.uniform(-19, 19)
        pot = r.thing(POT, "Pot", x, z, r.rng.uniform(0, 6.28), 0.9)
        if pot:
            # Now and then a boss's item, like every find in the dungeon.
            s.node("RareDropper", "Node", pot, {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource(FINDS), "random_seed": "7"})
            break
r.spawns(6, (4.0, 18.0), (-17.0, 16.0))
r.grave_rows(4.5, 19.5, 17.5, -18.0, skip=0.45)
r.scatter(["bones", "coffin", "broken_fence", "bones", "dead_bush"], 12, 0.8)
s.node("Spirits", "Node3D", ".")
for i in range(7):
    x = r.rng.uniform(-12, 12)
    z = r.rng.uniform(-14, 14)
    s.node("Spirit%d" % (i + 1), None, "Spirits", {"transform": tr((x, 0, z)), "loop": vec2(r.rng.uniform(2.5, 5.5), r.rng.uniform(1.5, 3.5)),
                                                   "speed": num(r.rng.uniform(0.25, 0.5)), "height": num(r.rng.uniform(1.2, 2.4)),
                                                   "phase": num(r.rng.uniform(0, 6.28))}, instance=s.scene("res://" + PROPS + "spirit.tscn"))
r.awakening()
r.save()


# Giant graveyard: two giant graves with something to say, and the giants' leftovers.
r = SpecialRoom("giant_graveyard.tscn", "GiantGraveyardRoom", "giant", (50, 52), seed=34)
s = r.s
for name, x, line in [("GiantGraveWest", -10.5, "Thankfully they aren't here."), ("GiantGraveEast", 10.5, "What could be so big?")]:
    s.node(name, None, "Props", {"transform": tr((x, 0, -14)), "lines": 'PackedStringArray("%s")' % line},
           instance=s.scene("res://" + PROPS + "giant_grave.tscn"))
    for dz in range(-1, 10, 2):
        r.take(x, -14 + dz, 2.4)
for i, (x, z, yaw) in enumerate([(-15, 6, 0.6), (14, 10, 2.1)]):
    r.take(x, z, 1.6)
    s.node("GiantBones%d" % (i + 1), None, "Props", {"transform": tr((x, 0, z), mat_mul(rot_y(yaw), scale(3.2, 3.2, 3.2)))},
           instance=s.scene("res://" + PROPS + "bones.tscn"))
r.prop("obelisk", -6, 14, 0.3, 1.2, force=True)
r.prop("angel_statue", 7, 16, -0.3, 1.6, force=True)
for i in range(3):
    r.prop("tomb", r.rng.uniform(5, 20) * r.rng.choice([-1, 1]), r.rng.uniform(-4, 20), r.rng.choice([0, math.pi / 2]), 1.9)
r.trees(5)
r.spawns(6, (4.0, 20.0), (-20.0, 18.0))
r.grave_rows(4.5, 22.5, 20.5, -21.0, skip=0.3)
r.scatter(["bones", "dead_bush", "broken_fence", "coffin"], 12, 0.8)
r.loot(4)
r.awakening()
r.save()


# --- Round 29, stage C: the urn crypt and the mass grave ---

RAMP = "res://scripts/maps/blockout_ramp.gd"


def ramp(s, name, parent, low_edge, yaw, angle, height, width, material):
    """A solid wedge: its low edge's middle at [low_edge], rising away along local -Z turned by [yaw]."""
    s.node(name, "StaticBody3D", parent, {"transform": turned(low_edge, yaw), "script": s.script(RAMP), "angle": num(angle),
                                          "height": num(height), "width": num(width), "material": s.material(material)})


def urn():
    """An urn to search with E, once: always an item (the pots' table, the graveyard's finds first)."""
    s = Scene("Urn", "StaticBody3D")
    s.root({"script": s.script("res://scripts/maps/dug_grave.gd"), "loot": s.resource("res://resources/loot/pot_loot.tres"),
            "rares": s.resource(FINDS), "item_chance": "1.0", "out_distance": "0.9"})
    s.node("Shape", "CollisionShape3D", ".", {"transform": tr((0, 0.37, 0)), "shape": s.sub("CylinderShape3D", {"radius": "0.28", "height": "0.74"})})
    s.mesh("Base", ".", tr((0, 0.04, 0)), s.sub("CylinderMesh", {"material": s.material("brass"), "top_radius": "0.14", "bottom_radius": "0.16",
                                                               "height": "0.08", "radial_segments": "8", "rings": "1"}))
    s.mesh("Belly", ".", tr((0, 0.32, 0)), s.sub("SphereMesh", {"material": s.material("brass"), "radius": "0.26", "height": "0.5",
                                                               "radial_segments": "8", "rings": "4"}))
    s.mesh("Neck", ".", tr((0, 0.62, 0)), s.sub("CylinderMesh", {"material": s.material("brass"), "top_radius": "0.13", "bottom_radius": "0.16",
                                                               "height": "0.16", "radial_segments": "8", "rings": "1"}))
    s.mesh("Lid", ".", tr((0, 0.74, 0)), s.sub("CylinderMesh", {"material": s.material("stone_dark"), "top_radius": "0.05", "bottom_radius": "0.15",
                                                              "height": "0.09", "radial_segments": "8", "rings": "1"}))
    s.save(PROPS + "urn.tscn")


def lane_ghost():
    """The urn crypt's ghost: the spirit's shape, dark eyes while it drifts, burning ones while it chases."""
    s = Scene("LaneGhost", "Node3D")
    s.root({"script": s.script("res://scripts/enemies/lane_ghost.gd"), "body": 'NodePath("Body")', "calm_eyes": 'NodePath("Body/CalmEyes")',
            "angry_eyes": 'NodePath("Body/AngryEyes")'}, paths=["body", "calm_eyes", "angry_eyes"])
    s.node("Body", "Node3D", ".", {"transform": tr((0, 1.0, 0))})
    head = s.sub("SphereMesh", {"material": s.material("ghost"), "radius": "0.38", "height": "0.76", "radial_segments": "8", "rings": "4"})
    tail = s.sub("CylinderMesh", {"material": s.material("ghost"), "top_radius": "0.36", "bottom_radius": "0.03", "height": "1.1", "radial_segments": "8", "rings": "1"})
    s.mesh("Head", "Body", tr(), head, shadow=False)
    s.mesh("Tail", "Body", tr((0, -0.5, -0.36), rot_x(-0.6)), tail, shadow=False)
    s.node("CalmEyes", "Node3D", "Body")
    calm = s.box_mesh((0.1, 0.14, 0.04), "pupil")
    s.mesh("Left", "Body/CalmEyes", tr((-0.13, 0.05, 0.35)), calm, shadow=False)
    s.mesh("Right", "Body/CalmEyes", tr((0.13, 0.05, 0.35)), calm, shadow=False)
    s.node("AngryEyes", "Node3D", "Body", {"visible": "false"})
    angry = s.box_mesh((0.13, 0.07, 0.05), "ember")
    s.mesh("Left", "Body/AngryEyes", turned((-0.13, 0.07, 0.36), 0, 0, -0.35), angry, shadow=False)
    s.mesh("Right", "Body/AngryEyes", turned((0.13, 0.07, 0.36), 0, 0, 0.35), angry, shadow=False)
    s.node("Light", "OmniLight3D", "Body", {"light_color": color(0.6, 1, 0.9), "light_energy": "0.5", "omni_range": "3.0", "shadow_enabled": "false"})
    s.save("scenes/enemies/lane_ghost.tscn")


urn()
lane_ghost()


# Urn crypt: rows of urn shelves (2.8 m: a jump and a vault on top), a ghost in many lanes, urns to
# search at the shelves' feet. Cross aisles at both ends and in the middle, where its doors lead.
r = SpecialRoom("urn_crypt.tscn", "UrnCryptRoom", "urns", (48, 48), seed=35)
s = r.s
s.patch("Floor", ".", (0, 0.02, 0), (47, 47), "stone_floor")
SHELF_X = [-17.1, -13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5, 13.3, 17.1]
HALVES = {"North": (-13.0, -2.0), "South": (2.0, 13.0)}
s.node("Shelves", "Node3D", ".")
niche = s.box_mesh((0.06, 0.55, 0.7), "pupil")
for i, x in enumerate(SHELF_X):
    for half, (z0, z1) in HALVES.items():
        name = "Shelf%d%s" % (i + 1, half)
        s.box(name, "Shelves", (x, 0, (z0 + z1) / 2), (1.2, 2.8, z1 - z0), "stone_wall")
        for side, face in ((-1, "West"), (1, "East")):
            for k, (dz, y) in enumerate([(-3.5, 0.75), (0.0, 1.75), (3.5, 0.75)]):
                s.mesh("%s%sNiche%d" % (name, face, k + 1), "Shelves", tr((x + side * 0.62, y, (z0 + z1) / 2 + dz)), niche)
        for dz in range(int(z0), int(z1) + 1):
            r.take(x, dz, 0.9)
s.node("Ghosts", "Node3D", ".")
# Each lane runs from its south end northwards (-Z).
for i, (x, half, start) in enumerate([(0.0, "South", 2.0), (0.0, "North", 6.0), (-7.6, "South", 8.0), (7.6, "North", 3.0),
                                      (-3.8, "North", 9.0), (11.4, "South", 5.0), (-15.2, "North", 1.0), (15.2, "South", 7.0)]):
    z0, z1 = HALVES[half]
    s.node("Ghost%d" % (i + 1), None, "Ghosts", {"transform": tr((x, 0, z1)), "length": num(z1 - z0), "start": num(start)},
           instance=s.scene("res://scenes/enemies/lane_ghost.tscn"))
# Urns at the shelves' feet, facing into the lane.
for shelf_x, side, z in [(-1.9, 1, 9.0), (1.9, -1, -5.0), (-5.7, 1, 5.0), (5.7, -1, -9.0), (-9.5, -1, 11.0), (9.5, 1, -4.0),
                         (-13.3, 1, 7.0), (13.3, -1, -12.0), (-17.1, 1, -8.0), (17.1, -1, 3.5), (-5.7, -1, -3.5), (5.7, 1, 10.0)]:
    r.thing("res://" + PROPS + "urn.tscn", "Urn", shelf_x + side * 0.95, z, side * math.pi / 2, 0.5, force=True)
for x, z in [(-10, 18), (10, 18), (-10, -18), (10, -18)]:
    r.prop("lantern_post", x, z, 0.0, 0.4, force=True)
for i, (x, z) in enumerate([(-9.5, 0.0), (9.5, 0.0), (-8.0, 18.0), (8.0, -18.0), (17.0, 18.0), (-17.0, -18.0)]):
    r.take(x, z, 1.6)
    r.spawn_at("Enemies", "Spawn%d" % (i + 1), x, z)
r.scatter(["bones", "bones", "coffin"], 10, 0.8)
r.awakening()
r.save()


# Mass grave: a pit dug into the room's floor, 22 x 22 m and 4.5 m deep (a jump and a vault reach 3.7 m):
# the layout leaves the ground out there (DungeonRoom.pits). Two ramps lead out along its west and east
# walls; bones, open and sealed coffins at the bottom; a bull on the rim.
PIT, DEEP, LINING = 11.0, 4.5, 0.3
r = SpecialRoom("mass_grave.tscn", "MassGraveRoom", "pit", (48, 48), seed=36)
s = r.s
r.root_props["pits"] = "Array[Rect2]([Rect2(%s, %s, %s, %s)])" % tuple(num(v) for v in (-PIT, -PIT, PIT * 2, PIT * 2))
SLOPE = math.degrees(math.atan2(DEEP, 10.0))
s.node("Pit", "Node3D", ".")
s.box("Floor", "Pit", (0, -DEEP - 1.0, 0), (PIT * 2, 1.0, PIT * 2), "dirt")
edge = PIT - LINING / 2
for name, at, size in [("WallWest", (-edge, 0), (LINING, PIT * 2)), ("WallEast", (edge, 0), (LINING, PIT * 2)),
                       ("WallNorth", (0, -edge), (PIT * 2 - LINING * 2, LINING)), ("WallSouth", (0, edge), (PIT * 2 - LINING * 2, LINING))]:
    s.box(name, "Pit", (at[0], -DEEP, at[1]), (size[0], DEEP, size[1]), "dirt")
inner = PIT - LINING
# Their inner edge just inside a whole metre, where the paths' cells meet: a cell half on a ramp confuses enemies.
ramp(s, "RampWest", "Pit", (-inner + 1.3, -DEEP, -inner + 10.0), 0.0, SLOPE, DEEP, 2.6, "dirt")
ramp(s, "RampEast", "Pit", (inner - 1.3, -DEEP, inner - 10.0), math.pi, SLOPE, DEEP, 2.6, "dirt")
for dx in range(-11, 12, 2):
    for dz in range(-11, 12, 2):
        r.take(dx, dz, 1.4)
for kind, x, z, yaw in [("bones", -3, -6, 0.4), ("bones", 2, -2, 1.9), ("bones", -1, 4, 3.0), ("bones", 4.5, 6.5, 0.8), ("bones", -4.5, 7, 2.2),
                        ("coffin", 3.5, -6.5, 0.3), ("coffin", -3.5, 2.5, 1.7), ("coffin", 1.0, 7.5, 2.6), ("bones", 0.5, -8.5, 1.1)]:
    r.prop(kind, x, z, yaw, 0.6, force=True, y=-DEEP)
for x, z, yaw in [(-4.5, -2.0, 0.3), (4.0, -4.0, 1.2), (-2.5, 5.5, 2.0), (2.5, 1.0, 0.7)]:
    r.prop("sealed_coffin", x, z, yaw, 0.6, force=True, y=-DEEP)
for x, z in [(-20, -20), (20, -20), (-20, 20), (20, 20)]:
    r.prop("dead_tree", x, z, r.rng.uniform(0, 6.28), 1.2, force=True)
for x, z in [(-12.5, -12.5), (12.5, -12.5), (-12.5, 12.5), (12.5, 12.5)]:
    r.prop("lantern_post", x, z, 0.0, 0.4, force=True)
for x, z in [(-14, -19), (14, 19), (-19, 14), (19, -14), (-6, -19), (6, 19)]:
    r.tilted("tombstone", x, z, r.rng.uniform(-0.12, 0.12), r.rng.uniform(-0.12, 0.08))
for i, (x, z, y) in enumerate([(-16, -15, 0.0), (16, 15, 0.0), (-15, 16, 0.0), (15, -16, 0.0), (-2.5, -3.0, -DEEP), (3.0, 3.5, -DEEP), (0.0, -1.0, -DEEP)]):
    r.spawn_at("Enemies", "Spawn%d" % (i + 1), x, z, y=y)
r.spawn_at("Enemies", "Bull", 12, -18, ["res://scenes/enemies/skeleton_bull.tscn"])
r.awakening()
r.save()


# --- Round 29, stage D: the sunken bog, gallows hill and the mausoleum maze ---

write("resources/materials/bog.tres", """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/toon.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/base_color = Color(0.2, 0.19, 0.07, 1)
shader_parameter/rim_strength = 0.0
shader_parameter/glow = 0.12
shader_parameter/pattern = 1
""")


# Sunken bog: poisonous bog water over the floor (a zone 0.2 m deep), dry causeways in from the doors,
# stones and grave islands 0.3 m high to hop across, a sunken crypt roof in the middle, archers posted.
r = SpecialRoom("bog.tscn", "BogRoom", "bog", (48, 48), seed=37)
s = r.s
s.patch("Bog", ".", (0, 0.02, 0), (46, 46), "bog")
s.node("Poison", "Area3D", ".", {"collision_layer": "4", "collision_mask": "2", "script": s.script("res://scripts/components/stat_zone.gd"),
                                 "status": s.resource("res://resources/statuses/poisoned.tres")})
s.node("Shape", "CollisionShape3D", "Poison", {"transform": tr((0, 0.1, 0)), "shape": s.sub("BoxShape3D", {"size": vec3(46, 0.2, 46)})})
DRY = 0.3
s.node("Dry", "Node3D", ".")
for name, (x, z, w, d) in {"CausewayNorth": (0, -19, 4.4, 10), "CausewaySouth": (0, 19, 4.4, 10),
                           "CausewayWest": (-19, 0, 10, 4.4), "CausewayEast": (19, 0, 10, 4.4)}.items():
    s.box(name, "Dry", (x, 0, z), (w, DRY, d), "stone_floor", lies_on=2)
s.box("CryptRoof", "Dry", (0, 0, 0), (10, DRY + 0.5, 10), "slate", lies_on=2)
stones = []
for axis in ((0, -1), (0, 1), (-1, 0), (1, 0)):
    for dist in (11.5, 8.0):
        stones.append((axis[0] * dist, axis[1] * dist))
for sx in (-1, 1):
    for sz in (-1, 1):
        stones.append((sx * 11.5, sz * 4.0))
        stones.append((sx * 11.5, sz * 7.5))
        stones.append((sx * 4.0, sz * 11.5))
        stones.append((sx * 7.5, sz * 11.5))
for i, (x, z) in enumerate(stones):
    s.box("Stone%d" % (i + 1), "Dry", (x, 0, z), (2.0, DRY, 2.0), "stone_dark", lies_on=2)
# Grave islands at the corners, reached from the side stones.
islands = [(-14.0, -14.0), (14.0, -14.0), (-14.0, 14.0), (14.0, 14.0)]
for i, (x, z) in enumerate(islands):
    s.box("Island%d" % (i + 1), "Dry", (x, 0, z), (4.0, DRY, 4.0), "dirt", lies_on=2)
    r.take(x, z, 2.2)
for x, z in stones:
    r.take(x, z, 1.4)
r.take(0, 0, 5.0)
for i, (x, z) in enumerate(islands):
    r.tilted("tombstone", x - 0.8, z - 1.0, r.rng.uniform(-0.12, 0.12), r.rng.uniform(-0.12, 0.08), y=DRY)
    r.prop("dead_tree" if i % 2 == 0 else "lantern_post", x + 1.0, z + 1.0, r.rng.uniform(0, 6.28), 0.4, force=True, y=DRY)
r.prop("obelisk", -2.5, -2.5, 0.3, 1.2, force=True, y=DRY + 0.5)
for x, z in islands:
    r.prop("sealed_coffin", x - 1.0, z + 0.9, 0.0, 0.5, force=True, y=DRY)
r.prop("coffin", 2.5, 2.0, 0.7, 1.2, force=True, y=DRY + 0.5)
# Bubbles rising from the bog.
bubble = s.sub("BoxMesh", {"material": s.material("skull"), "size": vec3(0.08, 0.08, 0.08)})
s.node("Bubbles", "CPUParticles3D", ".", {"transform": tr((0, 0.05, 0)), "amount": "60", "lifetime": "2.5", "mesh": bubble,
                                          "emission_shape": "3", "emission_box_extents": vec3(21, 0.05, 21),
                                          "direction": vec3(0, 1, 0), "spread": "8.0", "gravity": vec3(0, 0, 0),
                                          "initial_velocity_min": "0.1", "initial_velocity_max": "0.3", "scale_amount_min": "0.5", "scale_amount_max": "1.3"})
ARCHER = "res://scenes/enemies/skeleton_archer.tscn"
r.spawn_at("Enemies", "ArcherMiddle", 0.0, 1.5, [ARCHER], posted=True, y=DRY + 0.5)
r.spawn_at("Enemies", "ArcherWest", -14.0, -14.0, [ARCHER], posted=True, y=DRY)
r.spawn_at("Enemies", "ArcherEast", 14.0, 14.0, [ARCHER], posted=True, y=DRY)
# Skeletons rise from the muck; they do not mind the poison.
for i, (x, z) in enumerate([(-6.0, 15.0), (6.0, -15.0), (15.0, -6.0), (-15.0, 6.0)]):
    # No bull: it rams the platforms and gets stuck.
    r.spawn_at("Enemies", "Spawn%d" % (i + 1), x, z, ["res://scenes/enemies/%s.tscn" % kind for kind in ("skeleton", "skeleton_archer", "skeleton_caster", "skeleton_brute")])
r.awakening()
r.save()


# Gallows hill: a stepped hill of three terraces (2, 4 and 6 m) with a ramp up each (the upper two along the walls), the gallows and a
# chest of the boss's loot on top, casters and archers posted on the terraces.
r = SpecialRoom("gallows_hill.tscn", "GallowsHillRoom", "gallows", (48, 48), seed=38)
s = r.s
s.node("Hill", "Node3D", ".")
for name, (half, height) in {"Terrace1": (14.0, 2.0), "Terrace2": (9.0, 4.0), "Terrace3": (4.5, 6.0)}.items():
    s.box(name, "Hill", (0, 0, 0), (half * 2, height, half * 2), "grave_grass")
ramp(s, "RampUp1", "Hill", (0, 0, 20), 0.0, math.degrees(math.atan2(2.0, 6.0)), 2.0, 3.0, "dirt")
# The upper ramps lie along the inner walls, a path winding up: walk on at the foot, step off at the top.
ramp(s, "RampUp2", "Hill", (10.5, 2.0, 3.0), 0.0, math.degrees(math.atan2(2.0, 6.0)), 2.0, 3.0, "dirt")
ramp(s, "RampUp3", "Hill", (3.0, 4.0, -6.0), math.pi / 2, math.degrees(math.atan2(2.0, 6.0)), 2.0, 3.0, "dirt")
for dx in range(-14, 15, 2):
    for dz in range(-14, 22, 2):
        r.take(dx, dz, 1.2)
# The gallows on top.
s.node("Gallows", "Node3D", ".", {"transform": tr((-1.5, 6.0, 1.0))})
s.box("PostLeft", "Gallows", (-1.2, 0, 0), (0.3, 3.6, 0.3), "wood")
s.box("PostRight", "Gallows", (1.2, 0, 0), (0.3, 3.6, 0.3), "wood")
s.box("Beam", "Gallows", (0, 3.6, 0), (3.0, 0.3, 0.3), "wood")
s.mesh("Rope", "Gallows", tr((0.2, 3.0, 0)), s.box_mesh((0.06, 1.2, 0.06), "sack"))
s.mesh("Noose", "Gallows", tr((0.2, 2.3, 0)), s.sub("TorusMesh", {"material": s.material("sack"), "inner_radius": "0.12", "outer_radius": "0.18", "rings": "8", "ring_segments": "4"}))
r.prop("dead_tree", 2.5, -2.0, 0.4, 1.0, force=True, y=6.0)
s.node("TopChest", None, ".", {"transform": tr((1.5, 6.0, 2.5), rot_y(math.pi))}, instance=s.scene(CHEST))
s.node("Gear", "Node", "TopChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/dummy_loot.tres"),
                                    "rolls": "2", "highest_tier": "2", "lowest_tier": "1"})
s.node("Oozes", "Node", "TopChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/ooze_drops.tres")})
s.node("Rares", "Node", "TopChest", {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/necromancer_rares.tres"),
                                     "highest_tier": "2"})
for i, (x, y, z, pool) in enumerate([(-6.5, 4.0, 6.5, CASTER), (-6.75, 4.0, -6.75, CASTER), (-11.5, 2.0, -11.5, ARCHER), (11.5, 2.0, -11.5, ARCHER),
                                     (-11.5, 2.0, 11.0, ARCHER)]):
    r.spawn_at("Enemies", "Posted%d" % (i + 1), x, z, [pool], posted=True, y=y)
for i, (x, z) in enumerate([(-18.0, -18.0), (18.0, -18.0), (-18.0, 18.0), (18.0, 18.0)]):
    r.take(x, z, 1.6)
    r.spawn_at("Enemies", "Spawn%d" % (i + 1), x, z)
for x, z in [(-17.5, -17.5), (17.5, 17.5)]:
    r.prop("lantern_post", x + 2.0, z, 0.0, 0.4, force=True)
r.grave_rows(16.0, 21.0, 20.5, -21.0, row_gap=4.0, skip=0.4)
r.scatter(["bones", "dead_bush", "broken_fence"], 10, 0.8)
r.loot(2)
r.awakening()
r.save()


# Mausoleum maze: a fixed maze of mausoleum blocks on a grid of 5.33 m from fence to fence, 3.2 m high under a flat roof
# (a jump and a vault get you on top and along the roofs). Every door leads in; the long lane south from
# the middle is the bull's.
MAZE = [
    "...#.#...",
    ".#.#.#.#.",
    ".#.....#.",
    "##.###.##",
    "...#.#...",
    "##.#.#.##",
    ".#.....#.",
    ".#.#.#.#.",
    "...#.#...",
]
CELL = 48.0 / 9.0  # the maze fills the room: no way round it along the fence
r = SpecialRoom("mausoleum_maze.tscn", "MausoleumMazeRoom", "maze", (48, 48), seed=39)
s = r.s
s.node("Maze", "Node3D", ".")
panel = s.box_mesh((1.1, 2.0, 0.06), "pupil")
count = 0
for row, line in enumerate(MAZE):
    for col, cell in enumerate(line):
        x, z = (col - 4) * CELL, (row - 4) * CELL
        if cell != "#":
            continue
        count += 1
        name = "Mausoleum%d" % count
        s.box(name, "Maze", (x, 0, z), (CELL, 3.2, CELL), "stone_wall")
        s.box(name + "Roof", "Maze", (x, 3.2, z), (CELL, 0.2, CELL), "slate")
        r.take(x, z, CELL * 0.75)
        # A sealed door on one open side of every other block.
        if count % 2 == 0:
            for dr, dc, yaw in [(1, 0, 0.0), (-1, 0, math.pi), (0, 1, math.pi / 2), (0, -1, -math.pi / 2)]:
                r2, c2 = row + dr, col + dc
                if 0 <= r2 < 9 and 0 <= c2 < 9 and MAZE[r2][c2] == ".":
                    s.mesh(name + "Door", "Maze", tr((x + dc * (CELL / 2 + 0.03), 1.0, z + dr * (CELL / 2 + 0.03)), rot_y(yaw)), panel)
                    break
for i, (row, col) in enumerate([(0, 0), (0, 8), (8, 0), (8, 8), (2, 4), (6, 2), (2, 6)]):
    r.spawn_at("Enemies", "Spawn%d" % (i + 1), (col - 4) * CELL, (row - 4) * CELL)
r.spawn_at("Enemies", "Bull", 0.0, 1 * CELL, ["res://scenes/enemies/skeleton_bull.tscn"])
for row, col in [(2, 2), (6, 6), (0, 2), (8, 6)]:
    r.prop("lantern_post", (col - 4) * CELL + 1.8, (row - 4) * CELL + 1.8, 0.0, 0.4, force=True)
for kind, row, col in [("bones", 2, 3), ("coffin", 6, 5), ("bones", 0, 7), ("bones", 8, 1), ("coffin", 4, 2)]:
    r.prop(kind, (col - 4) * CELL + 0.6, (row - 4) * CELL - 0.4, r.rng.uniform(0, 6.28), 0.6, force=True)
for row, col, (dr, dc) in [(2, 0, (-1, 0)), (2, 8, (-1, 0)), (6, 0, (1, 0)), (6, 8, (1, 0))]:
    x, z = (col - 4) * CELL - dc * 0.6, (row - 4) * CELL - dr * 0.6
    r.prop("sealed_coffin", x, z, math.atan2(dc, dr), 0.6, force=True)
r.awakening()
r.save()


# --- The map's list of rooms ---

m = io.open("scenes/maps/graveyard.tscn", encoding="utf-8").read()
if "room_church" not in m:
    m = m.replace('[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ritual.tscn" id="room_ritual"]',
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ritual.tscn" id="room_ritual"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/graverobber.tscn" id="room_graverobber"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/haunted_church.tscn" id="room_church"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ghastly.tscn" id="room_ghastly"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/giant_graveyard.tscn" id="room_giant"]', 1)
    old = 'rooms = Array[PackedScene]([ExtResource("room_graveyard"), ExtResource("room_long"), ExtResource("room_xl")])'
    assert m.count(old) == 1
    m = m.replace(old, 'rooms = Array[PackedScene]([ExtResource("room_graveyard"), ExtResource("room_long"), ExtResource("room_xl"), '
                       'ExtResource("room_graverobber"), ExtResource("room_church"), ExtResource("room_ghastly"), ExtResource("room_giant")])')
    write("scenes/maps/graveyard.tscn", m)
if "room_urns" not in m:
    m = m.replace('[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ritual.tscn" id="room_ritual"]',
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/ritual.tscn" id="room_ritual"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/urn_crypt.tscn" id="room_urns"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/mass_grave.tscn" id="room_pit"]', 1)
    old = 'ExtResource("room_ghastly"), ExtResource("room_giant")])'
    assert m.count(old) == 1
    m = m.replace(old, 'ExtResource("room_ghastly"), ExtResource("room_giant"), ExtResource("room_urns"), ExtResource("room_pit")])')
    write("scenes/maps/graveyard.tscn", m)
if "room_bog" not in m:
    m = m.replace('[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/mass_grave.tscn" id="room_pit"]',
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/mass_grave.tscn" id="room_pit"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/bog.tscn" id="room_bog"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/gallows_hill.tscn" id="room_gallows"]\n'
                  '[ext_resource type="PackedScene" path="res://scenes/maps/graveyard/rooms/mausoleum_maze.tscn" id="room_maze"]', 1)
    old = 'ExtResource("room_urns"), ExtResource("room_pit")])'
    assert m.count(old) == 1
    m = m.replace(old, 'ExtResource("room_urns"), ExtResource("room_pit"), ExtResource("room_bog"), ExtResource("room_gallows"), ExtResource("room_maze")])')
    write("scenes/maps/graveyard.tscn", m)
print("ok")
