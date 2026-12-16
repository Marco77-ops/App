class_name Texts
## Lädt die Texte des Spiels aus data/texte.csv. Godot macht daraus beim Import pro Sprache
## eine .translation-Datei. Im Code steht nur der Schlüssel, angezeigt wird tr("SCHLUESSEL").
## Eine neue Sprache ist eine neue Spalte in der CSV und ein Eintrag in LANGUAGES.

const LANGUAGES: Array[String] = ["de"]
const DEFAULT_LANGUAGE := "de"

static var _registered := false


## Die Dateien werden hier geladen und nicht in project.godot eingetragen,
## damit ein frisch geklontes Projekt beim ersten Import keinen Fehler meldet.
static func register() -> void:
	if _registered:
		return
	_registered = true
	for language in LANGUAGES:
		var translation: Translation = load("res://data/texte.%s.translation" % language)
		if translation:
			TranslationServer.add_translation(translation)
	TranslationServer.set_locale(DEFAULT_LANGUAGE)
