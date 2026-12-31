class_name LowPoly
## Baut Low-Poly-Modelle im Code: Bäume in vier Arten und mehreren Formen, Baumstumpf, Fels, Berg.
## Jedes Modell ist ein einziges Mesh mit Farben pro Fläche und harten Kanten.
## Die Meshes werden einmal gebaut und dann von allen Bäumen geteilt.
## Später ersetzen Asset-Packs diese Datei.

const TRUNK := Color(0.4, 0.26, 0.15)
const WOOD_CUT := Color(0.78, 0.62, 0.42)
const SNOW := Color(0.96, 0.97, 0.99)
const ROCK := Color(0.47, 0.5, 0.55)
## Ob auf den Kronen Schnee liegt und die Eichen braunes Laub tragen. Ohne Winter sind alle Bäume grün. Boden und
## Schneefall hängen noch nicht daran.
const WINTER := true
## Farbe der Rinde je Baumart (Balance.TREE_KINDS), für Stämme am Boden und in jedem Stapel.
const BARK := {
	"fir": Color(0.6, 0.42, 0.23), "birch": Color(0.9, 0.88, 0.84), "pine": Color(0.74, 0.4, 0.22),
	"oak": Color(0.36, 0.26, 0.2),
}
## Gesägte Bretter und die Möbel daraus, je Baumart.
const PLANK := {
	"fir": Color("dcc090"), "birch": Color("f1ead9"), "pine": Color("c98a55"), "oak": Color("6f4a2f"),
}
const BIRCH_LEAF := Color(0.62, 0.72, 0.3)
const BIRCH_MARK := Color(0.13, 0.13, 0.14)
const PINE_LEAF := Color(0.1, 0.34, 0.33)
const PINE_FOOT := Color(0.42, 0.28, 0.2)
const OAK_LEAF := Color(0.62, 0.33, 0.16) if WINTER else Color(0.25, 0.5, 0.2)
## So viele Formen haben die Arten, die keine eigene Liste wie die Tannen haben.
const LEAFY_VARIANTS := 2
const GREENS: Array[Color] = [
	Color(0.11, 0.38, 0.22), Color(0.14, 0.44, 0.26), Color(0.09, 0.33, 0.21),
]

## Formen der Tannen: Stammhöhe, unterster Radius, Höhe und Anzahl der Etagen.
const FIR_VARIANTS: Array[Dictionary] = [
	{"trunk": 1.4, "radius": 1.5, "height": 5.2, "tiers": 3, "green": 0},
	{"trunk": 1.8, "radius": 1.2, "height": 6.4, "tiers": 4, "green": 1},
	{"trunk": 1.1, "radius": 1.8, "height": 4.6, "tiers": 3, "green": 2},
	{"trunk": 2.2, "radius": 1.3, "height": 7.4, "tiers": 5, "green": 0},
]

## Laubballen, an dem bei den übrigen Arten ein Schmuckstück hängt: Mitte, Radius und Höhe wie in _build_leafy.
const HANG_LEAVES := {
	"birch": [Vector3(0.7, 4.3, 0.2), 0.75, 1.3], "pine": [Vector3(1.45, 6.35, 0.1), 1.15, 1.15],
	"oak": [Vector3(1.95, 4.1, 0.3), 1.5, 1.9],
}

static var _cache: Dictionary = {}
static var _material: StandardMaterial3D
static var _gold_material: StandardMaterial3D

const GOLD := Color(1.0, 0.8, 0.25)


## Wie viele Formen es von dieser Baumart gibt.
static func variants(kind: String) -> int:
	return FIR_VARIANTS.size() if kind == "fir" else LEAFY_VARIANTS


## Das Modell eines Baums. "variant" darf jede Zahl sein.
static func tree(kind: String, variant: int) -> ArrayMesh:
	variant = posmod(variant, variants(kind))
	var key := "%s%d" % [kind, variant]
	if not _cache.has(key):
		_cache[key] = _build_fir(FIR_VARIANTS[variant]) if kind == "fir" else _build_leafy(kind, variant)
	return _cache[key]


