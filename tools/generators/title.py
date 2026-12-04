"""The world behind the title screen (round 34): slimes surfing a ring of floating ramps, like a surf map,
filmed by a camera that circles slowly. Run from anywhere: python -I tools/generators/title.py

Writes scenes/ui/title_world.tscn. A ramp is a PrismMesh whose length runs along its +Z (the way the slimes
go) and whose +X face, turned away from the ring's middle, is the one they ride (scripts/ui/title_slider.gd).
The ramps' order under Ramps is the route."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import ROOT, Scene, tr, vec3, num, color, rot_x, rot_y, mat_mul
os.chdir(ROOT)

# The ring: six ramps on a circle, each along its tangent, at heights that go up and down.
RADIUS = 13.0
LENGTH = 10.0
WIDTH = 4.5
HEIGHT = 3.5
HEIGHTS = [0.0, 3.0, -1.0, 3.5, 0.5, 2.5]
MATERIALS = ["ramp", "wall_jump", "platform", "long_ramp", "steep", "run_out"]

# The cast: body, its colour (None: the player's blue), a hat and where it sits, how they ride.
BODIES = "res://scenes/player/bodies/%s.tscn"
HATS = "res://scenes/items/%s.tscn"
CAST = [
    # name, body, material, hat, hat height, start, carves, tricks
    ("Sphere", "sphere", None, "propeller_hat", 1.0, 0.0, 1, [0, 1, 0, 2]),
    ("Cube", "cube", None, None, 0.92, 0.14, 2, [0, 0, 2]),
    ("Cone", "cone", None, "cowboy_hat", 1.0, 0.29, 1, [1, 0, 0]),
    ("Octahedron", "octahedron", None, "wizard_hat", 1.0, 0.43, 2, [0, 2, 0, 1]),
    ("Plop", "sphere", "plop_slime", "crown", 1.0, 0.57, 1, [2, 0, 1]),
    ("Thwap", "cube", "thwap_slime", None, 0.92, 0.71, 1, [0, 1]),
    ("Sizzle", "sphere", "sizzle_slime", "beanie", 1.0, 0.86, 2, [0, 0, 1, 0]),
]

s = Scene("TitleWorld", "Node3D")
s.root({"script": s.script("res://scripts/ui/title_world.gd"), "pivot": 'NodePath("Pivot")'}, paths=["pivot"])

sky = s.sub("ShaderMaterial", {"shader": s.res("Shader", "res://shaders/ps1_sky.gdshader")})
environment = s.sub("Environment", {
    "background_mode": "2", "sky": s.sub("Sky", {"sky_material": sky}),
    "ambient_light_source": "2", "ambient_light_color": color(0.72, 0.74, 0.95), "ambient_light_energy": "0.45",
    "fog_enabled": "true", "fog_mode": "1", "fog_light_color": color(0.74, 0.87, 0.93), "fog_density": "0.9",
    "fog_sky_affect": "0.0", "fog_depth_begin": "30.0", "fog_depth_end": "110.0"})
s.node("WorldEnvironment", "WorldEnvironment", ".", {"environment": environment})
s.node("Sun", "DirectionalLight3D", ".", {
    "transform": "Transform3D(0.766, 0.545, -0.341, 0, 0.53, 0.848, 0.643, -0.65, 0.406, 0, 20, 0)",
    "light_color": color(1, 0.96, 0.88), "light_energy": "0.85", "shadow_enabled": "true",
    "directional_shadow_mode": "0", "directional_shadow_max_distance": "70.0"})
s.node("Ps1Style", None, ".", instance=s.scene("res://scenes/maps/ps1_style.tscn"))

s.node("Ramps", "Node3D", ".")
for i, height in enumerate(HEIGHTS):
    angle = i * math.tau / len(HEIGHTS)
    middle = (RADIUS * math.cos(angle), height, RADIUS * math.sin(angle))
    mesh = s.sub("PrismMesh", {"material": s.material(MATERIALS[i]), "size": vec3(WIDTH, HEIGHT, LENGTH)})
    # Turned by minus the angle: +X points away from the middle, +Z along the ring.
    s.mesh("Ramp%d" % (i + 1), "Ramps", tr(middle, rot_y(-angle)), mesh)

for name, body, material, hat, hat_height, start, carves, tricks in CAST:
    s.node(name, "Node3D", ".", {"script": s.script("res://scripts/ui/title_slider.gd"), "route": 'NodePath("../Ramps")',
                                 "start": num(start), "carves": str(carves),
                                 "tricks": "PackedInt32Array(%s)" % ", ".join(str(t) for t in tricks)}, paths=["route"])
    s.node("Pose", "Node3D", name)
    s.node("Body", None, name + "/Pose", instance=s.scene(BODIES % body))
    # Shadows on the ramps, so that a rider sits on its face; in play a decal does that. Double-sided,
    # because a value equal to the class's default (on) is lost when the export packs the scene again.
    body_props = {"cast_shadow": "2"}
    if material:
        body_props["surface_material_override/0"] = s.material(material)
    s.node("Body", None, name + "/Pose/Body", body_props)
    if hat:
        s.node("Hat", None, name + "/Pose", {"transform": tr((0, hat_height, 0))}, instance=s.scene(HATS % hat))

# Puffs of cloud far below, so that the ring floats.
random.seed(34)
s.node("Clouds", "Node3D", ".")
for i in range(18):
    angle = random.uniform(0.0, math.tau)
    far = random.uniform(18.0, 60.0)
    middle = (far * math.cos(angle), random.uniform(-32.0, -20.0), far * math.sin(angle))
    for j in range(random.randint(2, 4)):
        size = (random.uniform(6.0, 12.0), random.uniform(1.5, 2.5), random.uniform(6.0, 12.0))
        at = (middle[0] + random.uniform(-4.0, 4.0), middle[1] + random.uniform(-0.5, 1.0), middle[2] + random.uniform(-4.0, 4.0))
        s.mesh("Puff%d_%d" % (i + 1, j + 1), "Clouds", tr(at, rot_y(random.uniform(0.0, math.tau))), s.box_mesh(size, "spot"), shadow=False)

# The camera circles outside the ring, looking across its near side.
s.node("Pivot", "Node3D", ".")
eye = (0.0, 6.0, 25.0)
target = (0.0, 0.5, 4.0)
forward = [target[k] - eye[k] for k in range(3)]
yaw = math.atan2(-forward[0], -forward[2])
pitch = math.atan2(forward[1], math.hypot(forward[0], forward[2]))
s.node("Camera", "Camera3D", "Pivot", {"transform": tr(eye, mat_mul(rot_y(yaw), rot_x(pitch))), "current": "true", "fov": "50.0"})

s.save("scenes/ui/title_world.tscn")
print("wrote scenes/ui/title_world.tscn")
