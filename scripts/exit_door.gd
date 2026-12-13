class_name ExitDoor
extends Node2D
## Stairwell / elevator at the end of a floor. Origin = bottom-centre.
## GDD win condition: reach it holding the right keycard while no enemy is grappling you.

const DEFAULT_OPEN_SOUND_PATH := "res://assets/audio/dragon-studio-open-door-stock-sfx-454246.mp3"

@export_file("*.tscn") var next_scene := ""
@export var required_card := ""
@export var size_px := Vector2(14, 28)
@export var label := "Tangga darurat"
@export var hold_time := 0.5
@export var open_sound: AudioStream
@export var open_sound_volume_db := -4.0
@export var audio_bus := "SFX"

var highlighted := false
var _player


func _ready() -> void:
	add_to_group("interactables")
	AudioBuses.ensure()
	if open_sound == null and ResourceLoader.exists(DEFAULT_OPEN_SOUND_PATH):
		open_sound = load(DEFAULT_OPEN_SOUND_PATH) as AudioStream
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")


func _process(_delta: float) -> void:
	queue_redraw()


# ---- interactable interface ----
func is_available() -> bool:
	return true


func can_interact(player) -> bool:
	if player == null:
		return false
	if required_card != "" and not player.inventory.has_item(required_card):
		return false
	return not _grappled(player)


func get_hold_time(_b) -> float:
	return hold_time


func has_search_noise() -> bool:
	return false


func get_prompt(player) -> String:
	if required_card != "" and not player.inventory.has_item(required_card):
		return "%s: butuh %s" % [label, ItemDB.display_name(required_card)]
	if _grappled(player):
		return "Zombi menahanmu!"
	return "[E] %s" % label


func set_highlight(on: bool) -> void:
	highlighted = on


func finish(player, _interactor) -> void:
	_play_open_sound()
	var scene := get_tree().current_scene
	if next_scene == "":
		if scene.has_method("win"):
			scene.win()
	else:
		RunState.checkpoint(player)
		get_tree().change_scene_to_file(next_scene)


func _play_open_sound() -> void:
	if open_sound == null:
		return
	AudioBuses.ensure()
	var sfx := AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	sfx.stream = open_sound
	sfx.volume_db = open_sound_volume_db
	sfx.pitch_scale = randf_range(0.98, 1.04)
	sfx.bus = audio_bus if AudioServer.get_bus_index(audio_bus) != -1 else "Master"
	sfx.finished.connect(sfx.queue_free)
	get_tree().root.add_child(sfx)
	sfx.play()


func _grappled(player) -> bool:
	for n in get_tree().get_nodes_in_group("enemies"):
		var z := n as Zombie
		if z != null and z.state == Zombie.State.ATTACK \
				and z.global_position.distance_to(player.global_position) < 28.0:
			return true
	return false


func _draw() -> void:
	var rect := Rect2(-size_px.x / 2.0, -size_px.y, size_px.x, size_px.y)
	draw_rect(rect, Color(0.12, 0.28, 0.18))
	draw_rect(rect, Color(0, 0, 0, 0.8), false, 1.0)
	draw_rect(Rect2(-3, -size_px.y + 3, 6, 3), Color(0.3, 1.0, 0.5))   # exit sign
	if highlighted:
		var ok: bool = can_interact(_player)
		draw_rect(rect.grow(1.0), Color(0.2, 1.0, 0.3) if ok else Color(1.0, 0.3, 0.2), false, 1.0)