## Wo an diesem Baum etwas hängen kann, am Rand der Krone. Vom Fuß des Baums aus, in der Größe des Modells.
static func hang_point(kind: String, variant: int) -> Vector3:
	variant = posmod(variant, variants(kind))
	if kind == "fir":
		# Unter der zweiten Etage, die unterste ist auf Augenhöhe und zu leicht zu übersehen.
		var shape := FIR_VARIANTS[variant]
		var level: float = 1.0 / shape["tiers"]
		return Vector3(shape["radius"] * (1.0 - level * 0.72), lerpf(shape["trunk"], shape["height"], level), 0.0)
	var leaves: Array = HANG_LEAVES[kind]
	var middle: Vector3 = leaves[0] * _stretch(variant)
	var out := Vector3(middle.x, 0.0, middle.z).normalized()
	return middle + out * leaves[1] * 0.92 + Vector3.DOWN * leaves[2] * 0.3


## Die zweite Form der Laubbäume ist gespiegelt und etwas höher.
static func _stretch(variant: int) -> Vector3:
	return Vector3(1.0 if variant % 2 == 0 else -1.0, 1.0 + 0.12 * variant, 1.0)


## Material in der Farbe der Rinde. Alle Stämme einer Art teilen es sich.
static func bark_material(kind: String) -> StandardMaterial3D:
	var key := "bark_" + kind
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = BARK[kind]
		_cache[key] = material
	return _cache[key]


## Zeigt so viele Stücke eines Stapels, wie es Arten in der Liste gibt, jedes in der Farbe seiner Rinde.
static func show_logs(pieces: Array[MeshInstance3D], kinds: Array[String]) -> void:
	for i in pieces.size():
		pieces[i].visible = i < kinds.size()
		if i < kinds.size():
			pieces[i].material_override = bark_material(kinds[i])


static func plank_material(kind: String) -> StandardMaterial3D:
	var key := "plank_" + kind
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = PLANK[kind]
		_cache[key] = material
	return _cache[key]


## Wie show_logs, nur für Bretter.
static func show_boards(pieces: Array[MeshInstance3D], kinds: Array[String]) -> void:
	for i in pieces.size():
		pieces[i].visible = i < kinds.size()
		if i < kinds.size():
			pieces[i].material_override = plank_material(kinds[i])


## Glänzendes Gold, das auch im Nebel und in der Dämmerung auffällt.
static func gold_material() -> StandardMaterial3D:
	if _gold_material == null:
		_gold_material = StandardMaterial3D.new()
		_gold_material.albedo_color = GOLD
		_gold_material.metallic = 0.6
		_gold_material.roughness = 0.35
		_gold_material.emission_enabled = true
		_gold_material.emission = GOLD
		_gold_material.emission_energy_multiplier = 0.45
	return _gold_material


static func stump(kind := "fir") -> ArrayMesh:
	var key := "stump_" + kind
	if not _cache.has(key):
		# Radius unten und oben, passend zum Fuß des Baums.
		var feet := {"fir": Vector2(0.34, 0.26), "birch": Vector2(0.24, 0.19), "pine": Vector2(0.36, 0.3), "oak": Vector2(0.95, 0.66)}
		var colors := {"fir": TRUNK, "birch": BARK["birch"], "pine": PINE_FOOT, "oak": BARK["oak"]}
		var foot: Vector2 = feet[kind]
		var tool := _begin()
		_frustum(tool, 0.0, 0.35, foot.x, foot.y, 7, colors[kind])
		_disc(tool, 0.35, foot.y, 7, WOOD_CUT)
		_cache[key] = _finish(tool)
	return _cache[key]


## Ein fertiger Baumstumpf zum Einhängen in die Szene.
static func make_stump(at: Vector3, size: float, kind := "fir") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = stump(kind)
	instance.position = at
	instance.scale = Vector3.ONE * size
	instance.add_to_group("stump")
	return instance


