#!/usr/bin/env python3
"""Baut die Low-Poly-Modelle der Stationen und der Raumdeko aus Godot-Grundformen.

Jedes Modell wird als eigene Szene unter scenes/models/ geschrieben (Node3D mit
MeshInstance3D-Kindern, ohne Kollision – die bleibt in den Stationsszenen).
Konventionen: Ursprung am Boden in der Mitte, Vorderseite zeigt nach +Z,
Maße in Metern.

Aufruf: python3 tools/build_models.py
"""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "scenes", "models")

# --- Farben -----------------------------------------------------------------
CABINET = (0.9, 0.91, 0.92)
WORKTOP = (0.58, 0.6, 0.63)
DARK = (0.16, 0.17, 0.19)
METAL = (0.72, 0.74, 0.77)
STEEL = (0.5, 0.52, 0.55)
WHITE = (0.96, 0.96, 0.97)
SCREEN = (0.3, 0.55, 0.85)
CARDBOARD = (0.72, 0.56, 0.36)
PLASTER = (0.93, 0.9, 0.82)
ZIRCONIA = (0.95, 0.93, 0.86)
WOOD = (0.62, 0.46, 0.3)
GREEN_LED = (0.2, 0.9, 0.3)
RED = (0.8, 0.2, 0.2)


