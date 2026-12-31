extends Node
## Töne (Autoload "Sfx"). Alle Klänge werden beim Start im Code erzeugt,
## damit das Projekt ohne Audio-Dateien auskommt. Später durch echte Aufnahmen ersetzen.

const RATE := 22050
const PLAYER_COUNT := 8
## Bis hierhin klingt etwas in der Welt so laut wie direkt daneben, ab EARSHOT hört man es nicht mehr. In Metern.
const FULL_VOLUME := 10.0
const EARSHOT := 45.0
const FADE_DB := 24.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)

	# Schläge je Werkzeug-Stil (siehe Balance.TOOLS)
	_streams[&"hit_file"] = _make(0.06, func(t: float) -> float:
		return _noise() * exp(-t * 50.0) * 0.5)
	_streams[&"hit_saw"] = _make(0.16, func(t: float) -> float:
		return _noise() * (0.5 + 0.5 * sin(t * 180.0)) * exp(-t * 14.0) * 0.6)
	_streams[&"hit_axe"] = _make(0.2, func(t: float) -> float:
		return (sin(t * TAU * 110.0) * 0.8 + _noise() * 0.5) * exp(-t * 22.0))
	_streams[&"hit_chainsaw"] = _make(0.1, func(t: float) -> float:
		return ((fposmod(t * 95.0, 1.0) * 2.0 - 1.0) * 0.5 + _noise() * 0.25) * minf(1.0, (0.1 - t) * 40.0))

	# Die goldene Nagelfeile: ein Strich wie von der rosa Feile, dazu klingt sie nach.
	_streams[&"hit_gold_file"] = _make(0.5, func(t: float) -> float:
		return _noise() * exp(-t * 45.0) * 0.4 + sin(t * TAU * 1568.0) * exp(-t * 9.0) * 0.3 \
				+ sin(t * TAU * 2349.0) * exp(-t * 12.0) * 0.18)

	_streams[&"thud"] = _make(0.6, func(t: float) -> float:
		return (sin(t * TAU * 55.0) + _noise() * 0.4) * exp(-t * 8.0))
	_streams[&"crack"] = _make(0.35, func(t: float) -> float:
		return _noise() * (1.0 if fposmod(t * 38.0, 1.0) < 0.25 else 0.15) * exp(-t * 7.0) * 0.7)
	_streams[&"pickup"] = _make(0.07, func(t: float) -> float:
		return sin(t * TAU * 520.0) * exp(-t * 40.0) * 0.5)
	_streams[&"sell"] = _make(0.3, func(t: float) -> float:
		return sin(t * TAU * (880.0 if t < 0.1 else 1320.0)) * exp(-t * 8.0) * 0.5)
	# Zahltag: ein kurzer Ton je Schritt, und ein Dreiklang, wenn das nächste Ziel bezahlbar ist.
	_streams[&"coin"] = _make(0.09, func(t: float) -> float:
		return sin(t * TAU * 1046.0) * exp(-t * 32.0) * 0.45)
	_streams[&"goal"] = _make(0.5, func(t: float) -> float:
		var tone := 784.0 if t < 0.1 else (988.0 if t < 0.2 else 1175.0)
		return sin(t * TAU * tone) * exp(-maxf(0.0, t - 0.2) * 9.0) * 0.45)
	# Beförderung: drei kurze Töne aufwärts, der vierte klingt aus.
	_streams[&"promotion"] = _make(1.1, func(t: float) -> float:
		var step := mini(int(t / 0.13), 3)
		var tone: float = [523.0, 659.0, 784.0, 1047.0][step]
		var wave := sin(t * TAU * tone) * 0.7 + sin(t * TAU * tone * 2.0) * 0.2 + sin(t * TAU * tone * 1.5) * (0.25 if step == 3 else 0.0)
		return wave * exp(-(t - step * 0.13) * (4.0 if step == 3 else 9.0)) * 0.5)
	# Sammelobjekte: im Wald drei leise Glöckchen, beim Aufheben vier Töne aufwärts.
	_streams[&"jingle"] = _make(0.6, func(t: float) -> float:
		var wave := 0.0
		for bell: Vector2 in [Vector2(0.0, 2489.0), Vector2(0.08, 2960.0), Vector2(0.19, 2637.0)]:
			if t >= bell.x:
				wave += sin((t - bell.x) * TAU * bell.y) * exp(-(t - bell.x) * 13.0)
		return wave * 0.3)
	_streams[&"trinket"] = _make(1.0, func(t: float) -> float:
		var step := mini(int(t / 0.09), 3)
		var tone: float = [1047.0, 1319.0, 1568.0, 2093.0][step]
		var ring := sin(t * TAU * tone) * 0.7 + sin(t * TAU * tone * 2.76) * 0.15
		return ring * exp(-(t - step * 0.09) * (5.0 if step == 3 else 7.0)) * 0.45)
	# Etwas steht: zwei weiche, fallende Töne. Soll auffallen, nicht erschrecken.
	_streams[&"alert"] = _make(0.45, func(t: float) -> float:
		var start := 0.0 if t < 0.18 else 0.18
		return sin(t * TAU * (587.0 if t < 0.18 else 440.0)) * exp(-(t - start) * 9.0) * 0.5)
	_streams[&"buy"] = _make(0.35, func(t: float) -> float:
		return sin(t * TAU * (660.0 if t < 0.12 else 990.0)) * exp(-t * 6.0) * 0.5)

	GameState.log_picked.connect(func() -> void: play(&"pickup"))
	# Den Verkaufston spielt payout_view.gd am Ende der Abrechnung.
	GameState.bought.connect(func(_item: String) -> void: play(&"buy"))
	GameState.order_done.connect(func(_bonus: int) -> void: play(&"goal", -6.0, 0.0))
	GameState.impact.connect(func(at: Vector3, strength: float) -> void:
		play_at(&"thud", at, lerpf(-18.0, -4.0, clampf(strength, 0.0, 1.0)), 0.15))


