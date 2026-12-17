class_name PayoutView
extends Control
## Zahltag-Anzeige (P3-10): Nach einem Verkauf tickt der Erlös Schritt für Schritt aufs Konto.
## Je Schritt steigt ein "+5 €" auf, am Ende steht die Summe groß da.
## GameState hat das Geld sofort. Nur die Anzeige läuft hinterher, siehe pending().

## Ein Schritt ist abgerechnet. Die Anzeige oben links zählt dann weiter.
signal ticked

const GOLD := Color("eebc4e")
## So weit steigt ein "+5 €" auf (Pixel) und so lange ist es zu sehen (Sekunden).
const CHIP_RISE := 110.0
const CHIP_TIME := 0.8
## Vier Spuren nebeneinander (Abstand zur Bildmitte in Pixeln), der Reihe nach belegt.
## So decken sich aufeinanderfolgende Zahlen nicht.
const CHIP_LANES: Array[float] = [-105.0, 35.0, -35.0, 105.0]
const SUM_POP := 0.2
const SUM_HOLD := 1.4
const SUM_FADE := 0.3

var _queue: Array[int] = []
var _total := 0
var _step_index := 0
var _wait := 0.0
var _sum: Label
var _sum_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sum = _make_label(48)
	_sum.visible = false
	add_child(_sum)
	GameState.payout.connect(start)
	add_to_group(&"payout_view")


## Noch nicht abgerechnetes Geld. Die Anzeige zieht es vom echten Kontostand ab.
func pending() -> int:
	var rest := 0
	for step in _queue:
		rest += step
	return rest


func start(amount: int, items: int) -> void:
	var steps := Payout.steps(amount, items)
	if steps.is_empty():
		return
	if _queue.is_empty():
		_wait = 0.0
	_queue.append_array(steps)
	_total += amount


## Bricht eine laufende Abrechnung ab und räumt die Anzeige leer, zum Beispiel für ein neues Spiel.
func clear() -> void:
	_queue.clear()
	_total = 0
	_step_index = 0
	if _sum_tween != null:
		_sum_tween.kill()
	_sum.visible = false
	for child in get_children():
		if child != _sum:
			child.queue_free()
	ticked.emit()


func _process(delta: float) -> void:
	if _queue.is_empty():
		return
	_wait -= delta
	# Bei einem Ruckler höchstens einen Schritt je Bild, sonst würden mehrere Töne übereinander liegen.
	if _wait > 0.0:
		return
	_wait = Balance.PAYOUT_STEP_SECONDS
	var amount: int = _queue.pop_front()
	_spawn_chip(amount)
	Sfx.play(&"coin", -13.0, 0.0, Payout.pitch(_step_index))
	_step_index += 1
	ticked.emit()
	if _queue.is_empty():
		_show_sum()


func _spawn_chip(amount: int) -> void:
	var chip := _make_label(24)
	chip.text = tr("TOAST_EARNED") % amount
	add_child(chip)
	chip.reset_size()
	var lane := CHIP_LANES[_step_index % CHIP_LANES.size()]
	chip.position = Vector2(size.x / 2.0 + lane - chip.size.x / 2.0, size.y / 2.0 + 40.0)
	var tween := chip.create_tween().set_parallel()
	tween.tween_property(chip, "position:y", chip.position.y - CHIP_RISE, CHIP_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(chip, "modulate:a", 0.0, CHIP_TIME * 0.4).set_delay(CHIP_TIME * 0.6)
	tween.chain().tween_callback(chip.queue_free)


func _show_sum() -> void:
	_sum.text = tr("TOAST_EARNED") % _total
	_total = 0
	_step_index = 0
	_sum.reset_size()
	_sum.position = Vector2((size.x - _sum.size.x) / 2.0, 64.0)
	_sum.pivot_offset = _sum.size / 2.0
	_sum.scale = Vector2.ONE * 1.5
	_sum.modulate.a = 1.0
	_sum.visible = true
	Sfx.play(&"sell")
	if _sum_tween != null:
		_sum_tween.kill()
	_sum_tween = create_tween()
	_sum_tween.tween_property(_sum, "scale", Vector2.ONE, SUM_POP) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sum_tween.tween_interval(SUM_HOLD)
	_sum_tween.tween_property(_sum, "modulate:a", 0.0, SUM_FADE)
	_sum_tween.tween_callback(_sum.hide)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", GOLD)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8 if font_size > 30 else 6)
	return label
