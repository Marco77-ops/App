class_name GameMenu
extends CanvasLayer
## Hauptmenü über der lebenden Welt, Pausemenü (Esc) und Einstellungen.
## Im Hauptmenü kreist eine eigene Kamera um die Zentrale, die Welt läuft weiter.
## In der Pause steht das Spiel still.

enum Page { NONE, MAIN, PAUSE, SETTINGS }

const GOLD := Color(0.93, 0.74, 0.31)
const DARK := Color(0.07, 0.1, 0.14)
const BUTTON := Color(0.17, 0.22, 0.29, 0.92)
const ORBIT_CENTER := Vector3(0.0, 2.2, 0.0)
## Kleiner als die Lichtung (Balance.CLEARING_RADIUS), sonst steht die Kamera in einer Tanne.
const ORBIT_RADIUS := 11.5
const ORBIT_HEIGHT := 3.6
## Umdrehungen der Menü-Kamera in Radiant pro Sekunde.
const ORBIT_SPEED := 0.08

## Vor einem Neuladen der Szene auf true setzen, um ohne Hauptmenü direkt im Spiel zu landen.
static var skip_main_menu := false

var page := Page.NONE

var _camera: Camera3D
## Start schräg vor der Tür. So steht die Schmucktanne rechts neben der Zentrale und nicht davor.
var _angle := 1.35
## Von welcher Seite die Einstellungen geöffnet wurden.
var _settings_origin := Page.MAIN
var _confirm_new_game := false

var _shade: TextureRect
var _dim: ColorRect
var _main_box: VBoxContainer
var _main_buttons: VBoxContainer
var _save_info: Label
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 3
	_camera = Camera3D.new()
	_camera.fov = 60.0
	add_child(_camera)
	_build()
	# Der Wald wird erst nach diesem Skript gepflanzt, die Zahlen kommen also später.
	GameState.changed.connect(_update_save_info)
	if skip_main_menu:
		skip_main_menu = false
		_show(Page.NONE)
	else:
		_show(Page.MAIN)


func _process(delta: float) -> void:
	if not _camera.current:
		return
	_angle += ORBIT_SPEED * delta
	_camera.global_position = ORBIT_CENTER + Vector3(cos(_angle) * ORBIT_RADIUS, ORBIT_HEIGHT, sin(_angle) * ORBIT_RADIUS)
	_camera.look_at(ORBIT_CENTER)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if page == Page.NONE and not GameState.menu_open:
		open_pause()
	elif page == Page.PAUSE:
		resume()
	elif page == Page.SETTINGS:
		_show(_settings_origin)
	else:
		return
	get_viewport().set_input_as_handled()


func open_pause() -> void:
	_show(Page.PAUSE)


func resume() -> void:
	_show(Page.NONE)


# --- Seitenwechsel ---

func _show(new_page: Page) -> void:
	page = new_page
	var in_main := page == Page.MAIN or (page == Page.SETTINGS and _settings_origin == Page.MAIN)
	get_tree().paused = page != Page.NONE and not in_main
	GameState.menu_open = page != Page.NONE
	GameState.in_main_menu = in_main
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if page == Page.NONE else Input.MOUSE_MODE_VISIBLE
	if in_main:
		_camera.make_current()
	elif _camera.current:
		_camera.clear_current(true)

	visible = page != Page.NONE
	_shade.visible = in_main
	_dim.visible = not in_main
	_main_box.visible = page == Page.MAIN
	_panel.visible = page == Page.PAUSE or page == Page.SETTINGS
	match page:
		Page.MAIN:
			_fill_main()
		Page.PAUSE:
			_fill_pause()
		Page.SETTINGS:
			_fill_settings()
	GameState.changed.emit()


func _fill_main() -> void:
	_clear(_main_buttons)
	var first: Button
	if GameState.has_save():
		first = _add_button(_main_buttons, tr("MENU_CONTINUE"), resume, true)
		var label := tr("MENU_NEW_GAME_CONFIRM") if _confirm_new_game else tr("MENU_NEW_GAME")
		_add_button(_main_buttons, label, _on_new_game)
	else:
		first = _add_button(_main_buttons, tr("MENU_START"), _on_first_start, true)
	_update_save_info()
	_add_button(_main_buttons, tr("MENU_SETTINGS"), _open_settings)
	_add_button(_main_buttons, tr("MENU_QUIT"), _quit)
	_fade_in(_main_buttons)
	first.grab_focus.call_deferred()


func _update_save_info() -> void:
	if page != Page.MAIN or not GameState.has_save():
		_save_info.text = ""
		return
	_save_info.text = tr("MENU_SAVE_INFO") % [
		GameState.money, tr(GameState.current_tool()["name"]), GameState.trees_left, GameState.trees_total]


func _fill_pause() -> void:
	_panel_title.text = tr("MENU_PAUSE")
	_clear(_panel_body)
	var first := _add_button(_panel_body, tr("MENU_RESUME"), resume, true)
	_add_button(_panel_body, tr("MENU_SETTINGS"), _open_settings)
	_add_button(_panel_body, tr("MENU_TO_MAIN"), _to_main_menu)
	_add_button(_panel_body, tr("MENU_QUIT"), _quit)
	first.grab_focus.call_deferred()


