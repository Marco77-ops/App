class_name CareerView
extends VBoxContainer
## Stelle und Aufgaben oben links (P5-04, docs/specs/befoerderungen.md): "Stelle 2 von 7: Aushilfe", darunter jede Aufgabe mit
## Kreis oder Haken. Die Beförderung selbst zeigt promotion_view.gd.

const TITLE := Color("ffd774")
const DONE := Color("8fd69a")
const GLOW := Color("eebc4e")
## So lange leuchtet eine Aufgabe, die gerade fertig wurde.
const GLOW_SECONDS := 1.6

## Wie oft schon eine Aufgabe aufgeleuchtet ist. Für Tests.
var lit := 0

var _title: Label
var _rows: VBoxContainer
var _place := -1
var _done: Array[bool] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_title = _make_label(TITLE)
	add_child(_title)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", -2)
	add_child(_rows)


func refresh() -> void:
	var tasks: Array = Balance.CAREER[GameState.career]["tasks"]
	var is_new := GameState.career != _place
	if is_new:
		_place = GameState.career
		_title.text = tr("HUD_CAREER") % [_place + 1, Balance.CAREER.size(), tr(Balance.CAREER[_place]["name"])]
		_build_rows(tasks.size())
	for i in tasks.size():
		var now := Career.is_done(GameState, tasks[i])
		var row := _rows.get_child(i)
		var label: Label = row.get_child(1)
		label.text = _text(tasks[i])
		if not is_new and now == _done[i]:
			continue
		row.get_child(0).done = now
		label.add_theme_color_override("font_color", DONE if now else Color.WHITE)
		_done[i] = now
		if now and not is_new:
			_light_up(row)


func title() -> String:
	return _title.text


func lines() -> Array:
	return _rows.get_children().map(func(row: Node) -> String: return row.get_child(1).text)


func done() -> Array[bool]:
	return _done


func _text(task: Dictionary) -> String:
	if not task.get("numbers", false):
		return tr(task["text"])
	var count: int = task["count"]
	return tr(task["text"]) % [ShopModel.thousands(count), ShopModel.thousands(mini(Career.have(GameState, task), count))]


func _build_rows(count: int) -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_done.resize(count)
	_done.fill(false)
	for i in count:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		row.add_child(TaskMark.new())
		row.add_child(_make_label(Color.WHITE))
		_rows.add_child(row)


func _light_up(row: Control) -> void:
	lit += 1
	Sfx.play(&"goal", -14.0, 0.0)
	# Über Weiß hinaus, damit auch der grüne Text sichtbar aufblitzt.
	row.modulate = GLOW * 1.6
	var glow := row.create_tween()
	glow.tween_property(row, "modulate", Color.WHITE, GLOW_SECONDS).set_ease(Tween.EASE_IN)


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label
