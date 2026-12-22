"""Baut Harvester, Skidder und Rückewagen aus einfachen Klötzen und rendert die Bilder für den Entwurf P5-02.

Aufruf (Blender 5.2, ohne Fenster):
    blender --background --factory-startup --python maschinen.py -- <Zielordner> [Bildname ...]

Von Claude (Anthropic) geschrieben, ohne fremde Modelle. Vorn ist +X, oben ist +Z, 1 Einheit ist 1 m.
"""
import math
import random
import sys

import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = ARGS[0], ARGS[1:]
GREEN, DARK, YELLOW, GLASS = "33733f", "22252a", "edbd4f", "9fcbe6"
ORANGE, RED, STEEL = "d9782d", "b5402f", "9aa3ad"
BARK, WOOD, CUT, FIR, SNOW = "6b4630", "9a6238", "e6c48c", "2f6b4a", "f1f4fb"
MATS = {}


def mat(color, rough=0.8):
    if color not in MATS:
        m = bpy.data.materials.new(color)
        m.use_nodes = True
        rgb = [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
        node = m.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value = (*lin, 1)
        node.inputs["Roughness"].default_value = rough
        if color == GLASS:
            node.inputs["Alpha"].default_value = 0.3
        MATS[color] = m
    return MATS[color]


class Kit:
    """Sammelt Teile unter einem Ursprung, damit eine Maschine als Ganzes gestellt werden kann."""

    def __init__(self, at=(0, 0, 0), turn=0.0):
        self.root = bpy.data.objects.new("kit", None)
        bpy.context.collection.objects.link(self.root)
        self.root.location = at
        self.root.rotation_euler.z = math.radians(turn)

    def own(self, color):
        o = bpy.context.object
        o.data.materials.append(mat(color))
        o.parent = self.root
        return o

    def box(self, at, size, color, rot=(0, 0, 0), bevel=0.04):
        bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=[math.radians(r) for r in rot])
        o = bpy.context.object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        if bevel:
            b = o.modifiers.new("b", "BEVEL")
            b.width, b.segments = min(bevel, min(size) * 0.3), 1
        return self.own(color)

    def rod(self, a, b, r, color, r2=None, sides=8):
        a, b = Vector(a), Vector(b)
        bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r, radius2=r if r2 is None else r2,
                                        depth=(b - a).length, location=(a + b) / 2)
        bpy.context.object.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
        return self.own(color)

    def beam(self, a, b, w, color):
        a, b = Vector(a), Vector(b)
        o = self.box((a + b) / 2, (w, w, (b - a).length), color)
        o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()

    def wheel(self, x, y, r, w=0.6):
        self.rod((x, y - w / 2, r), (x, y + w / 2, r), r, DARK, sides=14)
        side = 1 if y > 0 else -1
        self.rod((x, y, r), (x, y + side * (w / 2 + 0.03), r), r * 0.5, YELLOW, sides=10)

    def log(self, a, b, r=0.17):
        self.rod(a, b, r, WOOD)
        d = (Vector(b) - Vector(a)).normalized() * 0.01
        self.rod(Vector(b), Vector(b) + d, r * 0.85, CUT)
        self.rod(Vector(a) - d, Vector(a), r * 0.85, CUT)


def elf(k, x, y, z):
    """Der Forst-Elf am Steuer, so grob wie im Spiel."""
    k.box((x, y, z + 0.3), (0.4, 0.5, 0.6), "2f7d4a")
    k.box((x, y, z + 0.75), (0.34, 0.36, 0.34), "e8b48c")
    k.rod((x, y, z + 0.9), (x - 0.15, y, z + 1.4), 0.27, "c23b30", 0.02)


