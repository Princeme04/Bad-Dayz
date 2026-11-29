class_name EmergencyLight
extends PointLight2D
## Flickering red emergency lamp. Add it to a level (Add Child Node -> EmergencyLight) and move it
## where you want light. It makes its own texture, so nothing else is needed.

@export var lamp_color := Color(1.0, 0.15, 0.1)
## How far the light reaches (px). The screen is 320 px wide.
@export var radius_px := 70.0
@export var energy_on := 1.0
@export var energy_dim := 0.25
@export var flicker := true
## Chance that a flicker step is fully OFF (a dying bulb).
@export_range(0.0, 1.0) var off_chance := 0.12
## Seconds between flicker steps (random in this range).
@export var step_time := Vector2(0.05, 0.5)

var _left := 0.0


func _ready() -> void:
	if texture == null:
		texture = FlashlightTexture.radial()
	color = lamp_color
	# The radial texture is 128 px wide: scale so its radius matches radius_px.
	texture_scale = radius_px / 64.0
	energy = energy_on


func _process(delta: float) -> void:
	if not flicker:
		energy = energy_on
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = randf_range(step_time.x, step_time.y)
	var r := randf()
	if r < off_chance:
		energy = 0.0
	elif r < off_chance + 0.35:
		energy = energy_dim
	else:
		energy = energy_on
