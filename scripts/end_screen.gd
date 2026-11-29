class_name EndScreen
extends CanvasLayer
## Simple win screen. Press E / Enter to start a fresh run.

var restart_scene := ""


func _ready() -> void:
	layer = 30
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.88)
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	center.add_child(box)
	box.add_child(_label("KAMU SELAMAT", 16, Color(0.5, 1.0, 0.6)))
	box.add_child(_label("Finn lolos dari gedung Apex Corp.", 8, Color.WHITE))
	box.add_child(_label(" ", 8, Color.WHITE))
	box.add_child(_label("[E] / [Enter]  main lagi", 8, Color(0.8, 0.8, 0.8)))


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		RunState.reset()
		if restart_scene != "":
			get_tree().change_scene_to_file(restart_scene)
		else:
			get_tree().reload_current_scene()
