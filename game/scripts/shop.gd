extends CanvasLayer
## Laden an der Zentrale als Stufenleiter: je Reihe eine Kette aus Kreisen mit Icons.
## Öffnet mit E im gelben Ring. Was in den Reihen steht, bestimmt ShopModel, hier wird nur gemalt.
## Das Menü wird im Code gebaut und nur dann neu gefüllt, wenn es anders aussehen müsste.

const PANEL := Color("17202b")
const NODE_BG := Color("202c3a")
const LINE := Color("33445a")
const GOLD := Color("eebc4e")
const GOLD_LIGHT := Color("ffd774")
const GREEN := Color("3f7a4d")
const GREEN_TEXT := Color("8fd69a")
const RED_TEXT := Color("ffa594")
const TEXT := Color("f3f1ea")
const TEXT_DIM := Color("c3ccd8")

## Sechs Reihen müssen in 720 Pixel Höhe passen, das ist die kleinste Fenstergröße.
const CIRCLE := 52.0
const ICON := 36.0
const STEP_WIDTH := 140.0
const TEXT_HEIGHT := 42.0
## Sekunden, die das Band "… gekauft" stehen bleibt.
const BANNER_TIME := 1.6
## Sekunden, in denen der abgezogene Betrag neben dem Kontostand verblasst.
const SPENT_TIME := 1.2

var _rows: VBoxContainer
var _money: Label
var _money_pill: PanelContainer
var _overlay: Control
var _banner: PanelContainer
var _banner_text: Label
var _banner_tween: Tween
var _money_tween: Tween
var _bold: FontVariation
var _signature := ""
var _shown_money := 0
## Kreis je Stufe, Schlüssel ist Vector2i(Reihe, Stufe). Wird bei jedem Neuaufbau neu gefüllt.
var _circles := {}
var _textures := {}