func has(sound: StringName) -> bool:
	return _streams.has(sound)


func play(sound: StringName, volume_db := -10.0, pitch_variation := 0.08, pitch := 1.0) -> void:
	if not _streams.has(sound):
		push_warning("Unbekannter Ton: %s" % sound)
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch + randf_range(-pitch_variation, pitch_variation)
	player.play()


## Ein Ton an einem Ort in der Welt. Seit die Elfen fällen, passiert auch weit weg etwas.
func play_at(sound: StringName, at: Vector3, volume_db := -10.0, pitch_variation := 0.08) -> void:
	var camera := get_viewport().get_camera_3d()
	var fade := fade_db(camera.global_position.distance_to(at)) if camera != null else 0.0
	if fade > -INF:
		play(sound, volume_db + fade, pitch_variation)


## Um so viele Dezibel ist etwas in dieser Entfernung leiser. -INF heißt: nicht mehr zu hören.
static func fade_db(distance: float) -> float:
	if distance > EARSHOT:
		return -INF
	return -FADE_DB * clampf((distance - FULL_VOLUME) / (EARSHOT - FULL_VOLUME), 0.0, 1.0)


## Motorbrummen als Schleife. Das Fahrzeug spielt es selbst ab und dreht die Tonhöhe mit dem Tempo.
## Alle Frequenzen passen ganzzahlig in die Dauer, damit die Schleife nicht knackt.
func engine_loop() -> AudioStreamWAV:
	if not _streams.has(&"engine"):
		var stream := _make(0.4, func(t: float) -> float:
			var rumble := signf(sin(TAU * 55.0 * t)) * 0.25 + sin(TAU * 27.5 * t) * 0.45
			return rumble + sin(TAU * 110.0 * t) * 0.15 + sin(TAU * 82.5 * t) * 0.1)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(0.4 * RATE)
		_streams[&"engine"] = stream
	return _streams[&"engine"]


func _noise() -> float:
	return randf() * 2.0 - 1.0


## Baut einen Klang aus einer Formel: wave(t) liefert die Auslenkung von -1 bis 1 zur Zeit t.
func _make(duration: float, wave: Callable) -> AudioStreamWAV:
	var count := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var value: float = clampf(wave.call(float(i) / RATE), -1.0, 1.0)
		data.encode_s16(i * 2, int(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
