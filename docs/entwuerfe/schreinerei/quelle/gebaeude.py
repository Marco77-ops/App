"""Baut Schreinerei, Fertighaus-Werk, Möbel und Häuser aus Klötzen und rendert die Bilder für den Entwurf P5-01.

Aufruf (Blender 5.2, ohne Fenster):
    blender --background --factory-startup --python gebaeude.py -- <Zielordner> [Bildname ...]

Von Claude (Anthropic) geschrieben, ohne fremde Modelle. Werkzeugkasten und Wald kommen aus ../../maschinen/quelle/.
Hier ist rechts +X, hinten +Y, oben +Z. 1 Einheit ist 1 m.
"""
import math
import os
import random
import sys

import bpy

sys.dont_write_bytecode = True
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = ARGS[0], ARGS[1:]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "maschinen", "quelle"))
# maschinen.py rendert beim Laden, was in der Befehlszeile steht. "-" gibt es dort nicht, also nichts.
sys.argv = ["", "--", OUT, "-"]
import maschinen as m  # noqa: E402

RED, TRIM, SNOW, DARK, STEEL = "9e2926", "efe6d6", "f1f4fb", "26292e", "8c949e"
TIMBER, BEAM, GREEN, GREY, ORANGE, YELLOW = "a8713f", "5a3a24", "3c6b4a", "7d8791", "d9782d", "edbd4f"
FIR, BIRCH, PINE, OAK = "dcc090", "f1ead9", "c98a55", "6f4a2f"
LOOKS = {
    "a": {"wall": RED, "trim": TRIM, "roof": SNOW, "gate": DARK},
    "b": {"wall": TIMBER, "trim": BEAM, "roof": GREEN, "gate": DARK},
    "c": {"wall": GREY, "trim": ORANGE, "roof": "4a525b", "gate": DARK},
}


def place(x, y, z=0.0):
    """Von hier in die Welt von maschinen.py: Dort steht der Wald in Richtung +X."""
    return (y, -x, z)


def kit(x=0.0, y=0.0, turn=0.0, z=0.0):
    return m.Kit(place(x, y, z), turn - 90)


def prism(k, at, size, color, along="y"):
    """Satteldach. 'along' ist die Richtung des Firsts."""
    (x, y, z), (w, d, h) = at, size
    a, b = w / 2, d / 2
    if along == "y":
        pts = [(-a, -b, 0), (a, -b, 0), (0, -b, h), (-a, b, 0), (a, b, 0), (0, b, h)]
    else:
        pts = [(-a, b, 0), (-a, -b, 0), (-a, 0, h), (a, b, 0), (a, -b, 0), (a, 0, h)]
    mesh = bpy.data.meshes.new("dach")
    mesh.from_pydata(pts, [], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])
    mesh.update()
    o = bpy.data.objects.new("dach", mesh)
    bpy.context.collection.objects.link(o)
    o.location = (x, y, z)
    bpy.context.view_layer.objects.active = o
    return k.own(color)


# Möbel. Jedes steht mit der Mitte auf (x, y).
def chair(k, x, y, c, z=0.0):
    for dx in (-0.2, 0.2):
        for dy in (-0.2, 0.2):
            k.box((x + dx, y + dy, z + 0.23), (0.07, 0.07, 0.46), c, bevel=0.01)
        k.box((x + dx, y + 0.2, z + 0.75), (0.07, 0.07, 0.6), c, bevel=0.01)
    k.box((x, y, z + 0.48), (0.52, 0.52, 0.07), c, bevel=0.01)
    for h in (0.72, 0.95):
        k.box((x, y + 0.2, z + h), (0.44, 0.05, 0.13), c, bevel=0.01)


def table(k, x, y, c, z=0.0):
    for dx in (-0.72, 0.72):
        for dy in (-0.32, 0.32):
            k.box((x + dx, y + dy, z + 0.36), (0.12, 0.12, 0.72), c, bevel=0.01)
    k.box((x, y, z + 0.77), (1.75, 0.95, 0.11), c, bevel=0.02)
    k.box((x, y, z + 0.64), (1.5, 0.7, 0.12), c, bevel=0.01)


