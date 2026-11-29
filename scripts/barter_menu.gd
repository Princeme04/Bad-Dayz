class_name BarterMenu
extends CanvasLayer
## Barter window. Created by the Trader in code. Works with mouse, keyboard
## (arrows + Enter/Space) and gamepad. The game keeps running while it is open.

signal closed

## Set by the Trader (see its Menu Font Size / Menu Width in the Inspector).
var font_px := 6
var panel_width := 150.0
var trader                      # Trader (untyped to avoid circular class references)
var player
var _root: Control
var _open := false
var _buttons: Array[Button] = []
var _close_btn: Button
var _title: Label
var _scrap_label: Label
var _desc: Label
var _msg: Label
var _list: VBoxContainer


func _ready() -> void:
	layer = 20
	visible = false
	UiScale.apply(self)
	_build()
	get_viewport().size_changed.connect(_on_resized)


func is_open() -> bool:
	return _open


func open(t, p) -> void:
	trader = t
	player = p
	_open = true
	player.input_locked = true
	_title.text = trader.trader_name
	_msg.text = trader.pick_greeting()
	_desc.text = ""
	_rebuild_buttons()
	visible = true
	_refresh()
	_focus_first.call_deferred()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if player != null and is_instance_valid(player):
		player.input_locked = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ Build
## The layer is scaled up with the window, so the root is sized in "design pixels" by hand.
func _fit_root() -> void:
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.position = Vector2.ZERO
	_root.size = UiScale.design_size(get_viewport())


func _on_resized() -> void:
	UiScale.apply(self)
	_fit_root()


func _build() -> void:
	_root = Control.new()
	add_child(_root)
	_fit_root()
	var root := _root
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.05, 0.07, 0.95), Color(0.7, 0.25, 0.2), 6))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	_title = _label("", Color(1.0, 0.85, 0.4))
	box.add_child(_title)
	_scrap_label = _label("", Color(0.55, 0.75, 0.9))
	box.add_child(_scrap_label)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	_desc = _label("", Color(0.75, 0.75, 0.75))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(panel_width, 10)
	box.add_child(_desc)
	_msg = _label("", Color(1, 1, 1))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size = Vector2(panel_width, 10)
	box.add_child(_msg)
	_close_btn = _make_button("Close  [E]")
	_close_btn.pressed.connect(close)
	box.add_child(_close_btn)


func _rebuild_buttons() -> void:
	for c in _list.get_children():
		c.queue_free()
	_buttons.clear()
	for i in trader.offers.size():
		var b := _make_button("")
		b.pressed.connect(_on_buy.bind(i))
		b.focus_entered.connect(_show_desc.bind(i))
		b.mouse_entered.connect(_show_desc.bind(i))
		_list.add_child(b)
		_buttons.append(b)


func _refresh() -> void:
	_scrap_label.text = "Scrap: %d" % player.inventory.count_of("scrap")
	for i in _buttons.size():
		var o: Dictionary = trader.offers[i]
		_buttons[i].text = "%s - %d scrap  (x%d)" % [o["label"], o["cost"], o["stock"]]
		_buttons[i].disabled = o["stock"] <= 0


func _on_buy(i: int) -> void:
	_msg.text = trader.try_buy(i)
	_refresh()
	if _buttons[i].disabled:
		_focus_first.call_deferred()


func _show_desc(i: int) -> void:
	_desc.text = trader.offers[i]["desc"]


func _focus_first() -> void:
	for b in _buttons:
		if not b.disabled:
			b.grab_focus()
			return
	_close_btn.grab_focus()


# ------------------------------------------------------------------ Styling helpers
func _label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.regular())
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", color)
	return l


func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(panel_width, 0)
	b.add_theme_font_override("font", UiFont.regular())
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.4, 0.4))
	var normal := _style(Color(0.15, 0.15, 0.18), Color(0.3, 0.3, 0.35), 2)
	var lit := _style(Color(0.28, 0.2, 0.2), Color(0.95, 0.75, 0.3), 2)
	var off := _style(Color(0.08, 0.08, 0.09), Color(0.15, 0.15, 0.17), 2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("disabled", off)
	return b


func _style(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_left = margin + 2
	s.content_margin_right = margin + 2
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s
