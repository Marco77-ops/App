class_name ElfView
extends Node3D
## Der Forst-Elf (E25): Helm mit Gehörschutz, Warnjacke, grüne Latzhose. Schaut nach +Z und ist gut einen
## Meter groß. Wer ihn aufstellt (elf_crew.gd), bestimmt Ort, Haltung und wie viele Stämme er trägt.

enum Pose { STAND, SIT, WALK, CHOP, PICK }

const ORANGE := Color("f08a24")
const ORANGE_DARK := Color("d06f12")
const STRIPE := Color("f4f1ea")
const GREEN := Color("2f5d4a")
const SKIN := Color("f2c9a0")
const SKIN_DARK := Color("e0b088")
const BOOT := Color("6b4a32")
const MUFF := Color("2b2f36")
const EYE := Color("1d1d1d")
const HANDLE := Color("8a5a34")
const WOOD_CUT := Color("d8b27c")
const STEEL := Color("b9c0c7")
## Höhe der Hüfte. Um sie klappen die Beine beim Sitzen nach vorn.
const HIP := 0.42
const BREATH_SECONDS := 2.6
## Ein Doppelschritt beim Gehen, passend zu Balance.ELF_WORK["speed"].
const STRIDE_SECONDS := 0.55
const STRIDE := 0.75
## Beim Fällen dreht sich der Oberkörper vom Ausholen bis zum Treffer so weit. Bis zu diesem Teil des Schlags holt er aus.
const WIND_UP := 1.0
const FOLLOW := -0.15
const WIND_UP_SHARE := 0.78

## Verschiebt den Takt, damit nicht alle Elfen gleichzeitig atmen und schauen.
var phase := 0.0
var pose := Pose.STAND:
	set(value):
		if value != pose:
			pose = value
			_take_pose()
## Wie weit der Schlag beim Fällen ist, von 0 bis 1. Bei 1 trifft die Axt.
var swing := 0.0
## Die Stämme auf der Schulter, je Eintrag einer mit seiner Baumart.
var logs: Array[String] = []:
	set(value):
		if value != logs:
			logs = value
			_take_pose()

var _body: Node3D
## Links und rechts, in dieser Reihenfolge. Der Elf schaut nach +Z, deshalb ist links bei +X.
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _axe: Node3D
var _load: Array[Node3D] = []
var _bark: Array[MeshInstance3D] = []
var _head: Node3D
var _time := 0.0

static var _materials := {}


func _ready() -> void:
	_build_legs()
	_build_body()
	_build_head()
	_build_axe()
	_build_load()
	_take_pose()


func _process(delta: float) -> void:
	_time += delta
	var beat := _time * TAU / BREATH_SECONDS + phase
	_body.scale.y = 1.0 + 0.02 * sin(beat)
	# Langsames Umschauen. In der Pause hängt der Kopf, dann schaut keiner herum.
	_head.rotation.y = 0.45 * sin(beat * 0.31 + phase) if pose == Pose.STAND else 0.0
	if pose == Pose.WALK:
		var step := sin(_time * TAU / STRIDE_SECONDS + phase) * STRIDE
		_legs[0].rotation.x = step
		_legs[1].rotation.x = -step
		_arms[1].rotation.x = step * 0.7
		if logs.is_empty():
			_arms[0].rotation.x = -step * 0.7
	elif pose == Pose.CHOP:
		# Langsam ausholen, schnell zuschlagen.
		var back := swing / WIND_UP_SHARE
		_body.rotation.y = lerpf(FOLLOW, WIND_UP, smoothstep(0.0, 1.0, back)) if back < 1.0 \
				else lerpf(WIND_UP, FOLLOW, (swing - WIND_UP_SHARE) / (1.0 - WIND_UP_SHARE))


## Stellt alles so hin, wie es in dieser Haltung ruht. Was sich darin bewegt, macht _process.
func _take_pose() -> void:
	if _legs.is_empty() or _load.is_empty():
		return
	_body.rotation = Vector3(0.75 if pose == Pose.PICK else 0.0, 0.0, 0.0)
	_head.rotation.x = 0.35 if pose == Pose.SIT else 0.0
	_axe.visible = pose == Pose.CHOP
	for i in _load.size():
		_load[i].visible = i < logs.size()
		if i < logs.size():
			_bark[i].material_override = LowPoly.bark_material(logs[i])
	for i in 2:
		var side := 1.0 - i * 2.0
		_legs[i].rotation.x = -PI / 2.0 if pose == Pose.SIT else 0.0
		_arms[i].rotation = Vector3(0.0, 0.0, side * 0.3)
		if pose == Pose.CHOP:
			# Beide Hände an der Axt, nach vorn gestreckt.
			_arms[i].rotation = Vector3(-1.35, 0.0, side * -0.55)
		elif pose == Pose.PICK:
			_arms[i].rotation = Vector3(-0.9, 0.0, side * -0.2)
	if not logs.is_empty() and pose != Pose.PICK:
		# Die linke Hand hält die Stämme auf der Schulter.
		_arms[0].rotation = Vector3(-2.3, 0.0, 0.25)


func _build_legs() -> void:
	for side: float in [1.0, -1.0]:
		var leg := _pivot(self, Vector3(side * 0.1, HIP, 0.0))
		_box(leg, Vector3(0.15, 0.32, 0.17), Vector3(0.0, -0.15, 0.0), GREEN)
		_box(leg, Vector3(0.17, 0.13, 0.27), Vector3(0.0, 0.065 - HIP, 0.04), BOOT)
		_legs.append(leg)


func _build_body() -> void:
	_body = _pivot(self, Vector3(0.0, HIP, 0.0))
	_round(_body, 0.24, 0.17, 0.38, Vector3(0.0, 0.17, 0.0), ORANGE)
	for height: float in [0.08, 0.2]:
		var radius := lerpf(0.24, 0.17, (height + 0.02) / 0.38) + 0.012
		_round(_body, radius, radius, 0.045, Vector3(0.0, height, 0.0), STRIPE)
	for side: float in [1.0, -1.0]:
		var arm := _pivot(_body, Vector3(side * 0.19, 0.32, 0.0))
		_box(arm, Vector3(0.1, 0.27, 0.12), Vector3(0.0, -0.13, 0.0), ORANGE_DARK)
		_box(arm, Vector3(0.11, 0.04, 0.13), Vector3(0.0, -0.19, 0.0), STRIPE)
		_ball(arm, 0.06, Vector3(0.0, -0.3, 0.0), SKIN)
		_arms.append(arm)


## Die Axt liegt vor dem Bauch in beiden Händen und zeigt nach vorn, die Schneide in Richtung des Schlags.
func _build_axe() -> void:
	_axe = _pivot(_body, Vector3(0.0, 0.25, 0.2))
	_box(_axe, Vector3(0.04, 0.04, 0.62), Vector3(0.0, 0.0, 0.25), HANDLE)
	_box(_axe, Vector3(0.2, 0.05, 0.13), Vector3(-0.07, 0.0, 0.5), STEEL)


## Bis zu drei Stämme auf der linken Schulter, zwei unten und einer darauf.
func _build_load() -> void:
	for spot: Vector2 in [Vector2(0.33, 0.44), Vector2(0.52, 0.44), Vector2(0.425, 0.6)]:
		var piece := _pivot(_body, Vector3(spot.x, spot.y, 0.0))
		piece.rotation.x = PI / 2.0
		_bark.append(_round(piece, 0.095, 0.095, 1.2, Vector3.ZERO, HANDLE))
		_round(piece, 0.08, 0.08, 1.22, Vector3.ZERO, WOOD_CUT)
		_load.append(piece)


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
