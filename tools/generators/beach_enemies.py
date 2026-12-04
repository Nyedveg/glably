"""The Undying Beach's enemies (round 32; the beach itself does not exist yet): the pirate, the musketeer, the
bombardier, the cannoneer, the parrot and the thief, with the cutlass, the cannonball and their sounds.
Run from anywhere: python -I tools/generators/beach_enemies.py

The skeletons are skeleton_model.tscn with parts added to its joints. Hands look along -Z (melee models with
the tip along -Z strike with -Y); an arm hangs down at rest, so a gun is turned to point along the arm."""
import io
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import ROOT, Scene, tr, turned, vec3, color, num, rot_x, rot_y, rot_z, mat_mul, scale
os.chdir(ROOT)

TORSO = "Pivot/Model/Hips/Torso"
HEAD = TORSO + "/Head"
HAND = TORSO + "/ShoulderRight/ElbowRight/HandRight"


def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


def sound(name, **props):
    lines = ['[gd_resource type="Resource" script_class="ChipSound" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/audio/chip_sound.gd" id="1"]', "", "[resource]", 'script = ExtResource("1")']
    lines += ["%s = %s" % (k, v if isinstance(v, str) else num(v)) for k, v in props.items()]
    write("resources/sounds/%s.tres" % name, "\n".join(lines) + "\n")


sound("fuse_hiss", wave=4, frequency=3000.0, frequency_end=5200.0, attack=0.04, sustain=0.8, decay=0.12, low_pass=6000.0, low_pass_end=8000.0, volume_db=-9.0)
sound("cannon", wave=4, frequency=1500.0, frequency_end=40.0, sustain=0.08, decay=0.9, punch=2.5, low_pass=1900.0, low_pass_end=80.0, resonance=0.25, volume_db=6.0)
sound("squawk", frequency=980.0, frequency_end=620.0, duty=0.3, vibrato_depth=4.0, vibrato_speed=38.0, sustain=0.08, decay=0.14, low_pass=3600.0, low_pass_end=3000.0, volume_db=-11.0, pitch_spread=0.12)
sound("thief_laugh", frequency=430.0, frequency_end=430.0, duty=0.25, notes="PackedFloat32Array(0, 3, 0, 3, -2, 1, -2)", note_time=0.07, sustain=0.45, decay=0.1, low_pass=3200.0, low_pass_end=2600.0, volume_db=-7.0)


# --- Models ---

s = Scene("Cutlass", "Node3D")
s.root()
blade = s.sub("BoxMesh", {"material": s.material("iron"), "size": vec3(0.018, 0.075, 0.34)})
for name, at, pitch in [("BladeLow", (0, -0.012, -0.26), 0.0), ("BladeHigh", (0, 0.02, -0.56), 0.2)]:
    s.mesh(name, ".", tr(at, rot_x(pitch)), blade, shadow=False)
s.mesh("Tip", ".", tr((0, 0.07, -0.76), rot_x(0.5)), s.sub("BoxMesh", {"material": s.material("iron"), "size": vec3(0.016, 0.045, 0.14)}), shadow=False)
s.mesh("Guard", ".", tr((0, -0.05, -0.03), rot_y(math.pi / 2)), s.sub("TorusMesh", {"material": s.material("brass"), "inner_radius": "0.05", "outer_radius": "0.07", "rings": "8", "ring_segments": "4"}), shadow=False)
s.mesh("Handle", ".", tr((0, 0, 0.0), rot_x(math.pi / 2)), s.sub("CylinderMesh", {"material": s.material("leather"), "top_radius": "0.025", "bottom_radius": "0.025", "height": "0.16", "radial_segments": "6", "rings": "1"}), shadow=False)
s.save("scenes/items/cutlass.tscn")

s = Scene("Cannonball", "Node3D")
s.root()
s.mesh("Ball", ".", tr(), s.sub("SphereMesh", {"material": s.material("iron"), "radius": "0.17", "height": "0.34", "radial_segments": "10", "rings": "5"}))
s.save("scenes/items/cannonball.tscn")
write("resources/projectiles/cannonball.tres", """[gd_resource type="Resource" script_class="ProjectileData" format=3]

[ext_resource type="Script" path="res://scripts/combat/projectile_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://scenes/items/cannonball.tscn" id="model"]

[resource]
script = ExtResource("1")
damage = 45.0
speed = 24.0
gravity = 16.0
radius = 0.17
lifetime = 4.0
model = ExtResource("model")
trail_color = Color(0.5, 0.5, 0.55, 0.6)
falloff_share = 1.0
explosion_radius = 2.6
edge_damage = 0.4
knockback = 15.0
""")


# --- Enemies ---