def cupboard(k, x, y, c, z=0.0):
    k.box((x, y, z + 0.92), (1.1, 0.55, 1.75), c, bevel=0.02)
    k.box((x, y, z + 1.84), (1.24, 0.66, 0.1), c, bevel=0.02)
    for dx in (-0.27, 0.27):
        k.box((x + dx, y - 0.29, z + 1.2), (0.48, 0.05, 1.0), c, bevel=0.02)
        k.box((x + dx, y - 0.29, z + 0.36), (0.48, 0.05, 0.5), c, bevel=0.02)
        k.box((x + dx * 0.3, y - 0.34, z + 1.15), (0.05, 0.05, 0.2), DARK, bevel=0)


def horse(k, x, y, c, z=0.0):
    """Schaukelpferd, von der Seite gesehen."""
    for dy in (-0.2, 0.2):
        for i in range(6):
            a, b = math.radians(-125 + i * 11.7), math.radians(-125 + (i + 1) * 11.7)
            r, cz = 1.25, 1.3
            k.beam((x + r * math.cos(a), y + dy, z + cz + r * math.sin(a)), (x + r * math.cos(b), y + dy, z + cz + r * math.sin(b)), 0.09, "b5402f")
        for dx in (-0.32, 0.32):
            k.beam((x + dx * 1.25, y + dy, z + 0.12), (x + dx * 0.85, y + dy * 0.7, z + 0.62), 0.1, c)
    k.box((x, y, z + 0.76), (0.9, 0.36, 0.36), c, bevel=0.06)
    k.beam((x + 0.34, y, z + 0.8), (x + 0.56, y, z + 1.3), 0.26, c)
    k.box((x + 0.7, y, z + 1.3), (0.46, 0.22, 0.24), c, rot=(0, 18, 0), bevel=0.05)
    k.box((x + 0.36, y, z + 1.2), (0.1, 0.1, 0.5), DARK, rot=(0, 22, 0), bevel=0)
    k.beam((x - 0.44, y, z + 0.85), (x - 0.66, y, z + 0.45), 0.1, DARK)
    k.box((x - 0.02, y, z + 0.97), (0.36, 0.4, 0.07), "b5402f", bevel=0.02)
    for dy in (-0.115, 0.115):
        k.box((x + 0.74, y + dy, z + 1.35), (0.05, 0.02, 0.05), DARK, bevel=0)


def boards(k, x, y, c=FIR, rows=6, z=0.0, turn=0.0):
    for i in range(rows):
        k.box((x, y, z + 0.1 + i * 0.15), (2.4, 1.1, 0.11), c if i % 2 else "c9ab78", bevel=0.01)


def elf(k, x, y, z=0.0, tool=False):
    for dx in (-0.11, 0.11):
        k.box((x + dx, y, z + 0.2), (0.15, 0.2, 0.4), "4a3a2c", bevel=0.02)
    m.elf(k, x, y, z + 0.3)
    for dx in (-0.3, 0.3):
        k.box((x + dx, y - 0.1, z + 0.68), (0.12, 0.3, 0.14), "2f7d4a", rot=(20, 0, 0), bevel=0.02)
    for dx in (-0.08, 0.08):
        k.box((x + dx, y - 0.19, z + 1.1), (0.05, 0.02, 0.06), DARK, bevel=0)
    if tool:
        k.beam((x + 0.3, y - 0.25, z + 0.7), (x + 0.3, y - 0.45, z + 1.15), 0.05, m.BARK)
        k.box((x + 0.3, y - 0.46, z + 1.17), (0.12, 0.26, 0.12), STEEL, bevel=0.01)


