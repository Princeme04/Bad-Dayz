class_name Trader
extends Node2D
## Safe-zone merchant (GDD Table 3.4). Origin = bottom-centre (place on the floor).
## Press E near it to open the barter menu. Draws itself, no child nodes needed.

signal purchased

@export var trader_name := "City Trader"
@export var body_color := Color(0.35, 0.45, 0.7)
@export var size_px := Vector2(10, 24)
## Limited stock, never refreshed randomly (GDD). Set per safe post.
@export var stock_bandage := 3
@export var stock_wrench_upgrade := 1
@export var stock_keycard_2 := 1
@export var stock_battery := 3
@export_group("Barter menu")
## Text size and width of the barter window (design pixels, the screen is 320x180).
@export var menu_font_size := 6
@export var menu_width := 150.0
@export_group("")
@export var stock_bag_upgrade := 2
@export var success_sound: AudioStream    # optional: sfx_trade_success.wav

@export_group("Audio (Step 9)")
## Sound slots. Empty = uses res://resources/trader_sounds.tres when that file exists.
@export var sounds: TraderSounds
@export var audio_bus := "SFX"           # falls back to Master if the bus does not exist yet
## The trader's voice turns dull while a wall is between him and Finn.
@export var muffle_through_walls := true

@export_group("Sprites (Step 9)")
## Folder with Idle.png, Idle_2.png, Idle_3.png, Dialogue.png, Approval.png. Pick Trader_1 / 2 / 3 per trader.
@export_dir var sprite_folder: String = "res://assets/arts/NPC/Trader_1"
@export var sprite_frame_size := 128
## Used only when match_player_scale is off.
@export var sprite_scale := 0.2
## On = same scale as Finn's sprite, so both characters keep the same pixel size.
@export var match_player_scale := true
## Nudge the sprite up (negative) or down (positive) until the feet touch the ground.
@export var sprite_y_adjust := 0.0
@export var sprite_fps := 8.0
## The art faces right by default. Turn off if this trader's art faces left.
@export var faces_right := true
## Height (px) of the speech / prompt text above the head when a sprite is used.
@export var text_height_px := 30.0

const GREETINGS := [
	"Got scrap? I have bandages.",
	"Quick, keep it down...",
	"Rare goods, fair prices.",
]

var offers: Array[Dictionary] = []
var player
var balance: Balance
var menu: BarterMenu

var _speech := ""
var _speech_left := 0.0
var _near := false
var _sfx: AudioStreamPlayer
var _sprite: AnimatedSprite2D
var _approval_playing := false

# --- Audio state (Step 9) ---
const DEFAULT_SOUNDS_PATH := "res://resources/trader_sounds.tres"
var _voice: AudioStreamPlayer2D
var _last_pick := {}
var _was_near := false
var _was_open := false
var _notice_left := 0.0

## Size of the trader's text in screen pixels. It stays this size whatever the camera zoom.
@export var text_font_size := 5
var _text_ui: CanvasLayer
var _text_label: Label


func _ready() -> void:
	add_to_group("traders")
	_text_ui = ScreenText.make_layer(self)
	_text_label = ScreenText.make_label(text_font_size)
	_text_label.visible = false
	_text_ui.add_child(_text_label)
	menu = BarterMenu.new()
	menu.font_px = menu_font_size
	menu.panel_width = menu_width
	add_child(menu)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_setup_sprite()
	_setup_audio()
	purchased.connect(_on_purchased)

	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("Trader: no node in group 'player' found.")
		return
	balance = player.balance
	if match_player_scale and _sprite != null:
		var ps = player.get("sprite_scale")
		if ps != null:
			_apply_sprite_scale(float(ps))
	offers.append({"id": "bandage", "label": "Medical Bandage", "cost": balance.scrap_to_bandage_ratio,
			"stock": stock_bandage, "desc": "Restores +%d HP (takes 2 seconds)." % int(balance.bandage_heal)})
	offers.append({"id": "wrench_upgrade", "label": "Wrench Head", "cost": balance.wrench_upgrade_cost,
			"stock": stock_wrench_upgrade, "desc": "+%d damage and +%.1f s stagger, permanent." % [
			int(balance.wrench_upgrade_damage), balance.wrench_upgrade_stagger]})
	offers.append({"id": "keycard_2", "label": "Security Keycard Lv2", "cost": balance.keycard2_cost,
			"stock": stock_keycard_2, "desc": "Opens the emergency elevator shaft."})
	offers.append({"id": "battery", "label": "Flashlight Battery", "cost": balance.battery_cost,
			"stock": stock_battery, "desc": "Restores %d%% flashlight charge. Press R to swap it in." % int(balance.flashlight_battery_restore)})
	offers.append({"id": "bag_upgrade", "label": "Bigger Bag", "cost": balance.bag_upgrade_cost,
			"stock": stock_bag_upgrade, "desc": "More room in your inventory grid."})


