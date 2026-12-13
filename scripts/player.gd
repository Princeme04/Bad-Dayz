extends CharacterBody2D
## Player: movement (Step 1) + stats (Step 2) + wrench attack (Step 3).

signal hp_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal infection_changed(current: float)
signal hit_landed(body: Node2D)
signal died
signal damaged(amount: float)
signal battery_changed(current: float, maximum: float)
signal flashlight_toggled(on: bool)

enum AttackState { NONE, WINDUP, ACTIVE, RECOVERY }

const PX_PER_METER := 16.0
const STAND_HEIGHT := 24.0
const CROUCH_HEIGHT := 14.0

@export var balance: Balance

# --- Sprites (Step 9) ---
@export_dir var sprite_folder: String = "res://assets/arts/Finn"
@export var sprite_frame_size := 128
@export var sprite_scale := 0.2
@export var sprite_y_adjust := 0.0        # nudge up/down until the feet touch the ground
@export var sprite_fps := 10.0
@export var crouch_squash := 0.7          # no crouch sheet: idle/walk squashed vertically
@export var show_attack_flash := false    # old Flash ColorRect telegraph (off when sprites are used)

# --- Audio (Step 9) ---
## Finn's sound slots. Empty = uses res://resources/player_sounds.tres when that file exists.
@export var sounds: PlayerSounds
@export var audio_bus := "SFX"             # falls back to Master if the bus does not exist yet
## Surface used when a floor has no "surface" tag (metal / concrete / carpet).
@export var default_surface := "concrete"

@export_group("Aiming")
## Finn faces the cursor / right stick once it is used, so he can walk backwards while aiming.
@export var aim_faces_cursor := true
## How far up or down a wrench swing may be aimed (degrees from horizontal).
@export var melee_aim_limit_deg := 65.0

@export_group("Arm rig")
## Separate arms drawn over the body: they hang down, and rise to point at the cursor while
## aiming (right mouse button or left trigger, or while the flashlight is on).
@export var use_arm_rig := true
@export_file("*.png") var arm_front_path := "res://assets/arts/Finn/arms/arm.png"
@export_file("*.png") var arm_back_path := "res://assets/arts/Finn/arms/armback.png"
## Held item sprites: one PNG per item id (wrench.png, fire_axe.png, flashlight.png ...), drawn
## pointing right. Missing files are simply not shown.
@export_dir var held_items_folder := "res://assets/arts/held"
## Size of held items next to the body (1 = their own pixels). Lower it if the weapons look too big.
@export var held_scale := 1.0
## Live tuning for whatever is in the hands (try it with Scene > Remote while the game runs):
## moves the item through the hand, in item-image pixels. + X slides the hand toward the tip.
@export var held_grip_nudge_px := Vector2.ZERO
## Extra turn of the held item, in degrees.
@export var held_rotation_deg := 0.0
## true = the hand is drawn OVER the item's handle (a proper grip); false = the item is drawn over the hand.
@export var held_behind_hand := true
## Shoulder position inside the 128x128 body frame (pixels).
@export var shoulder_px := Vector2(61.0, 80.0)
## Shoulder joint inside the arm image, and where the hand is (pixels).
@export var arm_pivot_px := Vector2(24.0, 23.0)
@export var arm_hand_px := Vector2(26.0, 45.0)
## The back arm has its own image, so it has its own joint and hand (measured from armback.png),
## and it can sit a little behind or in front of the front shoulder (body pixels).
@export var back_arm_pivot_px := Vector2(23.0, 23.0)
@export var back_arm_hand_px := Vector2(30.0, 41.0)
@export var back_shoulder_offset_px := Vector2(0.0, 0.0)
## false = an arm only rises while aiming is "ready" (right mouse button / left trigger), and the
## back arm also rises with the flashlight. true = that arm always points at the cursor.
@export var front_arm_aims_always := false
@export var back_arm_aims_always := false
## Body animations drawn WITHOUT arms. Add "run" and "jump" once those strips are redrawn too.
@export var rig_body_anims: Array[String] = ["idle", "walk"]
@export var arm_turn_speed := 16.0
## A folder with the redrawn arm-less strips (Idle.png, Walk.png ... any name that starts with the
## animation name, so "Idleedited.png" works). Those animations replace the ones in Sprite Folder;
## everything else (attack, hurt, death...) still comes from Sprite Folder.
@export_dir var body_override_folder := ""
@export_group("")

# --- Flashlight (Step 9) ---
## F toggles it, R swaps in a battery. Beam size and battery numbers live in Balance.
@export var flashlight_available := true
@export var flashlight_color := Color(1.0, 0.95, 0.8)
@export var flashlight_energy := 1.4
## Where the beam starts (chest height). The x value is mirrored when Finn faces left.
@export var flashlight_origin := Vector2(5.0, -7.0)
## Shadows need LightOccluder2D shapes on your tiles (TileSet -> Occlusion Layers).
@export var flashlight_shadows := true
## Empty battery: use a battery item from the bag automatically.
@export var flashlight_auto_swap := true

# --- Soft glow around Finn (always on, even with the flashlight off) ---
@export var glow_enabled := true
## Radius in metres (1 m = 16 px).
@export var glow_radius_m := 3.5
@export var glow_energy := 0.6
@export var glow_color := Color(0.85, 0.9, 1.0)
@export var glow_offset := Vector2(0.0, -2.0)
## The glow is blocked by walls and objects with a LightOccluder2D.
@export var glow_shadows := true

# --- Jump feel ---
@export var jump_height_px := 40.0
@export var jump_time_to_apex := 0.38
@export var fall_gravity_multiplier := 1.5
@export var jump_cut_multiplier := 0.5
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.10
@export var acceleration := 600.0
@export var friction := 900.0

# --- Public state ---
var hp := 100.0
var stamina := 100.0
var infection_pct := 0.0
var is_dead := false
var is_crouching := false
var is_sprinting := false
var facing := 1  # 1 = right, -1 = left
## Aim direction (unit vector) from the mouse or the right stick. aim_source is "" until one is used.
var aim_dir := Vector2.RIGHT
var aim_source := ""
var _arm_front: Sprite2D
var _arm_back: Sprite2D
var _hand_front: Node2D
var _hand_back: Node2D
var _held_front: Sprite2D
var _held_back: Sprite2D
var _held_front_id := "?"
var _held_back_id := "?"
var _rig_shown := false
var inventory: Inventory
var buffs: BuffManager
var _chem_light: PointLight2D
var movement_locked := false   # set by Interactor while searching / bandaging
var input_locked := false      # set by menus (barter); blocks move / jump / attack
var wrench_damage_bonus := 0.0   # permanent upgrades from the trader
var wrench_stagger_bonus := 0.0

var _gravity := 0.0
var _jump_velocity := 0.0
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _recharge_timer := 0.0
var _sprint_locked := false

# --- Attack state ---
var _attack_state := AttackState.NONE
var _attack_timer := 0.0
var _attack_buffer := 0.0
var _swing_exhausted := false
var _hit_this_swing: Array[Node] = []

