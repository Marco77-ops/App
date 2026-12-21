class_name ElfView
extends Node3D
## Der Forst-Elf (E25): Helm mit Gehörschutz, Warnjacke, grüne Latzhose. Schaut nach +Z und ist gut einen
## Meter groß. Kennt nur Stehen und Sitzen. Wer ihn aufstellt, bestimmt Ort und Haltung.

const ORANGE := Color("f08a24")
const ORANGE_DARK := Color("d06f12")
const STRIPE := Color("f4f1ea")
const GREEN := Color("2f5d4a")
const SKIN := Color("f2c9a0")
const SKIN_DARK := Color("e0b088")
const BOOT := Color("6b4a32")
const MUFF := Color("2b2f36")
const EYE := Color("1d1d1d")
## Höhe der Hüfte. Um sie klappen die Beine beim Sitzen nach vorn.
const HIP := 0.42
const BREATH_SECONDS := 2.6

## Verschiebt den Takt, damit nicht alle Elfen gleichzeitig atmen und schauen.
var phase := 0.0
var sitting := false:
	set(value):
		sitting = value
		_pose()

var _body: Node3D
var _legs: Node3D
var _head: Node3D
var _time := 0.0

static var _materials := {}


func _ready() -> void:
	_build_legs()
	_build_body()
	_build_head()
	_pose()


func _process(delta: float) -> void:
	_time += delta
	var beat := _time * TAU / BREATH_SECONDS + phase
	_body.scale.y = 1.0 + 0.02 * sin(beat)
	# Langsames Umschauen. In der Pause hängt der Kopf, dann schaut keiner herum.
	_head.rotation.y = 0.0 if sitting else 0.45 * sin(beat * 0.31 + phase)


func _pose() -> void:
	if _legs == null:
		return
	_legs.rotation.x = -PI / 2.0 if sitting else 0.0
	_head.rotation.x = 0.35 if sitting else 0.0


func _build_legs() -> void:
	_legs = _pivot(self, Vector3(0.0, HIP, 0.0))
	for side: float in [-1.0, 1.0]:
		_box(_legs, Vector3(0.15, 0.32, 0.17), Vector3(side * 0.1, -0.15, 0.0), GREEN)
		_box(_legs, Vector3(0.17, 0.13, 0.27), Vector3(side * 0.1, 0.065 - HIP, 0.04), BOOT)


func _build_body() -> void:
	_body = _pivot(self, Vector3(0.0, HIP, 0.0))
	_round(_body, 0.24, 0.17, 0.38, Vector3(0.0, 0.17, 0.0), ORANGE)
	for height: float in [0.08, 0.2]:
		var radius := lerpf(0.24, 0.17, (height + 0.02) / 0.38) + 0.012
		_round(_body, radius, radius, 0.045, Vector3(0.0, height, 0.0), STRIPE)
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_body, Vector3(side * 0.19, 0.32, 0.0))
		arm.rotation.z = side * 0.3
		_box(arm, Vector3(0.1, 0.27, 0.12), Vector3(0.0, -0.13, 0.0), ORANGE_DARK)
		_box(arm, Vector3(0.11, 0.04, 0.13), Vector3(0.0, -0.19, 0.0), STRIPE)
		_ball(arm, 0.06, Vector3(0.0, -0.3, 0.0), SKIN)


func _build_head() -> void:
	_head = _pivot(_body, Vector3(0.0, 0.36, 0.0))
	_ball(_head, 0.2, Vector3(0.0, 0.17, 0.0), SKIN)
	_ball(_head, 0.04, Vector3(0.0, 0.14, 0.2), SKIN_DARK)
	for side: float in [-1.0, 1.0]:
		_ball(_head, 0.026, Vector3(side * 0.075, 0.19, 0.18), EYE)
		var ear := _round(_head, 0.055, 0.0, 0.2, Vector3(side * 0.27, 0.19, -0.01), SKIN_DARK)
		ear.rotation.z = -side * 1.15
		# Der Gehörschutz ist hochgeklappt, sonst sähe man die spitzen Ohren nicht.
		var muff := _round(_head, 0.075, 0.075, 0.07, Vector3(side * 0.215, 0.31, 0.0), MUFF)
		muff.rotation.z = PI / 2.0
	var dome := SphereMesh.new()
	dome.radius = 0.225
	dome.height = 0.21
	dome.is_hemisphere = true
	dome.radial_segments = 10
	dome.rings = 3
	_add(_head, dome, Vector3(0.0, 0.25, 0.0), ORANGE)
	_box(_head, Vector3(0.3, 0.03, 0.16), Vector3(0.0, 0.262, 0.22), ORANGE_DARK)


static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, at, color)


static func _round(parent: Node3D, bottom: float, top: float, height: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	return _add(parent, mesh, at, color)


static func _ball(parent: Node3D, radius: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	return _add(parent, mesh, at, color)


## Alle Elfen teilen sich die Materialien, es werden später viele.
static func _add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[color] = material
	mesh.material = _materials[color]
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node