## Ein Stamm im Stapel, stehend von 0 bis 1 mit Radius 1, damit er sich beliebig strecken lässt.
## Die Schnittflächen sind heller, daran erkennt man von vorn die einzelnen Stämme.
static func stacked_log(kind := "fir") -> ArrayMesh:
	var key := "stacked_log_" + kind
	if not _cache.has(key):
		var tool := _begin()
		var bark: Color = BARK[kind]
		_frustum(tool, 0.0, 1.0, 1.0, 1.0, 8, bark)
		_disc(tool, 0.0, 1.0, 8, bark, true)
		_disc(tool, 1.0, 1.0, 8, bark)
		# Der Rand aus Rinde bleibt stehen, sonst verschwimmt der Stapel zu einer hellen Fläche.
		_disc(tool, -0.008, 0.76, 8, WOOD_CUT.lightened(0.15), true)
		_disc(tool, 1.008, 0.76, 8, WOOD_CUT.lightened(0.15))
		_cache[key] = _finish(tool)
	return _cache[key]


static func rock() -> ArrayMesh:
	if not _cache.has("rock"):
		var tool := _begin()
		_frustum(tool, 0.0, 0.45, 0.9, 0.75, 6, ROCK)
		_frustum(tool, 0.45, 0.8, 0.75, 0.35, 6, ROCK.lightened(0.08))
		_disc(tool, 0.8, 0.35, 6, SNOW)
		_cache["rock"] = _finish(tool)
	return _cache["rock"]


static func mountain() -> ArrayMesh:
	if not _cache.has("mountain"):
		var tool := _begin()
		_frustum(tool, 0.0, 0.6, 1.0, 0.42, 7, Color(0.45, 0.5, 0.58))
		_frustum(tool, 0.6, 1.0, 0.42, 0.0, 7, SNOW)
		_cache["mountain"] = _finish(tool)
	return _cache["mountain"]


## Material für Berge weit hinter dem Wald. Der echte Nebel würde sie dort ganz verschlucken. Hier ist er
## eingerechnet, als stünden sie nur "distance" Meter weg, dafür nimmt das Material keinen echten Nebel an.
static func hazy_material(fog_color: Color, fog_density: float, distance: float) -> StandardMaterial3D:
	var clear := exp(-distance * fog_density)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.disable_fog = true
	material.albedo_color = Color(clear, clear, clear).linear_to_srgb()
	material.emission_enabled = true
	material.emission = fog_color
	material.emission_energy_multiplier = 1.0 - clear
	return material


static func _build_fir(shape: Dictionary) -> ArrayMesh:
	var tool := _begin()
	var trunk_height: float = shape["trunk"]
	var total: float = shape["height"]
	var tiers: int = shape["tiers"]
	var green := GREENS[shape["green"]]
	_frustum(tool, 0.0, trunk_height + 0.3, 0.3, 0.2, 6, TRUNK)

	# Die Etagen überlappen sich und werden nach oben schmaler.
	var crown := total - trunk_height
	var tier_height := crown / tiers * 1.45
	for i in tiers:
		var t := float(i) / tiers
		var bottom := trunk_height + crown * t
		var top := minf(total, bottom + tier_height)
		var radius: float = shape["radius"] * (1.0 - t * 0.72)
		var middle := lerpf(bottom, top, 0.42)
		var middle_radius := radius * 0.58
		_disc(tool, bottom, radius, 7, green.darkened(0.25), true)
		_frustum(tool, bottom, middle, radius, middle_radius, 7, green.darkened(0.08 * (i % 2)))
		# Schnee liegt auf dem oberen Teil jeder Etage.
		_frustum(tool, middle, top, middle_radius * 1.05, 0.0, 7, _cap_color(green))
	return _finish(tool)


## Womit die Krone oben abschließt.
static func _cap_color(leaf: Color) -> Color:
	return SNOW if WINTER else leaf.lightened(0.08)