# --- Sprite state (Step 9) ---
var _sprite: AnimatedSprite2D
var _attack_variant := 0      # alternates Attack_1 / Attack_2
var _hurt_left := 0.0

# --- Audio state (Step 9) ---
const DEFAULT_SOUNDS_PATH := "res://resources/player_sounds.tres"
const SFX_FALLBACK := {"swing_exhausted": "swing", "step_run": "step", "step_crouch": "step"}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _last_pick := {}
const SURFACES := ["metal", "concrete", "carpet"]
var _surface := ""
var _step_timer := 0.0
var _was_grounded := true
var _step_players: Array[AudioStreamPlayer] = []   # two players so walking loops can crossfade
var _step_tweens: Array = [null, null]
var _step_active := 0
var _step_loop_kind := ""              # "" = no walking loop active
var _step_loop_slot := ""              # which slot the active loop came from
var _step_base_pitch := 1.0
var _land_hold := 0.0                  # no footsteps for a moment after landing

# --- Flashlight state (Step 9) ---
var flashlight_on := false
var battery := 0.0
var _light: PointLight2D
var _glow: PointLight2D
var _flicker_t := 0.0
var _flicker_value := 1.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _hitbox: Area2D = $AttackHitbox
@onready var _flash: CanvasItem = get_node_or_null("AttackHitbox/Flash")
@onready var _hit_sound: AudioStreamPlayer = get_node_or_null("HitSound") as AudioStreamPlayer


func _ready() -> void:
	add_to_group("player")
	if balance == null:
		balance = Balance.new()
	_register_inputs()
	_setup_audio()

	_gravity = 2.0 * jump_height_px / pow(jump_time_to_apex, 2.0)
	_jump_velocity = -2.0 * jump_height_px / jump_time_to_apex

	hp = balance.player_max_hp
	stamina = balance.player_max_stamina
	infection_pct = 0.0

	_shape.shape = _shape.shape.duplicate()
	_setup_sprite()
	_apply_height(STAND_HEIGHT)

	_hitbox.monitoring = false
	if _flash:
		_flash.visible = false
	if _sprite != null and not show_attack_flash:
		_flash = null

	buffs = BuffManager.new()
	buffs.name = "Buffs"
	buffs.player = self
	add_child(buffs)
	_setup_chem_light()
	inventory = Inventory.new()
	inventory.name = "Inventory"
	add_child(inventory)
	var inventory_ui := InventoryUI.new()
	inventory_ui.player = self
	add_child(inventory_ui)
	add_child(Interactor.new())
	var crosshair := Crosshair.new()
	crosshair.player = self
	add_child(crosshair)
	_setup_flashlight()
	RunState.apply_to(self)


# ---------------------------------------------------------------- Stats API
func take_damage(amount: float) -> void:
	if is_dead:
		return
	amount *= 1.0 - clampf(inventory.equip_sum("damage_reduction"), 0.0, 0.8)   # armor, head gear
	amount *= buffs.mult("damage_taken_mult")   # Painkillers
	hp = clampf(hp - amount, 0.0, balance.player_max_hp)
	hp_changed.emit(hp, balance.player_max_hp)
	damaged.emit(amount)
	Fx.blood(self, global_position + Vector2(0.0, -6.0), 0.0, 10)
	var flash_target: CanvasItem = _sprite if _sprite != null else _visual
	if flash_target:
		flash_target.modulate = Color(1.0, 0.3, 0.3)
		create_tween().tween_property(flash_target, "modulate", Color.WHITE, 0.25)
	_hurt_left = 0.3
	if hp <= 0.0:
		_die()
	else:
		_sfx("hurt")


func heal(amount: float) -> void:
	if is_dead:
		return
	hp = clampf(hp + amount, 0.0, balance.player_max_hp)
	hp_changed.emit(hp, balance.player_max_hp)
	_sfx("heal")


func add_infection(amount: float) -> void:
	if is_dead:
		return
	amount *= buffs.mult("infection_gain_mult")   # Antiviral Booster
	infection_pct = clampf(infection_pct + amount, 0.0, 100.0)
	infection_changed.emit(infection_pct)
	if infection_pct >= 100.0:
		_die()


func cure_infection(amount: float = 100.0) -> void:
	infection_pct = clampf(infection_pct - amount, 0.0, 100.0)
	infection_changed.emit(infection_pct)


func spend_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	_set_stamina(stamina - cost)
	_recharge_timer = balance.stamina_recharge_delay
	return true


func drain_all_stamina() -> void:
	_set_stamina(0.0)
	_recharge_timer = balance.stamina_recharge_delay


func _set_stamina(value: float) -> void:
	var v := clampf(value, 0.0, balance.player_max_stamina)
	if is_equal_approx(v, stamina):
		return
	stamina = v
	stamina_changed.emit(stamina, balance.player_max_stamina)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	_end_attack()
	_play_sprite("death", true)
	_stop_step_loop(true)
	_sfx("death")
	died.emit()
	RunState.battery = battery
	RunState.died = true
	set_physics_process(false)
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- Input helpers
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		aim_source = "mouse"
	if not OS.is_debug_build():
		return
	if event.is_action_pressed("debug_damage"):
		take_damage(20.0)
	elif event.is_action_pressed("debug_heal"):
		heal(30.0)
	elif event.is_action_pressed("debug_infect"):
		add_infection(balance.infection_per_bite)
	elif event.is_action_pressed("debug_scrap"):
		inventory.add_item("scrap", 10)
	elif event.is_action_pressed("debug_guns"):
		for gun in ["pistol", "shotgun", "rifle", "fire_axe"]:
			if inventory.count_of(gun) == 0 and inventory.equipped_id("weapon") != gun:
				inventory.add_item(gun, 1)   # test weapons: press P


func _notification(what: int) -> void:
	# GDD edge case: pausing during a swing clears the input buffer (no accidental double swing)
	if what == NOTIFICATION_PAUSED:
		_attack_buffer = 0.0


# ---------------------------------------------------------------- Main loop
func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()

	if on_floor:
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta

	if Input.is_action_just_pressed("jump") and not input_locked:
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta

	_update_crouch(on_floor)
	var dir := Input.get_axis("move_left", "move_right")
	if movement_locked or input_locked:
		dir = 0.0

	# Facing is locked while swinging so the hit lands where you started it.
	# It follows the cursor / right stick once those are used, otherwise the movement direction.
	if _attack_state == AttackState.NONE:
		_update_aim()
		if _aim_enabled() and absf(aim_dir.x) > 0.12:
			facing = 1 if aim_dir.x > 0.0 else -1
		elif dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		_hitbox.scale.x = facing
		_hitbox.rotation = _melee_swing_angle()

	_update_attack(delta)
	_update_sprint(dir, delta)

	var speed_m := balance.walk_speed_m
	if is_crouching:
		speed_m = balance.crouch_speed_m
	elif is_sprinting:
		speed_m = balance.player_run_speed * buffs.mult("sprint_speed_mult")   # Focus Pill
	var target_speed := speed_m * PX_PER_METER
	if _attack_state != AttackState.NONE:
		target_speed *= balance.attack_move_multiplier

	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	if not on_floor:
		var g := _gravity
		if velocity.y > 0.0:
			g *= fall_gravity_multiplier
		velocity.y += g * delta

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_crouching:
		velocity.y = _jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_sfx("jump")

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

	var fall_speed := velocity.y
	move_and_slide()
	_update_surface()
	if is_on_floor() and not _was_grounded and fall_speed > 80.0:
		_sfx(_land_kind())
		if sounds != null:
			_land_hold = sounds.land_step_delay
	_was_grounded = is_on_floor()
	_update_footsteps(delta)
	_update_flashlight(delta)
	_update_chem_light(delta)
	_update_noise(delta)
	_update_animation(delta)
	_update_rig(delta)
	_handle_weapon_switch()


