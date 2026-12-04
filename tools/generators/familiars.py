"""The Artist's familiars (round 32): the spider, the armadillo and the bear, with the Paintbrush and its Paint
move. Run from anywhere: python -I tools/generators/familiars.py

Models face -Z, stand on their origin, and keep what moves under Model/Body: legs named Leg... (swung in turn)
and Head; the armadillo has a Ball beside its Body. See scripts/visuals/familiar_animator.gd."""
import io
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import ROOT, Scene, tr, vec3, num, rot_x, rot_y, rot_z, mat_mul, scale
os.chdir(ROOT)


def write(path, text):
    io.open(path, "w", encoding="utf-8", newline="").write(text)


def paint(name, r, g, b):
    """A matt toon colour with the brush strokes of the cloth pattern."""
    write("resources/materials/%s.tres" % name, """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://shaders/toon.gdshader" id="1"]

[resource]
render_priority = 0
shader = ExtResource("1")
shader_parameter/base_color = Color(%s, %s, %s, 1)
shader_parameter/pattern = 1
""" % (num(r), num(g), num(b)))


paint("paint_teal", 0.16, 0.5, 0.47)
paint("paint_rust", 0.72, 0.36, 0.2)
paint("paint_plum", 0.45, 0.27, 0.5)


def ball(s, radius, material, height=None, segments=8):
    return s.sub("SphereMesh", {"material": s.material(material), "radius": num(radius), "height": num(height or radius * 2), "radial_segments": str(segments), "rings": str(max(segments // 2, 3))})


def tube(s, top, bottom, height, material, segments=6):
    return s.sub("CylinderMesh", {"material": s.material(material), "top_radius": num(top), "bottom_radius": num(bottom), "height": num(height), "radial_segments": str(segments), "rings": "1"})


def familiar(file, root, script, props, health, radius, height, rear=None):
    s = Scene(root, "CharacterBody3D")
    s.root(dict({"collision_layer": "8", "collision_mask": "33", "script": s.script("res://scripts/familiars/%s.gd" % script), "respawns": "false", "recover_time": "0.5",
                 "leash": "30.0", "poise": "0.2"}, **props))
    s.node("Stats", "Node", ".", {"script": s.script("res://scripts/components/stats.gd"), "team": '&"players"', "max_health": num(float(health)), "health_regen": "2.0", "resting_regen": "6.0", "gloop_regen": "0.0"})
    s.node("Statuses", "Node", ".", {"script": s.script("res://scripts/status/statuses.gd"), "stats": 'NodePath("../Stats")'}, paths=["stats"])
    s.node("Ally", "Node", ".", {"script": s.script("res://scripts/components/ally.gd"), "display_name": '"%s"' % file.capitalize()})
    s.node("DamageNumbers", "Node", ".", {"script": s.script("res://scripts/components/damage_numbers.gd"), "height": num(height + 0.4)})
    s.node("HitSounds", "Node", ".", {"script": s.script("res://scripts/audio/hit_sounds.gd")})
    s.node("CollisionShape3D", "CollisionShape3D", ".", {"transform": tr((0, height / 2, 0)), "shape": s.sub("CapsuleShape3D", {"radius": num(radius), "height": num(max(height, radius * 2))})})
    s.node("Pivot", "Node3D", ".")
    s.node("Model", "Node3D", "Pivot")
    s.node("Body", "Node3D", "Pivot/Model")
    s.node("StatusEffects", "Node3D", ".", {"script": s.script("res://scripts/visuals/status_effects.gd"), "head_height": num(height)})
    anim = {"script": s.script("res://scripts/visuals/familiar_animator.gd"), "model": 'NodePath("../Pivot/Model")'}
    if rear is not None:
        anim["rear"] = num(rear)
    s.node("Animator", "Node", ".", anim, paths=["model"])
    s.file = "scenes/familiars/%s.tscn" % file
    return s


B = "Pivot/Model/Body"
os.makedirs("scenes/familiars", exist_ok=True)

# The spider: quick, low, its bite poisons. About 0.8 m across.
s = familiar("spider", "PaintedSpider", "familiar", {"record_name": '"Painted Spider"', "speed": "8.2", "damage": "7.0", "reach": "1.5", "windup": "0.18", "interval": "0.8", "dash_speed": "14.0", "dash_interval": "2.5"}, 70, 0.36, 0.8)
s.nodes[0] += "\nstatus = %s" % s.resource("res://resources/statuses/poisoned.tres")
s.mesh("Rump", B, tr((0, 0.42, 0.24), scale(1, 0.85, 1.15)), ball(s, 0.27, "paint_teal", segments=10))
s.mesh("Mark", B, tr((0, 0.58, 0.28), scale(1, 0.5, 1)), ball(s, 0.15, "balloon_red"))
s.mesh("Chest", B, tr((0, 0.34, -0.12)), ball(s, 0.18, "paint_teal"))
s.node("Head", "Node3D", B, {"transform": tr((0, 0.36, -0.3))})
s.mesh("Face", B + "/Head", tr(), ball(s, 0.13, "paint_teal"))
for i, (x, y) in enumerate([(-0.055, 0.05), (0.055, 0.05), (-0.09, 0.0), (0.09, 0.0)]):
    s.mesh("Eye%d" % (i + 1), B + "/Head", tr((x, y, -0.1)), ball(s, 0.03 if i < 2 else 0.02, "eye", segments=6))
for side in (-1, 1):
    s.mesh("Fang%s" % ("Left" if side < 0 else "Right"), B + "/Head", tr((side * 0.04, -0.1, -0.1), rot_x(0.3)), tube(s, 0.02, 0.0, 0.1, "bone"))
n = 0
for k, angle in enumerate((-0.75, -0.25, 0.25, 0.75)):
    for side in (-1, 1):
        n += 1
        leg = "Leg%d" % n
        s.node(leg, "Node3D", B, {"transform": tr((side * 0.13, 0.36, -0.1 + k * 0.07), rot_y(-side * angle))})
        s.mesh("Upper", B + "/" + leg, tr((side * 0.17, 0.11, 0), rot_z(-side * 0.95)), tube(s, 0.025, 0.03, 0.4, "paint_teal"))
        s.mesh("Lower", B + "/" + leg, tr((side * 0.4, -0.08, 0), rot_z(side * 0.35)), tube(s, 0.028, 0.012, 0.58, "paint_teal"))
s.save(s.file)

# The armadillo: plates over a soft body; its ball stands in for it while it rolls. About 1 m long.
s = familiar("armadillo", "PaintedArmadillo", "familiar_armadillo", {"record_name": '"Painted Armadillo"', "speed": "7.6", "damage": "15.0", "reach": "1.3", "interval": "1.2", "knockback": "7.0"}, 130, 0.42, 0.95)
for i, (z, r, y) in enumerate([(-0.2, 0.3, 0.46), (0.0, 0.36, 0.5), (0.2, 0.33, 0.47), (0.38, 0.25, 0.42)]):
    s.mesh("Plate%d" % (i + 1), B, tr((0, y, z), scale(1, 0.95, 0.62)), ball(s, r, "balloon_cream" if i % 2 else "paint_rust", segments=10))
s.mesh("Underside", B, tr((0, 0.34, 0.06), scale(0.8, 0.6, 1.3)), ball(s, 0.28, "belly"))
s.node("Head", "Node3D", B, {"transform": tr((0, 0.42, -0.44))})
s.mesh("Face", B + "/Head", tr((0, 0, -0.06), rot_x(math.pi / 2 + 0.15)), tube(s, 0.05, 0.14, 0.34, "belly", 8))
s.mesh("Cap", B + "/Head", tr((0, 0.09, 0.02), scale(1, 0.6, 1)), ball(s, 0.15, "paint_rust"))
for side in (-1, 1):
    name = "Left" if side < 0 else "Right"
    s.mesh("Ear" + name, B + "/Head", tr((side * 0.1, 0.19, 0.06), rot_z(-side * 0.3)), tube(s, 0.02, 0.045, 0.16, "paint_rust"))
    s.mesh("Eye" + name, B + "/Head", tr((side * 0.1, 0.03, -0.08)), ball(s, 0.028, "eye", segments=6))
for i, (x, z) in enumerate([(-0.2, -0.18), (0.2, 0.26), (0.2, -0.18), (-0.2, 0.26)]):
    leg = "Leg%d" % (i + 1)
    s.node(leg, "Node3D", B, {"transform": tr((x, 0.3, z))})
    s.mesh("Paw", B + "/" + leg, tr((0, -0.15, 0)), tube(s, 0.06, 0.07, 0.3, "belly"))
s.mesh("Tail", B, tr((0, 0.32, 0.66), rot_x(math.pi / 2 - 0.25)), tube(s, 0.015, 0.07, 0.42, "paint_rust"))
s.node("Ball", "Node3D", "Pivot/Model", {"transform": tr((0, 0.42, 0)), "visible": "false"})
s.mesh("Shell", "Pivot/Model/Ball", tr(), ball(s, 0.42, "paint_rust", segments=12))
for i in range(3):
    s.mesh("Band%d" % (i + 1), "Pivot/Model/Ball", tr((0, 0, 0), mat_mul(rot_x(i * math.pi / 3), rot_z(math.pi / 2))), s.sub("TorusMesh", {"material": s.material("balloon_cream"), "inner_radius": "0.39", "outer_radius": "0.435", "rings": "16", "ring_segments": "4"}))
s.save(s.file)

# The bear: large and slow, swipes wide, roars. About 1.8 m at the shoulder's hump.
s = familiar("bear", "PaintedBear", "familiar_bear", {"record_name": '"Painted Bear"', "speed": "7.0", "damage": "26.0", "reach": "2.1", "windup": "0.4", "interval": "1.5", "knockback": "8.0", "jump_height": "1.5", "poise": "0.0", "spacing": "2.0"}, 260, 0.6, 1.7, rear=0.5)
FUR, LIGHT = "paint_plum", "balloon_cream"
s.mesh("Rump", B, tr((0, 0.95, 0.5), scale(1, 0.95, 1.05)), ball(s, 0.58, FUR, segments=10))
s.mesh("Chest", B, tr((0, 1.1, -0.3), scale(1, 1, 1)), ball(s, 0.62, FUR, segments=10))
s.mesh("Hump", B, tr((0, 1.5, -0.2), scale(1, 0.7, 1.1)), ball(s, 0.38, FUR))
s.mesh("Bib", B, tr((0, 0.95, -0.62), scale(0.9, 1, 0.6)), ball(s, 0.42, LIGHT))
s.node("Head", "Node3D", B, {"transform": tr((0, 1.35, -0.92))})
s.mesh("Skull", B + "/Head", tr(), ball(s, 0.36, FUR, segments=10))
s.mesh("Snout", B + "/Head", tr((0, -0.08, -0.34), rot_x(math.pi / 2)), tube(s, 0.13, 0.19, 0.28, LIGHT, 8))
s.mesh("Nose", B + "/Head", tr((0, -0.02, -0.5)), ball(s, 0.07, "pupil", segments=6))
for side in (-1, 1):
    name = "Left" if side < 0 else "Right"
    s.mesh("Ear" + name, B + "/Head", tr((side * 0.26, 0.28, 0.05)), ball(s, 0.12, FUR))
    s.mesh("Eye" + name, B + "/Head", tr((side * 0.15, 0.07, -0.3)), ball(s, 0.045, "eye", segments=6))
for i, (x, z) in enumerate([(-0.36, -0.42), (0.36, 0.55), (0.36, -0.42), (-0.36, 0.55)]):
    leg = "Leg%d" % (i + 1)
    s.node(leg, "Node3D", B, {"transform": tr((x, 0.85, z))})
    s.mesh("Limb", B + "/" + leg, tr((0, -0.4, 0)), tube(s, 0.22, 0.19, 0.8, FUR, 8))
    s.mesh("Paw", B + "/" + leg, tr((0, -0.76, -0.06), scale(1, 0.5, 1.25)), ball(s, 0.21, LIGHT))
s.mesh("Tail", B, tr((0, 1.1, 1.05)), ball(s, 0.14, FUR))
s.save(s.file)

# --- The brush ---

s = Scene("Paintbrush", "Node3D")
s.root()
s.mesh("Handle", ".", tr((0, 0, 0.1), rot_x(math.pi / 2)), tube(s, 0.035, 0.02, 0.62, "wood", 8), shadow=False)
s.mesh("Ferrule", ".", tr((0, 0, -0.26), rot_x(math.pi / 2)), tube(s, 0.04, 0.045, 0.13, "brass", 8), shadow=False)
s.mesh("Bristles", ".", tr((0, 0, -0.4), scale(1, 0.7, 1.5)), ball(s, 0.07, "straw"), shadow=False)
s.mesh("Paint", ".", tr((0, 0, -0.46), scale(1, 0.75, 1.3)), ball(s, 0.062, "balloon_red"), shadow=False)
s.save("scenes/items/paintbrush.tscn")

write("resources/spells/paint.tres", """[gd_resource type="Resource" script_class="PaintSpell" format=3]

[ext_resource type="Script" path="res://scripts/casting/paint_spell.gd" id="1"]
[ext_resource type="PackedScene" path="res://scenes/familiars/spider.tscn" id="spider"]
[ext_resource type="PackedScene" path="res://scenes/familiars/armadillo.tscn" id="armadillo"]
[ext_resource type="PackedScene" path="res://scenes/familiars/bear.tscn" id="bear"]

[resource]
script = ExtResource("1")
display_name = "Paint"
description = "Paints a creature that fights beside you until it falls, three at most: a spider up to C, an armadillo from B, a bear from Triangle."
icon = &"pet"
gloop_cost = 40.0
command = Array[StringName]([&"move_left", &"move_left", &"move_up"])
familiars = Array[PackedScene]([ExtResource("spider"), ExtResource("armadillo"), ExtResource("bear")])
from_ranks = PackedInt32Array(0, 4, 8)
""")
write("resources/items/paintbrush.tres", """[gd_resource type="Resource" script_class="SpecialData" format=3]

[ext_resource type="Script" path="res://scripts/items/special_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://scenes/items/paintbrush.tscn" id="2"]
[ext_resource type="Script" path="res://scripts/attributes/attribute_values.gd" id="3"]
[ext_resource type="Script" path="res://scripts/items/stat_bonuses.gd" id="4"]
[ext_resource type="Script" path="res://scripts/casting/spell.gd" id="5"]
[ext_resource type="Resource" path="res://resources/spells/paint.tres" id="6"]
[ext_resource type="Resource" path="res://resources/qualities/void_plus.tres" id="top"]

[sub_resource type="Resource" id="line_secondary_values"]
script = ExtResource("3")
viscosity = 9.0

[sub_resource type="Resource" id="line_secondary"]
script = ExtResource("4")
attributes = SubResource("line_secondary_values")

[sub_resource type="Resource" id="line_tertiary"]
script = ExtResource("4")
gloop_regen = 1.8

[resource]
script = ExtResource("1")
id = &"paintbrush"
display_name = "Paintbrush"
kind = 4
grid_size = Vector2i(2, 2)
classes = Array[StringName]([&"caster"])
subclass = "Artist"
top_tier = ExtResource("top")
model = ExtResource("2")
icon_rotation = Vector3(30, 40, 0)
moves = Array[ExtResource("5")]([ExtResource("6")])
secondary = SubResource("line_secondary")
tertiary = SubResource("line_tertiary")
""")
print("ok")
