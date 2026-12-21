class_name AlertView
extends Control
## Meldung mit Pfeil, wenn eine Maschine steht und den Spieler braucht (P4-05, docs/specs/uebersicht.md).
## Was gemeldet wird, bestimmt FlowStatus.problem. Läuft alles, ist hier nichts zu sehen.

const PANEL := Color(0.125, 0.17, 0.23, 0.92)
const TITLE := Color("f4f1ea")
const MUTED := Color("c9c4b8")
const RED := Color(1.0, 0.42, 0.34)
const LAMP_SIZE := 14.0
const CHECK_SECONDS := 0.25
const FADE_SECONDS := 0.25
## So hoch über dem Boden zeigt der Pfeil hin, knapp über die höchste Lampe (Sägewerk).
const MARK_HEIGHT := 7.5
## Der Pfeil zeigt in seinem Knoten nach unten, die Spitze liegt im Nullpunkt.
const ARROW: PackedVector2Array = [Vector2(0.0, 0.0), Vector2(-15.0, -24.0), Vector2(15.0, -24.0)]
const ARROW_EDGE: PackedVector2Array = [Vector2(0.0, 5.0), Vector2(-20.0, -27.5), Vector2(20.0, -27.5)]
## Lücke zwischen der Spitze des Pfeils und der Entfernung dahinter.
const TEXT_GAP := 32.0

## Untere Kante der Anzeige oben links. Darunter steht die Meldung, darüber nie der Pfeil. Setzt hud.gd.
var below := 200.0

var _problem := {}
var _since := 0.0
var _wait := 0.0
var _box: PanelContainer
var _title: Label
var _why: Label
var _mark: Node2D
var _arrow: Node2D
var _distance: Label
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_mark()
	_build_box()
	_hide_all()


## true, solange eine Meldung zu sehen ist.
func is_showing() -> bool:
	return _box.visible


func _process(delta: float) -> void:
	if GameState.in_main_menu:
		_problem = {}
		_hide_all()
		return
	_since += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_SECONDS
		_check()
	if _box.visible:
		_box.position = Vector2(16.0, below + 12.0)
		_point()


func _check() -> void:
	var now := FlowStatus.problem(GameState.buildings, GameState.truck, GameState.elves_paused, GameState.elf_status)
	if now.get("title") != _problem.get("title"):
		_since = 0.0
		_hide_all()
	_problem = now
	if not _problem.is_empty() and not _box.visible and _since >= Balance.ALERT_DELAY:
		_announce()


func _announce() -> void:
	_title.text = tr(_problem["title"])
	_why.text = tr(_problem["why"])
	_box.reset_size()
	_box.visible = true
	Sfx.play(&"alert", -14.0, 0.0)
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)


func _hide_all() -> void:
	_box.visible = false
	_mark.visible = false


## Setzt den Pfeil über den Ort oder, wenn der nicht im Bild ist, an den Rand. Ohne Ort gibt es keinen Pfeil.
func _point() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _problem.has("at"):
		_mark.visible = false
		return
	var at: Vector3 = _problem["at"]
	var from := camera.global_position
	var meters := Vector2(at.x - from.x, at.z - from.z).length()
	_mark.visible = meters > Balance.ALERT_NEAR
	if not _mark.visible:
		return
	var target := at + Vector3.UP * MARK_HEIGHT
	var keep_clear := Rect2(Vector2.ZERO, _box.position + _box.size + Vector2(50.0, 60.0))
	var mark := Waypoint.place(camera.unproject_position(target), camera.is_position_behind(target),
			camera.to_local(target).x, size, keep_clear)
	var direction: Vector2 = mark["direction"]
	_mark.position = mark["spot"]
	_arrow.rotation = Vector2.DOWN.angle_to(direction)
	_distance.text = tr("HUD_ALERT_DISTANCE") % roundi(meters)
	_distance.reset_size()
	# Der Text ist breiter als hoch, deshalb braucht er neben dem Pfeil mehr Abstand als darüber.
	var half := _distance.size / 2.0
	_distance.position = -direction * (TEXT_GAP + absf(direction.x) * half.x + absf(direction.y) * half.y) - half


func _build_mark() -> void:
	_mark = Node2D.new()
	add_child(_mark)
	_arrow = Node2D.new()
	_mark.add_child(_arrow)
	for part: Array in [[ARROW_EDGE, Color(0.0, 0.0, 0.0, 0.85)], [ARROW, RED]]:
		var shape := Polygon2D.new()
		shape.polygon = part[0]
		shape.color = part[1]
		shape.antialiased = true
		_arrow.add_child(shape)
	_distance = _label(18, Color.WHITE)
	_distance.add_theme_color_override("font_outline_color", Color.BLACK)
	_distance.add_theme_constant_override("outline_size", 6)
	_mark.add_child(_distance)


func _build_box() -> void:
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 16.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_box.add_theme_stylebox_override("panel", style)
	add_child(_box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	# Derselbe rote Punkt wie an der Lampe, damit man beides zusammenbringt.
	var lamp := Panel.new()
	lamp.custom_minimum_size = Vector2.ONE * LAMP_SIZE
	lamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dot := StyleBoxFlat.new()
	dot.bg_color = RED
	dot.set_corner_radius_all(int(LAMP_SIZE / 2.0))
	lamp.add_theme_stylebox_override("panel", dot)
	row.add_child(lamp)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -2)
	row.add_child(lines)
	_title = _label(18, TITLE)
	lines.add_child(_title)
	_why = _label(16, MUTED)
	lines.add_child(_why)


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
