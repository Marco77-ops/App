class_name GoalView
extends HBoxContainer
## Nächstes Ziel unter dem Kontostand (P3-10): Kreis mit Icon, Balken und "45 / 60 €".
## Was das Ziel ist, bestimmt GoalModel. Hier wird nur gemalt. Farben und Icons wie im Laden.

const GOLD := Color("eebc4e")
const RING := Color("8d939c")
const CIRCLE_BG := Color("202c3a")
const BAR_BG := Color(0.0, 0.0, 0.0, 0.55)
const CIRCLE := 44.0
const ICON := 30.0
const BAR_SIZE := Vector2(170.0, 10.0)
const BAR_TIME := 0.4
## So oft pulsiert der Kreis, wenn das Ziel bezahlbar wird. Danach bleibt er nur gold.
const PULSES := 3

var _circle: PanelContainer
var _ring: StyleBoxFlat
var _icon: TextureRect
var _bar: ProgressBar
var _fill: StyleBoxFlat
var _label: Label
var _goal := {}
## Beim ersten Anzeigen wird nicht gefeiert, sonst klingelt es bei jedem Laden eines Spielstands.
var _first := true
var _bar_tween: Tween
var _pulse: Tween
var _textures := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)

	_circle = PanelContainer.new()
	_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_circle.custom_minimum_size = Vector2(CIRCLE, CIRCLE)
	_circle.pivot_offset = Vector2(CIRCLE, CIRCLE) / 2.0
	_circle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ring = StyleBoxFlat.new()
	_ring.bg_color = CIRCLE_BG
	_ring.set_corner_radius_all(int(CIRCLE / 2.0))
	_ring.set_border_width_all(3)
	_ring.set_content_margin_all((CIRCLE - ICON) / 2.0)
	# Ohne Kantenglättung sieht der Kreis stufig aus.
	_ring.anti_aliasing = true
	_circle.add_theme_stylebox_override("panel", _ring)
	add_child(_circle)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Die Icons liegen größer vor, als sie gezeigt werden. Mit Mipmaps bleiben sie dabei glatt.
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_circle.add_child(_icon)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(column)

	_bar = ProgressBar.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = BAR_SIZE
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.001
	var background := StyleBoxFlat.new()
	background.bg_color = BAR_BG
	background.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("background", background)
	_fill = StyleBoxFlat.new()
	_fill.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("fill", _fill)
	column.add_child(_bar)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	column.add_child(_label)


## Zeigt das Ziel für diesen Kontostand. Wird bei jeder Änderung und jedem Zahltag-Schritt gerufen.
func show_money(money: int) -> void:
	var goal := GoalModel.current(money)
	visible = not goal.is_empty()
	if goal.is_empty():
		_goal = goal
		return
	var is_new := not GoalModel.same(_goal, goal)
	var celebrate := not _first and GoalModel.became_ready(_goal, goal)
	_first = false
	_goal = goal

	var color := GOLD if goal["ready"] else Color.WHITE
	_ring.border_color = GOLD if goal["ready"] else RING
	_fill.bg_color = color
	_label.add_theme_color_override("font_color", color)
	_label.text = _text(goal, money)
	if is_new:
		_icon.texture = _texture(goal["icon"])
		_stop_pulse()
	_move_bar(goal["progress"], not is_new)
	if celebrate:
		_celebrate()


func _text(goal: Dictionary, money: int) -> String:
	if not goal["ready"]:
		var text := tr("HUD_GOAL_PROGRESS") % [ShopModel.thousands(money), ShopModel.thousands(goal["cost"])]
		if goal["wood"] == "":
			return text
		return tr("HUD_GOAL_WOOD") % [text, goal["wood_have"], goal["wood_count"], tr(Balance.TREE_KINDS[goal["wood"]]["name"])]
	var item := tr(goal["name"])
	if goal["level"] > 0:
		item = tr("SHOP_LEVEL") % [item, goal["level"]]
	return tr("HUD_GOAL_READY") % item


func _move_bar(progress: float, animated: bool) -> void:
	if _bar_tween != null:
		_bar_tween.kill()
	if not animated:
		_bar.value = progress
		return
	_bar_tween = create_tween()
	_bar_tween.tween_property(_bar, "value", progress, BAR_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _celebrate() -> void:
	Sfx.play(&"goal", -9.0, 0.0)
	_stop_pulse()
	_pulse = create_tween().set_loops(PULSES)
	_pulse.tween_property(_circle, "scale", Vector2.ONE * 1.18, 0.22).set_ease(Tween.EASE_OUT)
	_pulse.tween_property(_circle, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_IN)


func _stop_pulse() -> void:
	if _pulse != null:
		_pulse.kill()
	_circle.scale = Vector2.ONE


func _texture(icon: String) -> Texture2D:
	if not _textures.has(icon):
		var path := ShopModel.icon_path(icon)
		_textures[icon] = load(path) if ResourceLoader.exists(path) else null
		if _textures[icon] == null:
			push_warning("Icon fehlt: %s" % path)
	return _textures[icon]