func _physics_process(delta: float) -> void:
	if player == null or balance == null or player.is_dead:
		return
	_speech_left = maxf(_speech_left - delta, 0.0)
	var d: Vector2 = player.global_position - global_position
	_near = absf(d.x) <= balance.trader_talk_range_m * 16.0 and absf(d.y) < 24.0
	if _sprite != null and _near:
		_sprite.flip_h = (d.x < 0.0) if faces_right else (d.x > 0.0)   # turn towards Finn
	_update_animation()

	_notice_left = maxf(_notice_left - delta, 0.0)
	if _near and not _was_near and _notice_left <= 0.0:
		_voice_say("notice")
		_notice_left = sounds.notice_cooldown if sounds != null else 8.0
	_was_near = _near

	if menu.is_open():
		if _enemy_nearby():              # GDD: trading closes automatically
			menu.close()
			_say("Zombies! Later!")
			_voice_say("warn")
		elif not _near:
			menu.close()
	elif _near and Input.is_action_just_pressed("interact") \
			and not player.input_locked and not player.movement_locked:
		if _enemy_nearby():
			_say("Too dangerous. Clear the zombies first.")
			_voice_say("warn")
		else:
			menu.open(self, player)
			_voice_say("greet")

	# Menu just closed (by the player, walking away, or an enemy): a closing sound,
	# unless the trader is already speaking (a warning, for instance).
	var open_now: bool = menu.is_open()
	if _was_open and not open_now and (_voice == null or not _voice.playing):
		_voice_say("close")
	_was_open = open_now
	queue_redraw()
	_update_text()


func pick_greeting() -> String:
	return GREETINGS[randi() % GREETINGS.size()]


## Returns a message for the menu. Buying never half-succeeds.
func try_buy(index: int) -> String:
	if index < 0 or index >= offers.size():
		return ""
	var o := offers[index]
	if _enemy_nearby():
		_voice_say("warn")
		return "Enemy nearby!"
	if o["stock"] <= 0:
		_voice_say("fail")
		return "Out of stock."
	var inv: Inventory = player.inventory
	if inv.count_of("scrap") < o["cost"]:
		_voice_say("fail")
		return "Not enough scrap."

	inv.remove_item("scrap", o["cost"])
	if o["id"] == "wrench_upgrade":
		player.apply_wrench_upgrade(balance.wrench_upgrade_damage, balance.wrench_upgrade_stagger)
	elif o["id"] == "bag_upgrade":
		if not inv.upgrade_bag():
			inv.add_item("scrap", o["cost"])
			_voice_say("fail")
			return "Your bag cannot get any bigger."
	elif inv.add_item(o["id"], 1) > 0:
		inv.add_item("scrap", o["cost"])     # bag full: refund
		_voice_say("fail")
		return "Bag full."
	o["stock"] -= 1
	# The buy_sounds slot wins; the old success_sound stays as a fallback.
	if not _voice_say("buy") and success_sound:
		_sfx.stream = success_sound
		_sfx.play()
	purchased.emit()
	return "Bought: %s" % o["label"]


## GDD: no trading while an active enemy is within vendor_safe_distance (5 m).
func _enemy_nearby() -> bool:
	var r := balance.vendor_safe_distance_m * 16.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var z := n as Zombie
		if z != null and z.state == Zombie.State.DEAD:
			continue
		var e := n as Node2D
		if e != null and e.global_position.distance_to(global_position) <= r:
			return true
	return false


func _say(text: String, seconds := 2.5) -> void:
	_speech = text
	_speech_left = seconds


func _draw() -> void:
	if _sprite == null:
		var rect := Rect2(-size_px.x / 2.0, -size_px.y, size_px.x, size_px.y)
		draw_rect(rect, body_color)
		draw_rect(rect, Color(0, 0, 0, 0.7), false, 1.0)
		draw_rect(Rect2(size_px.x / 2.0 - 1.0, -size_px.y + 10.0, 5, 4), Color(0.95, 0.9, 0.5))  # clipboard light


## The speech / prompt text is a screen-space Label, so camera zoom does not enlarge it.
func _update_text() -> void:
	var text := ""
	if _speech_left > 0.0:
		text = _speech
	elif _near and menu != null and not menu.is_open():
		text = "[E] Barter"
	_text_label.visible = text != ""
	if text == "":
		return
	_text_label.text = text
	var label_h := text_height_px if _sprite != null else size_px.y
	ScreenText.place(_text_label, self, global_position + Vector2(0.0, -label_h - 6.0))