def enemy(file, root, script, props, health, xp, size=1.0, style=0, weapon=None, weapon_at=None, model="res://scenes/enemies/skeleton_model.tscn", radius=0.35, height=1.6,
          lift=0.0, animator="res://scripts/visuals/skeleton_animator.gd", flames=(0.32, 0.55, 0.28), paths=None, rolls=1):
    """The nodes every skeleton has; parts are added to the scene returned, before finish()."""
    s = Scene(root, "CharacterBody3D")
    s.root(dict({"collision_layer": "8", "collision_mask": "33", "script": s.script("res://scripts/enemies/%s.gd" % script)}, **props), paths=paths)
    s.node("Stats", "Node", ".", {"script": s.script("res://scripts/components/stats.gd"), "team": '&"enemies"', "max_health": num(float(health)), "health_regen": "0.0", "gloop_regen": "0.0"})
    s.node("Statuses", "Node", ".", {"script": s.script("res://scripts/status/statuses.gd"), "stats": 'NodePath("../Stats")'}, paths=["stats"])
    s.node("DamageNumbers", "Node", ".", {"script": s.script("res://scripts/components/damage_numbers.gd"), "height": num(1.9 * size + lift)})
    s.node("HitSounds", "Node", ".", {"script": s.script("res://scripts/audio/hit_sounds.gd")})
    s.node("XpReward", "Node", ".", {"script": s.script("res://scripts/attributes/xp_reward.gd"), "amount": num(float(xp))})
    if rolls:
        loot = {"script": s.script("res://scripts/loot/loot_dropper.gd"), "table": s.resource("res://resources/loot/dummy_loot.tres"), "highest_tier": "1"}
        if rolls > 1:
            loot["rolls"] = str(rolls)
        s.node("LootDropper", "Node", ".", loot)
    shape = s.sub("CapsuleShape3D", {"radius": num(radius), "height": num(height)})
    s.node("CollisionShape3D", "CollisionShape3D", ".", {"transform": tr((0, height / 2 + lift, 0)), "shape": shape})
    s.node("Pivot", "Node3D", ".", {"transform": tr((0, lift, 0), scale(size, size, size))})
    if model:
        s.node("Model", None, "Pivot", instance=s.scene(model))
    if weapon:
        s.node("Weapon", None, HAND, {"transform": weapon_at or tr((0, 0, 0), rot_x(math.radians(40)))}, instance=s.scene(weapon))
    s.node("Flames", "CPUParticles3D", ".", {"transform": tr((0, 1.2 * size if model else lift + 0.4, 0)), "script": s.script("res://scripts/visuals/soul_flames.gd"), "area": vec3(*[v * size for v in flames])})
    s.node("StatusEffects", "Node3D", ".", {"script": s.script("res://scripts/visuals/status_effects.gd"), "head_height": num(1.6 * size + lift)})
    anim = {"script": s.script(animator), "model": 'NodePath("../Pivot/Model")'}
    if style:
        anim["style"] = str(style)
    s.node("Animator", "Node", ".", anim, paths=["model"])
    s.file = "scenes/enemies/%s.tscn" % file
    return s


