extends Node
## Einstellungen des Spielers (Autoload "Settings"): Lautstärke, Maus, Vollbild, Schatten.
## Sie liegen getrennt vom Spielstand in einer eigenen Datei und gelten für jedes Spiel.

signal changed

const DEFAULT_VOLUME := 0.8
const MIN_MOUSE_SENSITIVITY := 0.2
const MAX_MOUSE_SENSITIVITY := 3.0

## 0 = stumm, 1 = volle Lautstärke.
var volume := DEFAULT_VOLUME
## Faktor auf die Grundempfindlichkeit der Maus. 1 = normal.
var mouse_sensitivity := 1.0
var fullscreen := false
var shadows := true
## Wohin gespeichert wird. Tests setzen hier eine eigene Datei.
var save_path := "user://settings.json"


func _ready() -> void:
	load_settings()
	apply()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_commit()


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	_commit()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_commit()


func set_shadows(value: bool) -> void:
	shadows = value
	_commit()


## Setzt alles auf die Standardwerte, ohne zu speichern.
func reset() -> void:
	volume = DEFAULT_VOLUME
	mouse_sensitivity = 1.0
	fullscreen = false
	shadows = true
	apply()


## Wendet Lautstärke und Vollbild an. Schatten und Maus lesen andere Skripte hier ab.
func apply() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))
	# Ohne Fenster (Tests) gibt es nichts umzuschalten.
	if DisplayServer.get_name() != "headless":
		var wanted := Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if get_window().mode != wanted:
			get_window().mode = wanted


func save_settings() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Einstellungen konnten nicht gespeichert werden: %s" % save_path)
		return
	file.store_string(JSON.stringify({
		"volume": volume,
		"mouse_sensitivity": mouse_sensitivity,
		"fullscreen": fullscreen,
		"shadows": shadows,
	}))


## Lädt die Einstellungen. Gibt false zurück, wenn es keine brauchbare Datei gibt.
func load_settings() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	volume = clampf(float(data.get("volume", DEFAULT_VOLUME)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(data.get("mouse_sensitivity", 1.0)),
			MIN_MOUSE_SENSITIVITY, MAX_MOUSE_SENSITIVITY)
	fullscreen = bool(data.get("fullscreen", false))
	shadows = bool(data.get("shadows", true))
	return true


func _commit() -> void:
	apply()
	save_settings()
	changed.emit()
