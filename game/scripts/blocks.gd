class_name Blocks
extends RefCounted
## Sammelt farbige Klötze und macht daraus ein einziges Bild (MultiMesh). Ein Gebäude aus sechzig Klötzen kostet die
## Grafikkarte so nur so viel wie ein einzelner. Über visible_instance_count wächst ein Modell Klotz für Klotz.

var _places: Array[Transform3D] = []
var _colors: Array[Color] = []

static var _cube: BoxMesh


func count() -> int:
	return _places.size()


## Lage und Größe des soundsovielten Klotzes.
func place(index: int) -> Transform3D:
	return _places[index]


## Ein Klotz mit der Mitte in "at", gedreht um "turn" (Bogenmaß).
func box(size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> void:
	_places.append(Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at))
	_colors.append(color)


## Ein Balken von einem Punkt zum anderen.
func beam(from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var along := to - from
	var up := Vector3.RIGHT if absf(along.normalized().y) > 0.99 else Vector3.UP
	var size := Vector3(thick, thick, along.length())
	_places.append(Transform3D(Basis.looking_at(along, up) * Basis.from_scale(size), (from + to) / 2.0))
	_colors.append(color)


func mesh() -> MultiMesh:
	var found := MultiMesh.new()
	found.transform_format = MultiMesh.TRANSFORM_3D
	found.use_colors = true
	found.mesh = _unit_cube()
	found.instance_count = _places.size()
	for i in _places.size():
		found.set_instance_transform(i, _places[i])
		found.set_instance_color(i, _colors[i])
	return found


func add_to(parent: Node3D) -> MultiMeshInstance3D:
	return show_mesh(parent, mesh())


## Hängt ein fertiges Modell in die Szene. Mehrere Knoten dürfen sich dasselbe teilen.
static func show_mesh(parent: Node3D, shown: MultiMesh) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = shown
	parent.add_child(node)
	return node


static func _unit_cube() -> BoxMesh:
	if _cube == null:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		# Ohne das wären dieselben Farben blasser als an den übrigen Gebäuden.
		material.vertex_color_is_srgb = true
		_cube = BoxMesh.new()
		_cube.material = material
	return _cube
