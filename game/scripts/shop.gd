extends CanvasLayer
## Laden an der Zentrale: Werkzeuge und Schlitten kaufen. Öffnet mit E im gelben Ring.
## Das Menü wird im Code gebaut und bei jeder Änderung des Spielstands neu gefüllt.

const GOLD := Color(0.95, 0.76, 0.31)

var _list: VBoxContainer
var _money: Label
var _confirm_new_game := false


func _ready() -> void:
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.07, 0.1, 0.14, 0.93)
	background.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", background)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Zentrale: Werkstatt-Laden"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	_money = Label.new()
	_money.add_theme_color_override("font_color", GOLD)
	_money.add_theme_font_size_override("font_size", 20)
	box.add_child(_money)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)

	GameState.changed.connect(_queue_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and (visible or GameState.near_hut):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	_confirm_new_game = false
	GameState.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void:
	visible = false
	GameState.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Nicht sofort neu bauen: Der Auslöser kann ein Knopf sein, der dabei gelöscht würde.
func _queue_refresh() -> void:
	if visible:
		_refresh.call_deferred()


func _refresh() -> void:
	_money.text = "%d €" % GameState.money
	for child in _list.get_children():
		child.queue_free()

	_add_heading("Werkzeuge")
	for i in GameState.TOOLS.size():
		var tool: Dictionary = GameState.TOOLS[i]
		var info := "%s: %d Schaden, %s Schläge pro Sekunde" % [tool["name"], tool["damage"], tool["rate"]]
		_add_item(info, i, GameState.tool_level, tool["cost"], GameState.buy_tool)

	_add_heading("Transport")
	for i in GameState.CARRY.size():
		var carry: Dictionary = GameState.CARRY[i]
		var info := "%s: trägt %d Stämme" % [carry["name"], carry["capacity"]]
		_add_item(info, i, GameState.carry_level, carry["cost"], GameState.buy_carry)

	_list.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	var close_button := Button.new()
	close_button.text = "Schließen (E)"
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	var new_game := Button.new()
	new_game.text = "Wirklich alles löschen?" if _confirm_new_game else "Neues Spiel"
	new_game.pressed.connect(_on_new_game_pressed)
	buttons.add_child(new_game)
	_list.add_child(buttons)


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.7, 0.78, 0.86))
	_list.add_child(label)


## Eine Zeile: links die Beschreibung, rechts "Gekauft", ein Kaufen-Knopf oder "Gesperrt".
func _add_item(info: String, level: int, owned_level: int, cost: int, buy: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = info
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if level <= owned_level:
		var owned := Label.new()
		owned.text = "Gekauft"
		row.add_child(owned)
	elif level == owned_level + 1:
		var button := Button.new()
		button.text = "Kaufen (%d €)" % cost
		button.disabled = GameState.money < cost
		button.pressed.connect(buy)
		row.add_child(button)
	else:
		var locked := Label.new()
		locked.text = "%d € (gesperrt)" % cost
		locked.modulate = Color(1, 1, 1, 0.5)
		row.add_child(locked)
	_list.add_child(row)


func _on_new_game_pressed() -> void:
	if not _confirm_new_game:
		_confirm_new_game = true
		_refresh.call_deferred()
		return
	close()
	GameState.new_game()
	GameState.near_hut = false
	GameState.save_game()
	get_tree().reload_current_scene()