# Gebäude. Vorn ist -Y.
def workshop(k, look="a"):
    """Schreinerei: breit und niedrig, vorn offen mit Werkbank, darüber ein Schild mit einem Stuhl."""
    c = LOOKS[look]
    k.box((0, 1.9, 1.5), (6.0, 0.2, 3.0), c["wall"], bevel=0)
    for x in (-2.9, 2.9):
        k.box((x, 0, 1.5), (0.2, 3.58, 3.0), c["wall"], bevel=0)
    k.box((-2.3, -1.9, 1.5), (1.4, 0.2, 3.0), c["wall"], bevel=0)
    k.box((2.3, -1.9, 1.5), (1.4, 0.2, 3.0), c["wall"], bevel=0)
    k.box((0, -1.9, 2.7), (3.2, 0.2, 0.6), c["wall"], bevel=0)
    k.box((0, 0, 0.05), (5.8, 3.8, 0.1), "8a6a48", bevel=0)
    for x in (-1.65, 1.65):
        k.box((x, -2.02, 1.25), (0.2, 0.14, 2.5), c["trim"], bevel=0.01)
    k.box((0, -2.04, 2.5), (3.52, 0.14, 0.22), c["trim"], bevel=0.01)
    if look == "c":
        k.box((0, 0, 3.15), (6.5, 4.6, 0.35), c["roof"], bevel=0.02)
        k.box((0, 0, 3.37), (6.3, 4.4, 0.12), SNOW, bevel=0.02)
    else:
        prism(k, (0, 0, 3.0), (6.8, 5.0, 1.7), c["roof"], "x")
        if look == "b":
            for x in (-2.98, 2.98):
                k.box((x, -1.98, 1.5), (0.24, 0.24, 3.0), c["trim"], bevel=0.02)
            prism(k, (0, 0.05, 3.75), (6.85, 2.9, 1.0), SNOW, "x")
    k.box((1.9, 0.9, 4.4), (0.5, 0.5, 1.7), DARK)
    # Werkbank mit einem halbfertigen Stuhl
    k.box((0, 0.3, 0.9), (2.4, 0.9, 0.14), "b98a52", bevel=0.01)
    for x in (-1.0, 1.0):
        k.box((x, 0.3, 0.45), (0.16, 0.7, 0.9), "8f653a", bevel=0.01)
    chair(k, 0.5, 0.3, FIR, 0.95)
    # Schild
    k.box((-2.3, -2.08, 2.15), (1.05, 0.1, 1.05), c["trim"], bevel=0.02)
    ink = DARK if look != "b" else FIR
    for args in (((-2.5, 2.2), (0.09, 0.75)), ((-2.3, 2.08), (0.5, 0.09)), ((-2.1, 1.9), (0.09, 0.4))):
        (x, z), (w, h) = args
        k.box((x, -2.15, z), (w, 0.05, h), ink, bevel=0)