## Birke, Kiefer und Eiche: ein Stamm, ein paar Äste und kantige Laubballen darauf.
static func _build_leafy(kind: String, variant: int) -> ArrayMesh:
	var tool := _begin()
	var stretch := _stretch(variant)
	var bark: Color = BARK[kind]
	var salt := variant * 100
	match kind:
		"birch":
			_limb(tool, Vector3.ZERO, Vector3(0.12, 5.2, 0.0) * stretch, 0.2, 0.1, bark, 6)
			for height: float in [0.45, 1.1, 1.45, 2.2, 3.0]:
				var at := Vector3(0.12 * height / 5.2, height, 0.0) * stretch
				_limb(tool, at, at + Vector3.UP * 0.11, 0.215 - height * 0.018, 0.213 - height * 0.018, BIRCH_MARK, 6)
			_limb(tool, Vector3(0.07, 3.0, 0.0) * stretch, Vector3(0.8, 4.1, 0.2) * stretch, 0.07, 0.04, bark, 4)
			_limb(tool, Vector3(0.07, 3.3, 0.0) * stretch, Vector3(-0.6, 4.3, -0.1) * stretch, 0.07, 0.04, bark, 4)
			_leaves(tool, Vector3(0.7, 4.3, 0.2) * stretch, 0.75, 1.3, BIRCH_LEAF.darkened(0.06), 3 + salt)
			_leaves(tool, Vector3(-0.55, 4.7, -0.1) * stretch, 0.8, 1.5, BIRCH_LEAF, 9 + salt)
			_leaves(tool, Vector3(0.15, 5.8, 0.0) * stretch, 0.8, 1.9, BIRCH_LEAF.lightened(0.06), 14 + salt)
		"pine":
			_limb(tool, Vector3.ZERO, Vector3(0.1, 2.6, 0.0) * stretch, 0.32, 0.25, PINE_FOOT, 6)
			_limb(tool, Vector3(0.1, 2.6, 0.0) * stretch, Vector3(0.0, 7.6, 0.0) * stretch, 0.25, 0.14, bark, 6)
			_limb(tool, Vector3(0.05, 5.0, 0.0) * stretch, Vector3(1.4, 6.1, 0.1) * stretch, 0.11, 0.06, bark, 4)
			_limb(tool, Vector3(0.05, 5.7, 0.0) * stretch, Vector3(-1.2, 6.7, -0.1) * stretch, 0.1, 0.06, bark, 4)
			_leaves(tool, Vector3(1.45, 6.35, 0.1) * stretch, 1.15, 1.15, PINE_LEAF, 21 + salt)
			_leaves(tool, Vector3(-1.2, 7.0, -0.1) * stretch, 1.2, 1.2, PINE_LEAF.darkened(0.08), 25 + salt)
			_leaves(tool, Vector3(0.1, 8.0, 0.0) * stretch, 1.5, 1.7, PINE_LEAF.lightened(0.04), 29 + salt)
		"oak":
			_limb(tool, Vector3.ZERO, Vector3(0.0, 0.5, 0.0), 0.95, 0.62, bark, 7)
			_limb(tool, Vector3(0.0, 0.45, 0.0), Vector3(0.0, 2.4, 0.0) * stretch, 0.63, 0.52, bark, 7)
			_limb(tool, Vector3(0.0, 2.1, 0.0) * stretch, Vector3(1.7, 3.7, 0.3) * stretch, 0.34, 0.18, bark, 5)
			_limb(tool, Vector3(0.0, 2.1, 0.0) * stretch, Vector3(-1.7, 3.5, -0.2) * stretch, 0.34, 0.18, bark, 5)
			_limb(tool, Vector3(0.0, 2.2, 0.0) * stretch, Vector3(0.1, 4.2, -0.3) * stretch, 0.36, 0.2, bark, 5)
			_leaves(tool, Vector3(1.95, 4.1, 0.3) * stretch, 1.5, 1.9, OAK_LEAF.darkened(0.07), 41 + salt)
			_leaves(tool, Vector3(-1.95, 3.9, -0.2) * stretch, 1.55, 1.9, OAK_LEAF.darkened(0.03), 45 + salt)
			_leaves(tool, Vector3(0.1, 4.6, 1.0) * stretch, 1.5, 1.8, OAK_LEAF, 49 + salt)
			_leaves(tool, Vector3(0.1, 5.3, -0.3) * stretch, 2.0, 2.3, OAK_LEAF.lightened(0.05), 53 + salt)
	return _finish(tool)


