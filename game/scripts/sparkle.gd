class_name Sparkle
extends Node3D
## Funkeln, das man von Weitem sieht (P3-13): ein paar flache Sterne, die nacheinander aufblitzen, jedes Mal woanders.
## Auf Entfernung werden sie größer, sonst gingen sie zwischen den Bäumen unter.

const STARS := 3
## So lange dauert ein Aufblitzen, in Sekunden.
const BLINK := 1.3
const COLOR := Color("ffe680")
## Größe je Meter Entfernung, dazu die kleinste und die größte in Metern.
const GROWTH := 0.055
const SMALLEST := 0.14
const BIGGEST := 2.0

## So weit rückt das Funkeln auf die Kamera zu, damit es nicht in der eigenen Krone steckt.
var pull := 0.5

var _time := randf() * 10.0

static var _star: ArrayMesh


func _ready() -> void:
	visible = false
	for i in STARS:
		var star := MeshInstance3D.new()
		star.mesh = _star_mesh()
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(star)


## Richtet das Funkeln auf diese Kamera aus. Zu weit weg ist es aus.
func shine(camera: Camera3D, delta: float) -> void:
	var way := camera.global_position - global_position
	var distance := way.length()
	var reach: float = Balance.TRINKETS["sparkle_range"]
	visible = distance < reach
	if not visible:
		return
	_time += delta
	var front := global_position + way.normalized() * minf(pull, distance * 0.5)
	# Am Rand der Reichweite wächst es aus dem Nichts, statt plötzlich da zu sein.
	var size := clampf(distance * GROWTH, SMALLEST, BIGGEST) * smoothstep(reach, reach * 0.8, distance)
	for i in STARS:
		var turn := _time / BLINK + float(i) / STARS
		var angle := floorf(turn) * 2.4 + i * 2.1
		var star: MeshInstance3D = get_child(i)
		star.global_position = front + (camera.global_basis.x * cos(angle) + camera.global_basis.y * sin(angle)) * (0.2 + size * 0.7)
		star.scale = Vector3.ONE * maxf(0.001, size * pow(sin(fposmod(turn, 1.0) * PI), 2.0) * (1.0 - 0.25 * i))


## Vier lange Zacken und dazwischen vier Kerben, immer zur Kamera gedreht.
static func _star_mesh() -> ArrayMesh:
	if _star == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			for point: Vector3 in [Vector3.ZERO, _corner(i + 1), _corner(i)]:
				tool.add_vertex(point)
		_star = tool.commit()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = COLOR
		material.disable_fog = true
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_star.surface_set_material(0, material)
	return _star


static func _corner(i: int) -> Vector3:
	var turn := TAU * i / 8.0
	return Vector3(sin(turn), cos(turn), 0.0) * (1.0 if i % 2 == 0 else 0.22)
