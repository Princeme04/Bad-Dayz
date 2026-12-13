class_name EndScreen
extends CanvasLayer

const BG_COLOR := Color("#0F0F14")
const ACCENT_RED := Color("#CC1F1A")
const HIGHLIGHT_YELLOW := Color("#FFD966")
const TEXT_MUTED := Color(0.72, 0.72, 0.76)

@export_file("*.tscn") var restart_scene := ""
@export_file("*.tscn") var title_scene := "res://scenes/title_screen.tscn"

var _root: Control
var _play_again_btn: Button
var _main_menu_btn: Button
var _closing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	UiScale.apply(self)
	get_viewport().size_changed.connect(_on_resized)

	var scrap_total := _collect_scrap_total()
	var elapsed := RunState.elapsed_seconds()

	_build(scrap_total, elapsed)
	get_tree().paused = true
	get_tree().call_group("screen_text", "hide")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play_again_btn.grab_focus.call_deferred()


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false
		get_tree().call_group("screen_text", "show")


func _on_resized() -> void:
	UiScale.apply(self)
	_fit_root()


func _fit_root() -> void:
	if _root == null:
		return
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.position = Vector2.ZERO
	_root.size = UiScale.design_size(get_viewport())


func _build(scrap_total: int, elapsed: float) -> void:
	_root = Control.new()
	add_child(_root)
	_fit_root()

	var backdrop := ColorRect.new()
	backdrop.color = Color(BG_COLOR.r, BG_COLOR.g, BG_COLOR.b, 0.88)
	_root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(BG_COLOR, ACCENT_RED))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var title := _label("ESCAPE SUCCESSFUL", 14, HIGHLIGHT_YELLOW, true)
	box.add_child(title)
	box.add_child(_label("Apex Corp. Sector Cleared.", 7, TEXT_MUTED))

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(150.0, 1.0)
	divider.color = ACCENT_RED.darkened(0.25)
	box.add_child(divider)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 2)
	box.add_child(stats)
	stats.add_child(_stat_row("Scrap Collected", str(scrap_total)))
	stats.add_child(_stat_row("Time Elapsed", _format_time(elapsed)))

	box.add_child(_spacer(4.0))

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 6)
	box.add_child(actions)

	_play_again_btn = _button("Play Again")
	_play_again_btn.pressed.connect(_on_play_again)
	actions.add_child(_play_again_btn)

	_main_menu_btn = _button("Main Menu")
	_main_menu_btn.pressed.connect(_on_main_menu)
	actions.add_child(_main_menu_btn)


func _stat_row(caption: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(150.0, 0.0)
	var left := _label(caption, 7, TEXT_MUTED)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := _label(value, 7, HIGHLIGHT_YELLOW, true)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(left)
	row.add_child(right)
	return row


func _on_play_again() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = false
	get_tree().call_group("screen_text", "show")
	RunState.reset()
	if restart_scene != "" and ResourceLoader.exists(restart_scene):
		get_tree().change_scene_to_file(restart_scene)
	else:
		get_tree().reload_current_scene()


func _on_main_menu() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = false
	get_tree().call_group("screen_text", "show")
	RunState.reset()
	if title_scene != "" and ResourceLoader.exists(title_scene):
		get_tree().change_scene_to_file(title_scene)
	else:
		get_tree().reload_current_scene()


func _collect_scrap_total() -> int:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		var inv = player.get("inventory")
		if inv != null and inv.has_method("count_of"):
			return int(inv.count_of("scrap"))
	return RunState.scrap_count()


func _format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func _label(text: String, font_px: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiFont.bold() if bold else UiFont.regular())
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", color)
	return l


func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, height)
	return c


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(72.0, 16.0)
	b.add_theme_font_override("font", UiFont.regular())
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", HIGHLIGHT_YELLOW)
	b.add_theme_color_override("font_focus_color", HIGHLIGHT_YELLOW)
	b.add_theme_color_override("font_pressed_color", HIGHLIGHT_YELLOW)
	b.add_theme_stylebox_override("normal", _button_style(BG_COLOR.lightened(0.05), ACCENT_RED.darkened(0.4)))
	var lit := _button_style(ACCENT_RED.darkened(0.6), HIGHLIGHT_YELLOW)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", lit)
	return b


func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s
