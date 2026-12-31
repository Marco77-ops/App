class_name TrinketView
extends Control
## Die kurze Tafel bei einem Fund (P3-13): das Stück, wie es sich dreht, sein Name und "5 von 12". Nach dem letzten kommt eine
## zweite für die goldene Nagelfeile. Sie hält nichts an. Offene Menüs, Zahltag und Beförderung haben Vorrang.

const PICTURE := 92
const SPIN := 1.6
const POP := 0.25
const FADE := 0.35

## true, solange etwas anderes an dieser Stelle steht. Setzt hud.gd.
var busy := false

## Was noch gezeigt werden soll: "piece", "title" und "line". Ohne "piece" ist es die Nagelfeile.
var _queue: Array[Dictionary] = []
var _panel: PanelContainer
var _title: Label
var _line: Label
var _frame: SubViewportContainer
var _view: SubViewport
var _model := MeshInstance3D.new()
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	add_to_group(&"trinket_view")
	GameState.trinket_found.connect(_on_found)


func _process(delta: float) -> void:
	if is_showing():
		_model.rotate_y(delta * SPIN)
	elif not _queue.is_empty() and not busy and not GameState.menu_open and not GameState.in_main_menu:
		_show_next()


func is_showing() -> bool:
	return _panel.visible


func waiting() -> int:
	return _queue.size()


## Was gerade auf der Tafel steht. Für Tests.
func texts() -> Array:
	return [_title.text, _line.text]


## Beendet die Tafel, die gerade zu sehen ist.
func skip() -> void:
	if _tween != null:
		_tween.kill()
	_hide()


## Räumt alles weg, auch was noch wartet.
func clear() -> void:
	_queue.clear()
	skip()


func _on_found(piece: String) -> void:
	# Kommen mehrere, bevor die Tafel zu sehen war, reicht das neueste. Die Zahl stimmt dann trotzdem.
	_queue = _queue.filter(func(entry: Dictionary) -> bool: return entry["piece"] == "")
	_queue.append({
		"piece": piece, "title": tr(Trinkets.PIECES[piece]),
		"line": tr("TRINKET_COUNT") % [GameState.trinkets.size(), Trinkets.PIECES.size()],
	})
	if GameState.has_gold_file():
		_queue.append({"piece": "", "title": tr(Balance.GOLD_FILE["name"]), "line": tr("TRINKET_FILE_WORKS")})


func _show_next() -> void:
	var entry: Dictionary = _queue.pop_front()
	_title.text = entry["title"]
	_line.text = entry["line"]
	var piece: String = entry["piece"]
	_frame.visible = piece != ""
	if piece != "":
		_model.mesh = TrinketModel.mesh(piece)
		_model.rotation.y = -0.6
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		Sfx.play(&"promotion", -7.0, 0.0)
	_panel.reset_size()
	_panel.position = Vector2((size.x - _panel.size.x) / 2.0, PromotionView.TOP)
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2.ONE * 0.7
	_panel.modulate.a = 0.0
	_panel.visible = true
	_tween = create_tween()
	_tween.tween_property(_panel, "scale", Vector2.ONE, POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, POP * 0.5)
	_tween.tween_interval(Balance.TRINKETS["panel_seconds"])
	_tween.tween_property(_panel, "modulate:a", 0.0, FADE)
	_tween.tween_callback(_hide)


func _hide() -> void:
	_panel.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = PromotionView.PANEL
	style.border_color = PromotionView.GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20.0
	style.content_margin_right = 28.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	_panel.add_child(row)
	_build_picture(row)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", -2)
	row.add_child(lines)
	_title = _add_line(lines, 32, PromotionView.GOLD)
	_line = _add_line(lines, 20, PromotionView.TEXT)


## Eine eigene kleine Welt für das Stück. Sie wird nur gezeichnet, solange die Tafel zu sehen ist.
func _build_picture(row: Control) -> void:
	_frame = SubViewportContainer.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.custom_minimum_size = Vector2.ONE * PICTURE
	row.add_child(_frame)
	_view = SubViewport.new()
	_view.size = Vector2i.ONE * PICTURE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_frame.add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	world.environment.ambient_light_energy = 0.6
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	_view.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 26.0
	camera.position = Vector3(0.0, 0.12, 1.75)
	camera.rotation.x = -0.07
	_view.add_child(camera)
	_view.add_child(_model)


func _add_line(lines: Control, font_size: int, color: Color) -> Label:
	var line := Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", color)
	lines.add_child(line)
	return line
