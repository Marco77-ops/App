extends RefCounted
## Modelle für die Entwürfe zu P3-13, alles im Code gebaut: zwölf Schmuckstücke, ein Brief, Fuchs und Reh.
## Jedes Schmuckstück ist rund 60 cm groß, die Mitte liegt im Nullpunkt, vorn ist +Z.

const NAMES: Array[String] = [
	"kugel", "strohstern", "glocke", "zuckerstange", "nussknacker", "lebkuchen",
	"kerze", "geschenk", "schneemann", "socke", "gurke", "spitze",
]
const RED := Color("c8202f")
const WHITE := Color("f6f3ea")
const GOLD := Color("e9b43a")
const DARK := Color("2a2526")
const STRAW := Color("e6c46d")
const COOKIE := Color("a8652f")
const TEAL := Color("1f7f86")
const PICKLE := Color("4f8f2f")
const SKIN := Color("efc3a0")
const FOX := Color("d8692a")
const DEER := Color("a5734a")

static var _material: StandardMaterial3D

var _tool := SurfaceTool.new()
var _pose := Transform3D.IDENTITY


static func build(piece: String) -> MeshInstance3D:
	var maker: Object = load("res://_mess/stuecke.gd").new()
	maker._tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	maker._tool.set_smooth_group(-1)
	maker.call("_" + piece)
	return maker._finish()


func _finish() -> MeshInstance3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.55
	_tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = _tool.commit()
	node.mesh.surface_set_material(0, _material)
	return node


# --- Schmuck ---

func _kugel() -> void:
	_ball(Vector3(0, -0.04, 0), 0.27, RED, 10, 7, {3: WHITE})
	_cap(0.24)


func _strohstern() -> void:
	for i in 4:
		_pose = Transform3D(Basis(Vector3.BACK, PI * i / 4.0), Vector3.ZERO)
		_box(Vector3(0.055, 0.62, 0.03), Vector3(0, 0, 0.012 * i), STRAW.darkened(0.06 * (i % 2)))
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.03, 0.2, 0.025), Vector3(0.05, 0.2 * side, 0.012 * i), STRAW.lightened(0.12))
			_box(Vector3(0.03, 0.2, 0.025), Vector3(-0.05, 0.2 * side, 0.012 * i), STRAW.lightened(0.12))
	_pose = Transform3D.IDENTITY
	_ball(Vector3(0, 0, 0.03), 0.075, RED, 6, 4)


func _glocke() -> void:
	_lathe([Vector2(0.27, -0.24), Vector2(0.25, -0.18), Vector2(0.18, -0.02), Vector2(0.15, 0.12), Vector2(0.07, 0.2), Vector2(0, 0.21)], 9, GOLD)
	_lathe([Vector2(0, -0.2), Vector2(0.24, -0.24)], 9, GOLD.darkened(0.45))
	_ball(Vector3(0, -0.27, 0), 0.065, GOLD.darkened(0.3), 6, 4)
	_tube(Vector3(0, 0.23, 0.03), Vector3(0.2, 0.3, 0.05), 0.03, 0.09, RED, 4)
	_tube(Vector3(0, 0.23, 0.03), Vector3(-0.2, 0.3, 0.05), 0.03, 0.09, RED, 4)
	_ball(Vector3(0, 0.23, 0.05), 0.05, RED.darkened(0.15), 6, 4)


func _zuckerstange() -> void:
	var way: Array[Vector3] = []
	for i in 6:
		way.append(Vector3(-0.1, -0.3 + i * 0.075, 0))
	for i in 7:
		var turn := PI - PI * i / 6.0
		way.append(Vector3(0.04 + cos(turn) * 0.14, 0.14 + sin(turn) * 0.16, 0))
	way.append(Vector3(0.18, 0.06, 0))
	for i in way.size() - 1:
		_tube(way[i], way[i + 1], 0.056, 0.056, RED if i % 2 == 0 else WHITE, 7)


