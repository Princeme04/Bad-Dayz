class_name LevelLighting
extends Node
## Plug and play level darkness. Add this node to a level scene (next to AmbientAudio).
## Everything in the world gets darker; the flashlight and EmergencyLight nodes light it up again.
## The HUD sits on its own CanvasLayer, so it stays bright.

## Almost black with a cold tint = "dark: you need the flashlight".
## Brighter (for example 0.25, 0.27, 0.32) = dim but readable.
@export var darkness_color := Color(0.05, 0.06, 0.09)
@export var enabled := true
## Seconds to fade from bright to dark when the level starts.
@export var fade_in_seconds := 1.0

var _modulate: CanvasModulate


func _ready() -> void:
	_modulate = CanvasModulate.new()
	_modulate.name = "Darkness"
	add_child(_modulate)
	if not enabled:
		_modulate.color = Color.WHITE
		return
	_modulate.color = Color.WHITE
	create_tween().tween_property(_modulate, "color", darkness_color, maxf(fade_in_seconds, 0.01))


## Change the darkness at runtime, for example a brighter safe zone.
func set_darkness(color: Color, seconds := 0.5) -> void:
	if _modulate == null:
		return
	create_tween().tween_property(_modulate, "color", color, maxf(seconds, 0.01))
