extends CanvasLayer
## Laden an der Zentrale: Werkzeuge und Schlitten kaufen. Öffnet mit E im gelben Ring.
## Das Menü wird im Code gebaut und bei jeder Änderung des Spielstands neu gefüllt.

const GOLD := Color(0.95, 0.76, 0.31)

var _list: VBoxContainer
var _money: Label


func _ready() -> void:
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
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
	title.text = tr("SHOP_TITLE")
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
	GameState.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void:
	visible = false
	GameState.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Gebäude werden nicht hier gekauft, sondern draußen gesetzt. Bezahlt wird beim Bauen.
func _start_build(type: String) -> void:
	close()
	GameState.build_requested.emit(type)


## Nicht sofort neu bauen: Der Auslöser kann ein Knopf sein, der dabei gelöscht würde.
func _queue_refresh() -> void:
	if visible:
		_refresh.call_deferred()


func _refresh() -> void:
	_money.text = tr("SHOP_MONEY") % GameState.money
	for child in _list.get_children():
		child.queue_free()

	_add_heading(tr("SHOP_TOOLS"))
	for i in Balance.TOOLS.size():
		var tool: Dictionary = Balance.TOOLS[i]
		_add_item(tr(tool["name"]), i, GameState.tool_level, tool["cost"], GameState.buy_tool)

	_add_heading(tr("SHOP_TRANSPORT"))
	for i in Balance.CARRY.size():
		var carry: Dictionary = Balance.CARRY[i]
		_add_item(tr(carry["name"]), i, GameState.carry_level, carry["cost"], GameState.buy_carry)

	_add_heading(tr("SHOP_VEHICLES"))
	var vehicle: Dictionary = Balance.VEHICLE
	_add_item(tr(vehicle["name"]), 0, 0 if GameState.has_vehicle else -1, vehicle["cost"], GameState.buy_vehicle)

	_add_heading(tr("SHOP_BUILDINGS"))
	var mill: Dictionary = Balance.BUILDINGS["sawmill"]
	var mill_index := _building_index("sawmill")
	if mill_index < 0:
		_add_item(tr(mill["name"]), 0, -1, mill["cost"], _start_build.bind("sawmill"))
	else:
		var mill_level: int = GameState.buildings[mill_index]["level"]
		_add_level(tr(mill["name"]), mill_level, GameState.next_building_level(mill_index),
				GameState.upgrade_building.bind(mill_index))
	_add_level(tr("BUILDING_HUT"), GameState.hut_level, GameState.next_hut_level(), GameState.upgrade_hut)

	_list.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	var close_button := Button.new()
	close_button.text = tr("SHOP_CLOSE")
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	_list.add_child(buttons)


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.7, 0.78, 0.86))
	_list.add_child(label)


func _building_index(type: String) -> int:
	for i in GameState.buildings.size():
		if GameState.buildings[i]["type"] == type:
			return i
	return -1


## Zeile für ein Gebäude mit Ausbaustufen: zeigt die nächste Stufe zum Kaufen oder die erreichte.
func _add_level(item: String, level: int, next: Dictionary, buy: Callable) -> void:
	if next.is_empty():
		_add_item(tr("SHOP_LEVEL") % [item, level + 1], 0, 0, 0, buy)
	else:
		_add_item(tr("SHOP_LEVEL") % [item, level + 2], 1, 0, next["cost"], buy)


## Eine Zeile, bewusst schlicht: links nur der Name, rechts "Gekauft", ein Kaufen-Knopf oder "Gesperrt".
func _add_item(info: String, level: int, owned_level: int, cost: int, buy: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = info
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if level <= owned_level:
		var owned := Label.new()
		owned.text = tr("SHOP_OWNED")
		row.add_child(owned)
	elif level == owned_level + 1:
		var button := Button.new()
		button.text = tr("SHOP_BUY") % cost
		button.disabled = GameState.money < cost
		button.pressed.connect(buy)
		row.add_child(button)
	else:
		var locked := Label.new()
		locked.text = tr("SHOP_LOCKED") % cost
		locked.modulate = Color(1, 1, 1, 0.5)
		row.add_child(locked)
	_list.add_child(row)