# ---------------------------------------------------------------- Attack
func _update_attack(delta: float) -> void:
	# Remember a press so a swing queued slightly early still happens
	if Input.is_action_just_pressed("attack") and not input_locked:
		_attack_buffer = balance.attack_buffer_time
	else:
		_attack_buffer -= delta

	match _attack_state:
		AttackState.NONE:
			if _attack_buffer > 0.0:
				_start_attack()

		AttackState.WINDUP:
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack_state = AttackState.ACTIVE
				_attack_timer = _phase_time(balance.wrench_active)
				_hit_this_swing.clear()
				_hitbox.monitoring = true
				velocity.x = facing * balance.attack_lunge_speed
				_emit_burst(balance.wrench_swing_noise_radius_m * _weapon_noise_mult())
				_sfx("swing_exhausted" if _swing_exhausted else "swing")
				if _flash:
					_flash.modulate.a = 1.0
					_flash.visible = true

		AttackState.ACTIVE:
			_process_hits()
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_hitbox.monitoring = false
				if _flash:
					_flash.visible = false
				_attack_state = AttackState.RECOVERY
				_attack_timer = _phase_time(balance.wrench_recovery) * buffs.mult("swing_recovery_mult")

		AttackState.RECOVERY:
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack_state = AttackState.NONE


func _start_attack() -> void:
	_attack_buffer = 0.0
	# Not enough stamina -> weak "exhausted swing": drains the rest, slower, weaker
	var swing_cost := _weapon_stamina_cost()
	_swing_exhausted = stamina < swing_cost
	if _swing_exhausted:
		drain_all_stamina()
	else:
		spend_stamina(swing_cost)
	_attack_state = AttackState.WINDUP
	_attack_timer = _phase_time(balance.wrench_windup)
	_start_attack_animation()
	if _flash:
		_flash.modulate.a = balance.windup_flash_alpha
		_flash.visible = true


## Exhausted swings run at 50% speed, so every phase lasts longer.
func _phase_time(base: float) -> float:
	return base / balance.exhausted_speed_scale if _swing_exhausted else base


## Switch between the weapons Finn owns: keys 1-4, mouse wheel, or D-pad left.
func _handle_weapon_switch() -> void:
	if is_dead or input_locked or _attack_state != AttackState.NONE:
		return
	var owned: Array[String] = inventory.owned_weapons()
	if owned.is_empty():
		return
	var cur: int = owned.find(inventory.equipped_id("weapon"))
	var target: int = -1
	for i in 4:
		if i < owned.size() and Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			target = i
	if Input.is_action_just_pressed("weapon_next"):
		target = (cur + 1) % owned.size() if cur >= 0 else 0
	elif Input.is_action_just_pressed("weapon_prev"):
		target = (cur - 1 + owned.size()) % owned.size() if cur >= 0 else owned.size() - 1
	if target >= 0 and target != cur:
		inventory.equip_weapon(owned[target])


## True once the mouse or the right stick has been used (and facing follows it).
func _aim_enabled() -> bool:
	return aim_faces_cursor and aim_source != ""


## Reads the mouse position or the right stick into aim_dir (a unit vector from Finn's shoulder).
func _update_aim() -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.35)
	if stick.length() > 0.35:
		aim_source = "pad"
		aim_dir = stick.normalized()
		return
	if aim_source == "mouse":
		var shoulder := global_position + Vector2(0.0, flashlight_origin.y)
		var to := get_global_mouse_position() - shoulder
		if to.length() > 4.0:
			aim_dir = to.normalized()


## Wrench swing angle relative to the facing direction (the Area2D is mirrored by scale.x).
func _melee_swing_angle() -> float:
	if not _aim_enabled():
		return 0.0
	var a := Vector2(absf(aim_dir.x), aim_dir.y).angle()
	var lim := deg_to_rad(melee_aim_limit_deg)
	return clampf(a, -lim, lim) * float(facing)


## Stats of the equipped weapon. An item without its own value (the wrench) uses the Balance
## values plus the trader upgrades; an empty weapon slot means bare fists.
func _weapon_stats() -> Dictionary:
	return ItemDB.stats_of(inventory.equipped_id("weapon"))


func _weapon_damage() -> float:
	if inventory.equipped_id("weapon") == "":
		return balance.fist_damage
	var st := _weapon_stats()
	if st.has("damage"):
		return float(st["damage"])
	return balance.wrench_base_damage + wrench_damage_bonus


func _weapon_stagger() -> float:
	if inventory.equipped_id("weapon") == "":
		return balance.fist_stagger
	var st := _weapon_stats()
	if st.has("stagger"):
		return float(st["stagger"])
	return balance.stagger_duration_seconds + wrench_stagger_bonus


func _weapon_stamina_cost() -> float:
	if inventory.equipped_id("weapon") == "":
		return balance.fist_stamina_cost * buffs.mult("swing_stamina_mult")
	return float(_weapon_stats().get("stamina_cost", balance.stamina_cost_swing)) * buffs.mult("swing_stamina_mult")


func _weapon_noise_mult() -> float:
	if inventory.equipped_id("weapon") == "":
		return balance.fist_noise_mult
	return float(_weapon_stats().get("noise_mult", 1.0))


func _process_hits() -> void:
	var damage := balance.exhausted_swing_damage if _swing_exhausted \
			else _weapon_damage()
	var stagger := balance.exhausted_stagger_duration if _swing_exhausted \
			else _weapon_stagger() * buffs.mult("stagger_mult")   # Grip Tape
	for body in _hitbox.get_overlapping_bodies():
		if body == self or body in _hit_this_swing:
			continue
		if body.has_method("take_hit"):
			_hit_this_swing.append(body)
			body.take_hit(damage, stagger, global_position)
			Fx.sparks(self, body.global_position + Vector2(0.0, -6.0), signf(body.global_position.x - global_position.x))
			hit_landed.emit(body)
			# The hit_sounds slot wins; the old HitSound node stays as a fallback.
			if not _sfx("hit") and _hit_sound:
				_hit_sound.pitch_scale = randf_range(0.9, 1.1)
				_hit_sound.play()
			_hit_stop(balance.hit_stop_seconds)
	# Enemies right next to Finn (or inside him) count too, even if they are just outside the hitbox.
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e in _hit_this_swing or not e.has_method("take_hit"):
			continue
		var dx: float = (e as Node2D).global_position.x - global_position.x
		var dy: float = (e as Node2D).global_position.y - global_position.y
		if absf(dx) <= 14.0 and absf(dy) <= 20.0 and dx * float(facing) >= -3.0:
			_hit_this_swing.append(e)
			e.take_hit(damage, stagger, global_position)
			Fx.sparks(self, (e as Node2D).global_position + Vector2(0.0, -6.0), float(facing))
			hit_landed.emit(e)
			if not _sfx("hit") and _hit_sound:
				_hit_sound.pitch_scale = randf_range(0.9, 1.1)
				_hit_sound.play()
			_hit_stop(balance.hit_stop_seconds)


