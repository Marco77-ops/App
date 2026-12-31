class_name TrinketField
extends Node3D
## Alle Schmuckstücke, die noch im Wald sind (P3-13). Hängt sie in ihre Bäume, lässt sie fallen und räumt gefundene weg.
## Welches Stück in welchem Baum hängt, steht in GameState.trinket_trees.

## So dick ist der dickste Stumpf unten, bei einer Eiche der Größe eins.
const STUMP_RADIUS := 0.95

## Je Stück der Knoten in der Welt und der Stumpf als Hindernis (x, z und Radius).
var _pieces := {}
var _stumps := {}


func _ready() -> void:
	GameState.trinket_dropped.connect(_drop)
	GameState.trinket_found.connect(_remove)
	# Erst muss das Gebäude selbst stehen, dann rutscht alles darunter hervor.
	GameState.building_placed.connect(_make_room.unbind(1), CONNECT_DEFERRED)
	GameState.ropeways_changed.connect(_make_room, CONNECT_DEFERRED)


## Verteilt alles, was noch nicht gefunden ist. Steht der Baum nicht mehr, liegt das Stück gleich am Stumpf.
func hide_pieces(plan: Array[Dictionary]) -> void:
	var standing := {}
	for tree: Node3D in get_tree().get_nodes_in_group("tree"):
		standing[tree.index] = tree
	for piece: String in GameState.trinket_trees:
		if GameState.trinkets.has(piece):
			continue
		var index: int = GameState.trinket_trees[piece]
		var entry := plan[index]
		_stumps[piece] = Vector3(entry["spot"].x, entry["spot"].y, STUMP_RADIUS * entry["size"])
		var node := Trinket.new()
		node.piece = piece
		_pieces[piece] = node
		if standing.has(index):
			node.hang_in(standing[index])
		else:
			add_child(node)
			node.lay(_free_spot(piece))


## Der Knoten eines Stücks oder null, wenn es schon gefunden ist oder mit seinem Baum verschwunden.
func piece(piece_name: String) -> Trinket:
	return _pieces[piece_name] if is_instance_valid(_pieces.get(piece_name)) else null


func _drop(piece_name: String) -> void:
	var node := piece(piece_name)
	if node != null:
		node.drop(self, _free_spot(piece_name))


func _remove(piece_name: String) -> void:
	var node := piece(piece_name)
	if node != null:
		node.vanish()
	_pieces.erase(piece_name)


## Was jetzt unter einem Gebäude oder Mast läge, rutscht an die nächste freie Stelle.
func _make_room() -> void:
	var around := WalkMap.obstacles(get_tree())
	for piece_name: String in _pieces:
		var node := piece(piece_name)
		if node != null and node.is_lying() and not Trinkets.is_free(TruckSim.flat(node.global_position), around):
			node.lay(_free_spot(piece_name))


func _free_spot(piece_name: String) -> Vector2:
	var stump: Vector3 = _stumps[piece_name]
	var around := WalkMap.obstacles(get_tree())
	around.append(stump)
	return Trinkets.rest_spot(Vector2(stump.x, stump.y), around)