def hall(k, look="a", gantry=True):
    """Fertighaus-Werk: hohe Halle mit großem Tor, davor ein gelber Portalkran über dem Bauplatz."""
    c = LOOKS[look]
    k.box((0, 3.0, 2.4), (11.0, 0.2, 4.8), c["wall"], bevel=0)
    for x in (-5.4, 5.4):
        k.box((x, 0, 2.4), (0.2, 5.78, 4.8), c["wall"], bevel=0)
    for x in (-4.3, 4.3):
        k.box((x, -3.0, 2.4), (2.4, 0.2, 4.8), c["wall"], bevel=0)
    k.box((0, -3.0, 4.45), (6.2, 0.2, 0.7), c["wall"], bevel=0)
    k.box((0, 0, 0.04), (10.8, 5.8, 0.08), "6d6a66", bevel=0)
    for x in (-3.15, 3.15):
        k.box((x, -3.12, 2.1), (0.26, 0.16, 4.2), c["trim"], bevel=0.01)
    k.box((0, -3.14, 4.25), (6.58, 0.16, 0.28), c["trim"], bevel=0.01)
    if look == "c":
        k.box((0, 0, 4.98), (11.6, 6.6, 0.4), c["roof"], bevel=0.02)
        k.box((0, 0, 5.22), (11.4, 6.4, 0.12), SNOW, bevel=0.02)
        k.box((0, -3.1, 3.75), (6.2, 0.1, 0.8), ORANGE, bevel=0)
    else:
        # Der Giebel zeigt nach vorn wie beim Sägewerk.
        prism(k, (0, 0, 4.8), (11.0, 6.0, 2.3), c["wall"], "y")
        for side in (-1, 1):
            k.beam((side * 6.0, 0, 4.65), (0, 0, 7.25), 0.05, c["roof"])
            tilt = math.degrees(math.atan2(2.4, 5.7))
            k.box((side * 2.95, 0, 6.1), (6.4, 6.9, 0.28), c["roof"], rot=(0, side * tilt, 0), bevel=0.02)
    if look == "b":
        for x in (-5.45, 5.45):
            k.box((x, -3.05, 2.4), (0.3, 0.3, 4.8), c["trim"], bevel=0.02)
    # Schild mit Haus, an der flachen Halle links neben dem Tor
    sx, sz = (-4.3, 3.2) if look == "c" else (0, 5.75)
    k.box((sx, -3.12, sz), (1.7, 0.1, 1.3), c["trim"], bevel=0.02)
    ink = DARK if look != "b" else FIR
    k.box((sx, -3.2, sz - 0.25), (0.75, 0.05, 0.5), ink, bevel=0)
    prism(k, (sx, -3.2, sz), (1.1, 0.05, 0.45), ink, "y")
    if gantry:
        crane(k)


def crane(k, y=-7.0, hook=3.0):
    for x in (-4.6, 4.6):
        for dy in (-1.5, 1.5):
            k.beam((x, y + dy, 0.1), (x * 0.97, y + dy * 0.25, 5.6), 0.24, YELLOW)
        k.box((x, y, 0.2), (0.4, 3.7, 0.3), DARK, bevel=0.03)
    k.box((0, y, 5.75), (10.2, 0.5, 0.5), YELLOW, bevel=0.03)
    k.box((0, y, 5.35), (0.9, 0.8, 0.4), DARK, bevel=0.03)
    if hook:
        k.rod((0, y, 5.3), (0, y, hook), 0.04, STEEL)


WALL, POST = "dcc193", "a07a52"


