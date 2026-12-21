class_name ElfFlag
extends Building
## Die Fahne im Wald: Um sie herum arbeiten die Elfen ihrer Hütte (P4-01, docs/specs/elfen.md). Auf der Tafel steht,
## wie viele Bäume noch da sind. E versetzt sie. "index" ist die Nummer der Hütte, die Fahne hat keine eigene.

const RED := Color("d94f3d")
const POLE := Color(0.36, 0.24, 0.12)
const PANEL := Color(0.09, 0.13, 0.17)
const TEXT := Color(0.95, 0.95, 0.92)
const POLE_HEIGHT := 2.9
const PANEL_SIZE := Vector3(1.3, 0.45, 0.14)
const PANEL_HEIGHT := 1.35
## Der Kreis besteht aus so langen Strichen mit so viel Lücke, in Metern.
const DASH := 1.3
const DASH_GAP := 1.0
const DASH_WIDTH := 0.3
## Etwas erhaben, sonst sieht man den Kreis aus Augenhöhe nicht.
const DASH_HEIGHT := 0.16
const BESIDE_HUT := 8.0
## Näher als bei Gebäuden, sonst nimmt man die Fahne neben der Hütte aus Versehen.
const FLAG_REACH := 4.0

var _labels: Array[Label3D] = []


func _build() -> void:
	add_to_group("elf_flag")
	# Die Fahne gehört zur Hütte, steht aber irgendwo im Wald.
	top_level = true
	_labels = build_model(self, _material(RED))
	_add_collision(Vector3(0.2, POLE_HEIGHT, 0.2))


func footprint() -> Array[Vector3]:
	return [Vector3(0.0, 0.0, 0.3)]


func interact() -> void:
	GameState.build_requested.emit(Territory.build_type(index))


func _hint() -> String:
	return "HUD_HINT_MOVE_FLAG"


func _reach() -> float:
	return FLAG_REACH


func _refresh() -> void:
	if index < 0 or index >= GameState.buildings.size() or not GameState.buildings[index].has("flag"):
		return
	global_position = GameState.flag_position(index)
	# Die Tafel schaut zur Hütte, von dort kommt man meistens. Steht sie daneben, schaut sie wie das Schild der Hütte.
	var way := GameState.building_position(index) - global_position
	var turn: float = GameState.buildings[index]["rotation"] if way.length() < BESIDE_HUT else atan2(way.x, way.z)
	global_rotation = Vector3(0.0, turn, 0.0)
	show_count(_labels, trees_in_reach(get_tree(), global_position).size())


## Alle Bäume im Revier um diesen Ort, die Elfen fällen dürfen. Goldene Tannen gehören dem Spieler.
static func trees_in_reach(tree: SceneTree, flag: Vector3) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for fir: Node3D in tree.get_nodes_in_group("tree"):
		if Territory.contains(flag, fir.global_position) and not fir.get(&"golden"):
			found.append(fir)
	return found


static func show_count(labels: Array[Label3D], trees: int) -> void:
	for label in labels:
		label.text = GameState.tr("BUILDING_FLAG_TREES") % trees


## Baut Fahne, Tafel und Kreis in den gegebenen Knoten und gibt die Schriften der Tafel zurück, eine je Seite.
## Der Bau-Umriss benutzt dasselbe Modell mit einem Kreis in Grün oder Rot.
static func build_model(parent: Node3D, ring: StandardMaterial3D) -> Array[Label3D]:
	_box(parent, Vector3(0.1, POLE_HEIGHT, 0.1), Vector3(0.0, POLE_HEIGHT / 2.0, 0.0), POLE)
	var pennant := PrismMesh.new()
	pennant.size = Vector3(0.7, 1.1, 0.05)
	pennant.material = _material(RED)
	var pennant_node := MeshInstance3D.new()
	pennant_node.mesh = pennant
	pennant_node.position = Vector3(0.6, POLE_HEIGHT - 0.4, 0.0)
	pennant_node.rotation.z = -PI / 2.0
	parent.add_child(pennant_node)
	_box(parent, PANEL_SIZE, Vector3(0.0, PANEL_HEIGHT, 0.0), PANEL)
	_build_ring(parent, ring)
	var labels: Array[Label3D] = []
	for turn: float in [0.0, PI]:
		var face := Node3D.new()
		face.position = Vector3(0.0, PANEL_HEIGHT, 0.0)
		face.rotation.y = turn
		parent.add_child(face)
		var label := Label3D.new()
		label.font_size = 72
		label.outline_size = 0
		label.pixel_size = 0.0036
		label.modulate = TEXT
		label.position.z = PANEL_SIZE.z / 2.0 + 0.02
		face.add_child(label)
		labels.append(label)
	return labels


static func _build_ring(parent: Node3D, material: StandardMaterial3D) -> void:
	var radius: float = Balance.ELF_WORK["radius"]
	var dash := BoxMesh.new()
	dash.size = Vector3(DASH_WIDTH, DASH_HEIGHT, DASH)
	dash.material = material
	var ring := MultiMesh.new()
	ring.transform_format = MultiMesh.TRANSFORM_3D
	ring.mesh = dash
	ring.instance_count = roundi(TAU * radius / (DASH + DASH_GAP))
	for i in ring.instance_count:
		var turn := Basis(Vector3.UP, TAU * i / ring.instance_count)
		ring.set_instance_transform(i, Transform3D(turn, turn * Vector3(radius, DASH_HEIGHT / 2.0, 0.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = ring
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