func _nussknacker() -> void:
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.09, 0.08, 0.13), Vector3(0.065 * side, -0.28, 0.02), DARK)
		_box(Vector3(0.08, 0.13, 0.08), Vector3(0.065 * side, -0.18, 0), WHITE)
		_box(Vector3(0.065, 0.2, 0.09), Vector3(0.17 * side, -0.0, 0), RED.darkened(0.12))
		_box(Vector3(0.07, 0.05, 0.09), Vector3(0.17 * side, -0.12, 0), SKIN)
		_box(Vector3(0.09, 0.03, 0.11), Vector3(0.165 * side, 0.105, 0), GOLD)
		_box(Vector3(0.025, 0.03, 0.02), Vector3(0.045 * side, 0.185, 0.085), DARK)
	_box(Vector3(0.25, 0.23, 0.15), Vector3(0, 0.0, 0), RED)
	_box(Vector3(0.26, 0.035, 0.16), Vector3(0, -0.08, 0), GOLD)
	for i in 3:
		_box(Vector3(0.03, 0.03, 0.02), Vector3(0, 0.085 - i * 0.055, 0.08), GOLD)
	_box(Vector3(0.17, 0.13, 0.15), Vector3(0, 0.175, 0), SKIN)
	_box(Vector3(0.13, 0.05, 0.03), Vector3(0, 0.135, 0.08), WHITE)
	_box(Vector3(0.09, 0.07, 0.03), Vector3(0, 0.085, 0.085), WHITE)
	_box(Vector3(0.2, 0.1, 0.17), Vector3(0, 0.285, 0), DARK)
	_box(Vector3(0.21, 0.025, 0.18), Vector3(0, 0.24, 0), GOLD)


func _lebkuchen() -> void:
	_pose = Transform3D(Basis.from_scale(Vector3(1, 1, 0.45)), Vector3.ZERO)
	_ball(Vector3(0, 0.17, 0), 0.14, COOKIE, 8, 5)
	_tube(Vector3(0, -0.12, 0), Vector3(0, 0.1, 0), 0.15, 0.11, COOKIE, 8)
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(0.05 * side, 0.03, 0), Vector3(0.25 * side, 0.06, 0), 0.075, 0.07, COOKIE, 7)
		_tube(Vector3(0.06 * side, -0.08, 0), Vector3(0.13 * side, -0.29, 0), 0.085, 0.075, COOKIE, 7)
	_pose = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(0.05 * side, 0.2, 0.055), 0.02, WHITE, 5, 3)
		_box(Vector3(0.022, 0.12, 0.02), Vector3(0.215 * side, 0.055, 0.035), WHITE)
		_box(Vector3(0.12, 0.022, 0.02), Vector3(0.122 * side, -0.24, 0.035), WHITE)
	_box(Vector3(0.09, 0.02, 0.02), Vector3(0, 0.12, 0.062), WHITE)
	_ball(Vector3(0, 0.03, 0.07), 0.026, RED, 5, 3)
	_ball(Vector3(0, -0.06, 0.07), 0.026, RED, 5, 3)


func _kerze() -> void:
	_lathe([Vector2(0.0, -0.26), Vector2(0.15, -0.26), Vector2(0.19, -0.2), Vector2(0.07, -0.19)], 8, GOLD)
	_lathe([Vector2(0.075, -0.2), Vector2(0.075, 0.1), Vector2(0.05, 0.12), Vector2(0, 0.11)], 8, WHITE)
	_tube(Vector3(0.05, 0.12, 0.05), Vector3(0.07, -0.02, 0.05), 0.02, 0.025, WHITE.darkened(0.06), 5)
	_lathe([Vector2(0, 0.12), Vector2(0.055, 0.18), Vector2(0.035, 0.25), Vector2(0, 0.33)], 6, Color("ff9a1f"))
	_tube(Vector3(0, -0.26, 0), Vector3(0, -0.34, 0), 0.05, 0.02, GOLD.darkened(0.3), 5)


