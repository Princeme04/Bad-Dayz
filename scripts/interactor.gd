class_name Interactor
extends Node2D
## Created by the Player in code. Handles "hold to do" actions:
##   HOLD    : anything in group "interactables" (containers, doors, exits) via hold E
##   BANDAGE : apply a bandage, hold H
## Both lock the player's horizontal movement and are cancelled by getting hit,
## attacking, jumping/falling, or releasing the key.
##
## An interactable must provide: is_available(), can_interact(player), get_hold_time(balance),
## has_search_noise(), get_prompt(player), set_highlight(on), finish(player, interactor)
## and a "size_px" property.

enum Mode { NONE, HOLD, BANDAGE }

var mode := Mode.NONE
var player                      # untyped on purpose (player.gd has no class_name)
var balance: Balance
var target: Node2D

var _progress := 0.0
var _hold_time := 1.0
var _noise_timer := 0.0
var _interrupted := false
var _wait_release := false
var _loot_player: AudioStreamPlayer    # search rustle, plays while holding E on a container

## Size of the prompt and pop-up text in screen pixels. It stays this size whatever the camera zoom.
@export var text_font_size := 5
var _ui: CanvasLayer
var _prompt: Label
var _popups: Array[Dictionary] = []


func _ready() -> void:
	name = "Interactor"
	z_index = 50
	player = get_parent()
	balance = player.balance
	player.damaged.connect(_on_player_damaged)
	_ui = ScreenText.make_layer(self)
	_prompt = ScreenText.make_label(text_font_size)
	_prompt.visible = false
	_ui.add_child(_prompt)
	_loot_player = AudioStreamPlayer.new()
	_loot_player.name = "LootSound"
	var bus_name: String = player.audio_bus
	_loot_player.bus = bus_name if AudioServer.get_bus_index(bus_name) != -1 else "Master"
	_loot_player.finished.connect(_on_loot_sound_finished)
	add_child(_loot_player)


func _on_player_damaged(_amount: float) -> void:
	_interrupted = true


func _physics_process(delta: float) -> void:
	if player.is_dead:
		_stop(false)
		return

	var want_interact := Input.is_action_pressed("interact")
	var want_bandage := Input.is_action_pressed("use_bandage")
	if _wait_release:
		if not want_interact and not want_bandage:
			_wait_release = false
		want_interact = false
		want_bandage = false

	var busy: bool = player.is_attacking() or not player.is_on_floor() or player.input_locked

	match mode:
		Mode.NONE:
			_update_target()
			if not busy and not _interrupted:
				if want_interact and target != null and target.can_interact(player):
					_begin(Mode.HOLD)
				elif want_bandage and _can_bandage():
					_begin(Mode.BANDAGE)
		Mode.HOLD:
			if _interrupted or busy or not want_interact or target == null \
					or not is_instance_valid(target) or not _in_range(target):
				_stop(_interrupted or busy)
			else:
				_tick_hold(delta)
		Mode.BANDAGE:
			if _interrupted or busy or not want_bandage:
				_stop(_interrupted or busy)
			else:
				_tick_bandage(delta)

	_interrupted = false
	player.movement_locked = mode != Mode.NONE
	queue_redraw()


# ------------------------------------------------------------------ Actions
func _begin(m: Mode) -> void:
	mode = m
	_progress = 0.0
	_noise_timer = 0.0
	if m == Mode.HOLD:
		var hold: float = target.get_hold_time(balance)
		if target.has_search_noise():
			hold *= player.buffs.mult("loot_time_mult")   # Latex Gloves
		_hold_time = maxf(hold, 0.05)
		if target is LootContainer:
			_start_loot_sound()


## Cancel the current action (progress resets to zero).
func _stop(require_release: bool) -> void:
	_stop_loot_sound()
	mode = Mode.NONE
	_progress = 0.0
	if require_release:
		_wait_release = true
	player.movement_locked = false


## Search rustle: a random file from loot_sounds (player_sounds.tres). It repeats while the
## hold lasts, so short and long files both work, and it is cut when the search ends or is cancelled.
func _start_loot_sound() -> void:
	var s: PlayerSounds = player.get("sounds")
	if s == null or s.loot_sounds.is_empty():
		return
	var stream := s.loot_sounds[randi() % s.loot_sounds.size()] as AudioStream
	if stream == null:
		return
	_loot_player.stream = stream
	_loot_player.volume_db = s.volume_db
	_loot_player.pitch_scale = randf_range(s.pitch_min, s.pitch_max)
	_loot_player.play()


func _stop_loot_sound() -> void:
	if _loot_player != null and _loot_player.playing:
		_loot_player.stop()


func _on_loot_sound_finished() -> void:
	if mode == Mode.HOLD:
		_start_loot_sound()


