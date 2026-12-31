class_name PromotionView
extends Control
## Die Tafel einer Beförderung (P5-04, docs/specs/befoerderungen.md): neue Stelle und Prämie, oben in der Mitte, mit Fanfare.
## Sie hält nichts an. Solange ein Menü offen ist, wartet sie, sonst verdeckte der Laden genau den Moment des Kaufs.

const PANEL := Color(0.09, 0.125, 0.17, 0.94)
const GOLD := Color("eebc4e")
const TEXT := Color("f3f1ea")
const MUTED := Color("c3ccd8")
## Unter der Summe vom Zahltag und über dem Fadenkreuz.
const TOP := 138.0
const POP := 0.28
const FADE := 0.4

## true, solange der Zahltag noch läuft. Erst das Geld, dann die Beförderung. Setzt hud.gd.
var busy := false

var _waiting := -1
var _waiting_bonus := 0
var _panel: PanelContainer
var _lines: VBoxContainer
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	add_to_group(&"promotion_view")
	GameState.promoted.connect(_on_promoted)


func _process(_delta: float) -> void:
	if _waiting < 0 or busy or is_showing() or GameState.menu_open or GameState.in_main_menu:
		return
	# Sonst hat inzwischen ein neues Spiel angefangen, und niemand wurde befördert.
	if _waiting <= GameState.career:
		_show_place(_waiting, _waiting_bonus)
	_waiting = -1
	_waiting_bonus = 0


## Räumt die Tafel weg, auch eine, die noch wartet.
func clear() -> void:
	_waiting = -1
	_waiting_bonus = 0
	if _tween != null:
		_tween.kill()
	_panel.visible = false


func is_showing() -> bool:
	return _panel.visible


## Ob eine Beförderung noch darauf wartet, gezeigt zu werden.
func is_waiting() -> bool:
	return _waiting >= 0


## Was gerade auf der Tafel steht, Zeile für Zeile. Für Tests.
func texts() -> Array:
	return _lines.get_children().filter(func(line: Label) -> bool: return line.visible) \
			.map(func(line: Label) -> String: return line.text)


## Kommen mehrere, bevor die Tafel zu sehen war, zählt die höchste Stelle mit allen Prämien.
func _on_promoted(place: int, bonus: int) -> void:
	_waiting = maxi(_waiting, place)
	_waiting_bonus += bonus


func _show_place(place: int, bonus: int) -> void:
	var shown: Array[String] = [
		tr("CAREER_PROMOTED"), tr(Balance.CAREER[place]["name"]),
		tr("CAREER_PROMOTED_PLACE") % [place + 1, Balance.CAREER.size()],
		tr("CAREER_PROMOTED_BONUS") % ShopModel.thousands(bonus),
	]
	for i in shown.size():
		_lines.get_child(i).text = shown[i]
	_lines.get_child(3).visible = bonus > 0
	_panel.reset_size()
	_panel.position = Vector2((size.x - _panel.size.x) / 2.0, TOP)
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2.ONE * 0.6
	_panel.modulate.a = 0.0
	_panel.visible = true
	Sfx.play(&"promotion", -7.0, 0.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "scale", Vector2.ONE, POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, POP * 0.5)
	_tween.tween_interval(Balance.PROMOTION_SECONDS)
	_tween.tween_property(_panel, "modulate:a", 0.0, FADE)
	_tween.tween_callback(_panel.hide)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 36.0
	style.content_margin_right = 36.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 14.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_lines = VBoxContainer.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", -2)
	_panel.add_child(_lines)
	for look: Array in [[18, TEXT], [40, GOLD], [16, MUTED], [20, GOLD]]:
		var line := Label.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", look[0])
		line.add_theme_color_override("font_color", look[1])
		_lines.add_child(line)