# ---------------------------------------------------------------- Sprites (Step 9)
## Idle / Idle_2 / Idle_3 chain at random, Dialogue loops while the barter menu is open,
## Approval plays once after a purchase. Origin = bottom-centre, so the feet sit at y = 0.
func _setup_sprite() -> void:
	if sprite_folder == "":
		return
	var frames := SpriteSheetLoader.build(sprite_folder, ["idle"], sprite_frame_size, sprite_fps,
			["idle_2", "idle_3", "dialogue", "approval"])
	if frames.get_animation_names().size() == 0:
		push_warning("Trader sprites not found in %s, keeping the placeholder box." % sprite_folder)
		return
	# Only Dialogue loops. Idle variants and Approval play once, then the next one is chosen.
	for a in frames.get_animation_names():
		frames.set_animation_loop(a, a == "dialogue")
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = frames
	add_child(_sprite)
	move_child(_sprite, 0)   # behind the barter menu
	_apply_sprite_scale(sprite_scale)
	_sprite.animation_finished.connect(_on_anim_finished)
	_start_idle()


func _apply_sprite_scale(s: float) -> void:
	_sprite.scale = Vector2(s, s)
	_sprite.position = Vector2(0.0, -sprite_frame_size * s / 2.0 + sprite_y_adjust)


func _has_anim(anim: String) -> bool:
	return _sprite != null and _sprite.sprite_frames.has_animation(anim)


func _play_anim(anim: String, restart := false) -> void:
	if not _has_anim(anim):
		return
	if restart or _sprite.animation != anim:
		if restart:
			_sprite.stop()
		_sprite.play(anim)
		if restart:
			_sprite.set_frame_and_progress(0, 0.0)


## Plain Idle is the common one; the others come up now and then.
func _start_idle() -> void:
	if _sprite == null:
		return
	var options: Array = []
	for n in ["idle", "idle", "idle", "idle_2", "idle_3"]:
		if _has_anim(n):
			options.append(n)
	if options.is_empty():
		return
	_play_anim(options[randi() % options.size()], true)


func _update_animation() -> void:
	if _sprite == null:
		return
	var open: bool = menu != null and menu.is_open()
	if open and not _approval_playing:
		_play_anim("dialogue")
	elif not open and _sprite.animation == &"dialogue":
		_start_idle()


func _on_anim_finished() -> void:
	var a := String(_sprite.animation)
	if a == "approval":
		_approval_playing = false
	if a == "approval" or a.begins_with("idle"):
		_start_idle()


func _on_purchased() -> void:
	if _has_anim("approval"):
		_approval_playing = true
		_play_anim("approval", true)


# ---------------------------------------------------------------- Audio (plug and play)
## Sounds live in a TraderSounds resource (see trader_sounds.gd). Empty slot = silent.
func _setup_audio() -> void:
	if sounds == null and ResourceLoader.exists(DEFAULT_SOUNDS_PATH):
		sounds = load(DEFAULT_SOUNDS_PATH) as TraderSounds
	AudioBuses.ensure()
	_voice = AudioStreamPlayer2D.new()
	_voice.name = "Voice"
	_voice.bus = audio_bus if AudioServer.get_bus_index(audio_bus) != -1 else "Master"
	_voice.position = Vector2(0.0, -12.0)
	_voice.max_distance = sounds.max_distance_px if sounds != null else 200.0
	add_child(_voice)


func _pick_voice_bus() -> String:
	var wanted := audio_bus
	if muffle_through_walls and player != null and is_instance_valid(player):
		var excl: Array[RID] = []
		if player is CollisionObject2D:
			excl.append((player as CollisionObject2D).get_rid())
		if AudioBuses.blocked(get_world_2d(), global_position + Vector2(0.0, -12.0),
				player.global_position, excl):
			wanted = AudioBuses.SFX_MUFFLED
	if AudioServer.get_bus_index(wanted) == -1:
		wanted = "Master"
	return wanted


## Plays a random file from the slot "<kind>_sounds". Returns false when nothing was played.
func _voice_say(kind: String) -> bool:
	if _voice == null or sounds == null:
		return false
	var list: Array = sounds.get(kind + "_sounds")
	if list.is_empty():
		return false
	var idx := randi() % list.size()
	if list.size() > 1 and idx == int(_last_pick.get(kind, -1)):
		idx = (idx + 1) % list.size()   # never the same file twice in a row
	_last_pick[kind] = idx
	var stream := list[idx] as AudioStream
	if stream == null:
		return false
	_voice.stream = stream
	_voice.volume_db = sounds.volume_db
	_voice.pitch_scale = randf_range(sounds.pitch_min, sounds.pitch_max)
	_voice.bus = _pick_voice_bus()
	_voice.play()
	return true