def cab(k, x, y, z, color, size=(1.5, 1.5, 1.6), driver=False):
    sx, sy, sz = size
    if driver:
        elf(k, x - 0.05, y, z + sz * 0.22 - (0.25 if sz < 1.5 else 0.05))
    k.box((x, y, z + sz * 0.2), (sx, sy, sz * 0.4), color)
    k.box((x, y, z + sz * 0.66), (sx * 0.94, sy * 0.94, sz * 0.56), GLASS)
    for px in (-1, 1):
        for py in (-1, 1):
            k.box((x + px * sx * 0.46, y + py * sy * 0.46, z + sz * 0.66), (0.1, 0.1, sz * 0.6), DARK)
    k.box((x, y, z + sz), (sx * 1.1, sy * 1.1, 0.12), DARK)
    for py in (-0.45, 0.45):
        k.box((x + sx * 0.55, y + py, z + sz + 0.02), (0.1, 0.26, 0.16), "fff0c0")


def head(k, at, along=(0, 0, 1), closed=True, turn=(1, 0, 0)):
    """Harvesterkopf: Rahmen, zwei Vorschubwalzen, Greifarme und Schwert. 'along' zeigt am Stamm entlang."""
    a = Vector(along).normalized()
    f = Vector(turn).normalized()
    s = a.cross(f).normalized()
    c = Vector(at)
    spine = c - f * 0.45
    k.beam(spine - a * 0.65, spine + a * 0.65, 0.34, YELLOW)
    gap = 0.3 if closed else 0.62
    for side in (-1, 1):
        k.rod(c + s * side * gap - a * 0.28, c + s * side * gap + a * 0.28, 0.17, DARK, sides=10)
        for off in (-0.55, 0.55):
            knee = c + s * side * (gap + 0.28) + a * off
            k.beam(spine + a * off + s * side * 0.12, knee, 0.12, STEEL)
            k.beam(knee, c + s * side * (0.1 if closed else 0.55) + f * 0.42 + a * off, 0.1, STEEL)
    k.beam(spine - a * 0.75 - s * 0.35, spine - a * 0.75 + s * 0.35, 0.16, DARK)
    k.beam(c - a * 0.78 - f * 0.3 - s * 0.05, c - a * 0.78 + f * 0.35, 0.07, STEEL)


def boom(k, points, color, thick=0.3):
    for i, (a, b) in enumerate(zip(points, points[1:])):
        k.beam(a, b, thick * (1 - 0.18 * i), color)
    for p in points[1:-1]:
        k.rod(Vector(p) - Vector((0, 0.24, 0)), Vector(p) + Vector((0, 0.24, 0)), 0.17, DARK)
    # Hydraulikzylinder unter dem ersten Stück.
    a, b = Vector(points[0]), Vector(points[1])
    k.rod(a + Vector((0.35, 0, -0.1)), a.lerp(b, 0.65) + Vector((0.2, 0, -0.25)), 0.07, STEEL)


def harvester_a(k, points=None, with_head=True, driver=False):
    """Radharvester: sechs Räder, Kabine vor dem Motor, Kran vorn."""
    k.box((-2.1, 0, 1.55), (2.4, 1.9, 1.3), GREEN)
    k.box((-3.2, 0, 1.5), (0.12, 1.5, 0.9), DARK)
    k.box((1.4, 0, 1.15), (3.6, 1.3, 0.5), GREEN)
    k.box((-0.7, 0, 1.0), (0.9, 0.9, 0.5), DARK)
    for y in (-1.15, 1.15):
        k.wheel(-2.1, y, 0.85, 0.7)
        k.wheel(0.75, y, 0.62)
        k.wheel(2.25, y, 0.62)
        k.box((1.5, y * 0.98, 1.38), (2.7, 0.62, 0.1), GREEN)
    cab(k, 0.35, 0, 1.4, GREEN, (1.6, 1.6, 1.75), driver)
    k.rod((1.95, 0, 1.3), (1.95, 0, 2.0), 0.3, DARK)
    points = points or [(1.95, 0, 2.0), (3.2, 0, 4.3), (5.6, 0, 3.6), (5.9, 0, 2.5)]
    boom(k, points, YELLOW)
    if with_head:
        head(k, Vector(points[-1]) + Vector((0.45, 0, -0.7)))


