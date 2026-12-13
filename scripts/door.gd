class_name Door
extends StaticBody2D
## Blocks the way until opened. Origin = bottom-centre. Size 16x48 fits a wall gap of 1 x 3 tiles.
##  JAMMED : hold E to bash it open (GDD: door break = 12 m noise burst)
##  KEYCARD: needs the matching keycard in the inventory (the card is NOT consumed)

enum Kind { JAMMED, KEYCARD }

const DEFAULT_OPEN_SOUND_PATH := "res://assets/audio/dragon-studio-open-door-stock-sfx-454246.mp3"

@export var kind := Kind.JAMMED
@export var keycard_id := "keycard_1"
@export var size_px := Vector2(16, 48)
@export var bash_time := 1.0
@export var open_sound: AudioStream
@export var open_sound_volume_db := -4.0
@export var audio_bus := "SFX"

var is_open := false
var highlighted := false

var _player
var _shape: CollisionShape2D
var _sfx: AudioStreamPlayer


func _ready() -> void:
	add_to_group("interactables")
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size_px
	_shape.shape = r
	_shape.position = Vector2(0, -size_px.y / 2.0)
	add_child(_shape)
	_setup_audio()
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")


func _process(_delta: float) -> void:
	if kind == Kind.KEYCARD and not is_open:
		queue_redraw()


# ---- interactable interface (used by Interactor) ----
func is_available() -> bool:
	return not is_open


func can_interact(player) -> bool:
	if player == null:
		return false
	if kind == Kind.KEYCARD:
		return player.inventory.has_item(keycard_id)
	return true


func get_hold_time(_b) -> float:
	return bash_time if kind == Kind.JAMMED else 0.5


func has_search_noise() -> bool:
	return false


func get_prompt(player) -> String:
	if kind == Kind.JAMMED:
		return "[E] Dobrak (berisik!)"
	if player.inventory.has_item(keycard_id):
		return "[E] Pakai %s" % ItemDB.display_name(keycard_id)
	return "Terkunci: butuh %s" % ItemDB.display_name(keycard_id)


func set_highlight(on: bool) -> void:
	highlighted = on
	queue_redraw()


func finish(player, interactor) -> void:
	is_open = true
	highlighted = false
	_shape.set_deferred("disabled", true)
	_play_open_sound()
	if kind == Kind.JAMMED:
		player.emit_noise(player.balance.door_break_noise_radius_m, player.balance.burst_detection_gain)
		interactor.popup("Pintu jebol!", Color(1.0, 0.6, 0.3), 0)
	else:
		interactor.popup("Akses diterima", Color(0.5, 1.0, 0.6), 0)
	queue_redraw()


func _setup_audio() -> void:
	AudioBuses.ensure()
	if open_sound == null and ResourceLoader.exists(DEFAULT_OPEN_SOUND_PATH):
		open_sound = load(DEFAULT_OPEN_SOUND_PATH) as AudioStream
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "DoorSound"
	_sfx.bus = audio_bus if AudioServer.get_bus_index(audio_bus) != -1 else "Master"
	add_child(_sfx)


func _play_open_sound() -> void:
	if _sfx == null or open_sound == null:
		return
	_sfx.stream = open_sound
	_sfx.volume_db = open_sound_volume_db
	_sfx.pitch_scale = randf_range(0.85, 0.95) if kind == Kind.JAMMED else randf_range(0.98, 1.04)
	_sfx.play()


func _draw() -> void:
	var rect := Rect2(-size_px.x / 2.0, -size_px.y, size_px.x, size_px.y)
	if is_open:
		draw_rect(rect, Color(0, 0, 0, 0.25), false, 1.0)
		return
	draw_rect(rect, Color(0.45, 0.3, 0.18) if kind == Kind.JAMMED else Color(0.22, 0.26, 0.34))
	draw_rect(rect, Color(0, 0, 0, 0.8), false, 1.0)
	if kind == Kind.KEYCARD:
		var ok: bool = _player != null and _player.inventory.has_item(keycard_id)
		draw_rect(Rect2(-2, -size_px.y / 2.0, 4, 4), Color(0.3, 1.0, 0.4) if ok else Color(1.0, 0.2, 0.2))
	else:
		draw_line(rect.position, rect.end, Color(0.25, 0.15, 0.08), 1.0)
		draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y), Color(0.25, 0.15, 0.08), 1.0)
	if highlighted:
		var c := Color(0.2, 1.0, 0.3) if can_interact(_player) else Color(1.0, 0.3, 0.2)
		draw_rect(rect.grow(1.0), c, false, 1.0)
