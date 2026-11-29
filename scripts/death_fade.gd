class_name DeathFade
extends CanvasLayer
## Death screen: fades the view to red and dulls all audio while Finn dies (GDD 2.1), then the
## reloaded level fades back in from red and the sound clears up.
## Plug and play: add this node to any level. It finds Finn by itself.

@export var fade_to_red_seconds := 1.1
@export var max_alpha := 0.88
@export var red := Color(0.55, 0.0, 0.0)
## Fade-in from red after the level reloads.
@export var fade_in_seconds := 0.8
@export var dampen_audio := true
## Master low-pass cutoff at the end of the fade (lower = duller).
@export var dampen_cutoff_hz := 450.0

## Survives the scene reload (static), so the next level knows Finn just died.
static var _from_death := false

var _rect: ColorRect


func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(red.r, red.g, red.b, 0.0)
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _from_death:
		_from_death = false
		_rect.color.a = max_alpha
		create_tween().tween_property(_rect, "color:a", 0.0, maxf(fade_in_seconds, 0.01))
		AudioBuses.undampen(self, fade_in_seconds)
	else:
		AudioBuses.undampen(self, 0.0)
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("died"):
		player.connect("died", _on_died)


func _on_died() -> void:
	_from_death = true
	create_tween().tween_property(_rect, "color:a", max_alpha, maxf(fade_to_red_seconds, 0.01))
	if dampen_audio:
		AudioBuses.dampen(self, fade_to_red_seconds, dampen_cutoff_hz)