def harvester_b(k):
    """Raupenharvester: Ketten, drehbarer Aufbau, Kabine links, Ausleger rechts."""
    for y in (-1.15, 1.15):
        k.box((0, y, 0.5), (3.9, 0.65, 0.7), DARK, bevel=0.28)
        for x in (-1.5, -0.75, 0, 0.75, 1.5):
            k.rod((x, y - 0.35, 0.42), (x, y + 0.35, 0.42), 0.26, STEEL, sides=10)
    k.box((0, 0, 0.75), (2.0, 1.7, 0.4), DARK)
    k.rod((0, 0, 0.9), (0, 0, 1.15), 0.8, DARK, sides=14)
    k.box((-0.8, 0, 1.75), (2.4, 2.5, 1.2), ORANGE)
    k.box((-1.95, 0, 1.75), (0.3, 2.3, 1.0), DARK)
    cab(k, 0.95, 0.6, 1.2, ORANGE, (1.4, 1.2, 1.8))
    pts = [(0.9, -0.55, 2.0), (2.6, -0.55, 4.4), (5.2, -0.55, 3.7), (5.4, -0.55, 2.6)]
    boom(k, pts, DARK, 0.4)
    head(k, Vector(pts[-1]) + Vector((0.45, 0, -0.7)))


def harvester_c(k):
    """Kompakter Harvester: vier Räder, kurz, Kran hinter der Kabine über das Dach."""
    k.box((-0.6, 0, 1.25), (3.2, 1.4, 0.9), RED)
    k.box((1.35, 0, 1.0), (0.9, 1.2, 0.5), DARK)
    for y in (-0.95, 0.95):
        k.wheel(-1.3, y, 0.7, 0.55)
        k.wheel(1.1, y, 0.7, 0.55)
    cab(k, 0.75, 0, 1.25, RED, (1.35, 1.35, 1.6))
    k.rod((-0.7, 0, 1.6), (-0.7, 0, 2.5), 0.24, DARK)
    pts = [(-0.7, 0, 2.5), (0.4, 0, 4.1), (3.6, 0, 3.9), (3.8, 0, 2.9)]
    boom(k, pts, YELLOW, 0.24)
    head(k, Vector(pts[-1]) + Vector((0.45, 0, -0.75)))