def house(k, step=4, x=0.0, y=0.0, z=0.0, wall=WALL, door="2f6b4a"):
    """Kleines Fertighaus, 4,6 x 3,6 m. Stufen: 1 Boden, 2 Wände, 3 Dach, 4 fertig."""
    k.box((x, y, z + 0.12), (4.8, 3.8, 0.24), POST, bevel=0.02)
    for i in range(12):
        k.box((x - 2.2 + i * 0.4, y, z + 0.27), (0.37, 3.7, 0.07), FIR if i % 2 else "cdb07e", bevel=0)
    if step < 2:
        return
    top = 2.35
    for sx in (-2.2, 2.2):
        for sy in (-1.7, 1.7):
            k.box((x + sx, y + sy, z + 0.3 + top / 2), (0.22, 0.22, top), POST, bevel=0.01)
    k.box((x, y + 1.7, z + 0.3 + top / 2), (4.3, 0.14, top), wall, bevel=0)
    for sx in (-2.2, 2.2):
        k.box((x + sx, y, z + 0.3 + top / 2), (0.14, 3.3, top), wall, bevel=0)
    # Vorn: Tür links, Fenster rechts als Öffnungen
    for cx, w in ((-1.98, 0.36), (-0.25, 1.1), (1.92, 0.5)):
        k.box((x + cx, y - 1.7, z + 0.3 + (top - 0.5) / 2), (w, 0.14, top - 0.5), wall, bevel=0)
    k.box((x, y - 1.7, z + 2.4), (4.3, 0.14, 0.5), wall, bevel=0)
    k.box((x + 1.0, y - 1.7, z + 0.75), (1.5, 0.14, 0.9), wall, bevel=0)
    if step < 3:
        return
    if step == 3:
        for i in range(6):
            yy = y - 1.75 + i * 0.7
            for s in (-1, 1):
                k.beam((x + s * 2.6, yy, z + 2.5), (x, yy, z + 4.05), 0.13, POST)
        k.beam((x, y - 1.95, z + 4.05), (x, y + 1.95, z + 4.05), 0.14, POST)
        tilt = math.degrees(math.atan2(1.6, 2.6))
        k.box((x + 1.38, y, z + 3.36), (3.1, 4.1, 0.12), "b5402f", rot=(0, tilt, 0), bevel=0.01)
        return
    prism(k, (x, y, z + 2.62), (4.4, 3.45, 1.5), wall, "y")
    tilt = math.degrees(math.atan2(1.62, 2.65))
    for s in (-1, 1):
        k.box((x + s * 1.38, y, z + 3.38), (3.2, 4.2, 0.14), "b5402f", rot=(0, s * tilt, 0), bevel=0.01)
        k.box((x + s * 1.3, y, z + 3.52), (2.7, 4.05, 0.12), SNOW, rot=(0, s * tilt, 0), bevel=0.01)
    k.box((x + 1.1, y + 0.8, z + 4.0), (0.45, 0.45, 1.3), "8c5548", bevel=0.02)
    k.box((x - 1.3, y - 1.72, z + 1.25), (0.95, 0.1, 1.85), door, bevel=0.01)
    k.box((x + 1.0, y - 1.68, z + 1.68), (1.35, 0.08, 0.95), "f6d27a", bevel=0)
    for args in (((1.0, 1.68), (0.07, 0.95)), ((1.0, 1.68), (1.35, 0.07)), ((1.0, 2.19), (1.55, 0.1)), ((1.0, 1.17), (1.55, 0.1)), ((0.28, 1.68), (0.1, 1.1)), ((1.72, 1.68), (0.1, 1.1))):
        (cx, cz), (w, h) = args
        k.box((x + cx, y - 1.76, z + cz), (w, 0.08, h), TRIM, bevel=0)


def lowloader(k, loaded=True):
    """Tieflader, fährt nach rechts (+X)."""
    k.box((-1.5, 0, 0.75), (8.0, 2.4, 0.3), DARK, bevel=0.03)
    k.box((3.4, 0, 0.85), (2.6, 1.6, 0.4), DARK, bevel=0.03)
    for x in (-4.6, -3.5, 2.9, 4.6):
        for y in (-1.05, 1.05):
            k.rod((x, y - 0.22, 0.5), (x, y + 0.22, 0.5), 0.5, DARK, sides=14)
            k.rod((x, y, 0.5), (x, y + math.copysign(0.25, y), 0.5), 0.24, STEEL, sides=10)
    k.box((4.3, 0, 1.5), (1.9, 2.2, 1.0), "2d5f94", bevel=0.05)
    k.box((4.2, 0, 2.4), (1.6, 2.1, 0.9), m.GLASS, bevel=0.03)
    for x in (3.45, 4.95):
        for y in (-1.0, 1.0):
            k.box((x, y, 2.4), (0.12, 0.12, 0.95), "2d5f94", bevel=0)
    k.box((4.2, 0, 2.95), (1.9, 2.25, 0.16), "2d5f94", bevel=0.03)
    m.elf(k, 4.3, 0, 1.75)
    if loaded:
        house(k, 4, -1.7, 0, 0.9)


