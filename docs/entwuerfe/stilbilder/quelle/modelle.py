"""Baut die Modelle für die Stilbilder in Blender und exportiert sie als .glb.

Aufruf (Blender 5.2, ohne Fenster):
    blender --background --factory-startup --python modelle.py -- <Zielordner>

Alles ist Low-Poly mit Farbe pro Fläche, ohne Texturen. Vorn ist -Y, oben ist +Z (in Godot +Z und +Y).
Flächen mit dem Material "glow" leuchten im Spiel (Fenster, Laternen, Lichterkette).
"""
import math
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

OUT = sys.argv[sys.argv.index("--") + 1]

BARK = "6b4630"
LOG = "9a6238"
LOG_DARK = "7d4d2c"
CUT = "e0b67c"
PLANK = "8a5a36"
RED = "a8322a"
RED_DARK = "7e231f"
CREAM = "f0e2c8"
STONE = "7d7f88"
SNOW = "f3f6fc"
ICE = "cfe4f5"
STEEL = "b9c2cc"
IRON = "33363d"
WARM = "ffb347"


def linear(hex_color):
    """Glb-Dateien speichern Farben linear, die Angaben oben sind normale sRGB-Farben."""
    out = []
    for i in (0, 2, 4):
        c = int(hex_color[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return Vector(out)


class Model:
    """Sammelt Grundformen in einem Mesh. Jede Fläche hat ihre eigene, leicht gestreute Farbe."""

    def __init__(self, name, seed=1):
        self.name = name
        self.rng = random.Random(seed)
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new("Col")

    def add(self, part, matrix, color, jitter=0.08, smooth=False, glow=False, shade=None):
        """Hängt ein bmesh an. shade(Punkt) dunkelt je Ecke ab oder hellt auf."""
        base = linear(color)
        vmap = {v: self.bm.verts.new(matrix @ v.co) for v in part.verts}
        flip = matrix.determinant() < 0
        for f in part.faces:
            verts = [vmap[v] for v in f.verts]
            if flip:
                verts.reverse()
            try:
                face = self.bm.faces.new(verts)
            except ValueError:
                continue
            face.smooth = smooth
            face.material_index = 1 if glow else 0
            k = 1 + self.rng.uniform(-jitter, jitter)
            for loop in face.loops:
                s = k * (shade(loop.vert.co) if shade else 1)
                loop[self.col] = (min(1, base.x * s), min(1, base.y * s), min(1, base.z * s), 1)
        part.free()

    def box(self, center, size, color, rot=(0, 0, 0), bevel=0.02, wobble=0.0, **kw):
        part = bmesh.new()
        bmesh.ops.create_cube(part, size=1)
        for v in part.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if wobble:
                v.co += Vector([self.rng.uniform(-wobble, wobble) for _ in range(3)])
        if bevel:
            bmesh.ops.bevel(part, geom=part.edges[:], offset=min(bevel, min(size) * 0.45), segments=1,
                            affect='EDGES', profile=0.5)
        m = Matrix.Translation(center) @ euler(rot)
        self.add(part, m, color, **kw)

    def rod(self, a, b, r0, r1, color, sides=8, cap=None, cap_scale=0.8, **kw):
        """Stab von a nach b. Mit cap bekommen die Enden eine helle Schnittfläche."""
        a, b = Vector(a), Vector(b)
        m = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
        length = (b - a).length
        part = bmesh.new()
        bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=r0, radius2=max(r1, 0.0001), depth=length)
        self.add(part, m, color, **kw)
        if cap:
            for end, r in ((-1, r0), (1, r1)):
                disc = bmesh.new()
                bmesh.ops.create_cone(disc, cap_ends=True, segments=sides, radius1=r * cap_scale, radius2=r * cap_scale,
                                      depth=0.012)
                self.add(disc, m @ Matrix.Translation((0, 0, end * length / 2)), cap, jitter=0.05)

    def ball(self, center, r, color, scale=(1, 1, 1), u=12, v=8, rot=(0, 0, 0), smooth=True, **kw):
        part = bmesh.new()
        bmesh.ops.create_uvsphere(part, u_segments=u, v_segments=v, radius=r)
        m = Matrix.Translation(center) @ euler(rot) @ Matrix.Diagonal((*scale, 1))
        self.add(part, m, color, smooth=smooth, **{"jitter": 0.0, **kw})

    def chunk(self, center, size, color, seed=0, rough=0.25, detail=2, floor=None, **kw):
        """Unregelmäßiger Brocken: Fels oder Schneehaufen."""
        part = bmesh.new()
        bmesh.ops.create_icosphere(part, subdivisions=detail, radius=1)
        off = Vector((seed * 7.3, seed * 3.1, seed * 5.7))
        for vert in part.verts:
            n = noise.noise(vert.co * 1.4 + off)
            vert.co *= 1 + n * rough * 2
            vert.co = Vector((vert.co.x * size[0], vert.co.y * size[1], vert.co.z * size[2]))
            if floor is not None:
                vert.co.z = max(vert.co.z, floor)
        self.add(part, Matrix.Translation(center), color, **kw)

    def export(self):
        mesh = bpy.data.meshes.new(self.name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        self.bm.to_mesh(mesh)
        self.bm.free()
        for mat in ("farbe", "glow"):
            mesh.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        mesh.color_attributes.active_color_index = 0
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{self.name}.glb", use_selection=True, export_yup=True,
                                  export_vertex_color='NAME', export_vertex_color_name='Col',
                                  export_all_vertex_colors=False, export_animations=False)
        print("MODELL", self.name, len(mesh.loop_triangles) or sum(len(p.vertices) - 2 for p in mesh.polygons), "Dreiecke")


def euler(rot):
    return (Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X'))


# --- Tannen -----------------------------------------------------------------------------------------------

def fir(name, seed, height, radius, trunk, tiers, green):
    """Etagen aus gezackten, hängenden Zweigkränzen. Auf jeder liegt eine eigene, dicke Schneeschicht."""
    m = Model(name, seed)
    r = m.rng
    m.rod((0, 0, -0.4), (0, 0, trunk + height * 0.3), 0.27, 0.15, BARK, sides=7, jitter=0.12)
    for i in range(5):
        a = i * TAU / 5 + r.uniform(-0.3, 0.3)
        m.rod((math.cos(a) * 0.14, math.sin(a) * 0.14, 0.3), (math.cos(a) * 0.5, math.sin(a) * 0.5, -0.12), 0.13, 0.06,
              BARK, sides=5)
    crown = height - trunk
    for t in range(tiers):
        f = t / tiers
        spokes = max(6, 13 - t)
        z = trunk + crown * f ** 0.94
        top = min(height, z + crown / tiers * 1.75)
        big = radius * (1 - f) ** 0.85 + 0.12
        turn = r.uniform(0, TAU)
        lean = Vector((r.uniform(-0.04, 0.04), r.uniform(-0.04, 0.04), 0))
        rings = [[], [], []]
        for s in range(spokes * 2):
            a = turn + s * math.pi / spokes + r.uniform(-0.06, 0.06)
            tip = s % 2 == 0
            reach = big * (r.uniform(0.94, 1.12) if tip else r.uniform(0.66, 0.76))
            drop = -0.14 * big * r.uniform(0.7, 1.3) if tip else 0.1 * big
            direction = Vector((math.cos(a), math.sin(a), 0))
            rings[0].append(direction * reach + Vector((0, 0, z + drop)) + lean)
            rings[1].append(direction * big * (0.55 if tip else 0.47) + Vector((0, 0, z + (top - z) * 0.36)) + lean)
            rings[2].append(direction * big * 0.13 + Vector((0, 0, z + (top - z) * 0.86)) + lean)
        skirt(m, rings, Vector((0, 0, top)) + lean, green, z, big)
        snow_on_tier(m, rings, Vector((0, 0, top)) + lean, t == tiers - 1)
    m.export()


def skirt(m, rings, tip, green, z, big):
    part = bmesh.new()
    loops = [[part.verts.new(p) for p in ring] for ring in rings]
    peak = part.verts.new(tip)
    inner = part.verts.new(Vector((tip.x, tip.y, z + big * 0.22)))
    n = len(rings[0])
    for i in range(n):
        j = (i + 1) % n
        for k in range(2):
            part.faces.new((loops[k][i], loops[k][j], loops[k + 1][j], loops[k + 1][i]))
        part.faces.new((loops[2][i], loops[2][j], peak))
        part.faces.new((loops[0][j], loops[0][i], inner))

    def shade(co):
        # Innen und unten dunkel, an den Spitzen hell. Das ersetzt eine Textur.
        d = Vector((co.x, co.y)).length / big
        return 0.45 + 0.85 * min(1, d)
    m.add(part, Matrix.Identity(4), green, jitter=0.13, shade=shade)


def snow_on_tier(m, rings, tip, last):
    """Schnee: oberer Teil der Etage, etwas angehoben. Manche Zweige bleiben frei."""
    r = m.rng
    part = bmesh.new()
    n = len(rings[0])
    outer, lower, middle, top = [], [], [], []
    for i in range(n):
        reach = r.uniform(0.35, 0.8) if i % 2 == 0 else r.uniform(0.1, 0.45)
        edge = rings[1][i].lerp(rings[0][i], reach)
        out = Vector((edge.x - tip.x, edge.y - tip.y, 0)).normalized()
        lower.append(part.verts.new(edge + out * 0.015 - Vector((0, 0, 0.015))))
        outer.append(part.verts.new(edge + out * 0.05 + Vector((0, 0, 0.09))))
        middle.append(part.verts.new(rings[1][i] + out * 0.06 + Vector((0, 0, 0.12))))
        top.append(part.verts.new(rings[2][i] + out * 0.04 + Vector((0, 0, 0.07))))
    peak = part.verts.new(tip + Vector((0, 0, 0.12 if last else 0.03)))
    for i in range(n):
        j = (i + 1) % n
        part.faces.new((lower[i], lower[j], outer[j], outer[i]))
        part.faces.new((outer[i], outer[j], middle[j], middle[i]))
        part.faces.new((middle[i], middle[j], top[j], top[i]))
        part.faces.new((top[i], top[j], peak))
    m.add(part, Matrix.Identity(4), SNOW, jitter=0.03)


# --- Zentrale ---------------------------------------------------------------------------------------------

HALF_X, HALF_Y, WALL = 3.0, 2.5, 2.75
EAVE, RIDGE, ROOF_X, ROOF_Y = 2.72, 5.35, 3.75, 3.25


def cabin():
    m = Model("zentrale", 4)
    r = m.rng
    # Fundament aus Feldsteinen
    for side in range(4):
        length = HALF_X if side < 2 else HALF_Y
        x = -length
        while x < length:
            w = r.uniform(0.35, 0.65)
            c = x + w / 2
            at = {0: (c, -HALF_Y, 0.1), 1: (c, HALF_Y, 0.1), 2: (-HALF_X, c, 0.1), 3: (HALF_X, c, 0.1)}[side]
            size = (w, 0.5, 0.5) if side < 2 else (0.5, w, 0.5)
            m.box(at, size, STONE, bevel=0.08, wobble=0.04, jitter=0.2)
            x += w
    # Blockwände: Stämme liegen abwechselnd übereinander und stehen an den Ecken vor
    m.box((0, 0, 1.5), (HALF_X * 2 - 0.1, HALF_Y * 2 - 0.1, 2.5), LOG_DARK, bevel=0)
    radius = 0.175
    for i in range(8):
        z = 0.5 + i * 0.325
        for s in (-1, 1):
            over = 0.32 + r.uniform(-0.06, 0.06)
            shade = r.uniform(0.88, 1.12)
            m.rod((-HALF_X - over, s * HALF_Y, z), (HALF_X + over, s * HALF_Y, z), radius, radius, LOG, cap=CUT,
                  jitter=0.1, shade=lambda c, k=shade: k)
            m.rod((s * HALF_X, -HALF_Y - over, z + 0.16), (s * HALF_X, HALF_Y + over, z + 0.16), radius, radius, LOG,
                  cap=CUT, jitter=0.1, shade=lambda c, k=shade: k)
    # Giebel aus roten Brettern
    slope = (RIDGE - EAVE) / ROOF_X
    for s in (-1, 1):
        x = -HALF_X + 0.02
        while x < HALF_X - 0.05:
            w = 0.29
            cx = x + w / 2
            top = RIDGE - 0.16 - abs(cx) * slope - 0.12
            if top > WALL + 0.35:
                m.box((cx, s * (HALF_Y + 0.02), (WALL + 0.12 + top) / 2), (w - 0.02, 0.12, top - WALL - 0.12), RED,
                      bevel=0.012, jitter=0.12)
            x += w
        m.box((0, s * (HALF_Y + 0.06), WALL + 0.16), (HALF_X * 2 + 0.2, 0.26, 0.2), PLANK, bevel=0.03)
    roof(m, slope)
    door(m)
    for x in (-1.95, 1.95):
        window(m, (x, -HALF_Y - 0.2, 1.62), 0.0)
    for s in (-1, 1):
        window(m, (s * (HALF_X + 0.2), 0.2, 1.7), s * math.pi / 2)
    # Rundes Fenster im Giebel
    m.rod((0, -HALF_Y - 0.02, 3.95), (0, -HALF_Y - 0.17, 3.95), 0.36, 0.36, CREAM, sides=12)
    m.rod((0, -HALF_Y - 0.1, 3.95), (0, -HALF_Y - 0.19, 3.95), 0.27, 0.27, WARM, sides=12, glow=True)
    m.box((0, -HALF_Y - 0.2, 3.95), (0.05, 0.04, 0.56), CREAM, bevel=0)
    m.box((0, -HALF_Y - 0.2, 3.95), (0.56, 0.04, 0.05), CREAM, bevel=0)
    chimney(m)
    firewood(m)
    lights(m, slope)
    m.export()


def roof(m, slope):
    r = m.rng
    angle = math.atan(slope)
    length = math.hypot(ROOF_X, RIDGE - EAVE)
    for s in (-1, 1):
        mid = Vector((s * ROOF_X / 2, 0, (RIDGE + EAVE) / 2))
        # Bretter unter dem Schnee, vorn sieht man ihre Kanten
        m.box(mid, (length + 0.08, ROOF_Y * 2, 0.12), PLANK, rot=(0, s * angle, 0), bevel=0.02)
        for y in (-ROOF_Y - 0.03, ROOF_Y + 0.03):
            m.box(mid + Vector((0, y, -0.03)), (length + 0.14, 0.1, 0.27), RED_DARK, rot=(0, s * angle, 0), bevel=0.02)
        y = -ROOF_Y + 0.35
        while y < ROOF_Y:
            m.rod((s * (HALF_X - 0.2), y, EAVE + 0.38), (s * (ROOF_X - 0.02), y, EAVE - 0.14), 0.07, 0.07, LOG_DARK, sides=6)
            y += 0.72
        roof_snow(m, s, slope)
        # Eiszapfen an der Traufe
        y = -ROOF_Y + 0.1
        while y < ROOF_Y:
            size = r.uniform(0.12, 0.5) * (1 if r.random() < 0.8 else 0.3)
            top = (s * (ROOF_X + 0.03), y, EAVE - 0.05)
            m.rod(top, (top[0], y, top[2] - size), 0.045, 0.0, ICE, sides=5, jitter=0.04)
            y += r.uniform(0.12, 0.34)
    m.box((0, 0, RIDGE + 0.0), (0.3, ROOF_Y * 2, 0.12), PLANK, bevel=0.02)


def roof_snow(m, s, slope):
    """Dicke Schneedecke, die an der Traufe überhängt und zur Kante rund ausläuft."""
    part = bmesh.new()
    nu, nv = 22, 10
    grid_top, grid_low = [], []
    for i in range(nu + 1):
        y = -ROOF_Y - 0.12 + (ROOF_Y * 2 + 0.24) * i / nu
        row_top, row_low = [], []
        hang = 0.16 + 0.14 * noise.noise(Vector((y * 0.9, s * 5, 1)))
        for j in range(nv + 1):
            v = j / nv
            x = v * (ROOF_X + hang)
            z = RIDGE + 0.1 - x * slope
            edge = min(1, min(i, nu - i) / 1.6)
            lip = max(0.0, 1 - ((v - 0.72) / 0.28) ** 2) ** 0.5 if v > 0.72 else 1.0
            thick = (0.1 + 0.27 * (0.45 + 0.55 * edge) * (0.25 + 0.75 * lip))
            thick += 0.09 * noise.noise(Vector((x * 0.9, y * 0.8, s * 3)))
            row_top.append(part.verts.new((s * x, y, z + thick)))
            row_low.append(part.verts.new((s * x, y, z - 0.02 - (0.06 if j == nv else 0))))
        grid_top.append(row_top)
        grid_low.append(row_low)
    for i in range(nu):
        for j in range(nv):
            part.faces.new((grid_top[i][j], grid_top[i + 1][j], grid_top[i + 1][j + 1], grid_top[i][j + 1]))
        part.faces.new((grid_top[i][nv], grid_top[i + 1][nv], grid_low[i + 1][nv], grid_low[i][nv]))
    for j in range(nv):
        part.faces.new((grid_top[0][j], grid_top[0][j + 1], grid_low[0][j + 1], grid_low[0][j]))
        part.faces.new((grid_top[nu][j + 1], grid_top[nu][j], grid_low[nu][j], grid_low[nu][j + 1]))
    m.add(part, Matrix.Identity(4), SNOW, jitter=0.025)


def door(m):
    y = -HALF_Y - 0.2
    # Podest und Stufen
    for i in range(7):
        m.box((-0.95 + i * 0.317, y - 0.62, 0.36), (0.3, 1.3, 0.1), PLANK, bevel=0.015, jitter=0.15)
    m.box((0, y - 0.6, 0.17), (2.1, 1.2, 0.3), LOG_DARK, bevel=0.02)
    m.box((0, y - 1.45, 0.16), (1.5, 0.42, 0.22), PLANK, bevel=0.03)
    m.box((0, y - 1.46, 0.29), (1.35, 0.36, 0.06), SNOW, bevel=0.03, wobble=0.02)
    # Tür mit Rahmen, Querbrettern und Griff
    m.box((0, y + 0.02, 1.47), (1.34, 0.26, 2.2), CREAM, bevel=0.03)
    for i in range(4):
        m.box((-0.39 + i * 0.26, y - 0.1, 1.42), (0.25, 0.12, 2.0), RED, bevel=0.012, jitter=0.12)
    for z in (0.8, 2.05):
        m.box((0, y - 0.18, z), (0.98, 0.05, 0.13), IRON, bevel=0.01)
    m.ball((0.38, y - 0.23, 1.38), 0.05, "d9a441")
    m.rod((0, y - 0.19, 1.75), (0, y - 0.15, 1.75), 0.0, 0.0, RED)
    # Türkranz als Weihnachts-Touch
    for i in range(14):
        a = i * TAU / 14
        m.chunk((math.cos(a) * 0.2, y - 0.21, 1.62 + math.sin(a) * 0.2), (0.07, 0.05, 0.07), "2f6b41", seed=i, detail=1)
        if i % 4 == 0:
            m.ball((math.cos(a) * 0.2, y - 0.27, 1.62 + math.sin(a) * 0.2), 0.028, "d23b32", u=8, v=5)
    # Vordach auf zwei Pfosten
    for s in (-1, 1):
        m.rod((s * 0.98, y - 1.12, 0.3), (s * 0.98, y - 1.12, 2.62), 0.085, 0.075, LOG, sides=7)
        m.rod((s * 0.98, y - 1.12, 2.15), (s * 0.6, y - 1.12, 2.6), 0.05, 0.05, LOG_DARK, sides=6)
    m.rod((-1.25, y - 1.12, 2.68), (1.25, y - 1.12, 2.68), 0.09, 0.09, LOG, cap=CUT, sides=7)
    tilt = -0.2
    m.box((0, y - 0.55, 2.85), (2.7, 1.55, 0.1), PLANK, rot=(-tilt, 0, 0), bevel=0.02)
    part = bmesh.new()
    n, k = 12, 6
    top = [[None] * (k + 1) for _ in range(n + 1)]
    low = [[None] * (k + 1) for _ in range(n + 1)]
    for i in range(n + 1):
        for j in range(k + 1):
            u, v = i / n * 2 - 1, j / k * 2 - 1
            round_off = (1 - abs(u) ** 6) ** 0.5 * (1 - abs(v) ** 6) ** 0.5
            x, dy = u * 1.42, v * 0.85
            z = 2.9 - dy * tilt
            lift = 0.05 + 0.25 * round_off + 0.05 * noise.noise(Vector((x * 1.5, dy * 1.5, 9)))
            top[i][j] = part.verts.new((x, y - 0.55 + dy, z + lift))
            low[i][j] = part.verts.new((x, y - 0.55 + dy, z - 0.01))
    for i in range(n):
        for j in range(k):
            part.faces.new((top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]))
        part.faces.new((top[i][0], top[i + 1][0], low[i + 1][0], low[i][0]))
        part.faces.new((top[i][k], top[i + 1][k], low[i + 1][k], low[i][k]))
    for j in range(k):
        part.faces.new((top[0][j], top[0][j + 1], low[0][j + 1], low[0][j]))
        part.faces.new((top[n][j], top[n][j + 1], low[n][j + 1], low[n][j]))
    m.add(part, Matrix.Identity(4), SNOW, jitter=0.025)
    lantern(m, (0.98, y - 1.3, 2.25))


def lantern(m, at):
    x, y, z = at
    m.rod((x, y + 0.2, z + 0.24), (x, y, z + 0.24), 0.018, 0.018, IRON, sides=5)
    m.rod((x, y, z + 0.24), (x, y, z + 0.12), 0.012, 0.012, IRON, sides=5)
    m.rod((x, y, z + 0.14), (x, y, z + 0.05), 0.03, 0.12, IRON, sides=6)
    m.rod((x, y, z + 0.05), (x, y, z - 0.15), 0.075, 0.075, WARM, sides=6, glow=True)
    m.rod((x, y, z - 0.15), (x, y, z - 0.2), 0.1, 0.1, IRON, sides=6)
    for i in range(6):
        a = i * TAU / 6
        dx, dy = math.cos(a) * 0.085, math.sin(a) * 0.085
        m.rod((x + dx, y + dy, z + 0.06), (x + dx, y + dy, z - 0.16), 0.009, 0.009, IRON, sides=4)


def window(m, at, turn):
    """Fenster mit warmem Licht, Kreuz, Läden und Schnee auf dem Brett. turn dreht es auf die Seitenwand."""
    base = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z')

    def part(center, size, color, **kw):
        m.box(base @ Vector(center), size, color, rot=(0, 0, turn), **kw)
    part((0, 0.03, 0), (1.12, 0.2, 1.12), CREAM, bevel=0.03)
    part((0, -0.06, 0), (0.88, 0.06, 0.88), WARM, bevel=0, glow=True)
    part((0, -0.1, 0), (0.06, 0.05, 0.9), CREAM, bevel=0)
    part((0, -0.1, 0), (0.9, 0.05, 0.06), CREAM, bevel=0)
    part((0, -0.13, -0.6), (1.3, 0.3, 0.09), PLANK, bevel=0.02)
    part((0, -0.15, -0.5), (1.16, 0.22, 0.13), SNOW, bevel=0.055, wobble=0.02)
    for s in (-1, 1):
        for i in range(2):
            part((s * (0.66 + i * 0.17), -0.02, 0), (0.16, 0.08, 1.12), RED, bevel=0.012, jitter=0.12)
        for z in (-0.35, 0.35):
            part((s * 0.745, -0.07, z), (0.32, 0.04, 0.08), RED_DARK, bevel=0.01)


def chimney(m):
    x, y = 1.75, 0.9
    z = 3.6
    while z < 6.0:
        for dx, dy in ((-0.2, -0.2), (0.2, -0.2), (-0.2, 0.2), (0.2, 0.2)):
            m.box((x + dx, y + dy, z), (0.42, 0.42, 0.27), STONE, bevel=0.06, wobble=0.03, jitter=0.22)
        z += 0.25
    m.box((x, y, z), (1.02, 1.02, 0.14), STONE, bevel=0.04)
    m.box((x, y, z + 0.12), (0.94, 0.94, 0.16), SNOW, bevel=0.07, wobble=0.03, jitter=0.03)
    m.rod((x, y, z + 0.1), (x, y, z + 0.36), 0.16, 0.16, IRON, sides=8)


def firewood(m):
    """Brennholz an der rechten Wand, unter der Traufe."""
    r = m.rng
    x = HALF_X + 0.52
    for row in range(5):
        for i in range(8 - row % 2):
            y = -2.15 + (i + (row % 2) * 0.5) * 0.235
            rad = r.uniform(0.1, 0.125)
            m.rod((x - 0.3, y, 0.24 + row * 0.205), (x + 0.32 + r.uniform(-0.05, 0.05), y, 0.24 + row * 0.205), rad, rad,
                  BARK, sides=7, cap=CUT, jitter=0.14)
    m.box((x, -1.33, 1.32), (0.8, 1.95, 0.12), SNOW, bevel=0.05, wobble=0.03, jitter=0.03)


def lights(m, slope):
    """Lichterkette entlang des vorderen Giebels, leicht durchhängend."""
    y = -ROOF_Y - 0.14
    colors = ["ffcf6b", "ff6a4d", "ffcf6b", "7fd06a"]
    for s in (-1, 1):
        last = None
        for i in range(19):
            x = i / 18 * (ROOF_X - 0.05)
            sag = 0.1 * math.sin((i % 6) / 6 * math.pi)
            at = Vector((s * x, y, RIDGE - 0.12 - x * slope - sag))
            if last:
                m.rod(last, at, 0.01, 0.01, IRON, sides=4)
            if i % 2:
                m.ball(at - Vector((0, 0, 0.06)), 0.045, colors[(i // 2) % 4], scale=(1, 1, 1.3), u=7, v=5, glow=True)
            last = at


# --- Kleinteile -------------------------------------------------------------------------------------------

def rocks():
    for i in range(3):
        m = Model(f"fels_{i}", 20 + i)
        size = [(1.0, 0.8, 0.75), (0.8, 0.95, 1.0), (1.1, 0.9, 0.55)][i]
        part = bmesh.new()
        bmesh.ops.create_icosphere(part, subdivisions=2, radius=1)
        for v in part.verts:
            v.co *= 1 + noise.noise(v.co * 1.3 + Vector((i * 9, 2, 4))) * 0.55
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        cap = part.copy()
        m.add(part, Matrix.Identity(4), STONE, jitter=0.16)
        # Schneekappe: dieselbe Form, nur die nach oben zeigenden Flächen, etwas angehoben
        cap.normal_update()
        drop = [f for f in cap.faces if f.normal.z < 0.45]
        bmesh.ops.delete(cap, geom=drop, context='FACES')
        solid = bmesh.ops.extrude_face_region(cap, geom=cap.faces[:])
        for v in [g for g in solid["geom"] if isinstance(g, bmesh.types.BMVert)]:
            v.co += Vector((v.co.x * 0.03, v.co.y * 0.03, 0.12))
        m.add(cap, Matrix.Identity(4), SNOW, jitter=0.03)
        m.export()


def props():
    """Holzstapel, Hackklotz mit Axt, Schlitten, Zaun, Laternenpfahl, Baumstumpf."""
    m = Model("stapel", 31)
    r = m.rng
    for row in range(3):
        for i in range(5 - row):
            x = (i - (4 - row) / 2) * 0.47
            rad = r.uniform(0.21, 0.24)
            z = 0.22 + row * 0.4
            m.rod((x, -1.35 + r.uniform(-0.1, 0.1), z), (x, 1.35 + r.uniform(-0.1, 0.1), z), rad, rad * 0.94, BARK, sides=9,
                  cap=CUT, jitter=0.13)
            if row == 2 or i in (0, 4 - row):
                m.box((x, 0, z + rad * 0.93), (rad * 1.3, 2.2, 0.1), SNOW, bevel=0.045, wobble=0.03, jitter=0.03)
    for s in (-1, 1):
        for y in (-0.8, 0.8):
            m.rod((s * 1.27, y, -0.2), (s * 1.3, y, 1.0), 0.06, 0.05, LOG_DARK, sides=6)
    m.export()

    m = Model("hackklotz", 32)
    m.rod((0, 0, -0.1), (0, 0, 0.52), 0.36, 0.31, BARK, sides=10, cap=CUT, cap_scale=0.86, jitter=0.12)
    m.rod((0.06, 0, 0.56), (0.62, 0.1, 1.05), 0.028, 0.033, "b98350", sides=6)
    m.box((0.06, 0, 0.6), (0.11, 0.07, 0.34), STEEL, rot=(0, 0.85, 0.15), bevel=0.02)
    for i in range(7):
        a = r.uniform(0, TAU)
        d = r.uniform(0.5, 1.0)
        m.rod((math.cos(a) * d, math.sin(a) * d, 0.08), (math.cos(a) * d + r.uniform(-0.3, 0.3), math.sin(a) * d + 0.3, 0.1),
              0.09, 0.08, BARK, sides=4, cap=CUT)
    m.export()

    m = Model("schlitten", 33)
    for s in (-1, 1):
        pts = [Vector((s * 0.34, -0.95 + i * 0.27, 0.05)) for i in range(7)]
        pts = [Vector((s * 0.34, -1.3, 0.42)), Vector((s * 0.34, -1.24, 0.2)), Vector((s * 0.34, -1.1, 0.08))] + pts
        for a, b in zip(pts, pts[1:]):
            m.rod(a, b, 0.035, 0.035, RED, sides=6)
        for y in (-0.7, 0.0, 0.6):
            m.rod((s * 0.34, y, 0.05), (s * 0.3, y, 0.32), 0.028, 0.028, PLANK, sides=5)
    for i in range(4):
        m.box((-0.27 + i * 0.18, -0.08, 0.35), (0.16, 1.75, 0.045), "b98350", bevel=0.012, jitter=0.12)
    for x, z in ((-0.2, 0.52), (0.18, 0.52), (0.0, 0.81)):
        m.rod((x, -0.85, z), (x, 0.8, z), 0.17, 0.16, BARK, sides=9, cap=CUT, jitter=0.12)
    for y in (-0.45, 0.4):
        rope = [(-0.4, 0.34), (-0.39, 0.6), (-0.13, 0.98), (0.13, 0.98), (0.37, 0.6), (0.38, 0.34)]
        for a, b in zip(rope, rope[1:]):
            m.rod((a[0], y, a[1]), (b[0], y, b[1]), 0.022, 0.022, "d9b67c", sides=6)
    m.rod((0, -1.3, 0.42), (0.35, -2.2, 0.05), 0.014, 0.014, "c9a26a", sides=4)
    m.export()

    m = Model("zaun", 34)
    for x in (-1.2, 1.2):
        m.rod((x, 0, -0.3), (x, 0, 1.0), 0.08, 0.065, LOG_DARK, sides=7)
        m.chunk((x, 0, 1.03), (0.12, 0.12, 0.09), SNOW, seed=x, detail=1, jitter=0.03)
    for z, tilt in ((0.4, 0.03), (0.78, -0.03)):
        m.rod((-1.45, -0.08, z - tilt), (1.45, -0.08, z + tilt), 0.055, 0.05, LOG, sides=6, cap=CUT)
        m.box((0, -0.08, z + 0.065), (2.2, 0.075, 0.05), SNOW, rot=(0, -tilt * 0.7, 0), bevel=0.02, jitter=0.03)
    m.export()

    m = Model("laterne", 35)
    m.rod((0, 0, -0.3), (0, 0, 2.3), 0.08, 0.06, LOG_DARK, sides=7)
    m.rod((0, 0.0, 2.2), (0, -0.5, 2.2), 0.035, 0.03, LOG_DARK, sides=6)
    m.chunk((0, 0, 2.34), (0.13, 0.13, 0.1), SNOW, seed=3, detail=1, jitter=0.03)
    lantern(m, (0, -0.42, 1.92))
    m.export()

    m = Model("stumpf", 36)
    m.rod((0, 0, -0.2), (0, 0, 0.34), 0.38, 0.29, BARK, sides=9, cap=CUT, cap_scale=0.84, jitter=0.12)
    m.chunk((0.1, 0.05, 0.36), (0.2, 0.17, 0.07), SNOW, seed=5, detail=1, jitter=0.03)
    m.export()


# --- Elf --------------------------------------------------------------------------------------------------

def elf():
    """Der Forst-Elf aus dem Spiel (E25), nur mit runderen Formen: Helm, Gehörschutz, Warnjacke, Latzhose, Axt."""
    m = Model("elf", 41)
    orange, dark, green, skin, boot = "f08a24", "cf6a12", "2f5d4a", "f2c39a", "5b3c28"
    stripe = "f6f3e4"
    for s in (-1, 1):
        # Stiefel, Hosenbein mit Umschlag
        m.ball((s * 0.12, -0.05, 0.075), 0.1, boot, scale=(0.95, 1.55, 0.85))
        m.rod((s * 0.12, 0.0, 0.06), (s * 0.12, 0.0, 0.2), 0.085, 0.09, boot, sides=12, smooth=True, jitter=0)
        m.rod((s * 0.12, 0, 0.17), (s * 0.12, 0, 0.23), 0.105, 0.105, "e8e0cf", sides=12, smooth=True, jitter=0)
        m.rod((s * 0.12, 0, 0.21), (s * 0.1, 0, 0.5), 0.092, 0.115, green, sides=12, smooth=True, jitter=0)
    # Jacke, unten weiter. Ringe übereinander ergeben eine weiche Form.
    profile = [(0.43, 0.205), (0.47, 0.235), (0.58, 0.225), (0.72, 0.195), (0.83, 0.15), (0.88, 0.1)]
    lathe(m, profile, orange)
    for z, rad in ((0.53, 0.237), (0.67, 0.213)):
        lathe(m, [(z, rad), (z + 0.05, rad - 0.006)], stripe)
    m.box((0, -0.2, 0.62), (0.018, 0.09, 0.4), dark, rot=(-0.17, 0, 0), bevel=0)
    for s in (-1, 1):
        m.box((s * 0.1, -0.212, 0.745 - 0.0), (0.09, 0.02, 0.07), dark, rot=(-0.3, 0, s * 0.35), bevel=0.008)
    # Schal
    lathe(m, [(0.845, 0.13), (0.875, 0.165), (0.92, 0.16), (0.94, 0.12)], "b3312b")
    m.box((-0.1, -0.2, 0.77), (0.08, 0.035, 0.22), "b3312b", rot=(-0.15, 0.1, 0), bevel=0.012)
    # Linker Arm in die Hüfte, rechter Arm hält die Axt über der Schulter
    limb(m, [(0.17, 0, 0.8), (0.36, 0.03, 0.66), (0.25, -0.1, 0.52)], 0.066, orange, stripe)
    m.ball((0.24, -0.12, 0.51), 0.062, "3b3f46")
    limb(m, [(-0.17, 0, 0.8), (-0.35, -0.05, 0.64), (-0.3, -0.25, 0.74)], 0.066, orange, stripe)
    m.ball((-0.29, -0.28, 0.76), 0.066, "3b3f46")
    m.rod((-0.27, -0.42, 0.64), (-0.35, 0.36, 1.2), 0.021, 0.024, "b98350", sides=8, smooth=True, jitter=0)
    m.box((-0.35, 0.33, 1.23), (0.05, 0.13, 0.13), IRON, rot=(0.62, 0, 0), bevel=0.015)
    m.box((-0.35, 0.265, 1.345), (0.032, 0.17, 0.17), STEEL, rot=(0.62, 0, 0), bevel=0.012)
    # Kopf
    head = 1.1
    m.ball((0, 0, head), 0.205, skin, scale=(1.0, 0.95, 0.97), u=20, v=14)
    m.ball((0, -0.215, head - 0.035), 0.05, "eba47c", u=12, v=8)
    for s in (-1, 1):
        m.ball((s * 0.078, -0.178, head + 0.028), 0.036, "ffffff", scale=(0.85, 0.5, 1.1), u=12, v=8)
        m.ball((s * 0.074, -0.195, head + 0.026), 0.021, "2a1c14", scale=(0.95, 0.5, 1.15), u=10, v=8)
        m.ball((s * 0.068, -0.205, head + 0.036), 0.006, "ffffff", u=6, v=5)
        m.box((s * 0.08, -0.2, head + 0.085), (0.075, 0.02, 0.018), "8a4b22", rot=(0.0, s * 0.18, s * 0.3), bevel=0.006)
        m.ball((s * 0.12, -0.155, head - 0.05), 0.04, "ee9a7c", scale=(1, 0.45, 0.7), u=10, v=7)
        # Spitzes Ohr
        m.rod((s * 0.185, 0.0, head + 0.0), (s * 0.4, 0.05, head + 0.1), 0.058, 0.004, skin, sides=10, smooth=True, jitter=0)
        # Gehörschutz, hochgeklappt
        m.rod((s * 0.205, 0.0, head + 0.15), (s * 0.275, 0.0, head + 0.165), 0.08, 0.07, IRON, sides=14, jitter=0)
        m.rod((s * 0.275, 0.0, head + 0.165), (s * 0.285, 0.0, head + 0.167), 0.05, 0.045, "d23b32", sides=14, jitter=0)
    # Lächeln
    for i in range(17):
        a = (i - 8) / 8
        m.ball((a * 0.062, -0.186 + a * a * 0.014, head - 0.103 + a * a * 0.026), 0.0085, "7a3324", u=6, v=5)
    # Helm mit Schirm und Rippen
    lathe(m, [(head + 0.075, 0.222), (head + 0.12, 0.226), (head + 0.18, 0.205), (head + 0.235, 0.155), (head + 0.268, 0.08),
              (head + 0.276, 0.0)], orange, segments=20)
    lathe(m, [(head + 0.062, 0.215), (head + 0.066, 0.238), (head + 0.088, 0.238), (head + 0.09, 0.215)], dark, segments=20)
    m.ball((0, -0.2, head + 0.08), 0.15, dark, scale=(1.05, 0.75, 0.1), u=16, v=8, rot=(0.12, 0, 0))
    for x in (-0.07, 0, 0.07):
        m.ball((x, 0.0, head + 0.16), 0.16, dark, scale=(0.07, 1.22, 0.78 - abs(x) * 1.2), u=8, v=12)
    m.export()


def lathe(m, profile, color, segments=16):
    part = bmesh.new()
    rings = [[part.verts.new((math.cos(i * TAU / segments) * r, math.sin(i * TAU / segments) * r * 0.93, z))
              for i in range(segments)] for z, r in profile]
    for a, b in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            part.faces.new((a[i], a[j], b[j], b[i]))
    part.faces.new(list(reversed(rings[0])))
    bmesh.ops.remove_doubles(part, verts=part.verts[:], dist=0.0005)
    m.add(part, Matrix.Identity(4), color, jitter=0, smooth=True)


def limb(m, pts, r, color, stripe):
    pts = [Vector(p) for p in pts]
    for a, b in zip(pts, pts[1:]):
        m.rod(a, b, r, r * 0.95, color, sides=12, smooth=True, jitter=0)
    for p in pts[:2]:
        m.ball(p, r * 1.02, color)
    a = pts[1].lerp(pts[2], 0.35)
    b = pts[1].lerp(pts[2], 0.6)
    m.rod(a, b, r * 1.08, r * 1.06, stripe, sides=12, smooth=True, jitter=0)


# --- Gelände und Berge ------------------------------------------------------------------------------------

def ground_height(x, y):
    """Dieselbe Formel steht in stilbild.gd, damit dort Bäume und Felsen auf dem Schnee stehen."""
    d = math.hypot(x, y)
    far = min(1.0, max(0.0, (d - 5.0) / 14.0))
    h = 0.34 * math.sin(x * 0.21 + 1.3) * math.cos(y * 0.17) + 0.16 * math.sin(x * 0.53 + y * 0.37)
    return h * far


def ground():
    m = Model("schnee", 51)
    half, cells = 70.0, 170
    part = bmesh.new()
    rows = []
    for i in range(cells + 1):
        row = []
        for j in range(cells + 1):
            # In der Mitte liegen die Punkte dichter, dort steht die Kamera.
            u, v = i / cells * 2 - 1, j / cells * 2 - 1
            x = half * (0.35 * u + 0.65 * u * abs(u) * abs(u))
            y = half * (0.35 * v + 0.65 * v * abs(v) * abs(v))
            x += m.rng.uniform(-0.06, 0.06)
            y += m.rng.uniform(-0.06, 0.06)
            z = ground_height(x, y) + 0.05 * noise.noise(Vector((x * 0.9, y * 0.9, 0)))
            # Schnee ist an die Hauswand geweht
            gap = max(abs(x) - 3.1, abs(y) - 2.6)
            if 0 < gap < 1.6 and not (y < 0 and abs(x) < 1.8):
                z += 0.3 * (1 - gap / 1.6) ** 2
            p = path(x, y)
            z -= 0.13 * p
            z += 0.07 * math.exp(-((p - 0.25) / 0.18) ** 2) if 0 < p < 0.8 else 0
            row.append(part.verts.new((x, y, z)))
        rows.append(row)
    for i in range(cells):
        for j in range(cells):
            a, b, c, d = rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]
            if (i + j) % 2:
                part.faces.new((a, b, c))
                part.faces.new((a, c, d))
            else:
                part.faces.new((a, b, d))
                part.faces.new((b, c, d))
    m.add(part, Matrix.Identity(4), SNOW, jitter=0.02, shade=lambda c: 1 - 0.3 * path(c.x, c.y))
    m.export()


def path(x, y):
    """Getretener Weg von der Tür nach vorn, 0 bis 1."""
    if y > -3.6:
        return 0.0
    mid = 0.9 * math.sin((y + 3.6) * 0.22) * -1.6
    width = 0.95 + 0.15 * noise.noise(Vector((y * 0.8, 4, 4)))
    return max(0.0, 1 - (abs(x - mid) / width) ** 3)


def mountains():
    for i in range(2):
        m = Model(f"berg_{i}", 60 + i)
        part = bmesh.new()
        n = 26
        rows = []
        for a in range(n + 1):
            row = []
            for b in range(n + 1):
                x, y = a / n * 2 - 1, b / n * 2 - 1
                d = math.hypot(x, y)
                ridge = 1 - abs(noise.noise(Vector((x * 1.6 + i * 9, y * 1.6, 2)))) * 1.5
                z = max(0.0, 1 - d) ** 1.05 * (0.45 + 0.42 * ridge)
                z += 0.07 * noise.noise(Vector((x * 5, y * 5, i))) * max(0, 1 - d)
                row.append(part.verts.new((x + m.rng.uniform(-0.02, 0.02), y + m.rng.uniform(-0.02, 0.02), z)))
            rows.append(row)
        for a in range(n):
            for b in range(n):
                p, q, s, t = rows[a][b], rows[a + 1][b], rows[a + 1][b + 1], rows[a][b + 1]
                part.faces.new((p, q, s))
                part.faces.new((p, s, t))
        part.normal_update()
        base, snow = linear("5b6478"), linear(SNOW)
        steep = {f.index: f.normal.z for f in part.faces}
        # Steile Flächen zeigen Fels, flache und hohe tragen Schnee
        vmap = {v: m.bm.verts.new(v.co) for v in part.verts}
        for f in part.faces:
            face = m.bm.faces.new([vmap[v] for v in f.verts])
            height = f.calc_center_median().z
            c = snow if f.normal.z > 0.62 - height * 0.25 else base
            k = 1 + m.rng.uniform(-0.08, 0.08)
            for loop in face.loops:
                loop[m.col] = (*(min(1, v * k) for v in c), 1)
        part.free()
        m.export()


TAU = math.tau
bpy.ops.wm.read_factory_settings(use_empty=True)
fir("tanne_0", 11, 5.6, 1.6, 0.85, 8, "2f7348")
fir("tanne_1", 12, 6.8, 1.45, 1.1, 9, "2a6a4a")
fir("tanne_2", 13, 4.9, 1.75, 0.6, 7, "3a7d47")
fir("tanne_3", 14, 7.8, 1.65, 1.3, 10, "286046")
cabin()
rocks()
props()
elf()
ground()
mountains()
print("FERTIG")
