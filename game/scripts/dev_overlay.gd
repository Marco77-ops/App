class_name DevOverlay
extends CanvasLayer
## Tasten und Anzeige des Testmodus (docs/specs/testabkuerzungen.md). Die Regeln stehen in
## dev_tools.gd. main.gd hängt diese Anzeige nur in Entwickler-Builds ein.
##
## Die Texte stehen hier und nicht in data/texte.csv, weil kein Spieler sie je sieht. So landen
## sie auch nicht bei einer Übersetzung.

const TEXT_TITLE := "TESTMODUS"
const TEXT_KEYS := "[1]  +%s €\n[2]  Tempo ×%d: %s\n[3]  %s laden\n[4]  %s laden\n[5]  %s laden\n[6]  %s laden\n[7]  %s laden\n[8]  Schmuckstück dazu\n[F1] Testmodus aus"
const TEXT_ON := "an"
const TEXT_OFF := "aus"
const TEXT_TEST_SAVE := "Gespeichert wird in %s.\nDein Spielstand bleibt, wie er war."
const TEXT_ONLY_TEST_SAVE := "Testspielstand · [F1] Testmodus"
const TEXT_MONEY_TOAST := "Test: +%s €"
const TEXT_PRESET_TOAST := "Test: %s"
## Grell und sonst nirgends im Spiel benutzt, damit niemand die Anzeige für einen Teil des Spiels hält.
const COLOR := Color(1.0, 0.45, 0.8)

var _label: Label


func _ready() -> void:
	# Über Laden und Pause, damit man auch dort sieht, dass der Testmodus an ist.
	layer = 4
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", COLOR)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.position += Vector2(-16.0, 12.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	GameState.changed.connect(refresh)
	refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	# Vorher merken: Lädt die Taste einen Spielstand, hängt diese Anzeige danach nicht mehr im Baum.
	var viewport := get_viewport()
	if press(key.physical_keycode):
		viewport.set_input_as_handled()


## Verarbeitet einen Tastendruck. Gibt true zurück, wenn die Taste dem Testmodus gehörte.
func press(keycode: Key) -> bool:
	if GameState.in_main_menu:
		return false
	if keycode == KEY_F1:
		DevTools.toggle()
		refresh()
		return true
	if not DevTools.active:
		return false
	match keycode:
		KEY_1:
			if DevTools.give_money():
				GameState.toast.emit(TEXT_MONEY_TOAST % ShopModel.thousands(DevTools.MONEY_STEP))
		KEY_2:
			DevTools.toggle_fast_forward()
		KEY_3:
			_load_preset(0)
		KEY_4:
			_load_preset(1)
		KEY_5:
			_load_preset(2)
		KEY_6:
			_load_preset(3)
		KEY_7:
			_load_preset(4)
		KEY_8:
			DevTools.give_trinket()
		_:
			return false
	refresh()
	return true


func refresh() -> void:
	visible = not GameState.in_main_menu and (DevTools.active or DevTools.saves_to_test_file())
	if not visible:
		return
	if not DevTools.active:
		_label.text = TEXT_ONLY_TEST_SAVE
		return
	_label.text = TEXT_TITLE + "\n" + TEXT_KEYS % [
		ShopModel.thousands(DevTools.MONEY_STEP), int(DevTools.FAST_FORWARD),
		TEXT_ON if DevTools.fast else TEXT_OFF,
		DevTools.PRESETS[0]["name"], DevTools.PRESETS[1]["name"], DevTools.PRESETS[2]["name"],
		DevTools.PRESETS[3]["name"], DevTools.PRESETS[4]["name"],
	]
	if DevTools.saves_to_test_file():
		_label.text += "\n" + TEXT_TEST_SAVE % DevTools.test_save_path.get_file()


## Lädt einen fertigen Spielstand und baut die Welt neu auf, ohne Umweg über das Hauptmenü.
func _load_preset(index: int) -> void:
	if not DevTools.load_preset(index):
		return
	GameMenu.skip_main_menu = true
	get_tree().reload_current_scene()

