class_name OrderBoard
extends Node3D
## Tafel neben der Tür der Zentrale (P5-07): Hier hängt der laufende Auftrag. Ohne Auftrag ist sie nicht da.

const WOOD := Color("7a4f2c")
const PAPER := Color("f1ead9")
const INK := Color("33261a")

var _lines: Array[Label3D] = []


func _ready() -> void:
	_box(Vector3(0.12, 2.1, 0.12), Vector3(-0.8, 1.05, -0.05), WOOD)
	_box(Vector3(0.12, 2.1, 0.12), Vector3(0.8, 1.05, -0.05), WOOD)
	_box(Vector3(1.9, 1.3, 0.08), Vector3(0.0, 1.55, 0.02), WOOD.darkened(0.2))
	_box(Vector3(1.65, 1.08, 0.02), Vector3(0.0, 1.55, 0.07), PAPER)
	for line: Array in [[1.9, 40], [1.57, 72], [1.23, 48]]:
		var label := Label3D.new()
		label.position = Vector3(0.0, line[0], 0.09)
		label.font_size = line[1]
		label.outline_size = 0
		label.pixel_size = 0.0038
		label.modulate = INK
		add_child(label)
		_lines.append(label)
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var order := GameState.order
	visible = not order.is_empty()
	if not visible:
		return
	_lines[0].text = tr("BUILDING_BOARD_TITLE")
	_lines[1].text = "%d / %d" % [Orders.delivered(order), order["count"]]
	_lines[2].text = tr("BUILDING_BOARD_WANTS") % [tr(Balance.TREE_KINDS[order["kind"]]["name"]),
			ShopModel.thousands(Orders.bonus(order, GameState.price_factor()))]


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
