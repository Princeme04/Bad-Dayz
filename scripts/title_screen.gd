class_name TitleScreen
extends Control
## Title screen, built entirely in code. Plug and play:
## 1. Make a scene with a Control root and attach this script (or use title_screen.tscn).
## 2. Set "Start Scene Path" to your first level.
## 3. Project Settings > Application > Run > Main Scene = the title screen scene.
## Works with mouse, keyboard and gamepad (D-pad / stick to move, A / Cross to confirm).

@export_file("*.tscn") var start_scene_path := "res://scenes/test_level.tscn"
@export var game_title := "BAD DAYZ"
@export var subtitle := "Apex Corp. Basement level."
@export var start_text := "Start"
@export var quit_text := "Quit"
@export var show_controls_hint := true
@export var controls_hint := "A/D move  Space jump  Ctrl crouch  Shift sprint\nX / click attack  E interact  F flashlight"
@export var music: AudioStream
@export var music_volume_db := -12.0
@export var title_size := 26
@export var subtitle_size := 8
@export var button_size := 10
@export var hint_size := 7
@export var accent := Color(0.8, 0.12, 0.1)
## The title flickers like a failing light.
@export var flicker_title := true

var _title: Label
var _error: Label
var _start_button: Button
var _flicker_left := 0.0
var _flicker_steps := 0
var _gap := 1.5


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	center.add_child(box)

	_title = _label(game_title, title_size, accent)
	_title.add_theme_font_override("font", UiFont.bold())
	box.add_child(_title)
	box.add_child(_label(subtitle, subtitle_size, Color(0.7, 0.7, 0.75)))
	box.add_child(_spacer(8))

	_start_button = _button(start_text)
	_start_button.pressed.connect(_on_start)
	box.add_child(_start_button)
	if not OS.has_feature("web"):
		var quit := _button(quit_text)
		quit.pressed.connect(get_tree().quit)
		box.add_child(quit)

	_error = _label("", hint_size, Color(1.0, 0.5, 0.4))
	box.add_child(_error)
	if show_controls_hint:
		box.add_child(_spacer(6))
		box.add_child(_label(controls_hint, hint_size, Color(0.5, 0.5, 0.55)))

	_start_button.grab_focus()   # so a gamepad works right away
	_start_music()


## Designed for a 320x180 screen; scaled up when the window is bigger.
func _fit() -> void:
	var f := UiScale.factor()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	scale = Vector2(f, f)
	size = get_viewport_rect().size / f


func _process(delta: float) -> void:
	if not flicker_title or _title == null:
		return
	_flicker_left -= delta
	if _flicker_left > 0.0:
		return
	if _flicker_steps > 0:
		_flicker_steps -= 1
		_flicker_left = randf_range(0.03, 0.1)
		_title.modulate.a = randf_range(0.15, 1.0)
	else:
		_title.modulate.a = 1.0
		_gap = randf_range(1.0, 4.0)
		_flicker_left = _gap
		_flicker_steps = randi_range(3, 7)


func _on_start() -> void:
	if not ResourceLoader.exists(start_scene_path):
		_error.text = "Start scene not found:\n" + start_scene_path
		return
	RunState.reset()
	get_tree().change_scene_to_file(start_scene_path)


func _label(text: String, font_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiFont.regular())
	l.add_theme_font_size_override("font_size", font_px)
	l.add_theme_color_override("font_color", color)
	return l


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, h)
	return c


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90.0, 16.0)
	b.add_theme_font_override("font", UiFont.regular())
	b.add_theme_font_size_override("font_size", button_size)
	b.add_theme_stylebox_override("normal", _box(Color(0.07, 0.07, 0.09), accent.darkened(0.5)))
	var lit := _box(accent.darkened(0.6), accent)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", lit)
	return b


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


func _start_music() -> void:
	if music == null:
		return
	AudioBuses.ensure()
	var p := AudioStreamPlayer.new()
	var s := music.duplicate() as AudioStream
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	p.stream = s
	p.bus = AudioBuses.MUSIC
	p.volume_db = music_volume_db
	p.finished.connect(p.play)
	add_child(p)
	p.play()