def sign(k, x, y, lines, z=0.0):
    """Bautafel mit Balken: So viel ist schon da."""
    for dx in (-0.75, 0.75):
        k.box((x + dx, y, z + 0.8), (0.12, 0.12, 1.6), m.BARK, bevel=0.01)
    k.box((x, y - 0.05, z + 1.4), (1.9, 0.1, 1.15), TRIM, bevel=0.02)
    for i, share in enumerate(lines):
        cz = z + 1.65 - i * 0.48
        k.box((x, y - 0.12, cz), (1.5, 0.04, 0.24), "9c968a", bevel=0)
        if share:
            k.box((x - 0.75 + 0.75 * share, y - 0.15, cz), (1.5 * share, 0.04, 0.24), "3f8f57", bevel=0)


def stage(seed=11, spots=70, clear=9.0, depth=9.0):
    """Neue Welt, die Sonne steht schräg hinter der Kamera, damit man die Fronten sieht."""
    m.world()
    bpy.data.objects["sun"].rotation_euler.z = math.radians(-50)
    m.forest(seed, spots, lambda wx, wy: wx < depth and abs(wy) < clear, near=1)


def shoot(name, eye, look, size=(960, 540), fov=50):
    m.shoot(name, place(*eye), place(*look), size, fov)


def goods(name):
    """Vor der Schreinerei: Bretterstapel links, davor, was sie baut."""
    stage(11, 60, 9, 11)
    workshop(kit(0, 5.2))
    k = kit()
    wood = {"moebel_tanne": FIR, "moebel_birke": BIRCH, "moebel_kiefer": PINE, "moebel_eiche": OAK}.get(name, FIR)
    boards(kit(-3.3, 2.0, 12), 0, 0, wood)
    elf(k, 2.6, 1.9, tool=True)
    if name == "moebel_a":
        for i, c in enumerate((FIR, BIRCH, PINE, OAK)):
            chair(kit(-1.35 + i * 0.95, 0.1, 20), 0, 0, c)
    elif name in ("moebel_stuhl", "moebel_birke"):
        for x, y, t in ((-0.7, 0.2, 25), (0.35, 0.0, -10), (1.3, 0.4, -30)):
            chair(kit(x, y, t), 0, 0, wood)
    elif name in ("moebel_tisch", "moebel_eiche"):
        table(kit(0.3, 0.1, 12), 0, 0, wood)
    elif name in ("moebel_schrank", "moebel_kiefer"):
        cupboard(kit(0.3, 0.3, 14), 0, 0, wood)
    else:
        horse(kit(0.2, 0.1, 10), 0, 0, wood)
    shoot(name, (0.5, -4.9, 1.9), (0.2, 1.0, 1.0), fov=52)


def building(step):
    """Das Haus wächst auf dem Hof. Bild 5: Der Tieflader holt es."""
    stage(23, 75, 13, 14)
    k = kit(0, 8.5)
    hall(k, gantry=False)
    crane(k, hook={2: 4.2, 3: 5.0}.get(step, 4.6))
    yard = kit(0, 1.5)
    shares = {1: (0.25, 0), 2: (0.6, 0), 3: (1, 0.25), 4: (1, 1)}.get(step)
    if step < 5:
        sign(kit(4.6, -1.7, -8), 0, 0, shares)
    if step == 5:
        lowloader(kit(0.5, -0.4, 3))
        elf(k, 3.6, -7.6)
        elf(k, 2.8, -7.9)
    else:
        house(yard, step)
        elf(yard, -3.3, -2.2, tool=True)
        elf(yard, 3.0, -1.6, tool=step < 4)
        if step < 4:
            boards(kit(-5.4, 0.4, 10), 0, 0, rows={1: 8, 2: 5, 3: 3}[step])
        if step == 2:
            yard.box((0, 0.0, 3.6), (3.6, 0.14, 1.1), WALL, bevel=0)
            for s in (-1.4, 1.4):
                yard.rod((s, 0, 4.1), (0, 0, 5.3), 0.03, STEEL)
        if step == 3:
            chair(kit(4.3, 0.6, 30), 0, 0, FIR)
            table(kit(5.7, 0.9, 10), 0, 0, FIR)
    shoot(f"haus_{step}", (2.6, -12.8, 6.6), (0.1, 2.5, 2.3), fov=52)