func _geschenk() -> void:
	_box(Vector3(0.42, 0.36, 0.42), Vector3(0, -0.08, 0), TEAL)
	_box(Vector3(0.46, 0.09, 0.46), Vector3(0, 0.13, 0), TEAL.lightened(0.1))
	_box(Vector3(0.09, 0.47, 0.47), Vector3(0, -0.055, 0), GOLD)
	_box(Vector3(0.47, 0.47, 0.09), Vector3(0, -0.055, 0), GOLD)
	_tube(Vector3(0, 0.18, 0), Vector3(0.16, 0.28, 0.02), 0.03, 0.075, GOLD, 4)
	_tube(Vector3(0, 0.18, 0), Vector3(-0.16, 0.28, 0.02), 0.03, 0.075, GOLD, 4)
	_ball(Vector3(0, 0.2, 0), 0.05, GOLD.darkened(0.15), 6, 4)


func _schneemann() -> void:
	_ball(Vector3(0, -0.16, 0), 0.19, WHITE, 9, 6)
	_ball(Vector3(0, 0.1, 0), 0.135, WHITE, 9, 6)
	_tube(Vector3(0, 0.1, 0.12), Vector3(0, 0.08, 0.26), 0.03, 0.004, Color("ef7d23"), 5)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(0.05 * side, 0.145, 0.12), 0.018, DARK, 5, 3)
		_tube(Vector3(0.16 * side, -0.1, 0), Vector3(0.32 * side, 0.04, 0.02), 0.016, 0.01, Color("6b4527"), 4)
	for i in 2:
		_ball(Vector3(0, -0.1 - i * 0.09, 0.19), 0.02, DARK, 5, 3)
	_tube(Vector3(0, -0.02, 0), Vector3(0, 0.025, 0), 0.135, 0.13, RED, 9)
	_box(Vector3(0.05, 0.14, 0.03), Vector3(0.08, -0.08, 0.17), RED)
	_tube(Vector3(0, 0.2, 0), Vector3(0, 0.225, 0), 0.16, 0.16, DARK, 9)
	_tube(Vector3(0, 0.22, 0), Vector3(0, 0.35, 0), 0.1, 0.1, DARK, 9)


func _socke() -> void:
	_tube(Vector3(-0.06, 0.17, 0), Vector3(-0.06, 0.31, 0), 0.135, 0.135, WHITE, 8)
	_tube(Vector3(-0.06, -0.12, 0), Vector3(-0.06, 0.19, 0), 0.105, 0.11, RED, 8)
	_ball(Vector3(-0.06, -0.16, 0), 0.112, WHITE, 8, 5)
	_tube(Vector3(-0.04, -0.17, 0), Vector3(0.13, -0.2, 0), 0.108, 0.1, RED, 8)
	_ball(Vector3(0.15, -0.2, 0), 0.105, WHITE, 8, 5)
	_box(Vector3(0.03, 0.09, 0.02), Vector3(-0.16, 0.34, 0), GOLD)


func _gurke() -> void:
	var way: Array[Vector3] = [Vector3(0.05, -0.27, 0), Vector3(-0.01, -0.2, 0), Vector3(-0.05, -0.08, 0), Vector3(-0.05, 0.06, 0), Vector3(-0.01, 0.17, 0), Vector3(0.03, 0.23, 0)]
	var thick: Array[float] = [0.03, 0.095, 0.125, 0.125, 0.1, 0.05]
	for i in way.size() - 1:
		_tube(way[i], way[i + 1], thick[i], thick[i + 1], PICKLE.lightened(0.05 * (i % 2)), 8)
	for i in 11:
		var turn := i * 2.4
		var y := -0.19 + i * 0.034
		_ball(Vector3(-0.045 + cos(turn) * 0.115, y, sin(turn) * 0.115), 0.022, PICKLE.lightened(0.28), 5, 3)
	_tube(Vector3(0.03, 0.21, 0), Vector3(0.05, 0.29, 0), 0.055, 0.05, GOLD, 7)
	_box(Vector3(0.016, 0.06, 0.05), Vector3(0.055, 0.31, 0), GOLD.darkened(0.2))


func _spitze() -> void:
	var points := 5
	for i in points * 2:
		var here := _star_point(i, points)
		var next := _star_point(i + 1, points)
		var shade := GOLD if i % 2 == 0 else GOLD.darkened(0.2)
		for side: float in [-1.0, 1.0]:
			_tri(here, next, Vector3(0, 0.06, 0.09 * side), Vector3(0, 0.06, 0), shade)
	_tube(Vector3(0, -0.32, 0), Vector3(0, -0.08, 0), 0.085, 0.035, GOLD.darkened(0.12), 7)


