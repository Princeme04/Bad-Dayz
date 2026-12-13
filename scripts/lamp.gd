class_name Lamp
extends PointLight2D
## Ceiling or desk lamp with a random, natural flicker. Add it to a level
## (Add Child Node -> Lamp), move it where the light should be, Ctrl+D to place more.
## It builds its own texture. Every lamp rolls its own random timing, so no two flicker alike.
##
## Flicker has four layers:
##   1. hum      - a slow, tiny drift in brightness (always on)
##   2. stutter  - a burst of quick on/off flashes at random moments
##   3. sag      - a slow dip and recovery, like a weak power supply
##   4. blackout - sometimes a stutter ends with the lamp dead for a moment

@export var lamp_color := Color(1.0, 0.82, 0.55)
## How far the light reaches (px). The screen is 320 px wide.
@export var radius_px := 90.0
@export var energy_on := 1.1
## Switch the lamp on or off (fades). Can also be changed from code with set_lit().
@export var lit := true
## Shadows need LightOccluder2D shapes on your tiles.
@export var shadows := false

@export_group("Flicker")
@export var flicker := true
## Size of the always-on slow brightness drift (0 = none).
@export_range(0.0, 0.5) var hum_amount := 0.08
@export var hum_speed := 1.3
## Seconds of calm between random events (picked at random in this range).
@export var calm_time := Vector2(1.5, 9.0)
## Chance that an event is a slow sag instead of a stutter.
@export_range(0.0, 1.0) var sag_chance := 0.25
## Number of quick flashes in a stutter.
@export var stutter_flashes := Vector2i(3, 8)
## Seconds between flashes in a stutter.
@export var stutter_step := Vector2(0.02, 0.12)
## Chance that a stutter ends with a short blackout.
@export_range(0.0, 1.0) var blackout_chance := 0.2
@export var blackout_time := Vector2(0.25, 1.1)

enum Mode { CALM, STUTTER, SAG, BLACKOUT }

var _mode: Mode = Mode.CALM
var _timer := 0.0
var _flashes_left := 0
var _flash_on := true
var _sag_t := 0.0
var _sag_len := 1.0
var _sag_depth := 0.5
var _t := 0.0
var _lit_level := 1.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	add_to_group("lamps")
	texture = FlashlightTexture.soft()
	color = lamp_color
	shadow_enabled = shadows
	_apply_radius()
	_noise.seed = randi()
	_noise.frequency = 1.0
	_t = randf() * 100.0
	_timer = randf_range(0.0, maxf(calm_time.y, 0.1))   # lamps start out of step
	_lit_level = 1.0 if lit else 0.0
	energy = energy_on * _lit_level


func _process(delta: float) -> void:
	_t += delta
	_lit_level = move_toward(_lit_level, 1.0 if lit else 0.0, delta * 4.0)
	var level := 1.0
	if flicker and lit:
		level = _flicker_level(delta)
	var target := energy_on * level * _lit_level
	energy = move_toward(energy, target, 40.0 * delta)
	enabled = energy > 0.01


func _flicker_level(delta: float) -> float:
	var level := 1.0 + _noise.get_noise_1d(_t * hum_speed) * hum_amount
	match _mode:
		Mode.CALM:
			_timer -= delta
			if _timer <= 0.0:
				_start_event()
		Mode.STUTTER:
			_timer -= delta
			if _timer <= 0.0:
				_flashes_left -= 1
				if _flashes_left <= 0:
					_end_stutter()
				else:
					_flash_on = not _flash_on
					_timer = randf_range(stutter_step.x, stutter_step.y)
			level *= randf_range(0.55, 1.0) if _flash_on else randf_range(0.0, 0.2)
		Mode.SAG:
			_sag_t += delta
			if _sag_t >= _sag_len:
				_mode = Mode.CALM
				_timer = randf_range(calm_time.x, calm_time.y)
			else:
				level *= 1.0 - _sag_depth * sin(PI * _sag_t / _sag_len)
		Mode.BLACKOUT:
			_timer -= delta
			if _timer <= 0.0:
				_mode = Mode.CALM
				_timer = randf_range(calm_time.x, calm_time.y)
			level = 0.0
	return maxf(level, 0.0)


func _start_event() -> void:
	if randf() < sag_chance:
		_mode = Mode.SAG
		_sag_t = 0.0
		_sag_len = randf_range(0.5, 1.6)
		_sag_depth = randf_range(0.3, 0.75)
	else:
		force_stutter()


func _end_stutter() -> void:
	if randf() < blackout_chance:
		_mode = Mode.BLACKOUT
		_timer = randf_range(blackout_time.x, blackout_time.y)
	else:
		_mode = Mode.CALM
		_timer = randf_range(calm_time.x, calm_time.y)


## Starts a stutter right now (for example from the alarm trigger).
func force_stutter() -> void:
	_mode = Mode.STUTTER
	_flashes_left = randi_range(stutter_flashes.x, maxi(stutter_flashes.x, stutter_flashes.y))
	_flash_on = false
	_timer = randf_range(stutter_step.x, stutter_step.y)


func set_lit(value: bool) -> void:
	lit = value


func _apply_radius() -> void:
	# The soft texture is 128 px wide, so its radius is 64 px at scale 1.
	texture_scale = radius_px / 64.0