var _hit_stopping := false

# --- Noise (Step 5) ---
## Old debug ring around Finn. The NoiseBar node replaces it.
@export var noise_ring_visible := false
var _noise_radius_px := 0.0
var _burst_ring_px := 0.0
var _burst_ring_left := 0.0
var _noise_pct := 0.0          # noise level 0-100: builds up, lingers, fades (the NoiseBar shows it)
var _noise_linger_left := 0.0

func _hit_stop(seconds: float) -> void:
	if _hit_stopping or seconds <= 0.0:
		return
	_hit_stopping = true
	Engine.time_scale = 0.05
	# 4th arg = ignore_time_scale, so the timer itself is not slowed
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stopping = false


## Continuous footstep noise. Enemies in group "hearers" decide for themselves if they hear it.
func _update_noise(delta: float) -> void:
	var full_m: float = maxf(balance.door_break_noise_radius_m, 1.0)
	var moving: bool = is_on_floor() and absf(velocity.x) > 10.0
	# Steady loudness of the current movement (crouch / walk / sprint radius as % of the bar).
	var steady_m := 0.0
	if moving:
		if is_crouching:
			steady_m = balance.crouch_noise_radius_m
		elif is_sprinting:
			steady_m = balance.sprint_noise_radius_m
		else:
			steady_m = balance.walk_noise_radius_m
	steady_m *= _surface_noise_mult() * inventory.equip_mult("footstep_noise_mult")
	var steady_pct: float = steady_m / full_m * 100.0
	# Climb toward the steady level; above it (after a burst or after slowing down) the level
	# lingers for a moment, then fades. Holding still quiets down faster.
	if _noise_pct < steady_pct:
		_noise_pct = minf(_noise_pct + balance.noise_rise_per_sec * delta, steady_pct)
	if _noise_pct <= steady_pct + 0.01:
		_noise_linger_left = balance.noise_linger_seconds
	else:
		_noise_linger_left -= delta
		if _noise_linger_left <= 0.0:
			var rate: float = balance.noise_decay_per_sec
			if not moving or is_crouching:
				rate *= balance.noise_still_decay_mult
			_noise_pct = maxf(_noise_pct - rate * delta, steady_pct)
	# The current level is what zombies can hear.
	_noise_radius_px = get_noise_radius_m() * PX_PER_METER
	if _noise_pct >= balance.noise_min_audible_pct:
		get_tree().call_group("hearers", "hear_noise", self, _noise_radius_px,
				balance.detection_fill_rate * delta)
	_burst_ring_left = maxf(_burst_ring_left - delta, 0.0)
	if noise_ring_visible:
		queue_redraw()


## One-shot loud noise (wrench swing now; door break / glass later).
func _emit_burst(radius_m: float) -> void:
	emit_noise(radius_m, balance.burst_detection_gain)


## Public: any system (looting, doors, items) can make a one-off noise pulse.
func emit_noise(radius_m: float, gain: float) -> void:
	_burst_ring_px = radius_m * PX_PER_METER
	_burst_ring_left = 0.2
	# A loud one-shot also raises the lingering noise level (the next footsteps stay loud for a while).
	var full_m: float = maxf(balance.door_break_noise_radius_m, 1.0)
	_noise_pct = minf(_noise_pct + radius_m / full_m * 100.0 * balance.noise_burst_factor, 100.0)
	_noise_linger_left = balance.noise_linger_seconds
	get_tree().call_group("hearers", "hear_noise", self, _burst_ring_px, gain)


## Noise level 0-100 (100 = door_break_noise_radius_m). The NoiseBar reads this.
func get_noise_pct() -> float:
	return _noise_pct


## How far zombies can hear Finn right now, in metres.
func get_noise_radius_m() -> float:
	return _noise_pct / 100.0 * maxf(balance.door_break_noise_radius_m, 1.0)


## Permanent wrench upgrade bought from the trader (resets when the scene reloads for now).
func apply_wrench_upgrade(damage: float, stagger: float) -> void:
	wrench_damage_bonus += damage
	wrench_stagger_bonus += stagger
	print("Wrench upgraded: damage %s, stagger %ss" % [
			balance.wrench_base_damage + wrench_damage_bonus,
			balance.stagger_duration_seconds + wrench_stagger_bonus])


func is_attacking() -> bool:
	return _attack_state != AttackState.NONE


func _draw() -> void:
	if not noise_ring_visible:
		return
	if _noise_radius_px > 0.0:
		draw_arc(Vector2.ZERO, _noise_radius_px, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 1.0)
	if _burst_ring_left > 0.0:
		draw_arc(Vector2.ZERO, _burst_ring_px, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 1.0)


func _end_attack() -> void:
	_attack_state = AttackState.NONE
	_hitbox.monitoring = false
	if _flash:
		_flash.visible = false


# ---------------------------------------------------------------- Crouch / sprint
func _update_crouch(on_floor: bool) -> void:
	var wants_crouch := Input.is_action_pressed("crouch")
	if wants_crouch and on_floor and not is_crouching:
		is_crouching = true
		_apply_height(CROUCH_HEIGHT)
	elif is_crouching and not wants_crouch and _can_stand():
		is_crouching = false
		_apply_height(STAND_HEIGHT)


func _can_stand() -> bool:
	var diff := STAND_HEIGHT - CROUCH_HEIGHT
	return not test_move(global_transform, Vector2(0.0, -diff))


func _update_sprint(dir: float, delta: float) -> void:
	var wants_sprint := Input.is_action_pressed("sprint") and dir != 0.0 \
			and not is_crouching and _attack_state == AttackState.NONE

	if _sprint_locked and stamina >= balance.sprint_unlock_threshold:
		_sprint_locked = false

	is_sprinting = wants_sprint and not _sprint_locked and stamina > 0.0

	if is_sprinting:
		_set_stamina(stamina - balance.sprint_stamina_cost * delta)
		_recharge_timer = balance.stamina_recharge_delay
		if stamina <= 0.0:
			_sprint_locked = true
			is_sprinting = false
			_sfx("exhausted")
	else:
		_recharge_timer -= delta
		if _recharge_timer <= 0.0:
			_set_stamina(stamina + balance.stamina_recharge_rate * buffs.mult("stamina_regen_mult") * delta)


