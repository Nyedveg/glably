"""A small writer of Godot 4 text scenes. Transforms are written row by row, as Godot does.

Conventions (see .claude/skills/glably/references/generators.md):
- rot_x(a) with a > 0 lowers a piece's +Z end (its -Z end rises); turned(origin, yaw, pitch, roll, size)
  turns about Y, then tilts about X (pitch) and Z (roll), then scales along its own axes.
- Scene.box() writes a BlockoutBox, whose origin is the middle of its bottom face.
"""
import io
import math
import os
import re

# The project's root; every generator writes paths relative to it (os.chdir(ROOT) first).
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def num(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if abs(v) < 1e-9:
        return "0"
    text = ("%.4f" % v).rstrip("0").rstrip(".")
    return text if text not in ("-0", "") else "0"


def vec3(x, y, z):
    return "Vector3(%s, %s, %s)" % (num(x), num(y), num(z))


def vec2(x, y):
    return "Vector2(%s, %s)" % (num(x), num(y))


def color(r, g, b, a=1.0):
    return "Color(%s, %s, %s, %s)" % (num(r), num(g), num(b), num(a))


def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def rot_x(angle):
    c, s = math.cos(angle), math.sin(angle)
    return [[1, 0, 0], [0, c, -s], [0, s, c]]


def rot_y(angle):
    c, s = math.cos(angle), math.sin(angle)
    return [[c, 0, s], [0, 1, 0], [-s, 0, c]]


def rot_z(angle):
    c, s = math.cos(angle), math.sin(angle)
    return [[c, -s, 0], [s, c, 0], [0, 0, 1]]


def scale(x, y, z):
    return [[x, 0, 0], [0, y, 0], [0, 0, z]]


IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]


def tr(origin=(0, 0, 0), m=None):
    """A matrix (rows) and an origin, as Godot writes them: row by row, then the origin."""
    m = m or IDENTITY
    vals = [m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2]] + list(origin)
    return "Transform3D(%s)" % ", ".join(num(v) for v in vals)


def turned(origin, yaw=0.0, pitch=0.0, roll=0.0, size=(1, 1, 1)):
    """Turned about Y, then tilted about X and Z, then scaled along its own axes."""
    m = mat_mul(mat_mul(mat_mul(rot_y(yaw), rot_x(pitch)), rot_z(roll)), scale(*size))
    return tr(origin, m)


class Scene:
    def __init__(self, root_name, root_type=None, instance=None):
        self.ext = []
        self.subs = []
        self.nodes = []
        self._ext_ids = {}
        self.root_name = root_name
        self.root_type = root_type
        self.root_instance = instance

    def res(self, kind, path):
        if path not in self._ext_ids:
            ident = "e%d" % (len(self.ext) + 1)
            self._ext_ids[path] = ident
            self.ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, ident))
        return 'ExtResource("%s")' % self._ext_ids[path]

    def script(self, path):
        return self.res("Script", path)

    def material(self, name):
        return self.res("Material", "res://resources/materials/%s.tres" % name)

    def scene(self, path):
        return self.res("PackedScene", path)

    def resource(self, path):
        return self.res("Resource", path)

    def sub(self, kind, props, ident=None):
        ident = ident or "s%d" % (len(self.subs) + 1)
        lines = ['[sub_resource type="%s" id="%s"]' % (kind, ident)]
        lines += ["%s = %s" % (k, v) for k, v in props.items()]
        self.subs.append("\n".join(lines))
        return 'SubResource("%s")' % ident

    def node(self, name, kind=None, parent=".", props=None, instance=None, paths=None, groups=None):
        if kind == "CPUParticles3D":
            # Motes, bubbles and flames are light or air: they never cast a shadow.
            props = dict({"cast_shadow": "0"}, **(props or {}))
        head = '[node name="%s"' % name
        if kind:
            head += ' type="%s"' % kind
        if parent is not None:
            head += ' parent="%s"' % parent
        if paths:
            head += " node_paths=PackedStringArray(%s)" % ", ".join('"%s"' % p for p in paths)
        if groups:
            head += " groups=[%s]" % ", ".join('"%s"' % g for g in groups)
        if instance:
            head += " instance=%s" % instance
        head += "]"
        lines = [head] + ["%s = %s" % (k, v) for k, v in (props or {}).items()]
        self.nodes.append("\n".join(lines))
        return name if parent in (None, ".") else "%s/%s" % (parent, name)

    def root(self, props=None, paths=None, groups=None):
        head = '[node name="%s"' % self.root_name
        if self.root_type:
            head += ' type="%s"' % self.root_type
        if paths:
            head += " node_paths=PackedStringArray(%s)" % ", ".join('"%s"' % p for p in paths)
        if groups:
            head += " groups=[%s]" % ", ".join('"%s"' % g for g in groups)
        if self.root_instance:
            head += " instance=%s" % self.root_instance
        head += "]"
        lines = [head] + ["%s = %s" % (k, v) for k, v in (props or {}).items()]
        self.nodes.insert(0, "\n".join(lines))

    def text(self):
        parts = ["[gd_scene format=3]", ""]
        if self.ext:
            parts += self.ext + [""]
        for sub in self.subs:
            parts += [sub, ""]
        for node in self.nodes:
            parts += [node, ""]
        parts += ['[editable path="%s"]' % path for path in self.editable()]
        return "\n".join(parts).rstrip("\n") + "\n"

    def editable(self):
        """The instances whose insides this scene adds to or changes. They must be marked editable: an exported
        game packs every scene again, and leaves out whatever lies inside an instance that is not (2026-12-03)."""
        instances, inside = [], []
        for node in self.nodes:
            head = node.split("\n", 1)[0]
            parent = re.search(r' parent="([^"]*)"', head)
            if parent is None:
                continue
            parent = "" if parent.group(1) == "." else parent.group(1)
            name = re.search(r'name="([^"]*)"', head).group(1)
            if " instance=" in head:
                instances.append(name if parent == "" else parent + "/" + name)
            inside.append((parent, ' type="' in head or " instance=" in head))
        return [i for i in instances if any(p.startswith(i + "/") or (p == i and not new) for p, new in inside)]

    def save(self, path):
        io.open(path, "w", encoding="utf-8", newline="").write(self.text())

    # --- Common pieces ---
    def box(self, name, parent, origin, size, material, m=None, lies_on=None):
        props = {"transform": tr(origin, m), "script": self.script("res://scripts/maps/blockout_box.gd"),
                 "size": vec3(*size), "material": self.material(material)}
        if lies_on is not None:
            props["lies_on"] = str(lies_on)
        return self.node(name, "StaticBody3D", parent, props)

    def mesh(self, name, parent, transform, mesh, shadow=True):
        props = {"transform": transform, "mesh": mesh}
        if not shadow:
            props["cast_shadow"] = "0"
        return self.node(name, "MeshInstance3D", parent, props)

    def box_mesh(self, size, material):
        return self.sub("BoxMesh", {"material": self.material(material), "size": vec3(*size)})

    def patch(self, name, parent, origin, size, material):
        return self.node(name, "MeshInstance3D", parent, {"transform": tr(origin),
                         "script": self.script("res://scripts/maps/blockout_patch.gd"),
                         "size": vec2(*size), "material": self.material(material)})
