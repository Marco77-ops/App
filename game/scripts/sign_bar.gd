class_name SignBar
extends Node3D
## Eine Zeile Text mit einem Balken darunter, wie sie auf den Schildern von Polter und Fertighaus-Werk steht.
## Lesbar von vorn (+Z). Der Balken liegt auf der Höhe des Knotens, der Text darüber.

const SIZE := Vector2(1.4, 0.16)
const TEXT := Color(0.95, 0.95, 0.92)
const BACK := Color(0.2, 0.27, 0.35)
const OK := Color(0.45, 0.72, 0.42)
const FULL := Color(0.85, 0.27, 0.2)
const TEXT_HEIGHT := 0.34

var _label: Label3D
var _bar: MeshInstance3D
var _material: StandardMaterial3D


func _init() -> void:
	_label = Label3D.new()
	_label.font_size = 64
	_label.outline_size = 0
	_label.pixel_size = 0.0036
	_label.modulate = TEXT
	_label.position = Vector3(0.0, TEXT_HEIGHT, 0.02)
	add_child(_label)
	Building._box(self, Vector3(SIZE.x, SIZE.y, 0.02), Vector3(0.0, 0.0, 0.01), BACK)
	_bar = Building._box(self, Vector3(SIZE.x, SIZE.y, 0.02), Vector3(0.0, 0.0, 0.03), OK)
	_material = _bar.mesh.surface_get_material(0)


## "warns" färbt den Balken rot, zum Beispiel bei einem vollen Lager.
func show_share(text: String, share: float, warns := false) -> void:
	share = clampf(share, 0.0, 1.0)
	_label.text = text
	_material.albedo_color = FULL if warns else OK
	_bar.visible = share > 0.0
	_bar.scale.x = maxf(share, 0.01)
	_bar.position.x = -SIZE.x * (1.0 - share) / 2.0
