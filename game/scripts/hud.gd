extends CanvasLayer
## Anzeige: Geld, Ladung, Werkzeug, Fadenkreuz, Lebensbalken des anvisierten Baums, Hinweise,
## dazu das nächste Ziel (goal_view.gd), der Auftrag (order_view.gd), Stelle und Aufgaben (career_view.gd) samt Beförderung
## (promotion_view.gd), gefundene Schmuckstücke (trinket_view.gd), der Zahltag beim Verkauf (payout_view.gd) und die Meldung,
## wenn etwas steht (alert_view.gd).
## Die Elemente werden im Code gebaut, damit man hier alles auf einen Blick sieht.

## So lange fällt der abgezogene Lohn neben dem Kontostand.
const WAGES_SECONDS := 1.8
const WAGES_COLOR := Color("ffa594")

var _stats: Label
var _hint: Label
var _toast: Label
var _tree_bar: ProgressBar
var _tree_name: Label
var _toast_time := 0.0
var _goal: GoalView
var _order: OrderView
var _career: CareerView
var _promotion: PromotionView
var _trinket: TrinketView
var _payout: PayoutView
var _alert: AlertView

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

	_tree_name = _make_label(16)
	_tree_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tree_name.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_tree_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tree_name.position.y += 52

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

	_goal = GoalView.new()
	add_child(_goal)
	_order = OrderView.new()
	add_child(_order)
	_career = CareerView.new()
	add_child(_career)
	_alert = AlertView.new()
	add_child(_alert)
	_payout = PayoutView.new()
	add_child(_payout)
	_payout.ticked.connect(_refresh)
	_promotion = PromotionView.new()
	add_child(_promotion)
	_trinket = TrinketView.new()
	add_child(_trinket)

	GameState.changed.connect(_refresh)
	GameState.toast.connect(_show_toast)
	GameState.wages_paid.connect(_show_wages)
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
	# Beide Tafeln stehen an derselben Stelle, deshalb wartet immer eine auf die andere.
	_promotion.busy = _payout.pending() > 0 or _trinket.is_showing()
	_trinket.busy = _payout.pending() > 0 or _promotion.is_showing() or _promotion.is_waiting()

	var tree: Node = _player.target if _player and not GameState.driving else null
	_tree_bar.visible = tree != null
	_tree_name.visible = tree != null
	if tree:
		_tree_name.text = tr(Balance.TREE_KINDS[tree.kind]["name"])
		_tree_bar.max_value = tree.max_hp
		_tree_bar.value = tree.hp
	_hint.text = _hint_text(tree != null)


func _refresh() -> void:
	visible = not GameState.in_main_menu
	# Beim Zahltag zählt die Anzeige erst nach und nach hoch, obwohl das Geld schon gebucht ist.
	var shown_money := maxi(0, GameState.money - _payout.pending())
	_stats.text = tr("HUD_STATS") % [
		shown_money,
		GameState.carry_used(), GameState.capacity(), tr(Balance.CARRY[GameState.carry_index()]["name"]),
		tr(GameState.current_tool()["name"]),
		GameState.trees_left, GameState.trees_total,
	]
	if GameState.has_vehicle:
		_stats.text += "\n" + tr("HUD_VEHICLE") % [GameState.vehicle_used(), Balance.VEHICLE["capacity"]]
	if GameState.has_machine("skidder"):
		_stats.text += "\n" + tr("HUD_SKIDDER") % [GameState.machines["skidder"]["logs"], Balance.SKIDDER["capacity"]]
	if GameState.sled_parked:
		_stats.text += "\n" + tr("HUD_SLED_PARKED") % [GameState.sled_used(), GameState.sled_capacity()]
	var boards := GameState.carrying_boards + GameState.vehicle_boards + GameState.sled_boards
	if boards > 0:
		_stats.text += "\n" + tr("HUD_BOARDS") % boards
	var furniture := GameState.carrying_furniture + GameState.vehicle_furniture + GameState.sled_furniture
	if furniture > 0:
		_stats.text += "\n" + tr("HUD_FURNITURE") % furniture
	var places := Crew.places(GameState.buildings)
	if places > 0:
		_stats.text += "\n" + tr("HUD_ELVES_PAUSED" if GameState.elves_paused else "HUD_ELVES") % [
			Crew.count(GameState.buildings), places,
		]
	# Das Ziel steht unter dem Textblock, der je nach Spielstand zwei Zeilen länger wird.
	_goal.position = Vector2(_stats.position.x, _stats.position.y + _stats.get_minimum_size().y + 8.0)
	_goal.show_money(shown_money)
	var below := _goal.position.y + (_goal.get_combined_minimum_size().y + 6.0 if _goal.visible else 0.0)
	_order.position = Vector2(_stats.position.x + 9.0, below)
	_order.refresh()
	below += _order.get_combined_minimum_size().y + 6.0 if _order.visible else 0.0
	_career.position = Vector2(_stats.position.x, below)
	_career.refresh()
	_alert.below = below + _career.get_combined_minimum_size().y


## Der Lohn fällt neben dem Kontostand herunter, ohne Ton, weil er jede Minute kommt.
func _show_wages(amount: int) -> void:
	var paid := _make_label(18)
	paid.add_theme_color_override("font_color", WAGES_COLOR)
	paid.text = tr("HUD_WAGES") % ShopModel.thousands(amount)
	paid.position = _stats.position + Vector2(110.0, 0.0)
	var fall := paid.create_tween().set_parallel()
	fall.tween_property(paid, "position:y", paid.position.y + 20.0, WAGES_SECONDS)
	fall.tween_property(paid, "modulate:a", 0.0, WAGES_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	fall.chain().tween_callback(paid.queue_free)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 1.6


func _hint_text(aiming_at_tree: bool) -> String:
	if GameState.menu_open:
		return ""
	if GameState.build_mode:
		return tr(GameState.build_hint)
	if GameState.driving and Drivable.driven != null:
		return tr(Drivable.driven.hint())
	if GameState.building_hint != "":
		return tr(GameState.building_hint)
	if GameState.near_vehicle and Drivable.near != null:
		return tr(Drivable.near.hint())
	if GameState.near_sled:
		# Steht der Schlitten im Ring, gelten beide Tasten. Dann stehen beide Hinweise da.
		var take := tr("HUD_HINT_SLED_TAKE")
		return take + "\n" + tr("HUD_HINT_SHOP") if GameState.near_hut else take
	if GameState.near_hut:
		return tr("HUD_HINT_SHOP")
	if GameState.carry_used() >= GameState.capacity():
		return tr("HUD_HINT_FULL")
	if aiming_at_tree:
		return tr("HUD_HINT_CHOP")
	# Steht nur da, wenn sonst nichts zu sagen ist: Wer einen Schlitten zieht, soll wissen,
	# wie er ihn loswird (docs/specs/schlitten.md).
	if GameState.has_sled() and not GameState.sled_parked:
		return tr("HUD_HINT_SLED_PARK")
	return ""