func _tick_hold(delta: float) -> void:
	_progress += delta / _hold_time
	if target.has_search_noise():
		# GDD: noise pulse (3.0 m) every 0.5 s while searching
		_noise_timer -= delta
		if _noise_timer <= 0.0:
			_noise_timer = balance.loot_noise_interval
			player.emit_noise(balance.loot_noise_radius_m * player.buffs.mult("loot_noise_mult"),
					balance.detection_fill_rate * balance.loot_noise_interval)
	if _progress >= 1.0:
		var t := target
		target = null
		t.finish(player, self)
		_stop(true)   # holding E must not chain into the next interactable


## Called by containers: puts loot in the bag, drops what does not fit, shows popups.
func give_items(loot: Array, spot: Vector2) -> void:
	var inv: Inventory = player.inventory
	if loot.is_empty():
		popup("Empty", Color(0.7, 0.7, 0.7), 0)
	var line := 0
	var gained := false
	for entry in loot:
		var id: String = entry["id"]
		var n: int = entry["count"]
		var left := inv.add_item(id, n)
		if n - left > 0:
			gained = true
			popup("+%d %s" % [n - left, ItemDB.display_name(id)], ItemDB.color_of(id), line)
			line += 1
		if left > 0:
			# GDD edge case: full bag -> item drops on the floor, can be picked up later
			Pickup.spawn(get_tree().current_scene, spot, id, left)
			popup("Bag full!", Color(1.0, 0.45, 0.3), line)
			line += 1
	if gained and player.has_method("play_sfx"):
		player.play_sfx("pickup")


func _can_bandage() -> bool:
	return player.hp < balance.player_max_hp and player.inventory.count_of("bandage") > 0


func _tick_bandage(delta: float) -> void:
	_progress += delta / balance.bandage_use_time
	if _progress >= 1.0:
		if player.inventory.remove_item("bandage", 1):
			var amount: float = balance.bandage_heal * player.inventory.equip_mult("bandage_heal_mult")
			player.heal(amount)
			popup("+%d HP" % int(amount), Color(0.5, 1.0, 0.6), 0)
		_stop(true)


# ------------------------------------------------------------------ Targeting
func _size_of(c: Node2D) -> Vector2:
	var v = c.get("size_px")
	return v if v != null else Vector2(16, 16)


func _in_range(c: Node2D) -> bool:
	var d: Vector2 = c.global_position - player.global_position
	var range_px := balance.interact_range_m * 16.0 + _size_of(c).x * 0.5
	return absf(d.x) <= range_px and absf(d.y) < 24.0


func _update_target() -> void:
	var best: Node2D = null
	var best_dx := INF
	for n in get_tree().get_nodes_in_group("interactables"):
		var c := n as Node2D
		if c == null or not c.has_method("is_available") or not c.is_available() or not _in_range(c):
			continue
		var dx := absf(c.global_position.x - player.global_position.x)
		if dx < best_dx:
			best_dx = dx
			best = c
	if best != target:
		if target != null and is_instance_valid(target):
			target.set_highlight(false)
		target = best
		if target != null:
			target.set_highlight(true)


# ------------------------------------------------------------------ Feedback
func _draw() -> void:
	if mode == Mode.NONE:
		return   # the prompt text is a screen-space Label now (see _process)
	var center := Vector2(0, -22)
	draw_arc(center, 5.0, 0.0, TAU, 24, Color(0, 0, 0, 0.6), 3.0)
	var col := Color(1, 1, 1) if mode == Mode.HOLD else Color(0.4, 0.9, 1.0)
	if _progress > 0.01:
		draw_arc(center, 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(_progress, 0.0, 1.0), 24, col, 2.0)


## Text on screen: the prompt above the target and the floating "+2 Scrap" pop-ups. They follow
## their world position through the camera, but their size does not change with the zoom.
func _process(delta: float) -> void:
	var show_prompt: bool = mode == Mode.NONE and target != null and is_instance_valid(target) \
			and not player.input_locked
	_prompt.visible = show_prompt
	if show_prompt:
		_prompt.text = target.get_prompt(player)
		ScreenText.place(_prompt, self, target.global_position + Vector2(0.0, -_size_of(target).y - 6.0))
	for i in range(_popups.size() - 1, -1, -1):
		var d: Dictionary = _popups[i]
		var l: Label = d["label"]
		d["age"] = float(d["age"]) + delta
		var t: float = float(d["age"]) / 0.9
		if t >= 1.0:
			l.queue_free()
			_popups.remove_at(i)
			continue
		l.modulate.a = 1.0 - t
		var lh: float = l.get_minimum_size().y
		ScreenText.place(l, self, d["world"], float(d["line"]) * (lh + 1.0) + t * lh * 1.2)


func popup(text: String, color: Color, line: int) -> void:
	var l := ScreenText.make_label(text_font_size, color)
	l.text = text
	_ui.add_child(l)
	_popups.append({"label": l, "world": player.global_position + Vector2(0.0, -34.0), "age": 0.0, "line": line})