func _apply_height(h: float) -> void:
	(_shape.shape as RectangleShape2D).size.y = h
	_shape.position.y = (STAND_HEIGHT - h) / 2.0
	if _visual:
		_visual.size.y = h
		_visual.position.y = STAND_HEIGHT / 2.0 - h
	_layout_sprite()


# ---------------------------------------------------------------- Flashlight (Step 9)
func _setup_flashlight() -> void:
	battery = balance.flashlight_battery_max
	_setup_glow()
	if not flashlight_available:
		return
	_light = PointLight2D.new()
	_light.name = "Flashlight"
	_light.texture = FlashlightTexture.beam(balance.flashlight_half_angle_deg)
	# The beam texture has a radius of RADIUS px: scale it to the beam length from Balance.
	_light.texture_scale = balance.flashlight_range_m * 16.0 / FlashlightTexture.RADIUS
	_light.color = flashlight_color
	_light.energy = 0.0
	_light.enabled = false
	_light.shadow_enabled = flashlight_shadows
	_light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_light.position = flashlight_origin
	add_child(_light)


func _setup_glow() -> void:
	if not glow_enabled:
		return
	_glow = PointLight2D.new()
	_glow.name = "PlayerGlow"
	_glow.texture = FlashlightTexture.radial()
	# radial() texture is 128 px wide, so its radius is 64 px at scale 1.
	_glow.texture_scale = glow_radius_m * 16.0 / 64.0
	_glow.color = glow_color
	_glow.energy = glow_energy
	_glow.position = glow_offset
	_glow.shadow_enabled = glow_shadows
	_glow.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	add_child(_glow)


func _update_flashlight(delta: float) -> void:
	if _light == null:
		return
	if not input_locked and not is_dead:
		if Input.is_action_just_pressed("flashlight"):
			_set_flashlight(not flashlight_on)
		if Input.is_action_just_pressed("swap_battery"):
			swap_battery()

	if flashlight_on:
		battery = maxf(battery - balance.flashlight_drain_per_sec * inventory.equip_mult("flashlight_drain_mult") * buffs.mult("flashlight_drain_mult") * delta, 0.0)
		battery_changed.emit(battery, balance.flashlight_battery_max)
		if battery <= 0.0:
			# Dead battery: swap in a spare if there is one, otherwise the light goes out.
			if not (flashlight_auto_swap and swap_battery()):
				_set_flashlight(false)

	# Power Cell Overclock: a longer beam while it lasts.
	_light.texture_scale = balance.flashlight_range_m * buffs.mult("flashlight_range_mult") * 16.0 / FlashlightTexture.RADIUS
	# The beam follows the facing direction with a quick turn.
	var target_angle := 0.0 if facing >= 0 else PI
	if _aim_enabled():
		target_angle = aim_dir.angle()   # the beam points at the cursor
	_light.rotation = lerp_angle(_light.rotation, target_angle, minf(18.0 * delta, 1.0))
	_light.position = Vector2(flashlight_origin.x * facing, flashlight_origin.y)
	if _rig_shown and _hand_back != null:
		_light.global_position = _hand_back.global_position   # the beam leaves the hand

	# Brightness: smooth on/off, and a stuttering flicker when the battery is low.
	var target_energy := 0.0
	if flashlight_on:
		target_energy = flashlight_energy
		var pct := battery / balance.flashlight_battery_max * 100.0
		if pct < balance.flashlight_low_battery_pct:
			_flicker_t -= delta
			if _flicker_t <= 0.0:
				_flicker_t = randf_range(0.04, 0.3)
				_flicker_value = randf_range(0.2, 1.0) if randf() < 0.6 else 1.0
			target_energy *= _flicker_value
	_light.energy = move_toward(_light.energy, target_energy, 10.0 * delta)
	_light.enabled = _light.energy > 0.01


func _set_flashlight(on: bool) -> void:
	if on and battery <= 0.0:
		if not (flashlight_auto_swap and swap_battery()):
			return   # no power and no spare battery
	if flashlight_on == on:
		return
	flashlight_on = on
	_sfx("flashlight_on" if on else "flashlight_off")
	flashlight_toggled.emit(on)


## Uses one battery item from the bag. Returns true when a battery was used.
func swap_battery() -> bool:
	if inventory == null or battery >= balance.flashlight_battery_max - 0.5:
		return false
	if inventory.count_of("battery") <= 0:
		return false
	inventory.remove_item("battery", 1)
	battery = minf(battery + balance.flashlight_battery_restore, balance.flashlight_battery_max)
	battery_changed.emit(battery, balance.flashlight_battery_max)
	_sfx("battery")
	return true


## Zombies call this: is the world point inside the lit beam? (GDD: the infected react to direct light.)
func is_glowing() -> bool:
	return buffs != null and buffs.has("chem_light")


## Zombies and other scripts read buff multipliers through this.
func buff_mult(stat: String) -> float:
	return buffs.mult(stat) if buffs != null else 1.0


func _setup_chem_light() -> void:
	_chem_light = PointLight2D.new()
	_chem_light.name = "ChemLight"
	_chem_light.texture = FlashlightTexture.radial()
	_chem_light.texture_scale = 6.0 * 16.0 / 64.0   # 6 m radius
	_chem_light.color = Color(0.5, 1.0, 0.6)
	_chem_light.energy = 0.0
	_chem_light.shadow_enabled = true
	_chem_light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_chem_light.position = Vector2(0.0, -2.0)
	add_child(_chem_light)


func _update_chem_light(delta: float) -> void:
	if _chem_light == null:
		return
	var target := 1.0 if buffs.has("chem_light") else 0.0
	_chem_light.energy = move_toward(_chem_light.energy, target, 3.0 * delta)
	_chem_light.enabled = _chem_light.energy > 0.01


func flashlight_hits(point: Vector2) -> bool:
	if not flashlight_on or _light == null or _light.energy < 0.3:
		return false
	var to := point - _light.global_position
	if to.length() > balance.flashlight_range_m * buffs.mult("flashlight_range_mult") * 16.0:
		return false
	var dir := Vector2.RIGHT.rotated(_light.global_rotation)
	return absf(rad_to_deg(dir.angle_to(to))) <= balance.flashlight_half_angle_deg


# ---------------------------------------------------------------- Audio (plug and play)
## Sounds live in a PlayerSounds resource (see player_sounds.gd). Empty slot = silent.
func _setup_audio() -> void:
	AudioBuses.ensure()
	if sounds == null and ResourceLoader.exists(DEFAULT_SOUNDS_PATH):
		sounds = load(DEFAULT_SOUNDS_PATH) as PlayerSounds
	var bus := audio_bus if AudioServer.get_bus_index(audio_bus) != -1 else "Master"
	for i in 4:   # a small pool so sounds overlap instead of cutting each other off
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.bus = bus
		add_child(p)
		_sfx_pool.append(p)
	for i in 2:
		var sp := AudioStreamPlayer.new()
		sp.name = "StepLoop%d" % i
		sp.bus = bus
		sp.finished.connect(_on_step_loop_finished.bind(i))
		add_child(sp)
		_step_players.append(sp)