func _fill_settings() -> void:
	_panel_title.text = tr("MENU_SETTINGS")
	_clear(_panel_body)
	_add_slider(tr("SETTINGS_VOLUME"), Settings.volume * 100.0, 0.0, 100.0,
			func(value: float) -> void: Settings.set_volume(value / 100.0))
	_add_slider(tr("SETTINGS_MOUSE"), Settings.mouse_sensitivity * 100.0,
			Settings.MIN_MOUSE_SENSITIVITY * 100.0, Settings.MAX_MOUSE_SENSITIVITY * 100.0,
			func(value: float) -> void: Settings.set_mouse_sensitivity(value / 100.0))
	_add_toggle(tr("SETTINGS_FULLSCREEN"), Settings.fullscreen, Settings.set_fullscreen)
	_add_toggle(tr("SETTINGS_SHADOWS"), Settings.shadows, Settings.set_shadows)
	var back := _add_button(_panel_body, tr("MENU_BACK"), func() -> void: _show(_settings_origin), true)
	back.grab_focus.call_deferred()


# --- Aktionen ---

func _open_settings() -> void:
	_settings_origin = page
	_show(Page.SETTINGS)


func _on_first_start() -> void:
	GameState.save_requested.emit()
	resume()


func _on_new_game() -> void:
	if not _confirm_new_game:
		_confirm_new_game = true
		_fill_main.call_deferred()
		return
	GameState.new_game()
	GameState.save_game()
	skip_main_menu = true
	get_tree().reload_current_scene()


func _to_main_menu() -> void:
	GameState.save_requested.emit()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _quit() -> void:
	if not GameState.in_main_menu:
		GameState.save_requested.emit()
	get_tree().quit()


# --- Aufbau ---

func _build() -> void:
	# Dunkler Verlauf von links, damit Titel und Knöpfe im Hauptmenü lesbar sind.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(DARK, 0.88))
	gradient.set_color(1, Color(DARK, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 4
	_shade = TextureRect.new()
	_shade.texture = texture
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_shade.custom_minimum_size.x = 760
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_dim = ColorRect.new()
	_dim.color = Color(DARK, 0.6)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	_main_box = VBoxContainer.new()
	_main_box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_main_box.offset_left = 72
	_main_box.offset_top = 64
	_main_box.offset_bottom = -40
	_main_box.custom_minimum_size.x = 360
	_main_box.add_theme_constant_override("separation", 0)
	add_child(_main_box)

	var title := Label.new()
	title.text = tr("MENU_TITLE")
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_constant_override("line_spacing", -14)
	title.add_theme_color_override("font_outline_color", DARK)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	title.add_theme_constant_override("shadow_offset_y", 5)
	_main_box.add_child(title)

	var accent := ColorRect.new()
	accent.color = GOLD
	accent.custom_minimum_size = Vector2(96, 5)
	accent.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_main_box.add_child(_spacer(10))
	_main_box.add_child(accent)
	_main_box.add_child(_spacer(12))

	var subtitle := Label.new()
	subtitle.text = tr("MENU_SUBTITLE")
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	_main_box.add_child(subtitle)
	_main_box.add_child(_spacer(36))

	_main_buttons = VBoxContainer.new()
	_main_buttons.add_theme_constant_override("separation", 12)
	_main_box.add_child(_main_buttons)

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_box.add_child(filler)
	_save_info = Label.new()
	_save_info.add_theme_font_size_override("font_size", 15)
	_save_info.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	_main_box.add_child(_save_info)

	# Gemeinsames Fenster für Pause und Einstellungen.
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size.x = 460
	var background := StyleBoxFlat.new()
	background.bg_color = Color(DARK, 0.95)
	background.set_corner_radius_all(14)
	background.set_content_margin_all(28)
	background.border_color = Color(1, 1, 1, 0.08)
	background.set_border_width_all(1)
	_panel.add_theme_stylebox_override("panel", background)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_panel.add_child(box)
	_panel_title = Label.new()
	_panel_title.add_theme_font_size_override("font_size", 34)
	box.add_child(_panel_title)
	_panel_body = VBoxContainer.new()
	_panel_body.add_theme_constant_override("separation", 12)
	box.add_child(_panel_body)


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _add_button(container: Control, text: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(340, 54)
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_stylebox_override("normal", _button_style(GOLD if primary else BUTTON))
	button.add_theme_stylebox_override("hover", _button_style(GOLD.lightened(0.25)))
	button.add_theme_stylebox_override("pressed", _button_style(GOLD.darkened(0.15)))
	# Deutlich sichtbar, welcher Knopf mit Tastatur oder Controller ausgewählt ist.
	var focus := _button_style(Color(0, 0, 0, 0))
	focus.border_color = Color.WHITE
	focus.set_border_width_all(3)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", DARK if primary else Color.WHITE)
	button.add_theme_color_override("font_hover_color", DARK)
	button.add_theme_color_override("font_pressed_color", DARK)
	button.add_theme_color_override("font_focus_color", DARK if primary else Color.WHITE)
	button.pressed.connect(action)
	container.add_child(button)
	return button


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.content_margin_left = 22
	style.content_margin_right = 22
	return style


func _add_row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 44
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 19)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_panel_body.add_child(row)
	return row


func _add_slider(text: String, value: float, from: float, to: float, on_change: Callable) -> void:
	var row := _add_row(text)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 5.0
	slider.value = value
	slider.custom_minimum_size = Vector2(200, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.custom_minimum_size.x = 58
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.text = tr("SETTINGS_PERCENT") % roundi(value)
	slider.value_changed.connect(func(new_value: float) -> void:
		number.text = tr("SETTINGS_PERCENT") % roundi(new_value)
		on_change.call(new_value))
	row.add_child(slider)
	row.add_child(number)


func _add_toggle(text: String, value: bool, on_change: Callable) -> void:
	var row := _add_row(text)
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(on_change)
	row.add_child(toggle)


## Die Knöpfe erscheinen nacheinander.
func _fade_in(container: Control) -> void:
	var index := 0
	for child in container.get_children():
		var control := child as Control
		control.modulate.a = 0.0
		create_tween().tween_property(control, "modulate:a", 1.0, 0.25).set_delay(0.08 * index)
		index += 1
