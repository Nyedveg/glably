"""Helpers for writing items: an ItemData .tres on the value budget, a model of primitives, loot entries.
No side effects on import. Values per stat come from scripts/items/item_values.gd, so they never drift.

    import sys, os; sys.path.insert(0, "tools/generators")
    from items import *
    os.chdir(ROOT)
    write_item("pebble", "Pebble", "A smooth stone.", KIND_ACCESSORY, [per("max_armor"), attr("hardness"), per("dodge_chance")])

Budgets at F (DESIGN.md): hats 25, accessories 22, hands 20; armor 30 (2x2) or 40 (2x3); the extra lines
of one-handed weapons 30, two-handed weapons and specials 45; pets three lines of 30. Every line of an
item is worth its slot's budget; round13_tests checks every item at every tier.
Kinds (ItemData.Kind): 0 accessory, 2 body armor, 5 hands; check item_data.gd for the others before writing one.
Every body armor has an effect of its own on top of its lines (scripts/items/effects/), and only armor from A
may have flat reduction.
Categories: 0 regular, 1 set, 2 relic, 3 legendary (an item of a boss of its own also needs boss_tier).
"""
import io, os, re

from tscn import ROOT, Scene, tr, vec3, num

ATTRIBUTES = ["hardness", "viscosity", "dexterity", "might", "luck", "elasticity"]
KIND_ACCESSORY = 0
KIND_ARMOR = 2
KIND_HANDS = 5
BUDGETS = {"hat": 25.0, "accessory": 22.0, "hands": 20.0}
ARMOR_BUDGETS = {(2, 2): 30.0, (2, 3): 40.0}


def _read_points():
    source = io.open(os.path.join(ROOT, "scripts/items/item_values.gd"), encoding="utf-8").read()
    table = source[source.index("var points: Dictionary"):source.index("}", source.index("var points: Dictionary"))]
    points = {name: float(value) for name, value in re.findall(r'&"(\w+)":\s*([0-9.]+)', table)}
    attribute = float(re.search(r"var attribute_points: float = ([0-9.]+)", source).group(1))
    return points, attribute


POINTS, ATTRIBUTE_POINTS = _read_points()
# Bonuses whose negative side is a drawback, counted with their sign (ItemValues.DOWNSIDES).
DOWNSIDES = ["healing_taken", "max_health"]


def line_points(line):
    """What a line {stat: value} is worth, as ItemValues.points_of counts it."""
    total = 0.0
    for key, value in line.items():
        if key in ATTRIBUTES:
            total += abs(value) * ATTRIBUTE_POINTS
        else:
            total += (value if key in DOWNSIDES else abs(value)) * POINTS[key]
    return total


def r4(value):
    return round(value, 4)


def per(stat, budget=BUDGETS["accessory"]):
    """A line of one stat worth the budget."""
    return {stat: r4(budget / POINTS[stat])}


def attr(name, budget=BUDGETS["accessory"]):
    """A line of one attribute worth the budget."""
    return {name: r4(budget / ATTRIBUTE_POINTS)}


def effect_texts(effect):
    """The ext_resources and the sub-resource of an effect (script name, {property: text of its value, or a
    res:// path}), and the line that names it."""
    script, values = effect
    ext = ['[ext_resource type="Script" path="res://scripts/items/effects/%s.gd" id="effect_script"]' % script]
    sub = ['[sub_resource type="Resource" id="effect"]', 'script = ExtResource("effect_script")']
    for key, value in values.items():
        if str(value).startswith("res://"):
            ext.append('[ext_resource type="%s" path="%s" id="effect_%s"]' % ("PackedScene" if value.endswith(".tscn") else "Resource", value, key))
            value = 'ExtResource("effect_%s")' % key
        sub.append("%s = %s" % (key, value))
    return ext, sub, 'effect = SubResource("effect")'


