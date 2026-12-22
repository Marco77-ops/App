class_name LowPoly
## Baut Low-Poly-Modelle im Code: Tannen in mehreren Formen, Baumstumpf, Fels, Berg.
## Jedes Modell ist ein einziges Mesh mit Farben pro Fläche und harten Kanten.
## Die Meshes werden einmal gebaut und dann von allen Bäumen geteilt.
## Später ersetzen Asset-Packs diese Datei.

const TRUNK := Color(0.4, 0.26, 0.15)
const WOOD_CUT := Color(0.78, 0.62, 0.42)
const SNOW := Color(0.96, 0.97, 0.99)
const ROCK := Color(0.47, 0.5, 0.55)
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

static var _cache: Dictionary = {}
static var _material: StandardMaterial3D
static var _gold_material: StandardMaterial3D

const GOLD := Color(1.0, 0.8, 0.25)


static func fir(variant: int) -> ArrayMesh:
	var key := "fir%d" % variant
	if not _cache.has(key):
		_cache[key] = _build_fir(FIR_VARIANTS[variant % FIR_VARIANTS.size()])
	return _cache[key]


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


static func stump() -> ArrayMesh:
	if not _cache.has("stump"):
		var tool := _begin()
		_frustum(tool, 0.0, 0.35, 0.34, 0.26, 7, TRUNK)
		_disc(tool, 0.35, 0.26, 7, WOOD_CUT)
		_cache["stump"] = _finish(tool)
	return _cache["stump"]


## Ein fertiger Baumstumpf zum Einhängen in die Szene.
static func make_stump(at: Vector3, size: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = stump()
	instance.position = at
	instance.scale = Vector3.ONE * size
	return instance


## Ein Stamm im Stapel, stehend von 0 bis 1 mit Radius 1, damit er sich beliebig strecken lässt.
## Die Schnittflächen sind heller, daran erkennt man von vorn die einzelnen Stämme.
static func stacked_log() -> ArrayMesh:
	if not _cache.has("stacked_log"):
		var tool := _begin()
		var bark := Color(0.6, 0.42, 0.23)
		_frustum(tool, 0.0, 1.0, 1.0, 1.0, 8, bark)
		_disc(tool, 0.0, 1.0, 8, bark, true)
		_disc(tool, 1.0, 1.0, 8, bark)
		# Der Rand aus Rinde bleibt stehen, sonst verschwimmt der Stapel zu einer hellen Fläche.
		_disc(tool, -0.008, 0.76, 8, WOOD_CUT.lightened(0.15), true)
		_disc(tool, 1.008, 0.76, 8, WOOD_CUT.lightened(0.15))
		_cache["stacked_log"] = _finish(tool)
	return _cache["stacked_log"]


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
		_frustum(tool, middle, top, middle_radius * 1.05, 0.0, 7, SNOW)
	return _finish(tool)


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