func _star_point(i: int, points: int) -> Vector3:
	var turn := PI / 2.0 + PI * i / points
	return Vector3(cos(turn), sin(turn), 0) * (0.31 if i % 2 == 0 else 0.135) + Vector3(0, 0.06, 0)


# --- Andere Vorschläge ---

## Ein Umschlag, wie er im Schnee steckt.
func _brief() -> void:
	_box(Vector3(0.62, 0.42, 0.025), Vector3.ZERO, Color("f3e6c4"))
	for side: float in [-1.0, 1.0]:
		_tri(Vector3(-0.31, 0.21, 0.015), Vector3(0.31, 0.21, 0.015), Vector3(0, -0.03, 0.03), Vector3(0, 0, -1), Color("dfcb98"))
	_ball(Vector3(0, -0.02, 0.03), 0.05, RED, 7, 4)


func _fuchs() -> void:
	_tube(Vector3(0, 0.42, -0.3), Vector3(0, 0.46, 0.28), 0.15, 0.17, FOX, 7)
	_tube(Vector3(0, 0.46, 0.2), Vector3(0, 0.66, 0.44), 0.15, 0.1, FOX, 7)
	_tube(Vector3(0, 0.4, 0.26), Vector3(0, 0.56, 0.44), 0.11, 0.07, WHITE, 6)
	_tube(Vector3(0, 0.7, 0.36), Vector3(0, 0.67, 0.56), 0.14, 0.1, FOX, 7)
	_tube(Vector3(0, 0.65, 0.54), Vector3(0, 0.62, 0.74), 0.08, 0.025, WHITE, 6)
	_ball(Vector3(0, 0.63, 0.75), 0.03, DARK, 5, 3)
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(0.08 * side, 0.78, 0.4), Vector3(0.11 * side, 0.96, 0.38), 0.06, 0.004, FOX.darkened(0.25), 4)
		_ball(Vector3(0.07 * side, 0.72, 0.56), 0.02, DARK, 5, 3)
		for z: float in [-0.24, 0.24]:
			_tube(Vector3(0.09 * side, 0.4, z), Vector3(0.09 * side, 0.16, z), 0.06, 0.04, FOX, 5)
			_tube(Vector3(0.09 * side, 0.17, z), Vector3(0.09 * side, 0, z + 0.02), 0.042, 0.04, DARK, 5)
	_tube(Vector3(0, 0.44, -0.28), Vector3(0, 0.4, -0.55), 0.06, 0.13, FOX, 6)
	_tube(Vector3(0, 0.4, -0.55), Vector3(0, 0.46, -0.8), 0.13, 0.09, FOX, 6)
	_tube(Vector3(0, 0.46, -0.8), Vector3(0, 0.52, -0.95), 0.09, 0.01, WHITE, 6)


func _reh() -> void:
	_tube(Vector3(0, 0.95, -0.45), Vector3(0, 0.98, 0.4), 0.22, 0.2, DEER, 7)
	_tube(Vector3(0, 1.0, 0.32), Vector3(0, 1.45, 0.62), 0.15, 0.09, DEER, 6)
	_tube(Vector3(0, 1.5, 0.52), Vector3(0, 1.42, 0.86), 0.11, 0.05, DEER, 6)
	_ball(Vector3(0, 1.42, 0.87), 0.04, DARK, 5, 3)
	_ball(Vector3(0, 0.98, -0.5), 0.15, WHITE, 6, 4)
	for side: float in [-1.0, 1.0]:
		_tube(Vector3(0.07 * side, 1.55, 0.52), Vector3(0.23 * side, 1.66, 0.46), 0.05, 0.01, DEER.darkened(0.2), 4)
		_ball(Vector3(0.09 * side, 1.5, 0.64), 0.02, DARK, 5, 3)
		for z: float in [-0.36, 0.3]:
			_tube(Vector3(0.12 * side, 0.9, z), Vector3(0.12 * side, 0.45, z), 0.08, 0.04, DEER, 5)
			_tube(Vector3(0.12 * side, 0.46, z), Vector3(0.12 * side, 0, z), 0.04, 0.035, DEER.darkened(0.35), 5)