def write_item(item_id, name, desc, kind, lines, budget=None, category=0, icon=(0, 0, 0), grid=(1, 1), effect=None, lowest=None):
    """Writes resources/items/<id>.tres with three lines (bonuses, secondary, tertiary), each checked to be
    worth the budget, and the model scenes/items/<id>.tscn (write that with Model). effect as in effect_texts;
    lowest is the lowest tier it exists at ("a")."""
    if budget is None:
        budget = ARMOR_BUDGETS[grid] if kind == KIND_ARMOR else BUDGETS["hands"] if kind == KIND_HANDS else BUDGETS["accessory"]
    for line in lines:
        assert abs(line_points(line) - budget) < budget * 0.005, (item_id, line, line_points(line), budget)
    out = ['[gd_resource type="Resource" script_class="ItemData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/items/item_data.gd" id="1"]',
           '[ext_resource type="PackedScene" path="res://scenes/items/%s.tscn" id="2"]' % item_id,
           '[ext_resource type="Script" path="res://scripts/items/stat_bonuses.gd" id="b"]',
           '[ext_resource type="Script" path="res://scripts/attributes/attribute_values.gd" id="values"]']
    ext, sub, names_it = effect_texts(effect) if effect else ([], [], None)
    out += ext
    if lowest:
        out.append('[ext_resource type="Resource" path="res://resources/qualities/%s.tres" id="lowest"]' % lowest)
    out.append("")
    if sub:
        out += sub + [""]
    for line_name, line in zip(["bonuses", "secondary", "tertiary"], lines):
        attrs = {k: v for k, v in line.items() if k in ATTRIBUTES}
        stats = {k: v for k, v in line.items() if k not in ATTRIBUTES}
        if attrs:
            out.append('[sub_resource type="Resource" id="line_%s_values"]' % line_name)
            out.append('script = ExtResource("values")')
            out += ["%s = %s" % (k, num(float(v))) for k, v in attrs.items()]
            out.append("")
        out.append('[sub_resource type="Resource" id="line_%s"]' % line_name)
        out.append('script = ExtResource("b")')
        out += ["%s = %s" % (k, num(float(v))) for k, v in stats.items()]
        if attrs:
            out.append('attributes = SubResource("line_%s_values")' % line_name)
        out.append("")
    out += ["[resource]", 'script = ExtResource("1")', 'id = &"%s"' % item_id, 'display_name = "%s"' % name,
            "kind = %d" % kind]
    if desc:
        out.insert(-1, 'description = "%s"' % desc)
    if lowest:
        out.append('lowest_tier = ExtResource("lowest")')
    if category:
        out.append("category = %d" % category)
    out += ["grid_size = Vector2i(%d, %d)" % grid, 'model = ExtResource("2")', "icon_rotation = Vector3(%s, %s, %s)" % tuple(num(v) for v in icon),
            'bonuses = SubResource("line_bonuses")', 'secondary = SubResource("line_secondary")', 'tertiary = SubResource("line_tertiary")']
    if names_it:
        out.append(names_it)
    io.open("resources/items/%s.tres" % item_id, "w", encoding="utf-8", newline="").write("\n".join(out) + "\n")


class Model:
    def __init__(self, item_id, root):
        self.s = Scene(root, "Node3D")
        self.s.root()
        self.id = item_id

    def mesh(self, name, mesh, transform):
        self.s.node(name, "MeshInstance3D", ".", {"transform": transform, "cast_shadow": "0", "mesh": mesh})

    def box(self, size, material):
        return self.s.sub("BoxMesh", {"material": self.s.material(material), "size": vec3(*size)})

    def ball(self, radius, material, height=None, segments=8):
        return self.s.sub("SphereMesh", {"material": self.s.material(material), "radius": num(radius), "height": num(height or radius * 2),
                                          "radial_segments": str(segments), "rings": str(max(segments // 2, 3))})

    def tube(self, top, bottom, height, material, segments=8):
        return self.s.sub("CylinderMesh", {"material": self.s.material(material), "top_radius": num(top), "bottom_radius": num(bottom),
                                            "height": num(height), "radial_segments": str(segments), "rings": "1"})

    def ring(self, inner, outer, material):
        return self.s.sub("TorusMesh", {"material": self.s.material(material), "inner_radius": num(inner), "outer_radius": num(outer),
                                         "rings": "10", "ring_segments": "4"})

    def save(self):
        self.s.save("scenes/items/%s.tscn" % self.id)


def add_entries(path, ids, weight):
    """Adds loot entries for items to a LootTable .tres (skips those already in it)."""
    s = io.open(path, encoding="utf-8").read()
    ext_ids = re.findall(r'id="([^"]+)"\]', s)
    new_ext, new_sub, refs = [], [], []
    for item_id in ids:
        if 'path="res://resources/items/%s.tres"' % item_id in s:
            continue
        ext = "item_" + item_id
        assert ext not in ext_ids
        new_ext.append('[ext_resource type="Resource" path="res://resources/items/%s.tres" id="%s"]' % (item_id, ext))
        entry_script = re.search(r'\[ext_resource type="Script" path="res://scripts/loot/loot_entry.gd" id="([^"]+)"\]', s).group(1)
        new_sub.append('[sub_resource type="Resource" id="entry_%s"]\nscript = ExtResource("%s")\nitem = ExtResource("%s")\nweight = %s\n' % (item_id, entry_script, ext, num(weight)))
        refs.append('SubResource("entry_%s")' % item_id)
    if not refs:
        return
    last_ext = list(re.finditer(r"\[ext_resource [^\n]*\]\n", s))[-1]
    s = s[:last_ext.end()] + "\n".join(new_ext) + "\n" + s[last_ext.end():]
    first_resource = s.index("[resource]")
    s = s[:first_resource] + "\n".join(new_sub) + "\n" + s[first_resource:]
    s = re.sub(r"(entries = Array\[[^\]]*\]\(\[)(.*?)(\]\))", lambda m: m.group(1) + m.group(2) + ", " + ", ".join(refs) + m.group(3), s, count=1, flags=re.S)
    s = re.sub(r"\[gd_resource ([^\]]*?)load_steps=\d+ ", r"[gd_resource \1", s)
    io.open(path, "w", encoding="utf-8", newline="").write(s)
