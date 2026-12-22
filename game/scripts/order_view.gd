class_name OrderView
extends HBoxContainer
## Der laufende Auftrag als eine Zeile unter dem nächsten Ziel (P5-07): kleines Bild, "Auftrag: 12 / 30 Birke, +240 €".

const ICON := 26.0
const GOLD := Color("eebc4e")
## So lange leuchtet die Zeile golden, nachdem etwas angerechnet wurde.
const GLOW_SECONDS := 1.2

var _label: Label
var _shown := ""
var _glow: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.texture = load(ShopModel.icon_path("auftrag"))
	add_child(icon)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)


func refresh() -> void:
	visible = not GameState.order.is_empty()
	if not visible:
		return
	var text := tr("HUD_ORDER") % [
		Orders.delivered(GameState.order), GameState.order["count"], tr(Balance.TREE_KINDS[GameState.order["kind"]]["name"]),
		ShopModel.thousands(Orders.bonus(GameState.order, GameState.price_factor())),
	]
	if text == _shown:
		return
	if _shown != "":
		_flash()
	_shown = text
	_label.text = text


func _flash() -> void:
	if _glow != null:
		_glow.kill()
	_label.modulate = GOLD
	_glow = create_tween()
	_glow.tween_property(_label, "modulate", Color.WHITE, GLOW_SECONDS).set_ease(Tween.EASE_IN)
