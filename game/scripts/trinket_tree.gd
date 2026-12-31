class_name TrinketTree
extends StaticBody3D
## Die kleine Tanne neben der Zentrale, an der die gefundenen Schmuckstücke hängen (P3-13). Am Anfang ist sie kahl. Der Stern
## kommt auf die Spitze, und sind alle da, geht die Lichterkette an.

## So viel Platz braucht sie. LKW, Elfen und Seilbahnen gehen darum herum.
const RADIUS := 1.7
const SHAPE := 2
const STRETCH := Vector3(0.95, 0.9, 0.95)
const TRUNK_RADIUS := 0.4
## Etagen von unten nach oben: wie viele Stücke daran hängen und um wie viel Radiant sie versetzt sind.
const ROWS: Array[Vector2] = [Vector2(5, 0.45), Vector2(4, -0.1), Vector2(2, 0.2)]
## Links davor, so verdeckt das Schild kein Stück.
const SIGN_AT := Vector3(-2.2, 0.0, 1.3)
const BULBS := 54
const BULB_COLORS: Array[Color] = [Color("ffc95e"), Color("ff5a4f"), Color("5fd47c"), Color("5aa9ff")]
const LAMP_COLOR := Color("ffc36b")

var _pieces := {}
var _count: Label3D
var _lights := Node3D.new()


func _ready() -> void:
	# Für alle, die einen Weg suchen, ist sie ein Hindernis wie ein Fels.
	add_to_group("rock")
	set_meta(&"radius", RADIUS)
	_add_tree()
	_add_pieces()
	_add_sign()
	_add_lights()
	GameState.changed.connect(_refresh)
	_refresh()


## Welche Stücke gerade daran hängen.
func shown() -> Array[String]:
	var hanging: Array[String] = []
	for piece: String in _pieces:
		if _pieces[piece].visible:
			hanging.append(piece)
	return hanging


func sign_text() -> String:
	return _count.text


func is_lit() -> bool:
	return _lights.visible


func _refresh() -> void:
	for piece: String in _pieces:
		_pieces[piece].visible = GameState.trinkets.has(piece)
	_count.text = tr("TRINKET_COUNT") % [GameState.trinkets.size(), Trinkets.PIECES.size()]
	_lights.visible = GameState.has_gold_file()


func _add_tree() -> void:
	var tree := MeshInstance3D.new()
	tree.mesh = LowPoly.tree("fir", SHAPE)
	tree.scale = STRETCH
	add_child(tree)
	var trunk := CylinderShape3D.new()
	trunk.radius = TRUNK_RADIUS
	trunk.height = 3.0
	var collision := CollisionShape3D.new()
	collision.shape = trunk
	collision.position.y = 1.5
	add_child(collision)


## Jedes Stück hat seinen festen Platz, vorn herum verteilt, wo man vor der Zentrale steht.
func _add_pieces() -> void:
	var shape := LowPoly.FIR_VARIANTS[SHAPE]
	var spots: Array[Vector3] = []
	for row in ROWS.size():
		var level: float = float(row) / shape["tiers"]
		var height: float = lerpf(shape["trunk"], shape["height"], level) * STRETCH.y - 0.12
		var reach: float = shape["radius"] * (1.0 - level * 0.72) * STRETCH.x
		for i in int(ROWS[row].x):
			var turn := lerpf(-1.0, 1.0, i / (ROWS[row].x - 1.0)) + ROWS[row].y
			spots.append(Vector3(sin(turn) * reach, height, cos(turn) * reach))
	for piece: String in Trinkets.PIECES:
		var node := TrinketModel.build(piece)
		if piece == Trinkets.LAST:
			node.position.y = shape["height"] * STRETCH.y + 0.25
		else:
			node.position = spots[_pieces.size()]
			node.rotation.y = atan2(node.position.x, node.position.z)
		# Ihr Schatten geht in dem der Tanne unter, kostet aber je Stück.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_pieces[piece] = node


func _add_sign() -> void:
	var board := Node3D.new()
	board.position = SIGN_AT
	board.rotation.y = -0.25
	add_child(board)
	var blocks := Blocks.new()
	blocks.box(Vector3(0.1, 1.2, 0.1), Vector3(0.0, 0.6, -0.05), OrderBoard.WOOD)
	blocks.box(Vector3(1.5, 0.66, 0.07), Vector3(0.0, 1.05, 0.02), OrderBoard.WOOD.darkened(0.2))
	blocks.box(Vector3(1.38, 0.54, 0.02), Vector3(0.0, 1.05, 0.06), OrderBoard.PAPER)
	blocks.add_to(board)
	_add_line(board, 1.2, 34).text = tr("TRINKET_SIGN")
	_count = _add_line(board, 0.97, 70)


func _add_line(board: Node3D, height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.position = Vector3(0.0, height, 0.075)
	label.font_size = font_size
	label.outline_size = 0
	label.pixel_size = 0.0036
	label.modulate = OrderBoard.INK
	board.add_child(label)
	return label


## Alle Lämpchen sind ein einziges MultiMesh, dazu eine Lampe ohne Schatten. So kostet die Kette wenig.
func _add_lights() -> void:
	add_child(_lights)
	var shape := LowPoly.FIR_VARIANTS[SHAPE]
	var ball := SphereMesh.new()
	ball.radius = 0.075
	ball.height = 0.15
	ball.radial_segments = 6
	ball.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	ball.material = glow
	var chain := MultiMesh.new()
	chain.transform_format = MultiMesh.TRANSFORM_3D
	chain.use_colors = true
	chain.mesh = ball
	chain.instance_count = BULBS
	for i in BULBS:
		var t := float(i) / BULBS
		var turn := t * TAU * 5.0
		var height: float = lerpf(shape["trunk"] + 0.15, shape["height"] - 0.5, t) * STRETCH.y
		var reach: float = lerpf(shape["radius"] * 1.02, 0.18, pow(t, 0.85))
		chain.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(turn) * reach, height, sin(turn) * reach)))
		chain.set_instance_color(i, BULB_COLORS[i % BULB_COLORS.size()])
	var bulbs := MultiMeshInstance3D.new()
	bulbs.multimesh = chain
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lights.add_child(bulbs)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.4, 1.7, 2.1)
	lamp.light_energy = 1.3
	lamp.omni_range = 5.0
	lamp.light_color = LAMP_COLOR
	_lights.add_child(lamp)