def ball(s, radius, material, height=None, segments=8):
    return s.sub("SphereMesh", {"material": s.material(material), "radius": num(radius), "height": num(height or radius * 2), "radial_segments": str(segments), "rings": str(max(segments // 2, 3))})


def tube(s, top, bottom, height, material, segments=8):
    return s.sub("CylinderMesh", {"material": s.material(material), "top_radius": num(top), "bottom_radius": num(bottom), "height": num(height), "radial_segments": str(segments), "rings": "1"})


def bandana(s, material="balloon_red"):
    s.mesh("Bandana", HEAD, tr((0, 0.24, 0.0)), ball(s, 0.165, material, 0.19))
    s.mesh("Knot", HEAD, tr((0.02, 0.22, 0.17), rot_z(0.5)), s.box_mesh((0.05, 0.12, 0.03), material))
    s.mesh("Patch", HEAD, tr((-0.06, 0.19, -0.155)), s.box_mesh((0.07, 0.055, 0.02), "pupil"))


def tricorn(s, size=0.46):
    s.node("Hat", None, HEAD, {"transform": tr((0, 0.235, 0), mat_mul(rot_y(math.pi), scale(size, size, size)))}, instance=s.scene("res://scenes/items/tricorn.tscn"))


# The pirate: the sword skeleton with a cutlass that may bleed.
s = enemy("skeleton_pirate", "SkeletonPirate", "enemy", {"record_name": '"Skeleton Pirate"', "speed": "4.9", "damage": "18.0", "windup": "0.25", "recover_time": "15.0", "dash_speed": "15.0",
                                                        "status_chance": "0.3"}, 110, 55, weapon="res://scenes/items/cutlass.tscn")
s.nodes[0] = s.nodes[0] + "\nstatus = %s" % s.resource("res://resources/statuses/bleeding.tres")
bandana(s)
s.mesh("Sash", "Pivot/Model/Hips", tr((0, 0.02, 0)), s.sub("TorusMesh", {"material": s.material("balloon_red"), "inner_radius": "0.1", "outer_radius": "0.17", "rings": "10", "ring_segments": "4"}))
s.save(s.file)

# The musketeer: the gun hangs along the arm and comes up with it.
along_arm = tr((0, -0.06, 0.0), rot_x(-math.pi / 2))
s = enemy("skeleton_musketeer", "SkeletonMusketeer", "skeleton_musketeer", {"record_name": '"Skeleton Musketeer"', "speed": "3.8", "sight": "20.0", "damage": "26.0", "interval": "3.4", "windup": "1.0",
                                                                           "recover_time": "15.0", "near": "9.0", "far": "16.0", "draw_height": "1.2", "draw_forward": "0.9"}, 80, 60,
          style=3, weapon="res://scenes/items/musket.tscn", weapon_at=along_arm)
s.nodes[0] = s.nodes[0] + "\narrow = %s" % s.resource("res://resources/projectiles/musket_ball.tres")
tricorn(s)
s.save(s.file)

# The bombardier: small, a powder barrel round its ribs, which glows while the fuse burns.
s = enemy("skeleton_bombardier", "SkeletonBombardier", "skeleton_bombardier", {"record_name": '"Skeleton Bombardier"', "speed": "5.8", "sight": "14.0", "reach": "1.0", "recover_time": "15.0",
                                                                              "glow": 'NodePath("%s/Glow")' % TORSO}, 45, 45, size=0.74, radius=0.32, height=1.2, paths=["glow"])
s.mesh("Barrel", TORSO, tr((0, 0.3, -0.01)), tube(s, 0.22, 0.22, 0.46, "wood", 10))
s.mesh("Belly", TORSO, tr((0, 0.3, -0.01)), tube(s, 0.25, 0.25, 0.2, "wood", 10))
for i, y in enumerate((0.12, 0.2, 0.4, 0.48)):
    s.mesh("Hoop%d" % (i + 1), TORSO, tr((0, y, -0.01), scale(1, 1.6, 1)), s.sub("TorusMesh", {"material": s.material("iron"), "inner_radius": "0.2", "outer_radius": num(0.24 if i in (0, 3) else 0.262), "rings": "12", "ring_segments": "4"}))
s.mesh("Fuse", TORSO, tr((0.1, 0.56, 0.06), rot_z(-0.4)), s.box_mesh((0.025, 0.14, 0.025), "straw"))
s.node("Glow", "Node3D", TORSO, {"visible": "false"})
s.mesh("Light", TORSO + "/Glow", tr((0, 0.3, -0.01)), tube(s, 0.272, 0.272, 0.47, "ember", 10), shadow=False)
s.mesh("Spark", TORSO + "/Glow", tr((0.13, 0.64, 0.06)), ball(s, 0.05, "flame", segments=6), shadow=False)
s.mesh("Skullcap", HEAD, tr((0, 0.25, 0.0)), ball(s, 0.16, "leather", 0.17))
s.save(s.file)

# The cannoneer: larger, a cannon at its right hip.
s = enemy("skeleton_cannoneer", "SkeletonCannoneer", "skeleton_cannoneer", {"record_name": '"Skeleton Cannoneer"', "weight": "3", "speed": "2.6", "sight": "24.0", "damage": "45.0", "interval": "4.6", "windup": "1.0",
                                                                           "recover_time": "15.0", "poise": "0.0", "jump_height": "0.0", "knockback_taken": "0.6", "near": "8.0", "far": "20.0",
                                                                           "draw_height": "1.15", "draw_forward": "1.0", "lock_time": "0.35"}, 160, 85, size=1.18, radius=0.42, height=1.9, style=4, rolls=2)
s.nodes[0] = s.nodes[0] + "\narrow = %s\nshot_sound = %s" % (s.resource("res://resources/projectiles/cannonball.tres"), s.resource("res://resources/sounds/cannon.tres"))
s.node("Weapon", "Node3D", TORSO, {"transform": tr((0.3, 0.1, -0.2))})
s.mesh("Barrel", TORSO + "/Weapon", tr((0, 0, -0.15), rot_x(math.pi / 2)), tube(s, 0.17, 0.13, 0.95, "iron", 10))
s.mesh("Mouth", TORSO + "/Weapon", tr((0, 0, -0.62), rot_x(math.pi / 2)), s.sub("TorusMesh", {"material": s.material("iron"), "inner_radius": "0.09", "outer_radius": "0.17", "rings": "12", "ring_segments": "5"}))
s.mesh("Bore", TORSO + "/Weapon", tr((0, 0, -0.63), rot_x(math.pi / 2)), tube(s, 0.1, 0.1, 0.02, "pupil", 10))
s.mesh("Band", TORSO + "/Weapon", tr((0, 0, -0.1), rot_x(math.pi / 2)), s.sub("TorusMesh", {"material": s.material("brass"), "inner_radius": "0.12", "outer_radius": "0.175", "rings": "12", "ring_segments": "4"}))
s.mesh("Knob", TORSO + "/Weapon", tr((0, 0, 0.38)), ball(s, 0.07, "iron"))
s.mesh("Strap", TORSO, tr((0.02, 0.36, -0.02), rot_z(0.9)), s.box_mesh((0.06, 0.62, 0.26), "leather"))
tricorn(s, 0.5)
s.save(s.file)

# The thief: hooded and quick, with a sack on its back.
s = enemy("skeleton_thief", "SkeletonThief", "skeleton_thief", {"record_name": '"Skeleton Thief"', "weight": "3", "speed": "6.0", "sight": "16.0", "damage": "8.0", "windup": "0.2", "interval": "1.1", "recover_time": "15.0",
                                                               "dash_speed": "17.0", "dash_interval": "3.0"}, 90, 75, size=0.94, weapon="res://scenes/items/dagger.tscn")
s.mesh("Hood", HEAD, tr((0, 0.21, 0.03)), ball(s, 0.185, "necro_cloak", 0.36))
s.mesh("Face", HEAD, tr((0, 0.17, -0.1)), ball(s, 0.11, "bone", 0.2))
s.mesh("Cape", TORSO, tr((0, 0.24, 0.13), rot_x(0.12)), s.box_mesh((0.44, 0.62, 0.04), "necro_cloak"))
s.mesh("Sack", TORSO, tr((0.05, 0.32, 0.27)), ball(s, 0.2, "sack", 0.4))
s.mesh("Tie", TORSO, tr((0.05, 0.53, 0.24)), ball(s, 0.07, "leather", 0.1))
s.save(s.file)

# The parrot: no bones of the skeleton's; its origin flies at the height of feet, its body 0.65 m above.
s = enemy("undead_parrot", "UndeadParrot", "undead_parrot", {"record_name": '"Undead Parrot"', "weight": "3", "bunch": "5", "flies": "true", "speed": "6.2", "sight": "16.0", "reach": "1.7", "damage": "6.0", "interval": "1.5",
                                                            "windup": "0.2", "recover_time": "15.0", "jump_height": "0.0", "poise": "0.01", "rise_depth": "0.5"}, 18, 14, model=None, radius=0.28, height=0.6, lift=0.35,
          animator="res://scripts/visuals/parrot_animator.gd", flames=(0.2, 0.15, 0.3), rolls=0)
M = "Pivot/Model"
s.node("Model", "Node3D", "Pivot", {"transform": tr((0, 0.3, 0))})
s.mesh("Body", M, tr((0, 0, 0.02), mat_mul(rot_x(0.35), scale(0.8, 0.85, 1.35))), ball(s, 0.17, "leaf"))
s.mesh("Belly", M, tr((0, -0.05, -0.04), scale(0.8, 0.8, 1.2)), ball(s, 0.13, "balloon_red"))
s.node("Head", "Node3D", M, {"transform": tr((0, 0.16, -0.2))})
s.mesh("Skull", M + "/Head", tr(), ball(s, 0.105, "bone", 0.2))
s.mesh("Beak", M + "/Head", tr((0, -0.02, -0.12), rot_x(math.pi / 2 + 0.5)), tube(s, 0.0, 0.05, 0.13, "brass", 6))
for side, name in ((-1, "Left"), (1, "Right")):
    s.mesh("Eye" + name, M + "/Head", tr((side * 0.065, 0.025, -0.07)), ball(s, 0.025, "soul_fire", segments=6), shadow=False)
    s.node("Wing" + name, "Node3D", M, {"transform": tr((side * 0.11, 0.05, 0.0))})
    s.mesh("Feathers", M + "/Wing" + name, tr((side * 0.2, 0, 0.04), rot_y(side * -0.25)), s.box_mesh((0.4, 0.025, 0.2), "leaf"))
    s.mesh("Tips", M + "/Wing" + name, tr((side * 0.36, 0, 0.12), rot_y(side * -0.4)), s.box_mesh((0.2, 0.02, 0.14), "balloon_red"))
s.mesh("Tail", M, tr((0, -0.04, 0.32), rot_x(0.25)), s.box_mesh((0.1, 0.02, 0.32), "balloon_red"))
s.save(s.file)
print("ok")
