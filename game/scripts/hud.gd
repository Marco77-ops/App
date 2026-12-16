extends CanvasLayer
## Anzeige: Geld, Ladung, Werkzeug, Fadenkreuz, Lebensbalken des anvisierten Baums, Hinweise.
## Die Elemente werden im Code gebaut, damit man hier alles auf einen Blick sieht.

var _stats: Label
var _hint: Label
var _toast: Label
var _tree_bar: ProgressBar
var _toast_time := 0.0

@onready var _player: Node = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	_stats = _make_label(18)
	_stats.position = Vector2(16, 12)

	var crosshair := ColorRect.new()
	crosshair.size = Vector2(6, 6)
	crosshair.color = Color(0.1, 0.1, 0.1)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(crosshair)

	_tree_bar = ProgressBar.new()
	_tree_bar.custom_minimum_size = Vector2(180, 12)
	_tree_bar.show_percentage = false
	_tree_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_tree_bar.position.y += 40
	add_child(_tree_bar)

	_hint = _make_label(18)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 24

	_toast = _make_label(28)
	_toast.add_theme_color_override("font_color", Color(0.95, 0.76, 0.31))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y += 20

	GameState.changed.connect(_refresh)
	GameState.toast.connect(_show_toast)
	_refresh()


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func _process(delta: float) -> void:
	_toast_time = maxf(0.0, _toast_time - delta)
	_toast.visible = _toast_time > 0.0

	var tree: Node = _player.target if _player else null
	_tree_bar.visible = tree != null
	if tree:
		_tree_bar.max_value = tree.MAX_HP
		_tree_bar.value = tree.hp
	_hint.text = _hint_text(tree != null)


func _refresh() -> void:
	_stats.text = "%d €\nStämme: %d / %d (%s)\nWerkzeug: %s\nBäume übrig: %d / %d" % [
		GameState.money,
		GameState.carrying, GameState.capacity(), GameState.CARRY[GameState.carry_level]["name"],
		GameState.current_tool()["name"],
		GameState.trees_left, GameState.trees_total,
	]


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 1.6


func _hint_text(aiming_at_tree: bool) -> String:
	if GameState.near_hut:
		var lines: PackedStringArray = []
		var tool := GameState.next_tool()
		if not tool.is_empty():
			lines.append("[E] %s kaufen (%d €)" % [tool["name"], tool["cost"]])
		var carry := GameState.next_carry()
		if not carry.is_empty():
			lines.append("[F] %s kaufen (%d €)" % [carry["name"], carry["cost"]])
		return "\n".join(lines)
	if GameState.carrying >= GameState.capacity():
		return "Voll beladen! Bring die Stämme zum gelben Ring an der Zentrale."
	if aiming_at_tree:
		return "Linke Maustaste halten zum Fällen"
	return ""