func _ready() -> void:
	visible = false
	# Die mitgelieferte Schrift hat keinen fetten Schnitt, deshalb wird sie hier angedickt.
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.8

	var dim := ColorRect.new()
	dim.color = Color(PANEL, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var background := _box(PANEL, 22)
	background.content_margin_left = 30
	background.content_margin_right = 30
	background.content_margin_top = 22
	background.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", background)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)
	var title := _label(tr("SHOP_TITLE"), 36, TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_money_pill = PanelContainer.new()
	var pill := _box(PANEL, 22, GOLD, 2)
	pill.content_margin_left = 8
	pill.content_margin_right = 18
	pill.content_margin_top = 5
	pill.content_margin_bottom = 5
	_money_pill.add_theme_stylebox_override("panel", pill)
	_money_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_money_pill)
	var pill_box := HBoxContainer.new()
	pill_box.add_theme_constant_override("separation", 8)
	_money_pill.add_child(pill_box)
	pill_box.add_child(_icon("muenze", 30.0))
	_money = _label("", 24, GOLD, true)
	pill_box.add_child(_money)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	box.add_child(_rows)

	var close_button := Button.new()
	close_button.text = tr("SHOP_CLOSE")
	close_button.custom_minimum_size = Vector2(130, 44)
	close_button.add_theme_font_size_override("font_size", 16)
	close_button.add_theme_stylebox_override("normal", _box(NODE_BG, 10))
	close_button.add_theme_stylebox_override("hover", _box(Color("2b3a4c"), 10))
	close_button.add_theme_stylebox_override("pressed", _box(LINE, 10))
	close_button.add_theme_stylebox_override("focus", _box(Color("2b3a4c"), 10))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	# Band und Abzug schweben über dem Menü und dürfen keine Klicks abfangen.
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_banner = PanelContainer.new()
	var banner_box := _box(GOLD, 24)
	banner_box.content_margin_left = 12
	banner_box.content_margin_right = 24
	banner_box.content_margin_top = 6
	banner_box.content_margin_bottom = 6
	_banner.add_theme_stylebox_override("panel", banner_box)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_overlay.add_child(_banner)
	var banner_row := HBoxContainer.new()
	banner_row.add_theme_constant_override("separation", 10)
	_banner.add_child(banner_row)
	banner_row.add_child(_icon("haken", 30.0))
	_banner_text = _label("", 24, PANEL, true)
	banner_row.add_child(_banner_text)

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
	_banner.visible = false
	_refresh(true)


func close() -> void:
	visible = false
	GameState.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Nicht sofort neu bauen: Der Auslöser kann ein Knopf sein, der dabei gelöscht würde.
func _queue_refresh() -> void:
	if visible:
		_refresh.call_deferred()


func _refresh(force := false) -> void:
	var signature := ShopModel.signature()
	if signature == _signature and not force:
		return
	_signature = signature
	if _money_tween == null or not _money_tween.is_running():
		_show_money(GameState.money)
	_circles.clear()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var rows := ShopModel.rows()
	for r in rows.size():
		_rows.add_child(_build_row(r, rows[r]))


func _show_money(amount: int) -> void:
	_shown_money = amount
	_money.text = tr("SHOP_MONEY") % ShopModel.thousands(amount)


func _build_row(row_index: int, row: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	var title := _label(tr(row["title"]), 17, TEXT_DIM)
	title.custom_minimum_size = Vector2(128, CIRCLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(title)
	var steps: Array = row["steps"]
	for i in steps.size():
		var step: Dictionary = steps[i]
		if i > 0:
			line.add_child(_build_connector(step["state"] == ShopModel.State.OWNED, step.get("new_chain", false)))
		line.add_child(_build_step(Vector2i(row_index, i), step))
	return line


## Der Strich zwischen zwei Kreisen, auf Höhe der Kreismitte. Beginnt hier eine neue Kette, bleibt die Lücke leer.
func _build_connector(reached: bool, gap: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(38, CIRCLE)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(38, 4)
	bar.visible = not gap
	bar.add_theme_stylebox_override("panel", _box(GREEN if reached else LINE, 2))
	holder.add_child(bar)
	column.add_child(holder)
	return column


func _build_step(id: Vector2i, step: Dictionary) -> VBoxContainer:
	var state: ShopModel.State = step["state"]
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = STEP_WIDTH
	column.add_theme_constant_override("separation", 2)

	var holder_center := CenterContainer.new()
	column.add_child(holder_center)
	# Der Kreis hängt in einem festen Rahmen und nicht direkt im Container,
	# weil Container die Größe ihrer Kinder zurücksetzen und die Kauf-Animation abbrächen.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(CIRCLE, CIRCLE)
	holder_center.add_child(holder)
	var circle := Panel.new()
	circle.size = Vector2(CIRCLE, CIRCLE)
	circle.pivot_offset = circle.size / 2.0
	var ring := LINE
	if state == ShopModel.State.OWNED:
		ring = GREEN
	elif state == ShopModel.State.BUY:
		ring = GOLD
	circle.add_theme_stylebox_override("panel", _box(NODE_BG, int(CIRCLE / 2.0), ring, 3))
	holder.add_child(circle)
	_circles[id] = circle
	var picture := _icon(step["icon"], ICON)
	picture.position = Vector2.ONE * (CIRCLE - ICON) / 2.0
	if state == ShopModel.State.LOCKED:
		picture.modulate = Color(0.6, 0.66, 0.76, 0.4)
	circle.add_child(picture)
	if state == ShopModel.State.OWNED or state == ShopModel.State.LOCKED:
		var badge := _icon("haken" if state == ShopModel.State.OWNED else "schloss", 20.0)
		badge.position = Vector2(CIRCLE - 20.0, CIRCLE - 20.0)
		circle.add_child(badge)

	var label: String = tr(step["label"])
	if step["level"] > 0:
		label = label % step["level"]
	var price: String = tr(step.get("price", "SHOP_BUY")) % ShopModel.thousands(step["cost"])
	if step["wood"] != "" and state != ShopModel.State.OWNED:
		var kind := tr(Balance.TREE_KINDS[step["wood"]]["name"])
		if state == ShopModel.State.POOR:
			price = tr("SHOP_WOOD_MISSING") % [price, step["wood_have"], step["wood_count"], kind]
		else:
			price = tr("SHOP_WOOD") % [price, step["wood_count"], kind]
	# Der Text sitzt direkt unter dem Kreis, egal ob er eine oder zwei Zeilen hat.
	var text_row := HBoxContainer.new()
	text_row.alignment = BoxContainer.ALIGNMENT_CENTER
	text_row.custom_minimum_size.y = TEXT_HEIGHT
	column.add_child(text_row)
	var text: Control
	match state:
		ShopModel.State.BUY:
			text = _buy_button(label + "\n" + price, id, step)
		ShopModel.State.OWNED:
			text = _label(label, 14, GREEN_TEXT)
		ShopModel.State.POOR:
			text = _two_lines(label, TEXT, price, RED_TEXT)
		_:
			text = _two_lines(label, TEXT_DIM, price, TEXT_DIM)
			text.modulate.a = 0.6
	text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	text_row.add_child(text)
	return column


func _buy_button(text: String, id: Vector2i, step: Dictionary) -> Button:
	var button := Button.new()
	button.text = text
	# Mit Holz im Preis ist die Zeile länger.
	button.custom_minimum_size = Vector2(116 if step["wood"] == "" else STEP_WIDTH, TEXT_HEIGHT)
	button.add_theme_font_override("font", _bold)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_constant_override("line_spacing", -2)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color, PANEL)
	button.add_theme_stylebox_override("normal", _box(GOLD, 12))
	button.add_theme_stylebox_override("hover", _box(GOLD_LIGHT, 12))
	button.add_theme_stylebox_override("pressed", _box(Color("d9a02e"), 12))
	button.add_theme_stylebox_override("focus", _box(GOLD_LIGHT, 12))
	button.pressed.connect(_buy.bind(id, step))
	return button


func _buy(id: Vector2i, step: Dictionary) -> void:
	var buy: Callable = step["buy"]
	if not buy.is_valid():
		return
	if step["closes"]:
		close()
		buy.call()
		return
	var before := GameState.money
	buy.call()
	if GameState.money < before:
		# Erst nach dem Neuaufbau feiern, damit der neue Kreis animiert wird und nicht der alte.
		_celebrate.call_deferred(id, step, before)


## Die Rückmeldung beim Kauf: Der Kreis springt und wird grün, ein Ring breitet sich aus,
## oben steht "… gekauft", und am Kontostand fällt der Betrag sichtbar ab.
func _celebrate(id: Vector2i, step: Dictionary, money_before: int) -> void:
	_refresh()
	var item: String = tr(step["name"])
	if step["level"] > 0:
		item = tr("SHOP_LEVEL") % [item, step["level"]]
	_show_banner(tr("SHOP_BOUGHT") % item)
	_count_money(money_before, GameState.money)
	_float_spent(money_before - GameState.money)

	var circle: Panel = _circles.get(id)
	if circle == null:
		return
	var style: StyleBoxFlat = circle.get_theme_stylebox("panel")
	style.border_color = GOLD
	circle.scale = Vector2.ONE * 0.8
	var pop := circle.create_tween().set_parallel()
	pop.tween_property(circle, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(style, "border_color", GREEN, 0.6)
	var burst := Panel.new()
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.size = circle.size
	burst.pivot_offset = circle.pivot_offset
	burst.add_theme_stylebox_override("panel", _box(Color(GOLD, 0.0), int(CIRCLE / 2.0), GOLD, 3))
	circle.get_parent().add_child(burst)
	var ring := burst.create_tween().set_parallel()
	ring.tween_property(burst, "scale", Vector2.ONE * 1.9, 0.5).set_ease(Tween.EASE_OUT)
	ring.tween_property(burst, "modulate:a", 0.0, 0.5)
	ring.chain().tween_callback(burst.queue_free)


func _show_banner(text: String) -> void:
	if _banner_tween:
		_banner_tween.kill()
	_banner_text.text = text
	_banner.visible = true
	_banner.reset_size()
	var x := (_overlay.size.x - _banner.size.x) / 2.0
	_banner.position = Vector2(x, 4.0)
	_banner.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.set_parallel()
	_banner_tween.tween_property(_banner, "position:y", 18.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.chain().tween_interval(BANNER_TIME)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.3)
	_banner_tween.chain().tween_callback(_banner.hide)


func _count_money(from: int, to: int) -> void:
	if _money_tween:
		_money_tween.kill()
	_money_tween = create_tween()
	_money_tween.tween_method(_show_money, from, to, 0.45)


func _float_spent(amount: int) -> void:
	var spent := _label(tr("SHOP_SPENT") % ShopModel.thousands(amount), 22, RED_TEXT, true)
	spent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(spent)
	spent.reset_size()
	# Links neben dem Kontostand ist Platz, darunter würde der Betrag die erste Reihe verdecken.
	var start := _money_pill.global_position \
			+ Vector2(-spent.size.x - 14.0, (_money_pill.size.y - spent.size.y) / 2.0)
	spent.position = start
	var fall := spent.create_tween().set_parallel()
	fall.tween_property(spent, "position:y", start.y + 22.0, SPENT_TIME).set_ease(Tween.EASE_OUT)
	fall.tween_property(spent, "modulate:a", 0.0, SPENT_TIME).set_ease(Tween.EASE_IN)
	fall.chain().tween_callback(spent.queue_free)


func _two_lines(top: String, top_color: Color, bottom: String, bottom_color: Color) -> VBoxContainer:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -2)
	for part: Array in [[top, top_color], [bottom, bottom_color]]:
		var label := _label(part[0], 14, part[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(label)
	return lines


func _label(text: String, font_size: int, color: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", _bold)
	return label


func _icon(icon: String, edge: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Die Icons liegen größer vor, als sie gezeigt werden. Mit Mipmaps bleiben sie dabei glatt.
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = Vector2(edge, edge)
	picture.size = Vector2(edge, edge)
	if not _textures.has(icon):
		var path := ShopModel.icon_path(icon)
		_textures[icon] = load(path) if ResourceLoader.exists(path) else null
		if _textures[icon] == null:
			push_warning("Icon fehlt: %s" % path)
	picture.texture = _textures[icon]
	return picture


func _box(fill: Color, radius: int, border := Color.TRANSPARENT, border_width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(border_width)
	# Ohne Kantenglättung sehen runde Ecken und Kreise stufig aus.
	box.anti_aliasing = true
	return box