def gate():
    stage(23, 75, 13, 14)
    hall(kit(0, 8.5), gantry=False)
    k = kit(0, 3.6)
    for i in range(9):
        k.rod((-2.6, -3.0 + i * 0.85, 0.15), (2.6, -3.0 + i * 0.85, 0.15), 0.13, STEEL)
    for x in (-2.7, 2.7):
        k.box((x, 0.4, 0.15), (0.14, 7.4, 0.3), DARK, bevel=0)
    house(kit(0, 3.6, z=0.28), 4)
    elf(kit(-4.0, 0.2), 0, 0)
    shoot("haus_tor", (2.6, -12.8, 6.6), (0.1, 2.5, 2.3), fov=52)


def hammer():
    stage(23, 75, 13, 14)
    k = kit(0, 8.5)
    hall(k, gantry=False)
    crane(k)
    house(kit(0, 1.5), 3)
    # Ein Brett zum Annageln und der Hammer in der Hand des Spielers
    k = kit(0.2, -3.2)
    k.box((-0.1, 2.75, 1.55), (1.7, 0.08, 0.3), FIR, bevel=0.01)
    for x in (-0.75, 0.55):
        k.rod((x, 2.62, 1.55), (x, 2.75, 1.55), 0.035, "f2c24f")
    k.beam((0.72, 0.55, 1.05), (0.42, 1.0, 1.62), 0.06, m.BARK)
    k.box((0.41, 1.02, 1.66), (0.13, 0.36, 0.13), STEEL, bevel=0.02)
    k.box((0.76, 0.5, 1.0), (0.17, 0.26, 0.17), "3d5a80", rot=(40, 0, 0), bevel=0.03)
    shoot("haus_hammer", (0.2, -3.9, 1.75), (0.1, 1.5, 1.75), fov=68)


def village():
    stage(37, 60, 18, 24)
    rng = random.Random(3)
    for x, y, t, w, d in ((-6.2, 3.5, 22, WALL, "2f6b4a"), (0.2, 7.0, 4, "c29a6c", "9e2926"), (6.8, 4.2, -20, "ead9b8", "2d5f94"), (-8.5, 13.0, 16, "c29a6c", "2d5f94"), (7.6, 14.0, -12, WALL, "9e2926")):
        house(kit(x, y, t), 4, wall=w, door=d)
    k = kit()
    for x, y in ((-1.6, 0.6), (2.6, 1.6), (0.9, 0.2), (-3.0, 2.4)):
        elf(k, x, y)
    for _ in range(16):
        x, y = rng.uniform(-11, 11), rng.uniform(-4, 1.2)
        if abs(x - 0.5) > 2.6:
            m.stump(place(x, y))
    shoot("dorf", (0.6, -10.5, 5.0), (0.2, 5.0, 1.6), fov=54)


def looks(look):
    m.world("e9dccb", 0.9)
    bpy.data.objects["sun"].rotation_euler.z = math.radians(-50)
    workshop(kit(-7.4, 0.0, 10), look)
    hall(kit(3.6, 3.5, -4), look)
    house(kit(3.1, -3.4, -4), 2)
    elf(kit(-5.0, -3.4), 0, 0)
    shoot(f"aussehen_{look}", (-1.2, -26.0, 7.6), (-0.4, 0.5, 2.9), (900, 560), 46)


JOBS = {
    **{n: (lambda n=n: goods(n)) for n in ("moebel_a", "moebel_stuhl", "moebel_tisch", "moebel_schrank", "moebel_tanne", "moebel_birke", "moebel_kiefer", "moebel_eiche")},
    **{f"haus_{i}": (lambda i=i: building(i)) for i in range(1, 6)},
    "haus_tor": gate, "haus_hammer": hammer, "dorf": village,
    **{f"aussehen_{c}": (lambda c=c: looks(c)) for c in "abc"},
}
for job, run in JOBS.items():
    if not ONLY or job in ONLY:
        run()
