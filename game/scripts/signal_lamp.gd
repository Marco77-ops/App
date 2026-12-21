class_name SignalLamp
extends Node3D
## Signalsäule wie an echten Maschinen: oben Rot, in der Mitte Gelb, unten Grün (docs/specs/uebersicht.md).
## Es leuchtet immer genau ein Feld. So hängt der Zustand auch an der Stelle, nicht nur an der Farbe.

const COLORS := {
	FlowStatus.State.RUNS: Color(0.3, 0.95, 0.4),
	FlowStatus.State.WAITS: Color(1.0, 0.78, 0.15),
	FlowStatus.State.STUCK: Color(1.0, 0.22, 0.15),
}
const FRAME := Color(0.13, 0.14, 0.16)
## So hell ist ein Feld, das nicht leuchtet, und so hell das rote zwischen zwei Blinkern.
const OFF := 0.22
const BLINK_LOW := 0.45
const BLINK_SECONDS := 1.0
const RADIUS := 0.2
const FIELD_HEIGHT := 0.3
const GAP := 0.05
const GLOW_SIZE := 1.5
const CHECK_SECONDS := 0.25

## Liefert den Zustand (FlowStatus.State). Setzt, wer die Lampe aufstellt.
var state_of: Callable
var state := FlowStatus.State.WAITS

var _fields := {}
var _glow: MeshInstance3D
var _glow_material: StandardMaterial3D
var _wait := 0.0
var _time := 0.0


func _ready() -> void:
	var step := FIELD_HEIGHT + GAP
	_cylinder(RADIUS * 0.35, 0.2, 0.1, _material(FRAME))
	for i in 4:
		_cylinder(RADIUS * 1.12, GAP, 0.2 + GAP / 2.0 + i * step, _material(FRAME))
	for i in 3:
		var field := _material(Color.BLACK)
		# Leuchtet auch im Schatten und im Nebel, sonst sieht man es aus der Ferne nicht.
		field.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		field.disable_fog = true
		_cylinder(RADIUS, FIELD_HEIGHT, _field_height(i), field)
		_fields[i] = field
	_build_glow()
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and state_of.is_valid():
		_wait = CHECK_SECONDS
		var now: FlowStatus.State = state_of.call()
		if now != state:
			state = now
			_time = 0.0
			_show()
	if state == FlowStatus.State.STUCK:
		_time += delta
		_light(1.0 if fposmod(_time, BLINK_SECONDS) < BLINK_SECONDS * 0.6 else BLINK_LOW)


## Die Felder stehen in der Reihenfolge der Zustände von unten nach oben: Grün, Gelb, Rot.
static func _field_height(field: int) -> float:
	return 0.2 + GAP + FIELD_HEIGHT / 2.0 + field * (FIELD_HEIGHT + GAP)


func _show() -> void:
	for field: int in _fields:
		_fields[field].albedo_color = _dimmed(COLORS[field], OFF)
	_glow.position.y = _field_height(state)
	_light(1.0)


func _light(strength: float) -> void:
	_fields[state].albedo_color = _dimmed(COLORS[state], strength)
	_glow_material.albedo_color = Color(COLORS[state], 0.55 * strength)


static func _dimmed(color: Color, strength: float) -> Color:
	return Color(color.r * strength, color.g * strength, color.b * strength)


## Weicher Schein um das leuchtende Feld, dreht sich immer zur Kamera.
func _build_glow() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Ohne das bliebe der Schein gleich groß, wenn die Lampe größer aufgestellt wird.
	_glow_material.billboard_keep_scale = true
	_glow_material.albedo_texture = texture
	_glow_material.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * GLOW_SIZE
	quad.material = _glow_material
	_glow = MeshInstance3D.new()
	_glow.mesh = quad
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)


func _cylinder(radius: float, height: float, at: float, material: StandardMaterial3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = at
	add_child(node)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