def skidder(k, load="logs", driver=False):
    """Skidder: vier große Räder, Schild vorn, hinten ein Bogen mit Greifer. Zieht das Holz auf dem Boden."""
    k.box((1.6, 0, 1.55), (2.2, 1.3, 0.95), GREEN)
    k.box((2.72, 0, 1.55), (0.1, 1.1, 0.75), DARK)
    k.box((0.0, 0, 1.05), (2.2, 1.1, 0.5), DARK)
    k.box((-1.5, 0, 1.3), (1.5, 1.2, 0.8), GREEN)
    for y in (-1.15, 1.15):
        k.wheel(1.6, y, 0.92, 0.75)
        k.wheel(-1.5, y, 0.92, 0.75)
    cab(k, 0.0, 0, 1.4, GREEN, (1.4, 1.5, 1.7), driver)
    k.box((3.25, 0, 0.75), (0.14, 2.6, 0.85), YELLOW, rot=(0, -12, 0))
    for y in (-0.5, 0.5):
        k.beam((2.4, y, 1.1), (3.2, y, 0.75), 0.16, DARK)
        k.beam((-1.9, y, 1.5), (-2.5, y, 3.0), 0.2, YELLOW)
    k.beam((-2.5, -0.65, 3.0), (-2.5, 0.65, 3.0), 0.22, YELLOW)
    k.beam((-2.5, 0, 3.0), (-3.3, 0, 2.7), 0.2, YELLOW)
    k.rod((-3.3, 0, 2.7), (-3.3, 0, 1.9), 0.09, STEEL)
    k.box((-3.3, 0, 1.85), (0.5, 0.5, 0.3), DARK)
    for side in (-1, 1):
        k.beam((-3.3, side * 0.2, 1.8), (-3.3, side * 0.85, 1.25), 0.16, YELLOW)
        k.beam((-3.3, side * 0.85, 1.25), (-3.3, side * 0.55, 0.55), 0.14, YELLOW)
    if load == "trees":
        for i, y in enumerate((-0.5, 0, 0.5)):
            tree((-2.8, y * 0.6, 1.1 + (i % 2) * 0.25), 7.5, tilt=(-1, y * 0.35, -0.03), k=k)
    elif load:
        rng = random.Random(4)
        for i in range(15):
            y = (i % 5 - 2) * 0.27
            z = 0.95 + (i // 5) * 0.25
            far = rng.uniform(4.6, 5.4)
            k.log((-2.9 + rng.uniform(-0.2, 0.2), y, z), (-2.9 - far, y * 1.3, 0.18 + (i // 5) * 0.27), 0.14)


def forwarder(k, driver=False):
    """Der Rückewagen, wie er heute im Spiel ist, zum Vergleich."""
    k.box((0, 0, 0.85), (4.6, 1.5, 0.45), GREEN)
    for y in (-0.92, 0.92):
        for x in (1.6, -0.3, -1.6):
            k.wheel(x, y, 0.55, 0.38)
    cab(k, 1.55, 0, 1.05, GREEN, (1.3, 1.5, 1.35), driver)
    for x in (0.55, -0.8, -2.15):
        for y in (-0.8, 0.8):
            k.box((x, y, 1.7), (0.1, 0.1, 1.3), YELLOW)
    for i in range(40):
        for d in (0, 1):
            if (i // 5) < 4:
                x = 0.4 - d * 1.35
                k.log((x, (i % 5 - 2) * 0.3, 1.24 + (i // 5) * 0.28), (x - 1.3, (i % 5 - 2) * 0.3, 1.24 + (i // 5) * 0.28), 0.14)
    boom(k, [(0.78, 0, 2.3), (0.4, 0, 3.6), (-1.4, 0, 3.5), (-1.5, 0, 2.9)], YELLOW, 0.2)


def tree(at, h=7.0, seed=0, tilt=None, k=None):
    """Tanne mit Schnee. 'tilt' ist die Richtung des Stamms, sonst steht sie gerade."""
    k = k or Kit()
    base, up = Vector(at), Vector(tilt or (0, 0, 1)).normalized()
    k.rod(base, base + up * h * 0.6, 0.2, BARK, 0.12)
    for i in range(4):
        z, r = h * (0.27 + i * 0.17), h * (0.25 - i * 0.05)
        k.rod(base + up * z, base + up * (z + h * 0.29), r, FIR, 0.02, 7)
        k.rod(base + up * (z + h * 0.12), base + up * (z + h * 0.3), r * 0.6, SNOW, 0.01, 7)


def stump(at):
    k = Kit()
    k.rod(at, Vector(at) + Vector((0, 0, 0.35)), 0.22, BARK)
    k.rod(Vector(at) + Vector((0, 0, 0.35)), Vector(at) + Vector((0, 0, 0.37)), 0.19, CUT)


def forest(seed, spots, keep_out, near=8):
    """Der Wald ringsum. Drei Bäume werden gebaut, alle anderen sind Kopien davon, das spart Minuten."""
    rng = random.Random(seed)
    shapes = []
    for h in (5.8, 7.2, 8.6):
        k = Kit((0, 0, -50))
        tree((0, 0, 0), h, k=k)
        shapes.append(k.root)
    placed = []
    while len(placed) < spots:
        x, y = rng.uniform(near, 60), rng.uniform(-34, 34)
        if keep_out(x, y) or any((x - a) ** 2 + (y - b) ** 2 < 7 for a, b in placed):
            continue
        placed.append((x, y))
        shape = rng.choice(shapes)
        root = shape.copy()
        root.location, root.rotation_euler.z = (x, y, 0), rng.uniform(0, 6)
        bpy.context.collection.objects.link(root)
        for part in shape.children:
            twin = part.copy()
            twin.parent = root
            bpy.context.collection.objects.link(twin)


def flag(at):
    k = Kit(at)
    k.rod((0, 0, 0), (0, 0, 2.6), 0.05, BARK)
    k.box((0, 0.5, 2.3), (0.05, 0.95, 0.5), "d23b2f", bevel=0)


def pile(at, rows=4, wide=8, turn=0.0, posts=True):
    k = Kit(at, turn)
    for row in range(rows):
        for i in range(wide - (0 if posts else row)):
            y = (i - wide / 2) * 0.36 + (0 if posts else row * 0.18)
            k.log((-1.1, y, 0.2 + row * 0.32), (1.1, y, 0.2 + row * 0.32), 0.18)
    if posts:
        for y in (-wide * 0.18 - 0.3, wide * 0.18 - 0.05):
            for x in (-0.8, 0.8):
                k.box((x, y, 0.9), (0.14, 0.14, 1.8), BARK)


def world(sky="f0c8a8", strength=0.8):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    w = bpy.data.worlds.new("w")
    bpy.context.scene.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    rgb = [(int(sky[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
    bg.inputs[0].default_value = (*rgb, 1)
    bg.inputs[1].default_value = strength
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.color, sun.angle = 3.6, (1.0, 0.8, 0.58), 0.03
    o = bpy.data.objects.new("sun", sun)
    o.rotation_euler = (math.radians(56), 0, math.radians(28))
    bpy.context.collection.objects.link(o)
    bpy.ops.mesh.primitive_plane_add(size=400)
    bpy.context.object.data.materials.append(mat(SNOW))


def shoot(name, eye, look, size, fov=50):
    cam = bpy.data.cameras.new("c")
    cam.angle = math.radians(fov)
    o = bpy.data.objects.new("c", cam)
    o.location = eye
    o.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o)
    s = bpy.context.scene
    s.camera = o
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising, s.cycles.max_bounces = 20, True, 4
    s.render.resolution_x, s.render.resolution_y = size
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 84
    s.render.filepath = f"{OUT}/{name}.jpg"
    bpy.ops.render.render(write_still=True)


def portrait(name, build):
    world("e9dccb", 0.9)
    build(Kit())
    if build is skidder:
        shoot(name, (6.5, -12.0, 4.4), (-1.9, 0, 1.2), (900, 560), 48)
    else:
        shoot(name, (10.2, -11.2, 4.6), (1.7, 0, 1.9), (900, 560), 44)


def felling(step):
    """Der Ablauf aus der Kabine gesehen, wie im Spiel: Kabine, Kran und Kopf, davor der Baum."""
    world()
    k = Kit()
    t = Vector((7.2, 0.6, 0))
    root = (1.9, -1.0, 1.6)
    side = Vector((0, 1, 0))
    logs, done = Kit(), Kit()
    if step == 1:
        tree(t, 7.5)
        grip, along, closed = t + Vector((-1.5, -0.5, 1.6)), (0, 0, 1), False
    elif step == 2:
        tree(t, 7.5)
        grip, along, closed = t + Vector((0, 0, 1.15)), (0, 0, 1), True
        rng = random.Random(2)
        for _ in range(46):
            p = t + Vector((rng.uniform(-0.9, 0.5), rng.uniform(-1.3, 0.6), rng.uniform(0.03, 0.7)))
            k.box(p, [rng.uniform(0.05, 0.11)] * 3, CUT, bevel=0)
    elif step == 3:
        tilt = Vector((0.15, 0.8, 0.62)).normalized()
        base = t + Vector((-0.2, -0.3, 0.75))
        tree(base, 7.5, tilt=tilt)
        grip, along, closed = base + tilt * 0.8, tilt, True
    elif step == 4:
        z = 1.55
        grip, along, closed = t + Vector((-0.9, -0.4, z)), side, True
        base = t + Vector((-0.9, -2.2, z))
        k.log(base, base + side * 3.4, 0.19)
        tree(base + side * 1.9, 5.2, tilt=side)
        rng = random.Random(5)
        for _ in range(16):
            p = t + Vector((-0.9 + rng.uniform(-0.7, 0.7), rng.uniform(-0.6, 1.2), 0.12))
            k.rod(p, p + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0.25)), 0.13, FIR, 0.01, 5)
        logs.log((5.7, -1.3, 0.2), (5.7, 0.7, 0.2), 0.19)
    else:
        grip, along, closed = Vector((6.4, 2.6, 2.5)), (0, 0, 1), False
        for i in range(5):
            row, col = divmod(i, 3)
            x = 5.6 + col * 0.42 + row * 0.21
            logs.log((x, -1.2, 0.2 + row * 0.35), (x, 0.8, 0.2 + row * 0.35), 0.19)
    if step >= 2:
        stump(t) if step >= 3 else None
    tip = Vector(grip) + (Vector((-0.45, 0, 0.75)) if abs(Vector(along).z) > 0.9 else Vector((-0.45, 0, 0.5)))
    elbow = Vector((3.9, -0.6, 4.5)).lerp(Vector((tip.x, tip.y, 4.6)), 0.25)
    boom(k, [root, elbow, tip + Vector((0, 0, 0.55)), tip], YELLOW, 0.26)
    head(k, grip, along, closed)
    # Kabine: Holme, Dach und Armaturenbrett, der Blick geht vom Sitz nach vorn.
    for y in (-0.98, 0.98):
        done.box((1.15, y, 2.4), (0.1, 0.1, 2.2), DARK)
    done.box((1.1, 0, 3.12), (0.3, 2.1, 0.12), DARK)
    done.box((1.05, 0, 1.62), (0.4, 2.1, 0.22), DARK)
    done.box((1.0, 0.6, 1.82), (0.06, 0.42, 0.26), "2f8f5b")
    done.box((1.5, 0, 1.2), (1.6, 1.4, 0.3), GREEN)
    forest(11, 95, lambda x, y: x < 13 and abs(y) < 5.5)
    shoot(f"faellen_{step}", (0.0, 0, 2.35), (6.0, -0.1, 1.75), (960, 540), 72)


def scene(name):
    """Von außen: Maschine bei der Arbeit, ein Elf am Steuer."""
    world()
    if name == "elf_harvester":
        pts = [(1.95, 0, 2.0), (3.2, 0.3, 4.4), (5.6, 0.8, 3.7), (5.75, 0.8, 2.2)]
        k = Kit((0, 0, 0), 12)
        harvester_a(k, pts, with_head=False, driver=True)
        tree((6.2, 0.8, 0), 7.5, k=k)
        head(k, (6.2, 0.8, 1.35))
        for spot in ((2.4, -4.2, 0), (-3.2, -4.6, 0)):
            pile(spot, 3, 5, 15, posts=False)
        for spot in ((4.6, -3.4, 0), (0.2, -3.4, 0), (-1.2, 4.2, 0)):
            stump(spot)
        flag((5.2, -6.0, 0))
        forest(23, 85, lambda x, y: math.hypot(x - 1, y + 2) < 8.5, near=-12)
        shoot(name, (-4.5, -14.0, 4.6), (2.4, 0, 1.9), (960, 540), 52)
        return
    k = Kit((0, 0, 0), 8)
    if name == "elf_rueckewagen":
        forwarder(k, driver=True)
        pile((-3.8, 2.6, 0), 3, 5, 80, posts=False)
    else:
        skidder(k, "trees" if name == "ganze_baeume" else "logs", driver=True)
    pile((6.4, 1.6, 0), 4, 9, 98)
    for spot in ((-6, 4.5, 0), (-1, 5.5, 0), (3.5, 4.2, 0)):
        stump(spot)
    forest(31, 75, lambda x, y: y < 6.5 and x < 14, near=-22)
    shoot(name, (3.4, -13.0, 4.3), (0.1, 0, 1.9), (960, 540), 50)


JOBS = {
    "harvester_a": lambda: portrait("harvester_a", harvester_a),
    "harvester_b": lambda: portrait("harvester_b", harvester_b),
    "harvester_c": lambda: portrait("harvester_c", harvester_c),
    "skidder": lambda: portrait("skidder", skidder),
    "rueckewagen": lambda: portrait("rueckewagen", forwarder),
    **{n: (lambda n=n: scene(n)) for n in ("elf_harvester", "elf_rueckewagen", "stamm_buendel", "ganze_baeume")},
    **{f"faellen_{i}": (lambda i=i: felling(i)) for i in range(1, 6)},
}
for job, run in JOBS.items():
    if not ONLY or job in ONLY:
        run()