def rot_matrix(rx, ry, rz):
    """R = Ry · Rx · Rz (Winkel in Grad)."""
    ax, ay, az = (math.radians(a) for a in (rx, ry, rz))
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    rx_m = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    ry_m = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rz_m = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def mul(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    return mul(mul(ry_m, rx_m), rz_m)


def fmt(v):
    v = round(v, 4)
    if v == 0:
        v = 0.0
    return ("%g" % v)


class Model:
    def __init__(self, name):
        self.name = name
        self.parts = []  # (mesh_kind, mesh_params, material_key, position, rotation)
        self.materials = {}

    def mat(self, color, emission=None, alpha=1.0, unshaded=False):
        key = (tuple(round(c, 3) for c in color), emission and tuple(round(c, 3) for c in emission), alpha, unshaded)
        if key not in self.materials:
            self.materials[key] = "mat_%d" % len(self.materials)
        return key

    def add(self, kind, params, color, pos, rot=(0, 0, 0), emission=None, alpha=1.0, unshaded=False):
        self.parts.append((kind, params, self.mat(color, emission, alpha, unshaded), pos, rot))

    def box(self, size, pos, color, rot=(0, 0, 0), **kw):
        self.add("BoxMesh", {"size": size}, color, pos, rot, **kw)

    def cyl(self, top_r, bottom_r, height, pos, color, rot=(0, 0, 0), segments=10, **kw):
        self.add("CylinderMesh", {"top_radius": top_r, "bottom_radius": bottom_r, "height": height,
                                  "radial_segments": segments, "rings": 1}, color, pos, rot, **kw)

    def sphere(self, radius, pos, color, segments=10, **kw):
        self.add("SphereMesh", {"radius": radius, "height": radius * 2, "radial_segments": segments,
                                "rings": max(4, segments // 2)}, color, pos, **kw)

    def write(self):
        lines = ['[gd_scene format=3]', '']
        for key, mid in self.materials.items():
            color, emission, alpha, unshaded = key
            lines.append('[sub_resource type="StandardMaterial3D" id="%s"]' % mid)
            if alpha < 1.0:
                lines.append('transparency = 1')
            if unshaded:
                lines.append('shading_mode = 0')
            lines.append('albedo_color = Color(%s, %s, %s, %s)' % (fmt(color[0]), fmt(color[1]), fmt(color[2]), fmt(alpha)))
            if emission:
                lines.append('emission_enabled = true')
                lines.append('emission = Color(%s, %s, %s, 1)' % tuple(fmt(c) for c in emission))
            lines.append('')
        for i, (kind, params, mkey, _pos, _rot) in enumerate(self.parts):
            lines.append('[sub_resource type="%s" id="mesh_%d"]' % (kind, i))
            lines.append('material = SubResource("%s")' % self.materials[mkey])
            for k, v in params.items():
                if isinstance(v, tuple):
                    lines.append('%s = Vector3(%s, %s, %s)' % (k, fmt(v[0]), fmt(v[1]), fmt(v[2])))
                else:
                    lines.append('%s = %s' % (k, fmt(v) if isinstance(v, float) else v))
            lines.append('')
        lines.append('[node name="%s" type="Node3D"]' % self.name)
        lines.append('')
        for i, (kind, _params, _mkey, pos, rot) in enumerate(self.parts):
            m = rot_matrix(*rot)
            values = [m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2], pos[0], pos[1], pos[2]]
            lines.append('[node name="Part%d" type="MeshInstance3D" parent="."]' % i)
            lines.append('transform = Transform3D(%s)' % ", ".join(fmt(v) for v in values))
            lines.append('mesh = SubResource("mesh_%d")' % i)
            lines.append('')
        path = os.path.join(OUT, self.name_file())
        with open(path, "w") as f:
            f.write("\n".join(lines).rstrip("\n") + "\n")
        print("geschrieben:", os.path.relpath(path, ROOT), "(%d Teile)" % len(self.parts))

    def name_file(self):
        out = ""
        for i, c in enumerate(self.name):
            if c.isupper() and i > 0:
                out += "_"
            out += c.lower()
        return out + ".tscn"


# --- Bauteile ---------------------------------------------------------------

def bench(m, w, d, h, accent, doors=2):
    """Laborwerkbank: Unterschrank mit farbigen Türen, Sockel, Arbeitsplatte."""
    m.box((w - 0.08, 0.1, d - 0.12), (0, 0.05, -0.02), DARK)
    m.box((w - 0.04, h - 0.15, d - 0.06), (0, 0.1 + (h - 0.15) / 2, -0.02), CABINET)
    door_w = (w - 0.06 - 0.02 * (doors - 1)) / doors
    for i in range(doors):
        x = -w / 2 + 0.03 + door_w / 2 + i * (door_w + 0.02)
        m.box((door_w, h - 0.24, 0.02), (x, 0.12 + (h - 0.24) / 2, d / 2 - 0.04), accent)
        handle_x = x + (door_w / 2 - 0.06) * (1 if i % 2 == 0 else -1)
        m.box((0.02, 0.12, 0.02), (handle_x, h - 0.26, d / 2 - 0.02), METAL)
    m.box((w, 0.05, d), (0, h - 0.025, 0), WORKTOP)


def desk(m, w, d, h, accent):
    """Schreibtisch: Platte auf zwei Wangen, Sichtblende hinten."""
    m.box((w, 0.04, d), (0, h - 0.02, 0), WORKTOP)
    for side in (-1, 1):
        m.box((0.04, h - 0.04, d - 0.04), (side * (w / 2 - 0.04), (h - 0.04) / 2, 0), accent)
    m.box((w - 0.12, h * 0.45, 0.02), (0, h * 0.55, -d / 2 + 0.06), accent)


def monitor(m, pos, width=0.5, height=0.3, yaw=0):
    x, y, z = pos
    m.box((0.18, 0.015, 0.12), (x, y + 0.008, z), DARK)
    m.box((0.04, 0.14, 0.03), (x, y + 0.08, z - 0.02), DARK)
    m.box((width, height, 0.03), (x, y + 0.14 + height / 2, z), DARK, (0, yaw, 0))
    dz = 0.016
    m.box((width - 0.03, height - 0.03, 0.005), (x + math.sin(math.radians(yaw)) * dz, y + 0.14 + height / 2, z + math.cos(math.radians(yaw)) * dz),
          SCREEN, (0, yaw, 0), emission=(0.2, 0.4, 0.7))


def keyboard(m, pos):
    m.box((0.42, 0.02, 0.14), pos, DARK)
    m.box((0.38, 0.006, 0.1), (pos[0], pos[1] + 0.012, pos[2]), (0.35, 0.36, 0.4))


def lamp(m, base, height=0.45, reach=0.25, color=METAL):
    """Gelenkarm-Lampe: Fuß, Arm, Kopf mit leuchtender Unterseite."""
    x, y, z = base
    m.cyl(0.07, 0.07, 0.03, (x, y + 0.015, z), DARK)
    m.cyl(0.012, 0.012, height, (x, y + height / 2, z), color)
    m.cyl(0.012, 0.012, reach, (x, y + height, z + reach / 2), color, (90, 0, 0))
    m.cyl(0.05, 0.09, 0.08, (x, y + height - 0.03, z + reach), color)
    m.cyl(0.08, 0.08, 0.005, (x, y + height - 0.072, z + reach), WHITE, emission=(1.0, 0.95, 0.8))


def mug(m, pos, color=(0.85, 0.25, 0.2)):
    m.cyl(0.04, 0.035, 0.1, (pos[0], pos[1] + 0.05, pos[2]), color)
    m.cyl(0.034, 0.034, 0.004, (pos[0], pos[1] + 0.098, pos[2]), (0.3, 0.18, 0.1))


def status_light(m, pos, color=GREEN_LED):
    m.cyl(0.02, 0.02, 0.06, (pos[0], pos[1] + 0.03, pos[2]), DARK)
    m.cyl(0.022, 0.022, 0.05, (pos[0], pos[1] + 0.085, pos[2]), color, emission=color)


# --- Stationen --------------------------------------------------------------

def intake():
    m = Model("IntakeModel")
    desk(m, 1.2, 0.7, 0.75, (0.45, 0.65, 0.85))
    monitor(m, (-0.15, 0.75, -0.2), 0.55, 0.32)
    keyboard(m, (-0.15, 0.76, 0.05))
    m.box((0.06, 0.02, 0.1), (0.12, 0.76, 0.06), DARK)  # Maus
    # Postkorb mit Auftragszetteln
    m.box((0.26, 0.05, 0.2), (-0.45, 0.775, 0.08), (0.3, 0.45, 0.7))
    m.box((0.22, 0.03, 0.16), (-0.45, 0.8, 0.08), WHITE, (0, 6, 0))
    # Telefon für die Eilaufträge
    m.box((0.18, 0.05, 0.14), (0.42, 0.775, -0.2), DARK)
    m.box((0.2, 0.04, 0.05), (0.42, 0.82, -0.23), (0.85, 0.25, 0.2))
    m.box((0.36, 0.42, 0.18), (0.38, 0.21, -0.18), DARK)  # Rechner unterm Tisch
    status_light(m, (0.48, 0.42, -0.1))
    return m


def cad():
    m = Model("CadModel")
    desk(m, 1.4, 0.7, 0.75, (0.6, 0.45, 0.8))
    monitor(m, (-0.3, 0.75, -0.2), 0.5, 0.32, yaw=10)
    monitor(m, (0.3, 0.75, -0.2), 0.5, 0.32, yaw=-10)
    keyboard(m, (-0.38, 0.76, 0.1))
    m.cyl(0.045, 0.05, 0.04, (0.42, 0.78, 0.12), (0.3, 0.3, 0.34))  # 3D-Maus
    mug(m, (0.6, 0.75, -0.1))
    m.box((0.2, 0.44, 0.42), (-0.5, 0.22, -0.1), DARK)
    return m


def milling():
    m = Model("MillingModel")
    accent = (0.3, 0.55, 0.4)
    m.box((0.86, 0.1, 0.74), (0, 0.05, 0), DARK)
    m.box((0.9, 0.72, 0.8), (0, 0.46, 0), (0.82, 0.84, 0.86))
    m.box((0.84, 0.03, 0.02), (0, 0.6, 0.41), accent)
    m.box((0.9, 0.66, 0.8), (0, 1.15, 0), accent)
    # Fräskammer hinter Glas
    m.box((0.6, 0.45, 0.02), (-0.05, 1.15, 0.405), (0.6, 0.8, 0.9), alpha=0.35)
    m.box((0.56, 0.42, 0.5), (-0.05, 1.15, 0.12), (0.2, 0.22, 0.25))
    m.cyl(0.03, 0.03, 0.18, (-0.05, 1.28, 0.2), METAL)  # Spindel
    m.cyl(0.012, 0.005, 0.06, (-0.05, 1.16, 0.2), (0.9, 0.85, 0.5))  # Fräser
    m.cyl(0.16, 0.16, 0.03, (-0.05, 1.04, 0.2), ZIRCONIA, (90, 0, 0), segments=16)  # Ronde
    m.box((0.12, 0.18, 0.02), (0.35, 1.2, 0.41), DARK)
    m.box((0.1, 0.14, 0.005), (0.35, 1.2, 0.422), SCREEN, emission=(0.2, 0.45, 0.7))
    m.box((0.04, 0.3, 0.03), (0.27, 1.15, 0.43), METAL)
    m.box((0.7, 0.04, 0.3), (0, 0.88, 0.52), (0.25, 0.25, 0.28))  # Ablage vorne
    status_light(m, (0.35, 1.48, -0.25))
    return m


def finishing():
    m = Model("FinishingModel")
    bench(m, 1.2, 0.7, 0.9, (0.9, 0.75, 0.3))
    # Absaugung mit Haube und Rohr
    m.box((0.4, 0.22, 0.28), (0.3, 1.01, -0.12), (0.55, 0.57, 0.62))
    m.box((0.36, 0.02, 0.2), (0.3, 1.0, 0.03), (0.6, 0.8, 0.9), alpha=0.4, rot=(-30, 0, 0))
    m.cyl(0.05, 0.05, 0.9, (0.3, 1.55, -0.27), STEEL)
    # Handstück im Halter, Steuergerät
    m.box((0.16, 0.06, 0.12), (-0.45, 0.93, -0.2), DARK)
    m.cyl(0.012, 0.012, 0.16, (-0.45, 1.02, -0.17), METAL, (20, 0, 0))
    lamp(m, (-0.5, 0.9, -0.28), 0.5, 0.3)
    return m


def sintering():
    m = Model("SinteringModel")
    orange = (0.85, 0.4, 0.25)
    m.box((0.96, 0.1, 0.7), (0, 0.05, 0), DARK)
    m.box((1.0, 0.75, 0.75), (0, 0.48, 0), (0.82, 0.83, 0.85))
    m.box((1.0, 0.75, 0.75), (0, 1.22, 0), orange)
    m.box((0.6, 0.5, 0.04), (0, 1.22, 0.38), (0.75, 0.35, 0.2))  # Tür
    m.box((0.36, 0.22, 0.01), (0, 1.25, 0.405), (0.95, 0.4, 0.1), emission=(0.8, 0.3, 0.05))  # Glut
    m.box((0.04, 0.3, 0.04), (0.33, 1.22, 0.42), METAL)
    m.box((0.22, 0.12, 0.02), (0.34, 0.75, 0.38), DARK)
    m.box((0.18, 0.08, 0.005), (0.34, 0.75, 0.392), (0.2, 0.9, 0.4), emission=(0.2, 0.9, 0.4))
    m.cyl(0.06, 0.06, 0.12, (-0.3, 1.66, -0.15), STEEL)  # Abzug
    m.box((1.2, 0.04, 0.3), (0, 0.88, 0.52), (0.25, 0.25, 0.28))
    return m


def glazing():
    m = Model("GlazingModel")
    bench(m, 1.4, 0.7, 0.9, (0.85, 0.5, 0.65))
    # Keramikofen: Sockel mit Brennkammer, Haube oben
    m.box((0.42, 0.22, 0.4), (0.4, 1.01, -0.08), (0.75, 0.76, 0.8))
    m.cyl(0.17, 0.19, 0.3, (0.4, 1.27, -0.08), (0.7, 0.72, 0.76), segments=12)
    m.cyl(0.08, 0.08, 0.02, (0.4, 1.12, -0.08), (1.0, 0.5, 0.15), emission=(1.0, 0.4, 0.1))
    m.box((0.14, 0.08, 0.01), (0.4, 1.0, 0.125), SCREEN, emission=(0.2, 0.45, 0.7))
    # Malfarben-Palette, Pinselbecher
    m.box((0.2, 0.01, 0.14), (-0.1, 0.905, -0.15), WHITE)
    for i, c in enumerate([(0.9, 0.85, 0.6), (0.8, 0.6, 0.4), (0.6, 0.4, 0.3), (0.95, 0.95, 0.95)]):
        m.cyl(0.018, 0.018, 0.008, (-0.17 + i * 0.045, 0.914, -0.15), c, segments=8)
    m.cyl(0.03, 0.03, 0.08, (-0.5, 0.94, -0.2), (0.6, 0.75, 0.9))
    for i in range(3):
        m.cyl(0.004, 0.004, 0.14, (-0.51 + i * 0.01, 1.0, -0.2), WOOD, (i * 6 - 6, 0, 0))
    lamp(m, (-0.62, 0.9, -0.28), 0.45, 0.25)
    return m


def shipping():
    m = Model("ShippingModel")
    bench(m, 1.4, 0.7, 0.9, (0.3, 0.7, 0.7))
    m.box((0.3, 0.2, 0.25), (0.45, 1.0, -0.12), CARDBOARD)
    m.box((0.2, 0.15, 0.2), (0.45, 1.175, -0.12), (0.78, 0.62, 0.42))
    m.box((0.31, 0.005, 0.04), (0.45, 1.1, -0.12), (0.85, 0.75, 0.5))
    m.box((0.18, 0.06, 0.12), (0.12, 0.93, -0.2), DARK)  # Etikettendrucker
    m.box((0.12, 0.005, 0.08), (0.12, 0.962, -0.17), WHITE)
    m.cyl(0.045, 0.045, 0.06, (0.62, 0.93, 0.15), (0.8, 0.2, 0.2))  # Klebeband
    lamp(m, (-0.6, 0.9, -0.28), 0.5, 0.3)  # Lupenlampe
    return m


def plaster():
    m = Model("PlasterModel")
    bench(m, 1.2, 0.7, 0.9, (0.75, 0.75, 0.72))
    # Rüttler mit Gummiauflage
    m.box((0.26, 0.08, 0.22), (0.12, 0.94, -0.12), (0.4, 0.42, 0.45))
    m.box((0.24, 0.02, 0.2), (0.12, 0.99, -0.12), (0.35, 0.55, 0.85))
    # Vakuum-Anmischgerät
    m.box((0.16, 0.06, 0.16), (0.42, 0.93, -0.15), (0.4, 0.4, 0.42))
    m.cyl(0.05, 0.05, 0.3, (0.42, 1.11, -0.2), (0.45, 0.45, 0.48))
    m.cyl(0.06, 0.05, 0.1, (0.42, 1.01, -0.1), WHITE, segments=12)
    # Gipssäcke (Superhartgips gelb, Hartgips blau), Wasserhahn
    m.box((0.16, 0.2, 0.1), (-0.52, 1.0, -0.24), (0.85, 0.8, 0.7), (0, 0, 4))
    m.box((0.1, 0.06, 0.005), (-0.52, 1.02, -0.188), (0.85, 0.7, 0.3))
    m.box((0.14, 0.18, 0.09), (-0.36, 0.99, -0.27), (0.85, 0.8, 0.7), (0, 0, -3))
    m.box((0.09, 0.05, 0.005), (-0.36, 1.0, -0.224), (0.35, 0.55, 0.85))
    m.cyl(0.015, 0.015, 0.25, (-0.18, 1.02, -0.3), METAL)
    m.cyl(0.012, 0.012, 0.12, (-0.18, 1.14, -0.24), METAL, (90, 0, 0))
    # Digitale Waage mit Anzeige, Messzylinder
    m.box((0.2, 0.03, 0.18), (-0.32, 0.915, 0.08), (0.85, 0.86, 0.88))
    m.box((0.08, 0.025, 0.005), (-0.32, 0.92, 0.172), (0.15, 0.25, 0.2), emission=(0.3, 0.8, 0.4))
    m.cyl(0.07, 0.06, 0.06, (-0.32, 0.96, 0.07), WHITE, segments=12)
    m.cyl(0.025, 0.025, 0.2, (-0.08, 1.0, 0.0), (0.85, 0.92, 0.98), alpha=0.6)
    m.cyl(0.023, 0.023, 0.08, (-0.08, 0.94, 0.0), (0.45, 0.7, 0.95), alpha=0.8)
    return m


def disinfection():
    m = Model("DisinfectionModel")
    bench(m, 1.0, 0.7, 0.9, (0.45, 0.75, 0.72))
    # Tauchbad mit Deckel und Desinfektionslösung
    m.box((0.46, 0.14, 0.32), (0.12, 0.97, -0.08), (0.82, 0.84, 0.86))
    m.box((0.42, 0.01, 0.28), (0.12, 1.035, -0.08), (0.35, 0.75, 0.65), alpha=0.75)
    m.box((0.48, 0.02, 0.33), (0.12, 1.12, -0.27), (0.75, 0.88, 0.9), (-70, 0, 0), alpha=0.6)
    # Sprühflasche, Küchenwecker, Papierrolle
    m.cyl(0.03, 0.035, 0.16, (-0.3, 0.98, -0.2), (0.3, 0.6, 0.9))
    m.box((0.03, 0.04, 0.06), (-0.3, 1.08, -0.18), WHITE)
    m.cyl(0.035, 0.04, 0.05, (-0.32, 0.925, 0.1), (0.95, 0.8, 0.2))
    m.cyl(0.05, 0.05, 0.22, (-0.12, 0.96, -0.24), WHITE, (0, 0, 90))
    return m


def trimmer():
    m = Model("TrimmerModel")
    bench(m, 1.2, 0.7, 0.9, (0.4, 0.55, 0.7))
    # Nasstrimmer: Gehäuse, Schleifscheibe, Spritzschutz, Auflagetisch, Wasserschlauch
    m.box((0.42, 0.34, 0.36), (0.05, 1.07, -0.12), (0.35, 0.5, 0.62))
    m.cyl(0.15, 0.15, 0.03, (0.05, 1.12, 0.075), (0.62, 0.64, 0.67), (90, 0, 0), segments=16)
    m.cyl(0.06, 0.06, 0.035, (0.05, 1.12, 0.08), STEEL, (90, 0, 0))
    m.box((0.36, 0.2, 0.01), (0.05, 1.14, 0.11), (0.8, 0.9, 0.95), alpha=0.4)
    m.box((0.3, 0.02, 0.16), (0.05, 0.98, 0.17), METAL, (8, 0, 0))
    m.cyl(0.012, 0.012, 0.3, (0.3, 1.2, -0.05), (0.3, 0.5, 0.85), (0, 0, 30))
    m.cyl(0.03, 0.03, 0.85, (0.24, 0.45, -0.22), DARK)
    status_light(m, (-0.22, 0.91, 0.05))
    # Getrimmte Modelle
    for i in range(3):
        m.box((0.09, 0.04, 0.07), (-0.42 + i * 0.11, 0.92, -0.2), PLASTER)
    return m


def model_bench():
    m = Model("ModelModel")
    bench(m, 1.2, 0.7, 0.9, (0.66, 0.5, 0.34))
    # Arbeitslampe und Handstück zum Freilegen
    lamp(m, (0.42, 0.9, -0.25))
    m.cyl(0.012, 0.016, 0.16, (0.32, 0.92, 0.12), (0.85, 0.85, 0.87), (0, 0, 80))
    # Bügelsäge
    m.box((0.26, 0.015, 0.015), (0.05, 0.93, -0.1), METAL)
    m.box((0.015, 0.1, 0.015), (-0.07, 0.975, -0.1), STEEL)
    m.box((0.015, 0.1, 0.015), (0.17, 0.975, -0.1), STEEL)
    m.box((0.26, 0.015, 0.015), (0.05, 1.02, -0.1), STEEL)
    # Pindrill, fertige Modelle
    m.box((0.12, 0.08, 0.12), (-0.5, 0.94, -0.2), (0.85, 0.85, 0.87))
    m.cyl(0.01, 0.01, 0.12, (-0.5, 1.04, -0.2), METAL)
    for i in range(2):
        m.box((0.09, 0.04, 0.07), (-0.15 + i * 0.12, 0.92, -0.25), PLASTER)
    return m


def lab_scanner():
    m = Model("LabScannerModel")
    bench(m, 1.2, 0.7, 0.9, (0.55, 0.6, 0.68))
    m.box((0.4, 0.36, 0.36), (0.25, 1.08, -0.1), (0.92, 0.92, 0.94))
    m.box((0.26, 0.2, 0.02), (0.25, 1.06, 0.08), (0.12, 0.12, 0.15))
    m.cyl(0.06, 0.06, 0.02, (0.25, 0.99, -0.02), (0.4, 0.42, 0.45), segments=12)  # Drehteller
    m.box((0.04, 0.04, 0.02), (0.4, 1.22, 0.085), (0.2, 0.8, 0.95), emission=(0.2, 0.8, 0.95))
    monitor(m, (-0.45, 0.9, -0.22), 0.34, 0.22, yaw=15)
    return m


def printer():
    m = Model("PrinterModel")
    bench(m, 1.2, 0.7, 0.9, (0.3, 0.32, 0.36))
    m.box((0.4, 0.18, 0.4), (0.32, 0.99, -0.12), (0.2, 0.2, 0.22))
    m.box((0.36, 0.42, 0.36), (0.32, 1.29, -0.12), (1.0, 0.5, 0.1), alpha=0.6)
    m.box((0.22, 0.02, 0.18), (0.32, 1.42, -0.12), METAL)  # Bauplattform
    m.box((0.12, 0.06, 0.01), (0.32, 1.0, 0.085), SCREEN, emission=(0.2, 0.45, 0.7))
    for i in range(2):
        m.cyl(0.04, 0.04, 0.16, (-0.05 + i * 0.1, 0.98, -0.22), (0.2, 0.55, 0.65) if i else (0.85, 0.85, 0.88))
    return m


def curing():
    m = Model("CuringModel")
    bench(m, 1.2, 0.7, 0.9, (0.85, 0.87, 0.9))
    # Waschgerät mit Deckel
    m.box((0.26, 0.26, 0.26), (0.42, 1.03, -0.12), (0.6, 0.8, 0.95), alpha=0.6)
    m.box((0.28, 0.04, 0.28), (0.42, 1.18, -0.12), (0.3, 0.32, 0.36))
    # UV-Lichtgerät mit violettem Fenster
    m.box((0.32, 0.34, 0.32), (0.06, 1.07, -0.12), WHITE)
    m.box((0.22, 0.18, 0.02), (0.06, 1.1, 0.045), (0.55, 0.3, 0.95), emission=(0.5, 0.25, 0.95))
    return m


# --- Raumdeko ---------------------------------------------------------------

def window():
    m = Model("WindowModel")
    glass = (0.42, 0.62, 0.82)
    frame = (0.78, 0.8, 0.83)
    m.box((1.4, 1.0, 0.04), (0, 0, 0), glass, emission=(0.18, 0.3, 0.42))
    m.box((1.36, 0.3, 0.01), (0, -0.33, 0.022), (0.35, 0.6, 0.4), emission=(0.1, 0.2, 0.12))  # Bäume draußen
    for x in (-0.72, 0, 0.72):
        m.box((0.06, 1.1, 0.08), (x, 0, 0.01), frame)
    for y in (-0.52, 0.52):
        m.box((1.5, 0.06, 0.08), (0, y, 0.01), frame)
    m.box((1.5, 0.04, 0.18), (0, -0.55, 0.07), frame)  # Fensterbank
    return m


def coffee_corner():
    m = Model("CoffeeCornerModel")
    m.box((1.0, 0.85, 0.55), (0, 0.425, 0), (0.6, 0.45, 0.32))
    m.box((1.04, 0.04, 0.6), (0, 0.87, 0), WORKTOP)
    # Kaffeemaschine
    m.box((0.32, 0.42, 0.34), (-0.2, 1.1, -0.05), DARK)
    m.box((0.22, 0.12, 0.1), (-0.2, 0.96, 0.12), (0.3, 0.3, 0.33))
    m.box((0.1, 0.06, 0.005), (-0.2, 1.24, 0.123), (0.9, 0.6, 0.2), emission=(0.9, 0.6, 0.2))
    mug(m, (-0.2, 0.89, 0.15), WHITE)
    # Tassen, Keksdose
    for i, c in enumerate([(0.85, 0.25, 0.2), (0.3, 0.5, 0.8), (0.95, 0.8, 0.3)]):
        mug(m, (0.12 + i * 0.1, 0.89, -0.12), c)
    m.cyl(0.08, 0.08, 0.1, (0.3, 0.94, 0.1), (0.75, 0.3, 0.35), segments=12)
    return m


def plant():
    m = Model("PlantModel")
    m.cyl(0.18, 0.14, 0.35, (0, 0.175, 0), (0.75, 0.4, 0.28), segments=10)
    m.cyl(0.17, 0.17, 0.02, (0, 0.34, 0), (0.3, 0.22, 0.15), segments=10)
    m.cyl(0.025, 0.025, 0.5, (0, 0.6, 0), (0.35, 0.25, 0.15), segments=6)
    for pos, r in [((0, 0.95, 0), 0.28), ((0.15, 0.8, 0.05), 0.2), ((-0.13, 0.82, -0.06), 0.2), ((0.02, 1.15, 0.03), 0.18)]:
        m.sphere(r, pos, (0.3, 0.6, 0.3), segments=8)
    return m


def shelf():
    m = Model("ShelfModel")
    for x in (-0.58, 0.58):
        m.box((0.04, 1.9, 0.4), (x, 0.95, 0), METAL)
    for y in (0.08, 0.55, 1.0, 1.45, 1.88):
        m.box((1.2, 0.03, 0.4), (0, y, 0), METAL)
    colors = [(0.35, 0.55, 0.85), (0.9, 0.75, 0.3), (0.85, 0.4, 0.25), (0.3, 0.7, 0.7), (0.6, 0.45, 0.8)]
    i = 0
    for y in (0.55, 1.0, 1.45):
        for x in (-0.38, -0.08, 0.22, 0.45):
            m.box((0.22, 0.16, 0.3), (x, y + 0.095, 0), colors[i % len(colors)])
            i += 1
    for x in (-0.3, 0.1):
        m.box((0.36, 0.3, 0.34), (x, 0.245, 0), CARDBOARD)
    return m


def clock():
    m = Model("ClockModel")
    m.cyl(0.2, 0.2, 0.04, (0, 0, 0), WHITE, (90, 0, 0), segments=16)
    m.cyl(0.21, 0.21, 0.03, (0, 0, -0.01), DARK, (90, 0, 0), segments=16)
    m.box((0.02, 0.12, 0.01), (0, 0.05, 0.025), DARK)
    m.box((0.09, 0.02, 0.01), (0.04, 0, 0.028), DARK)
    for i in range(12):
        a = math.radians(i * 30)
        m.box((0.015, 0.03, 0.005), (math.sin(a) * 0.17, math.cos(a) * 0.17, 0.022), DARK, (0, 0, -i * 30))
    return m


def bin_model():
    m = Model("BinModel")
    m.cyl(0.16, 0.14, 0.45, (0, 0.225, 0), (0.3, 0.45, 0.35), segments=10)
    m.cyl(0.165, 0.165, 0.03, (0, 0.46, 0), DARK, segments=10)
    return m


def baseboard():
    """Sockelleiste für eine 1 m lange Wand (wird skaliert eingesetzt)."""
    m = Model("BaseboardModel")
    m.box((1.0, 0.08, 0.02), (0, 0.04, 0), (0.4, 0.42, 0.45))
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    for build in (intake, cad, milling, finishing, sintering, glazing, shipping, plaster, disinfection, trimmer,
                  model_bench,
                  lab_scanner, printer, curing, window, coffee_corner, plant, shelf, clock, bin_model, baseboard):
        build().write()


if __name__ == "__main__":
    main()