## Ein Ast oder Stammstück zwischen zwei Punkten. Oben offen, denn dort steckt es immer im Laub oder im nächsten Stück.
static func _limb(tool: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, color: Color, sides: int) -> void:
	var way := (to - from).normalized()
	var x := way.cross(Vector3.FORWARD if absf(way.y) > 0.5 else Vector3.UP).normalized()
	var z := x.cross(way).normalized()
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	for i in sides:
		var out := x * cos(TAU * i / sides) + z * sin(TAU * i / sides)
		bottom.append(from + out * r0)
		top.append(to + out * r1)
	_band(tool, bottom, top, color)


## Ein kantiger Laubballen um einen Punkt, oben mit Schnee. "salt" macht jeden etwas anders.
static func _leaves(tool: SurfaceTool, center: Vector3, radius: float, height: float, color: Color, salt: int) -> void:
	var low := _ring(center + Vector3.DOWN * height * 0.42, radius * 0.62, salt)
	var middle := _ring(center + Vector3.DOWN * height * 0.05, radius, salt + 1)
	var high := _ring(center + Vector3.UP * height * 0.3, radius * 0.74, salt + 2)
	_cone(tool, low, center + Vector3.DOWN * height * 0.5, color.darkened(0.3), true)
	_band(tool, low, middle, color.darkened(0.14))
	_band(tool, middle, high, color)
	_cone(tool, high, center + Vector3.UP * height * 0.5, _cap_color(color))


## Sechs Ecken im Kreis, jede ein wenig nach innen oder außen gerückt.
static func _ring(center: Vector3, radius: float, salt: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var points := PackedVector3Array()
	for i in 6:
		var angle := TAU * i / 6.0 + 0.3
		points.append(center + Vector3(cos(angle), 0.0, sin(angle)) * radius * rng.randf_range(0.9, 1.1))
	return points


## Mantel zwischen zwei Ringen mit gleich vielen Ecken.
static func _band(tool: SurfaceTool, bottom: PackedVector3Array, top: PackedVector3Array, color: Color) -> void:
	tool.set_color(color)
	for i in bottom.size():
		var next := (i + 1) % bottom.size()
		for point: Vector3 in [bottom[i], bottom[next], top[i], bottom[next], top[next], top[i]]:
			tool.add_vertex(point)


## Schließt einen Ring mit einer Spitze, nach oben oder (facing_down) nach unten.
static func _cone(tool: SurfaceTool, ring: PackedVector3Array, tip: Vector3, color: Color, facing_down := false) -> void:
	tool.set_color(color)
	for i in ring.size():
		var next := (i + 1) % ring.size()
		tool.add_vertex(tip)
		tool.add_vertex(ring[next] if facing_down else ring[i])
		tool.add_vertex(ring[i] if facing_down else ring[next])


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _finish(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 1.0
	var mesh := tool.commit()
	mesh.surface_set_material(0, _material)
	return mesh


## Mantel eines Kegelstumpfs zwischen zwei Höhen. Mit oberem Radius 0 wird es ein Kegel.
static func _frustum(tool: SurfaceTool, y0: float, y1: float, r0: float, r1: float, sides: int, color: Color) -> void:
	tool.set_color(color)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var b0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		var t0 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
		var t1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		tool.add_vertex(b0)
		tool.add_vertex(b1)
		tool.add_vertex(t0)
		if r1 > 0.0:
			tool.add_vertex(b1)
			tool.add_vertex(t1)
			tool.add_vertex(t0)


## Flache Scheibe, nach oben oder (facing_down) nach unten gerichtet.
static func _disc(tool: SurfaceTool, y: float, radius: float, sides: int, color: Color, facing_down := false) -> void:
	tool.set_color(color)
	var center := Vector3(0.0, y, 0.0)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := Vector3(cos(a0) * radius, y, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, y, sin(a1) * radius)
		tool.add_vertex(center)
		# Godot zeigt nur Flächen, deren Ecken von vorn gesehen im Uhrzeigersinn liegen.
		if facing_down:
			tool.add_vertex(p1)
			tool.add_vertex(p0)
		else:
			tool.add_vertex(p0)
			tool.add_vertex(p1)