## Vierzackiges Funkeln, flach, für die Kamera gedreht.
func _funkeln() -> void:
	for i in 8:
		var a := _spark_point(i)
		var b := _spark_point(i + 1)
		_tri(a, b, Vector3.ZERO, Vector3(0, 0, -1), Color("fff6cf"))


func _spark_point(i: int) -> Vector3:
	var turn := PI / 2.0 + TAU * i / 8.0
	return Vector3(cos(turn), sin(turn), 0) * (0.3 if i % 2 == 0 else 0.05)


# --- Bausteine ---

func _cap(y: float) -> void:
	_tube(Vector3(0, y - 0.03, 0), Vector3(0, y + 0.05, 0), 0.07, 0.06, GOLD, 7)
	_box(Vector3(0.016, 0.06, 0.05), Vector3(0, y + 0.07, 0), GOLD.darkened(0.2))


func _ball(at: Vector3, radius: float, color: Color, sides: int, rows: int, bands := {}) -> void:
	for row in rows:
		var a0 := -PI / 2.0 + PI * row / rows
		var a1 := -PI / 2.0 + PI * (row + 1) / rows
		var shade: Color = bands.get(row, color)
		_ring(at + Vector3.UP * sin(a0) * radius, cos(a0) * radius, at + Vector3.UP * sin(a1) * radius, cos(a1) * radius, Vector3.RIGHT, Vector3.BACK, at, shade, sides)


func _lathe(profile: Array, sides: int, color: Color) -> void:
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		# Der Bezugspunkt liegt auf der Achse, versetzt nach der Neigung der Fläche, damit auch Deckel richtig herum zeigen.
		var inside := Vector3(0, (a.y + b.y) / 2.0 - 0.2 * signf(a.x - b.x), 0) if absf(a.y - b.y) < absf(a.x - b.x) else Vector3(0, (a.y + b.y) / 2.0, 0)
		_ring(Vector3(0, a.y, 0), a.x, Vector3(0, b.y, 0), b.x, Vector3.RIGHT, Vector3.BACK, inside, color, sides)


func _tube(from: Vector3, to: Vector3, r0: float, r1: float, color: Color, sides: int) -> void:
	var way := (to - from).normalized()
	var x := way.cross(Vector3.FORWARD if absf(way.z) < 0.7 else Vector3.UP).normalized()
	var z := x.cross(way).normalized()
	var middle := (from + to) / 2.0
	_ring(from, r0, to, r1, x, z, middle, color, sides)
	_ring(from, 0.0, from, r0, x, z, middle, color, sides)
	_ring(to, r1, to, 0.0, x, z, middle, color, sides)


func _ring(c0: Vector3, r0: float, c1: Vector3, r1: float, x: Vector3, z: Vector3, inside: Vector3, color: Color, sides: int) -> void:
	for i in sides:
		var d0 := x * cos(TAU * i / sides) + z * sin(TAU * i / sides)
		var d1 := x * cos(TAU * (i + 1) / sides) + z * sin(TAU * (i + 1) / sides)
		if r0 > 0.0:
			_tri(c0 + d0 * r0, c0 + d1 * r0, c1 + d0 * r1, inside, color)
		if r1 > 0.0:
			_tri(c0 + d1 * r0, c1 + d1 * r1, c1 + d0 * r1, inside, color)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var h := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = h[axis] * side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			_tri(at + n - u - v, at + n + u - v, at + n + u + v, at, color)
			_tri(at + n - u - v, at + n + u + v, at + n - u + v, at, color)


## Ein Dreieck, dessen Vorderseite von "inside" weg zeigt.
func _tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color) -> void:
	a = _pose * a
	b = _pose * b
	c = _pose * c
	var out := (a + b + c) / 3.0 - _pose * inside
	if (b - a).cross(c - a).dot(out) > 0.0:
		var other := b
		b = c
		c = other
	_tool.set_color(color)
	for point: Vector3 in [a, b, c]:
		_tool.add_vertex(point)
