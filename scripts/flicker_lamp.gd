@tool
class_name FlickerLamp
extends PointLight2D
## Ceiling lamp with random "broken electricity" flicker.
## Add as many as you like to a level; every lamp has its own random timing.
## Each lamp cycles: STABLE (steady, slight hum) -> BURST (rapid on/off/dim)
## -> sometimes BLACKOUT (dead for a moment) -> re-strike -> STABLE.

enum State { STABLE, BURST, BLACKOUT }

@export_group("Light")
@export var lamp_color: Color = Color(1.0, 0.92, 0.75)
@export var base_energy: float = 1.1
## Light radius in pixels (16 px = 1 m).
@export var radius_px: float = 110.0
## Blocked by walls and objects with a LightOccluder2D. Keep the lamp OUTSIDE the ceiling tile.
@export var cast_shadows: bool = true

@export_group("Flicker")
## Seconds the lamp stays steady between flicker bursts.
@export var stable_time_min: float = 0.8
@export var stable_time_max: float = 5.0
## Number of rapid flickers in one burst.
@export var burst_count_min: int = 3
@export var burst_count_max: int = 9
## Length of a single flicker step (seconds).
@export var step_time_min: float = 0.02
@export var step_time_max: float = 0.12
## Chance (0-1) that a burst ends with the lamp dying briefly.
@export var blackout_chance: float = 0.25
@export var blackout_time_min: float = 0.15
@export var blackout_time_max: float = 1.2
## Chance (0-1) that one flicker step is fully off (otherwise it is dim/bright).
@export var off_step_chance: float = 0.45
## Subtle mains hum while steady (0 = none).
@export var hum_sway: float = 0.04
## Start in the dead state (useful for a lamp that is mostly broken).
@export var start_dead: bool = false

@export_group("Audio (optional)")
@export var buzz_sound: AudioStream
@export var buzz_volume_db: float = -14.0
@export var buzz_max_distance_px: float = 240.0
## true = buzz only while flickering, false = constant hum.
@export var buzz_only_when_flicker: bool = true

var _state: State = State.STABLE
var _timer: float = 0.0
var _steps_left: int = 0
var _step_energy: float = 0.0
var _time: float = 0.0
var _hum_speed: float = 0.0
var _buzz: AudioStreamPlayer2D


func _apply_look() -> void:
	color = lamp_color
	shadow_enabled = cast_shadows
	shadow_filter = Light2D.SHADOW_FILTER_PCF5
	texture_scale = maxf(radius_px, 8.0) / 128.0
	# Built once per lamp and never reassigned (reassigning every frame caused editor errors).
	if texture == null:
		texture = _make_texture()


## The light texture is made in code, so it does not need to be saved into your scenes.
func _validate_property(property: Dictionary) -> void:
	if property.name == "texture":
		property.usage = property.usage & ~PROPERTY_USAGE_STORAGE


func _ready() -> void:
	_apply_look()
	if Engine.is_editor_hint():
		energy = base_energy   # steady light in the editor, so you can place lamps
		return
	randomize()
	_hum_speed = randf_range(40.0, 70.0)
	_time = randf() * 10.0
	_setup_audio()
	if start_dead:
		_enter_blackout()
	else:
		# Random start offset so lamps never flicker in sync.
		_enter_stable(randf_range(0.0, stable_time_max))
	energy = _current_energy()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_apply_look()   # Inspector changes show up right away
		energy = base_energy
		return
	_time += delta
	_timer -= delta
	if _timer <= 0.0:
		_advance()
	energy = _current_energy()


func _current_energy() -> float:
	match _state:
		State.STABLE:
			var sway: float = sin(_time * _hum_speed) * hum_sway
			return base_energy * (1.0 + sway)
		State.BURST:
			return _step_energy
		_:
			return 0.0


func _advance() -> void:
	match _state:
		State.STABLE:
			_enter_burst()
		State.BURST:
			_steps_left -= 1
			if _steps_left > 0:
				_next_step()
			elif randf() < blackout_chance:
				_enter_blackout()
			else:
				_enter_stable(randf_range(stable_time_min, stable_time_max))
		State.BLACKOUT:
			# Re-strike: a couple of weak flickers before the lamp holds.
			_state = State.BURST
			_steps_left = randi_range(2, 4)
			_next_step()


func _enter_stable(duration: float) -> void:
	_state = State.STABLE
	_timer = maxf(duration, 0.05)
	_set_buzz(not buzz_only_when_flicker)


func _enter_burst() -> void:
	_state = State.BURST
	_steps_left = randi_range(burst_count_min, maxi(burst_count_min, burst_count_max))
	_next_step()
	_set_buzz(true)


func _enter_blackout() -> void:
	_state = State.BLACKOUT
	_timer = randf_range(blackout_time_min, blackout_time_max)
	_set_buzz(false)


func _next_step() -> void:
	_timer = randf_range(step_time_min, step_time_max)
	if randf() < off_step_chance:
		_step_energy = 0.0
	else:
		_step_energy = base_energy * randf_range(0.2, 1.3)


func _make_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


func _setup_audio() -> void:
	if buzz_sound == null:
		return
	_buzz = AudioStreamPlayer2D.new()
	_buzz.stream = buzz_sound
	_buzz.volume_db = buzz_volume_db
	_buzz.max_distance = buzz_max_distance_px
	if AudioServer.get_bus_index("SFX") != -1:
		_buzz.bus = "SFX"
	_buzz.finished.connect(_on_buzz_finished)
	add_child(_buzz)


func _set_buzz(on: bool) -> void:
	if _buzz == null:
		return
	if on and not _buzz.playing:
		_buzz.play()
	elif not on and _buzz.playing:
		_buzz.stop()


func _on_buzz_finished() -> void:
	# Loop the buzz while it should be active.
	if _buzz != null and (_state == State.BURST or not buzz_only_when_flicker) and _state != State.BLACKOUT:
		_buzz.play()