## Plays a random file from the slot "<kind>_sounds". Returns false when nothing was played.
func _sfx(kind: String) -> bool:
	var stream := _pick_stream(kind)
	if stream == null:
		return false
	_play_stream(stream)
	return true


## Random file from the slot "<kind>_sounds" (or its fallback slot), never the same twice in a row.
func _pick_stream(kind: String) -> AudioStream:
	if sounds == null:
		return null
	var list: Array = sounds.get(kind + "_sounds")
	if list.is_empty() and SFX_FALLBACK.has(kind):
		list = sounds.get(str(SFX_FALLBACK[kind]) + "_sounds")
	if list.is_empty():
		return null
	var idx := randi() % list.size()
	if list.size() > 1 and idx == int(_last_pick.get(kind, -1)):
		idx = (idx + 1) % list.size()
	_last_pick[kind] = idx
	return list[idx] as AudioStream


func _play_stream(stream: AudioStream) -> void:
	if _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = sounds.volume_db
	p.pitch_scale = randf_range(sounds.pitch_min, sounds.pitch_max)
	p.play()


## Public: other systems (Interactor, trader) can call player.play_sfx("loot") / ("pickup").
func play_sfx(kind: String) -> bool:
	return _sfx(kind)


func _update_footsteps(delta: float) -> void:
	_land_hold = maxf(_land_hold - delta, 0.0)
	var moving := is_on_floor() and absf(velocity.x) > 20.0 \
			and _attack_state == AttackState.NONE and _land_hold <= 0.0
	if not moving or sounds == null:
		_step_timer = 0.0   # the first step plays right away when you start moving
		_stop_step_loop()
		return
	var kind := "step"
	var interval := sounds.step_interval_walk
	var pitch_mult := 1.0
	if is_crouching:
		kind = "step_crouch"
		interval = sounds.step_interval_crouch
		pitch_mult = sounds.step_crouch_pitch
	elif is_sprinting:
		kind = "step_run"
		interval = sounds.step_interval_run
		pitch_mult = sounds.step_run_pitch
	var slot := _resolve_step_slot(kind)
	# Only a slot borrowed from walking gets the speed change; own files already sound right.
	var mult := pitch_mult if _slot_suffix(slot) != _slot_suffix(kind) else 1.0

	# A walking loop keeps playing while you move.
	if _step_loop_kind != "" and slot == _step_loop_slot and _step_players[_step_active].playing:
		# Same file for walk / run / crouch: only the speed changes, smoothly (no restart).
		_step_loop_kind = kind
		var sp := _step_players[_step_active]
		sp.pitch_scale = move_toward(sp.pitch_scale, _step_base_pitch * mult, 3.0 * delta)
		return

	_step_timer = minf(_step_timer, interval)
	_step_timer -= delta
	if _step_timer > 0.0:
		return
	var stream := _pick_stream(slot)
	if stream == null:
		_stop_step_loop()
		return
	if stream.get_length() >= sounds.step_loop_min_length:
		_start_step_loop(kind, slot, stream, mult)
		return
	if _step_loop_kind != "":
		_stop_step_loop()   # a short one-shot step follows a loop: fade the loop out
	_step_timer = interval
	_play_stream(stream)


## "step_metal_run" -> "_run", "step_crouch" -> "_crouch", "step_metal" -> "".
func _slot_suffix(slot: String) -> String:
	if slot.ends_with("_run"):
		return "_run"
	if slot.ends_with("_crouch"):
		return "_crouch"
	return ""


func _has_slot(slot: String) -> bool:
	if sounds == null:
		return false
	var v: Variant = sounds.get(slot + "_sounds")
	return v is Array and not (v as Array).is_empty()


## Footstep slot for the surface under Finn: surface run/crouch -> surface walk -> generic.
func _resolve_step_slot(kind: String) -> String:
	var suffix := _slot_suffix(kind)
	var surf := _current_surface()
	var own := "step_%s%s" % [surf, suffix]
	if _has_slot(own):
		return own
	if suffix != "":
		var walk := "step_%s" % surf
		if _has_slot(walk):
			return walk
	return _resolve_slot(kind)


func _land_kind() -> String:
	var own := "land_%s" % _current_surface()
	return own if _has_slot(own) else "land"


func _current_surface() -> String:
	if _surface != "":
		return _surface
	return default_surface if SURFACES.has(default_surface) else "concrete"


## Reads the "surface" custom data of the floor tile Finn stands on (TileSet custom data layer
## named "surface", type String). A floor that is not a tile can carry a "surface" meta value.
func _update_surface() -> void:
	if not is_on_floor():
		return   # keep the last surface while in the air
	var found := ""
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > -0.5:
			continue   # a wall, not the floor
		found = _surface_of(c.get_collider(), c.get_collider_rid())
		break
	_surface = found


func _surface_of(col: Object, rid: RID) -> String:
	var tag := ""
	if col is TileMapLayer:
		var layer := col as TileMapLayer
		if layer.tile_set != null and layer.tile_set.get_custom_data_layer_by_name("surface") != -1:
			var data: TileData = layer.get_cell_tile_data(layer.get_coords_for_body_rid(rid))
			if data != null:
				var v: Variant = data.get_custom_data("surface")
				tag = str(v)
	elif col is Node and (col as Node).has_meta("surface"):
		tag = str((col as Node).get_meta("surface"))
	tag = tag.strip_edges().to_lower()
	return tag if SURFACES.has(tag) else ""


## Loudness of footsteps on the current floor (metal louder, carpet quieter).
func _surface_noise_mult() -> float:
	match _current_surface():
		"metal":
			return balance.surface_noise_mult_metal
		"carpet":
			return balance.surface_noise_mult_carpet
	return balance.surface_noise_mult_concrete


## Slot that actually supplies the sound for this kind (run / crouch fall back to walk).
func _resolve_slot(kind: String) -> String:
	var own: Array = sounds.get(kind + "_sounds")
	if own.is_empty() and SFX_FALLBACK.has(kind):
		return str(SFX_FALLBACK[kind])
	return kind


## Starts a walking loop. If another loop is playing, it fades out while the new one fades in.
func _start_step_loop(kind: String, slot: String, stream: AudioStream, mult: float) -> void:
	var crossfade := _step_loop_kind != "" and _step_players[_step_active].playing
	var fade_time := sounds.step_crossfade if crossfade else sounds.step_fade_in
	if _step_players[_step_active].playing:
		_fade_step(_step_active, -60.0, sounds.step_crossfade, true)
	_step_active = 1 - _step_active
	var p := _step_players[_step_active]
	_kill_step_tween(_step_active)
	_step_loop_kind = kind
	_step_loop_slot = slot
	_step_base_pitch = randf_range(sounds.pitch_min, sounds.pitch_max)
	p.stream = stream
	p.pitch_scale = _step_base_pitch * mult
	p.volume_db = -60.0
	p.play(randf() * stream.get_length() * 0.7)   # a random start, so it is not always the same footfall
	_fade_step(_step_active, sounds.volume_db, fade_time, false)


