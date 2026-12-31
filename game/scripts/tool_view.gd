extends Node3D
## Das Werkzeug in der Hand: Aussehen und Schlag-Animation je Werkzeug-Stil.
## Der Stil kommt aus Balance.TOOLS ("file", "saw", "axe", "chainsaw") oder Balance.GOLD_FILE ("gold_file").

const WOOD := Color(0.48, 0.32, 0.19)
const STEEL := Color(0.75, 0.78, 0.82)
const PINK := Color(1.0, 0.48, 0.72)
const ORANGE := Color(1.0, 0.55, 0.1)
const DARK := Color(0.17, 0.18, 0.21)

## Jedes Modell ist eine Liste von Quadern: [Größe, Position, Farbe].
const MODELS := {
	"file": [
		[Vector3(0.03, 0.012, 0.3), Vector3(0.0, 0.0, -0.12), PINK],
		[Vector3(0.04, 0.03, 0.1), Vector3(0.0, 0.0, 0.08), STEEL],
	],
	"saw": [
		[Vector3(0.05, 0.12, 0.12), Vector3(0.0, 0.0, 0.12), WOOD],
		[Vector3(0.01, 0.1, 0.5), Vector3(0.0, 0.0, -0.2), STEEL],
	],
	"axe": [
		[Vector3(0.04, 0.04, 0.6), Vector3(0.0, 0.0, -0.05), WOOD],
		[Vector3(0.05, 0.2, 0.14), Vector3(0.0, 0.07, -0.3), STEEL],
	],
	"chainsaw": [
		[Vector3(0.14, 0.14, 0.25), Vector3(0.0, 0.0, 0.1), ORANGE],
		[Vector3(0.02, 0.08, 0.45), Vector3(0.0, 0.0, -0.25), STEEL],
		[Vector3(0.16, 0.03, 0.03), Vector3(0.0, 0.1, 0.08), DARK],
	],
	# Etwas größer als die rosa, denn sie ist die Belohnung.
	"gold_file": [
		[Vector3(0.036, 0.014, 0.36), Vector3(0.0, 0.0, -0.15), LowPoly.GOLD],
		[Vector3(0.05, 0.036, 0.12), Vector3(0.0, 0.0, 0.08), LowPoly.GOLD],
	],
}

var _style := ""
var _running := false
var _tween: Tween

@onready var _rest_position := position


func _ready() -> void:
	GameState.changed.connect(_rebuild)
	_rebuild()


## Einmal zuschlagen. Wird vom Spieler bei jedem Treffer aufgerufen.
func swing() -> void:
	if _tween:
		_tween.kill()
	position = _rest_position
	rotation = Vector3.ZERO
	_tween = create_tween()
	match _style:
		"file":
			_tween.tween_property(self, "position:z", _rest_position.z - 0.07, 0.05)
			_tween.tween_property(self, "position:z", _rest_position.z, 0.07)
		"gold_file":
			# Ein einziger langer Strich quer über den Stamm.
			rotation.y = 0.5
			_tween.tween_property(self, "position:z", _rest_position.z - 0.25, 0.09)
			_tween.parallel().tween_property(self, "rotation:y", -0.4, 0.09)
			_tween.tween_property(self, "position:z", _rest_position.z, 0.16)
			_tween.parallel().tween_property(self, "rotation:y", 0.0, 0.16)
		"saw":
			_tween.tween_property(self, "position:z", _rest_position.z - 0.2, 0.1)
			_tween.tween_property(self, "position:z", _rest_position.z, 0.14)
		"axe":
			rotation.x = 0.7
			_tween.tween_property(self, "rotation:x", -0.9, 0.08)
			_tween.tween_property(self, "rotation:x", 0.0, 0.3)
		_:
			_tween.kill()


## Dauerbetrieb, zum Beispiel die laufende Kettensäge.
func set_running(on: bool) -> void:
	_running = on


func _process(_delta: float) -> void:
	if _style != "chainsaw":
		return
	var jitter := 0.012 if _running else 0.003
	position = _rest_position + Vector3(randf_range(-jitter, jitter), randf_range(-jitter, jitter), 0.0)


func _rebuild() -> void:
	var style: String = GameState.current_tool()["style"]
	if style == _style:
		return
	_style = style
	position = _rest_position
	rotation = Vector3.ZERO
	for child in get_children():
		child.queue_free()
	for part: Array in MODELS.get(style, []):
		var material := StandardMaterial3D.new()
		material.albedo_color = part[2]
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		mesh.material = LowPoly.gold_material() if _style == "gold_file" else material
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = part[1]
		add_child(instance)
