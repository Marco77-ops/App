class_name FurnitureModel
## Die Möbel aus der Schreinerei: Jede Holzart ergibt ein anderes Stück in ihrer Farbe (docs/specs/schreinerei.md).
## Vorn ist +Z, die Füße stehen auf 0.

const DARK := Color(0.15, 0.16, 0.18)
const RUNNER := Color(0.71, 0.25, 0.18)
## So wird jedes Stück auf der Werkbank und auf Ladeflächen verkleinert, damit alle ähnlich viel Platz brauchen.
const FIT := {"fir": 0.8, "birch": 1.0, "pine": 0.62, "oak": 0.72}

static var _cache := {}


static func mesh(kind: String) -> MultiMesh:
	if not _cache.has(kind):
		var blocks := Blocks.new()
		var color: Color = LowPoly.PLANK[kind]
		match kind:
			"birch":
				_chair(blocks, color)
			"pine":
				_cupboard(blocks, color)
			"oak":
				_table(blocks, color)
			_:
				_horse(blocks, color)
		_cache[kind] = blocks.mesh()
	return _cache[kind]


## Ein Platz, an dem mal dieses, mal jenes Möbelstück steht. Zuerst ist er leer.
static func add_place(parent: Node3D, at: Vector3, turn := 0.0) -> MultiMeshInstance3D:
	var place := Blocks.show_mesh(parent, null)
	place.position = at
	place.rotation.y = turn
	place.visible = false
	return place


## Zeigt an jedem Platz das Stück dieser Art. Übrige Plätze bleiben leer.
static func show_at(places: Array[MultiMeshInstance3D], kinds: Array[String], size := 1.0) -> void:
	for i in places.size():
		places[i].visible = i < kinds.size()
		if i < kinds.size():
			places[i].multimesh = mesh(kinds[i])
			places[i].scale = Vector3.ONE * FIT[kinds[i]] * size


static func _chair(blocks: Blocks, color: Color) -> void:
	var dark := color.darkened(0.12)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			blocks.box(Vector3(0.07, 0.46, 0.07), Vector3(x, 0.23, z), dark)
		blocks.box(Vector3(0.07, 0.6, 0.07), Vector3(x, 0.75, -0.2), dark)
	blocks.box(Vector3(0.52, 0.07, 0.52), Vector3(0.0, 0.48, 0.0), color)
	for y: float in [0.72, 0.95]:
		blocks.box(Vector3(0.44, 0.13, 0.05), Vector3(0.0, y, -0.2), color)


static func _table(blocks: Blocks, color: Color) -> void:
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.32, 0.32]:
			blocks.box(Vector3(0.12, 0.72, 0.12), Vector3(x, 0.36, z), color.darkened(0.12))
	blocks.box(Vector3(1.5, 0.12, 0.7), Vector3(0.0, 0.64, 0.0), color.darkened(0.12))
	blocks.box(Vector3(1.75, 0.11, 0.95), Vector3(0.0, 0.77, 0.0), color)


static func _cupboard(blocks: Blocks, color: Color) -> void:
	blocks.box(Vector3(1.1, 1.75, 0.55), Vector3(0.0, 0.92, 0.0), color.darkened(0.15))
	blocks.box(Vector3(1.24, 0.1, 0.66), Vector3(0.0, 1.84, 0.0), color)
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(0.48, 1.0, 0.05), Vector3(side * 0.27, 1.2, 0.29), color)
		blocks.box(Vector3(0.48, 0.5, 0.05), Vector3(side * 0.27, 0.36, 0.29), color)
		blocks.box(Vector3(0.05, 0.2, 0.05), Vector3(side * 0.08, 1.15, 0.34), DARK)


## Schaukelpferd, schaut nach +X, damit man es von vorn im Profil sieht.
static func _horse(blocks: Blocks, color: Color) -> void:
	for z: float in [-0.2, 0.2]:
		for i in 6:
			var from := deg_to_rad(-125.0 + i * 11.7)
			var to := deg_to_rad(-125.0 + (i + 1) * 11.7)
			blocks.beam(Vector3(cos(from), sin(from), 0.0) * 1.25 + Vector3(0.0, 1.3, z),
					Vector3(cos(to), sin(to), 0.0) * 1.25 + Vector3(0.0, 1.3, z), 0.09, RUNNER)
		for x: float in [-0.32, 0.32]:
			blocks.beam(Vector3(x * 1.25, 0.12, z), Vector3(x * 0.85, 0.62, z * 0.7), 0.1, color.darkened(0.12))
	blocks.box(Vector3(0.9, 0.36, 0.36), Vector3(0.0, 0.76, 0.0), color)
	blocks.beam(Vector3(0.34, 0.8, 0.0), Vector3(0.56, 1.3, 0.0), 0.26, color)
	blocks.box(Vector3(0.46, 0.24, 0.22), Vector3(0.7, 1.3, 0.0), color, Vector3(0.0, 0.0, -0.31))
	blocks.box(Vector3(0.1, 0.5, 0.1), Vector3(0.36, 1.2, 0.0), DARK, Vector3(0.0, 0.0, -0.38))
	blocks.beam(Vector3(-0.44, 0.85, 0.0), Vector3(-0.66, 0.45, 0.0), 0.1, DARK)
	blocks.box(Vector3(0.36, 0.07, 0.4), Vector3(-0.02, 0.97, 0.0), RUNNER)