## Fades the walking loop out. instant = stop everything at once (used when dying).
func _stop_step_loop(instant := false) -> void:
	if _step_players.is_empty():
		return
	if instant:
		for i in 2:
			_kill_step_tween(i)
			_step_players[i].stop()
		_step_loop_kind = ""
		return
	if _step_loop_kind == "":
		return   # nothing active (a fade-out already running stops itself)
	_step_loop_kind = ""
	_fade_step(_step_active, -60.0, sounds.step_fade_out if sounds != null else 0.0, true)


func _fade_step(i: int, to_db: float, seconds: float, stop_after: bool) -> void:
	_kill_step_tween(i)
	var p := _step_players[i]
	if seconds <= 0.0:
		p.volume_db = to_db
		if stop_after:
			p.stop()
		return
	var tw := create_tween()
	_step_tweens[i] = tw
	tw.tween_property(p, "volume_db", to_db, seconds)
	if stop_after:
		tw.tween_callback(p.stop)


func _kill_step_tween(i: int) -> void:
	var tw: Tween = _step_tweens[i]
	if tw != null and tw.is_valid():
		tw.kill()
	_step_tweens[i] = null


## A long file ended while the player is still walking: start it again.
func _on_step_loop_finished(i: int) -> void:
	if _step_loop_kind != "" and i == _step_active:
		_step_players[i].play()


# ---------------------------------------------------------------- Sprites (Step 9)
func _setup_sprite() -> void:
	var frames := SpriteSheetLoader.build(sprite_folder,
			["idle", "walk", "run", "jump", "attack", "hurt", "death"],
			sprite_frame_size, sprite_fps, ["attack_2"])
	if frames.get_animation_names().size() == 0:
		push_warning("Player sprites not found in %s, keeping the ColorRect placeholder." % sprite_folder)
		return
	_apply_body_override(frames)
	_arm_back = _make_arm(arm_back_path, "ArmBack")
	if _arm_back != null:
		add_child(_arm_back)   # added first, so it is drawn behind the body
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = frames
	add_child(_sprite)
	_arm_front = _make_arm(arm_front_path, "ArmFront")
	if _arm_front != null:
		add_child(_arm_front)   # drawn over the body
	if _arm_back != null:
		_hand_back = _arm_back.get_node("Hand")
		_held_back = _hand_back.get_node("Held")
	if _arm_front != null:
		_hand_front = _arm_front.get_node("Hand")
		_held_front = _hand_front.get_node("Held")
	if _visual:
		_visual.visible = false
	_layout_sprite()
	_play_sprite("idle")


## Scale and place the sprite so its feet stay on the collider's bottom edge.
## No crouch sheet: crouching squashes the sprite vertically.
## Replaces idle / walk / run / jump with the strips from body_override_folder (if it has them).
func _apply_body_override(frames: SpriteFrames) -> void:
	if body_override_folder == "":
		return
	var dir := DirAccess.open(body_override_folder)
	if dir == null:
		push_warning("Body Override Folder not found: %s" % body_override_folder)
		return
	var files: Array[String] = []
	for f in dir.get_files():
		var base := f.trim_suffix(".import")
		if base.to_lower().ends_with(".png") and not files.has(base):
			files.append(base)
	for anim in ["idle", "walk", "run", "jump"]:
		var found := ""
		for f in files:
			if f.to_lower().begins_with(anim):
				found = f
				break
		if found == "":
			continue
		var tex := load(body_override_folder.path_join(found)) as Texture2D
		if tex == null:
			continue
		if frames.has_animation(anim):
			frames.remove_animation(anim)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, sprite_fps)
		frames.set_animation_loop(anim, anim != "jump")
		for i in int(tex.get_width() / float(sprite_frame_size)):
			var piece := AtlasTexture.new()
			piece.atlas = tex
			piece.region = Rect2(i * sprite_frame_size, 0, sprite_frame_size, tex.get_height())
			frames.add_frame(anim, piece)


func _make_arm(path: String, node_name: String) -> Sprite2D:
	if not use_arm_rig or path == "":
		return null
	# The Inspector may store the file as uid://... ; if that file was deleted, skip it quietly.
	if path.begins_with("uid://"):
		var id := ResourceUID.text_to_id(path)
		if not ResourceUID.has_id(id):
			push_warning("%s: arm image not found (%s). Pick the arm image again under Arm rig." % [node_name, path])
			return null
		path = ResourceUID.get_id_path(id)
	if not ResourceLoader.exists(path):
		push_warning("%s: arm image not found at %s" % [node_name, path])
		return null
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var arm := Sprite2D.new()
	arm.name = node_name
	arm.texture = tex
	arm.centered = false
	arm.offset = -arm_pivot_px   # the node origin is the shoulder joint
	arm.visible = false
	var hand := Node2D.new()
	hand.name = "Hand"
	hand.show_behind_parent = held_behind_hand
	hand.position = arm_hand_px - arm_pivot_px
	arm.add_child(hand)
	var held := Sprite2D.new()
	held.name = "Held"
	held.centered = false
	held.rotation = PI / 2.0   # item art points right, the hanging arm points down
	hand.add_child(held)
	return arm


## Arms are drawn only while a body animation WITHOUT arms is playing (rig_body_anims).
func _rig_visible() -> bool:
	if _arm_front == null or _sprite == null or is_dead or _hurt_left > 0.0:
		return false
	if _attack_state != AttackState.NONE:
		return false
	return rig_body_anims.has(str(_sprite.animation))


func _update_rig(delta: float) -> void:
	if _arm_front == null:
		return
	_rig_shown = _rig_visible()
	_arm_front.visible = _rig_shown
	if _arm_back != null:
		_arm_back.visible = _rig_shown
	if not _rig_shown:
		return
	var fx := float(facing)
	var sy := sprite_scale * (crouch_squash if is_crouching else 1.0)
	var half := sprite_frame_size / 2.0
	var origin := _sprite.position + Vector2((shoulder_px.x - half) * sprite_scale * fx, (shoulder_px.y - half) * sy)
	var arm_scale := Vector2(sprite_scale * fx, sy)
	var aiming := _aim_enabled()
	var raised := aiming and Input.is_action_pressed("aim_ready")
	var point := aim_dir.angle() - PI / 2.0   # the arm art hangs down, so 90 degrees is "pointing right"
	var front_up := raised or (front_arm_aims_always and aiming)
	_pose_arm(_arm_front, origin, arm_scale, point if front_up else 0.0, delta, arm_pivot_px, arm_hand_px)
	if _arm_back != null:
		var back_origin := origin + Vector2(back_shoulder_offset_px.x * sprite_scale * fx, back_shoulder_offset_px.y * sy)
		# Two-handed guns (shotgun, rifle) raise the back arm together with the front one.
		var two_handed := float(_weapon_stats().get("two_handed", 0.0)) > 0.0
		var back_up := raised or (flashlight_on and aiming) or (back_arm_aims_always and aiming) or (two_handed and front_up)
		_pose_arm(_arm_back, back_origin, arm_scale, point if back_up else 0.0, delta, back_arm_pivot_px, back_arm_hand_px)
	_set_held(_held_front, inventory.equipped_id("weapon"), true)
	_set_held(_held_back, "flashlight" if flashlight_on else "", false)
	for hand_node in [_hand_front, _hand_back]:
		if hand_node != null:
			(hand_node as Node2D).show_behind_parent = held_behind_hand
	for held in [_held_front, _held_back]:
		var h: Sprite2D = held
		if h != null and h.texture != null and h.has_meta("grip"):
			h.offset = -((h.get_meta("grip") as Vector2) + held_grip_nudge_px)
			h.rotation = PI / 2.0 + deg_to_rad(held_rotation_deg + float(h.get_meta("rot")))
			h.scale = Vector2.ONE * held_scale * float(h.get_meta("scale"))


func _pose_arm(arm: Sprite2D, origin: Vector2, arm_scale: Vector2, target: float, delta: float,
		pivot: Vector2, hand: Vector2) -> void:
	# Read every frame, so the Arm rig values can be edited live (Scene > Remote while the game runs).
	arm.offset = -pivot
	(arm.get_node("Hand") as Node2D).position = hand - pivot
	arm.position = origin
	arm.scale = arm_scale
	arm.rotation = lerp_angle(arm.rotation, target, minf(arm_turn_speed * delta, 1.0))


func _set_held(spr: Sprite2D, id: String, front: bool) -> void:
	if spr == null:
		return
	if front:
		if id == _held_front_id:
			return
		_held_front_id = id
	else:
		if id == _held_back_id:
			return
		_held_back_id = id
	var tex: Texture2D = null
	if id != "":
		tex = ItemDB.held_of(id)
		if tex == null:
			var path := "%s/%s.png" % [held_items_folder, id]   # old fallback: one PNG per item id
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
	spr.texture = tex
	if tex != null:
		var tweak: Dictionary = ItemDB.HELD_TWEAKS.get(id, {})
		spr.set_meta("grip", ItemDB.held_grip(id, tex.get_size()))
		spr.set_meta("rot", float(tweak.get("rot", 0.0)))
		spr.set_meta("scale", float(tweak.get("scale", 1.0)))


func _layout_sprite() -> void:
	if _sprite == null:
		return
	var sy := sprite_scale * (crouch_squash if is_crouching else 1.0)
	_sprite.scale = Vector2(sprite_scale, sy)
	_sprite.position = Vector2(0.0,
			STAND_HEIGHT / 2.0 - sprite_frame_size * sy / 2.0 + sprite_y_adjust)


func _start_attack_animation() -> void:
	if _sprite == null:
		return
	var anim := "attack"
	if _attack_variant == 1 and _sprite.sprite_frames.has_animation("attack_2"):
		anim = "attack_2"
	_attack_variant = 1 - _attack_variant
	# Whole animation fits the swing: windup + active + recovery (longer when exhausted).
	var total := _phase_time(balance.wrench_windup) + _phase_time(balance.wrench_active) \
			+ _phase_time(balance.wrench_recovery) * buffs.mult("swing_recovery_mult")
	_play_sprite(anim, true, total)


func _update_animation(delta: float) -> void:
	if _sprite == null:
		return
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_sprite.flip_h = facing < 0
	if _attack_state != AttackState.NONE:
		return   # the swing animation was started in _start_attack
	var anim := "idle"
	if _hurt_left > 0.0:
		anim = "hurt"
	elif not is_on_floor():
		anim = "jump"
	elif absf(velocity.x) > 10.0:
		anim = "run" if is_sprinting else "walk"
	_play_sprite(anim)
	# Crouch reuses idle/walk at a slower pace; walking away from where he faces plays backwards.
	if anim == "walk" or anim == "run" or anim == "idle":
		var backward := absf(velocity.x) > 10.0 and signf(velocity.x) != float(facing)
		var spd := 0.6 if (is_crouching and anim != "run") else 1.0
		_sprite.speed_scale = -spd if (backward and anim != "idle") else spd


func _play_sprite(anim: String, restart := false, fit_seconds := 0.0) -> void:
	if _sprite == null or not _sprite.sprite_frames.has_animation(anim):
		return
	if restart or _sprite.animation != anim:
		_sprite.speed_scale = 1.0
		if restart:
			_sprite.stop()
		_sprite.play(anim)
		if restart:
			_sprite.set_frame_and_progress(0, 0.0)
		if fit_seconds > 0.0:
			var fps := _sprite.sprite_frames.get_animation_speed(anim)
			var count := _sprite.sprite_frames.get_frame_count(anim)
			if fps > 0.0:
				_sprite.speed_scale = float(count) / (fps * fit_seconds)


# ---------------------------------------------------------------- Input setup
func _register_inputs() -> void:
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_key("crouch", [KEY_CTRL, KEY_C])
	_add_key("sprint", [KEY_SHIFT])
	_add_key("attack", [KEY_X])
	_add_mouse("attack", MOUSE_BUTTON_LEFT)
	_add_mouse("aim_ready", MOUSE_BUTTON_RIGHT)
	_add_mouse("weapon_next", MOUSE_BUTTON_WHEEL_DOWN)
	_add_mouse("weapon_prev", MOUSE_BUTTON_WHEEL_UP)
	_add_joy("weapon_next", JOY_BUTTON_DPAD_LEFT)
	_add_key("weapon_1", [KEY_1])
	_add_key("weapon_2", [KEY_2])
	_add_key("weapon_3", [KEY_3])
	_add_key("weapon_4", [KEY_4])
	_add_axis("aim_ready", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_joy("attack", JOY_BUTTON_X)
	_add_key("interact", [KEY_E])
	_add_joy("interact", JOY_BUTTON_Y)
	_add_key("use_bandage", [KEY_H])
	_add_joy("use_bandage", JOY_BUTTON_DPAD_DOWN)
	_add_key("flashlight", [KEY_F])
	_add_joy("flashlight", JOY_BUTTON_DPAD_UP)
	_add_key("swap_battery", [KEY_R])
	_add_joy("swap_battery", JOY_BUTTON_DPAD_RIGHT)
	_add_key("inv_toggle", [KEY_TAB, KEY_I])
	_add_joy("inv_toggle", JOY_BUTTON_BACK)
	_add_key("inv_rotate", [KEY_R])
	_add_joy("inv_rotate", JOY_BUTTON_Y)
	_add_key("inv_quick", [KEY_Q])
	_add_joy("inv_quick", JOY_BUTTON_X)
	_add_key("inv_drop", [KEY_DELETE])
	_add_joy("inv_drop", JOY_BUTTON_RIGHT_SHOULDER)
	_add_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)
	_add_key("debug_damage", [KEY_K])
	_add_key("debug_heal", [KEY_J])
	_add_key("debug_infect", [KEY_L])
	_add_key("debug_scrap", [KEY_O])
	_add_key("debug_guns", [KEY_P])


func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _add_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_axis(action: String, axis: JoyAxis, value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _add_joy(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
