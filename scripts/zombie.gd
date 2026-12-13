class_name Zombie
extends CharacterBody2D
## Zombie (Step 5): detection meter fed by noise and vision cone.
## Step 9: sprite variants (ZombieType), runner tier (run / jump / eat).
## PATROL -> INVESTIGATE -> CHASE -> ATTACK / STAGGER -> DEAD   (+ EAT for feeding runners)

enum State { PATROL, INVESTIGATE, CHASE, ATTACK, STAGGER, DEAD, EAT }
enum Obstacle { CLEAR, LOW, BLOCKED }

const PX_PER_M := 16.0
const BODY_RADIUS_PX := 8.0            # noise "touches" the zombie's detection area
const EYE_OFFSET := Vector2(0, -8)
const BAR_WIDTH := 12.0
const HALF_HEIGHT := 12.0              # collider is 10x24, feet at +12
const BODY_HALF_WIDTH := 5.0

## Generic variants picked at random when no zombie_type is set.
const GENERIC_TYPE_PATHS: Array[String] = [
	"res://resources/zombie_types/zombie_1.tres",
	"res://resources/zombie_types/zombie_2.tres",
	"res://resources/zombie_types/zombie_3.tres",
	"res://resources/zombie_types/zombie_4.tres",
]

@export var balance: Balance
@export var is_urban := false          # urban zombie: 120 HP
@export var patrol_distance_px := 48.0
## Debug only: draws the vision cone and the proximity circle. Detection works the same either way.
@export var show_cone := false

@export_group("Sprites (Step 9)")
## Leave empty on generic zombies (a random generic variant is picked).
## Set it for runners: feral.tres, zombie_man.tres, zombie_woman.tres.
@export var zombie_type: ZombieType
## Runner only: starts eating a corpse. Lowers alertness until noise or sight wakes it.
@export var start_feeding := false
## Tint the sprite by state (green-ish idle, red chase, strong red = about to strike).
@export var tint_by_state := true
## Extra time the attack animation plays after the hit lands. 0 = old timing.
@export var attack_recover_time := 0.15
## Seconds the corpse stays after death (-1 = forever).
@export var corpse_lifetime := 3.0

@export_group("Natural movement (Step 9)")
## Walk animation speed multiplier (lower = slower, more shambling). It also follows the real ground speed.
@export var walk_anim_speed := 0.7
## Idle and eat animation speed multiplier.
@export var idle_anim_speed := 0.7
## Each zombie gets its own random animation speed, +/- this fraction.
@export var anim_speed_jitter := 0.15
## Each zombie gets its own random walking speed, +/- this fraction.
@export var speed_jitter := 0.2
## Patrol alternates between walking and standing still, with random durations (seconds).
@export var walk_time_range := Vector2(1.5, 4.0)
@export var pause_time_range := Vector2(1.0, 3.5)
## Chance to turn around when a walking stretch ends.
@export_range(0.0, 1.0) var turn_around_chance := 0.35

@export_group("Obstacle sensing (Step 9)")
## How far ahead of the body (px) the zombie senses a wall.
@export var wall_check_distance := 10.0
## Obstacles up to this height (px) can be jumped / vaulted (16 = one tile). Taller ones count as a wall.
@export var low_obstacle_height := 18.0
## Stop or turn at a drop instead of walking off the edge.
@export var avoid_ledges := true
@export var ledge_check_distance := 8.0
## A drop deeper than this (px) counts as a ledge.
@export var max_drop_px := 20.0

@export_group("Awareness (Step 9)")
## Anyone this close is noticed from ANY direction (behind, above), no cone needed.
@export var proximity_radius_m := 1.5
## Crouching shrinks the proximity radius by this factor.
@export var proximity_crouch_multiplier := 0.5
## Detection gain in %/s while inside the proximity radius (the cone uses the slower sight rate).
@export var proximity_fill_rate := 150.0
## While chasing, the zombie sees all around (360 degrees) with its sight range times this.
@export var chase_sight_multiplier := 1.25
## While chasing, detection only starts to fade after this many seconds without sensing the player.
@export var chase_memory_seconds := 1.5

@export_group("Audio (Step 9)")
## Bus the zombie voice plays on (falls back to Master if the bus does not exist yet).
@export var audio_bus := "SFX"
## Zombie voices turn dull (low-passed) while a wall is between the zombie and Finn.
@export var muffle_through_walls := true
## Zombies never stand closer than this to Finn (pixels), so Finn can always hit them.
@export var personal_space_px := 10.0
## Seconds between idle groans (halved while chasing). The sounds themselves live in the ZombieType.
@export var groan_interval := Vector2(4.0, 10.0)
## Minimum seconds between two alert sounds, so the same sound never repeats back to back.
@export var alert_cooldown := 4.0

var hp := 60.0
var state := State.PATROL
var detection := 0.0                   # 0..100 awareness meter
var player: Node2D

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _dir := 1
var _patrol_origin_x := 0.0
var _stagger_left := 0.0
var _attack_timer := 0.0
var _cooldown := 0.0
var _last_known := Vector2.ZERO
var _arrived := false
var _wait_left := 0.0
var _look_timer := 0.0
var _last_sense_msec := 0
var _vault_left := 0.0
var _attack_anim := "attack"
var _attack_hit_done := false
var _attack_tail := 0.0
var _patrol_walking := true
var _phase_left := 0.0
var _pause_total := 0.0
var _pause_turned := false
var _anim_jitter := 1.0
var _speed_mult := 1.0
var _voice: AudioStreamPlayer2D
var _muffle_timer := 0.0
var _last_side := 0.0
var _voice_timer := 0.0
var _alert_left := 0.0
var _prev_state := State.PATROL

var _bar: ColorRect
var _sprite: AnimatedSprite2D

@onready var _visual: ColorRect = $Visual


func _ready() -> void:
	if balance == null:
		balance = Balance.new()
	_pick_type()
	var base_hp: float = balance.urban_zombie_hp if is_urban else balance.zombie_base_hp
	hp = base_hp * (zombie_type.hp_multiplier if zombie_type != null else 1.0)
	_anim_jitter = randf_range(1.0 - anim_speed_jitter, 1.0 + anim_speed_jitter)
	_speed_mult = randf_range(1.0 - speed_jitter, 1.0 + speed_jitter)
	_dir = 1 if randf() < 0.5 else -1
	_patrol_walking = randf() < 0.5
	_phase_left = randf_range(0.3, 2.0)
	_patrol_origin_x = global_position.x
	_last_known = global_position
	add_to_group("enemies")
	add_to_group("hearers")

	_bar = ColorRect.new()
	_bar.size = Vector2(BAR_WIDTH, 2.0)
	_bar.position = Vector2(-BAR_WIDTH / 2.0, -18.0)
	_bar.visible = false
	add_child(_bar)

	_setup_sprite()
	if start_feeding and _is_runner() and _has_anim("eat"):
		state = State.EAT
	_prev_state = state
	_setup_audio()

	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	# Zombies and Finn never block or carry each other: no standing on Finn's head, and
	# touching Finn no longer counts as "wall ahead" (which made runners jump onto him).
	var body := player as PhysicsBody2D
	if body != null:
		add_collision_exception_with(body)
		body.add_collision_exception_with(self)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y += _gravity * delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_vault_left = maxf(_vault_left - delta, 0.0)

	_update_muffle(delta)
	_process_sight(delta)
	_decay_detection(delta)

	match state:
		State.PATROL: _do_patrol(delta)
		State.INVESTIGATE: _do_investigate(delta)
		State.CHASE: _do_chase()
		State.ATTACK: _do_attack(delta)
		State.STAGGER: _do_stagger(delta)
		State.EAT: _do_eat(delta)

	if state != _prev_state:
		_on_state_changed(_prev_state, state)
		_prev_state = state
	_update_voice(delta)

	move_and_slide()
	_keep_personal_space(delta)
	_update_visuals()


## Zombies pass through Finn's body (so nobody can stand on his head), but they must not end up
## inside him either: that put them outside his melee hitbox. This slides them out sideways.
func _keep_personal_space(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var dx := global_position.x - player.global_position.x
	if absf(global_position.y - player.global_position.y) > 18.0:
		return   # one is above the other
	if absf(dx) >= personal_space_px:
		_last_side = signf(dx)
		return
	var side := signf(dx)
	if absf(dx) < 0.5:
		side = _last_side if _last_side != 0.0 else -float(player.get("facing"))
	move_and_collide(Vector2(side * minf(personal_space_px - absf(dx), 140.0 * delta), 0.0))


# ------------------------------------------------------------------ Variants / sprites
func _pick_type() -> void:
	if zombie_type != null:
		return
	var pool: Array[ZombieType] = []
	for path in GENERIC_TYPE_PATHS:
		if ResourceLoader.exists(path):
			var t := load(path) as ZombieType
			if t != null:
				pool.append(t)
	if not pool.is_empty():
		zombie_type = pool[randi() % pool.size()]


func _setup_sprite() -> void:
	if zombie_type == null:
		return
	var frames := zombie_type.build_frames()
	if frames.get_animation_names().size() == 0:
		push_warning("Zombie sprites not found in %s, keeping the ColorRect placeholder." % zombie_type.sprite_folder)
		return
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = frames
	var s := zombie_type.sprite_scale
	_sprite.scale = Vector2(s, s)
	_sprite.position = Vector2(0.0,
			HALF_HEIGHT - zombie_type.frame_size * s / 2.0 + zombie_type.sprite_y_adjust)
	add_child(_sprite)
	move_child(_sprite, _visual.get_index() + 1)
	_visual.visible = false
	_play_anim("idle")
	if _has_anim("idle"):
		var idle_frames := _sprite.sprite_frames.get_frame_count("idle")
		_sprite.set_frame_and_progress(randi() % maxi(idle_frames, 1), 0.0)


func _is_runner() -> bool:
	return zombie_type != null and zombie_type.is_runner


func _has_anim(anim: String) -> bool:
	return _sprite != null and _sprite.sprite_frames.has_animation(anim)


func _play_anim(anim: String, restart := false, fit_seconds := 0.0) -> void:
	if not _has_anim(anim):
		return
	if restart or _sprite.animation != anim:
		_sprite.speed_scale = _anim_speed(anim)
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


## Base playback speed: slow shuffle for walk / idle / eat, normal for combat and run.
func _anim_speed(anim: String) -> float:
	match anim:
		"walk":
			return walk_anim_speed * _anim_jitter
		"idle", "eat":
			return idle_anim_speed * _anim_jitter
	return 1.0


func _start_attack_animation() -> void:
	var options: Array[String] = []
	for a in ["attack", "attack_2", "attack_3"]:
		if _has_anim(a):
			options.append(a)
	if options.is_empty():
		return
	_attack_anim = options[randi() % options.size()]
	_play_anim(_attack_anim, true, balance.zombie_attack_windup + attack_recover_time)


# ------------------------------------------------------------------ Audio (plug and play)
## Sounds live in the ZombieType (slots: idle, alert, chase, attack, hurt, death, eat).
## An empty slot is simply silent, so nothing breaks while the files are missing.
func _setup_audio() -> void:
	AudioBuses.ensure()
	_voice = AudioStreamPlayer2D.new()
	_voice.name = "Voice"
	_voice.bus = audio_bus if AudioServer.get_bus_index(audio_bus) != -1 else "Master"
	if zombie_type != null:
		_voice.volume_db = zombie_type.voice_volume_db
		_voice.max_distance = zombie_type.voice_max_distance_px
	else:
		_voice.max_distance = 220.0
	add_child(_voice)
	_voice_timer = randf_range(1.0, 5.0)


## Switches the voice to the muffled bus while a wall blocks the line to Finn.
func _update_muffle(delta: float, now := false) -> void:
	if _voice == null or not muffle_through_walls:
		return
	_muffle_timer -= delta
	if not now and (_muffle_timer > 0.0 or not _voice.playing):
		return
	_muffle_timer = 0.2
	var wanted := audio_bus
	if player != null and is_instance_valid(player) and _wall_between(player):
		wanted = AudioBuses.SFX_MUFFLED
	if AudioServer.get_bus_index(wanted) == -1:
		wanted = "Master"
	if _voice.bus != wanted:
		_voice.bus = wanted


## Plays a random file from the type's "<kind>_sounds" slot with a random pitch.
## force = false: skipped while the voice is still busy (no overlapping groans).
func _say(kind: String, force := false) -> void:
	if _voice == null or zombie_type == null:
		return
	var sounds: Array = zombie_type.get(kind + "_sounds")
	if sounds.is_empty():
		return
	if _voice.playing and not force:
		return
	var stream := sounds[randi() % sounds.size()] as AudioStream
	if stream == null:
		return
	_voice.stream = stream
	_voice.pitch_scale = randf_range(zombie_type.voice_pitch_min, zombie_type.voice_pitch_max)
	_update_muffle(0.0, true)
	_voice.play()


func _on_state_changed(old: State, new: State) -> void:
	match new:
		State.INVESTIGATE:
			# Alert cuts off any idle groan that is still playing.
			if old == State.PATROL or old == State.EAT:
				_say_alert()
		State.CHASE:
			# Scream only when first spotting the player, not after every attack or stagger.
			if old == State.PATROL or old == State.INVESTIGATE or old == State.EAT:
				if zombie_type != null and zombie_type.chase_sounds.is_empty():
					_say_alert()      # no chase sound yet: reuse alert (cooldown stops a repeat)
				else:
					_say("chase", true)
		State.ATTACK:
			_say("attack", true)


## Alert sound with a cooldown, so escalating patrol -> investigate -> chase plays it once.
func _say_alert() -> void:
	if _alert_left > 0.0:
		return
	_alert_left = alert_cooldown
	_say("alert", true)


func _update_voice(delta: float) -> void:
	_alert_left = maxf(_alert_left - delta, 0.0)
	_voice_timer -= delta
	if _voice_timer > 0.0:
		return
	var wait := randf_range(groan_interval.x, groan_interval.y)
	match state:
		State.PATROL:
			_say("idle")
		State.EAT:
			_say("eat")
		State.CHASE:
			_say("chase")
			wait *= 0.5
	_voice_timer = wait


# ------------------------------------------------------------------ Senses
## Called by the player (group "hearers") for footsteps and loud actions.
func hear_noise(source: Node2D, radius_px: float, gain: float) -> void:
	if state == State.DEAD:
		return
	var radius := radius_px
	if _wall_between(source):
		radius *= balance.wall_noise_damping
	if global_position.distance_to(source.global_position) > radius + BODY_RADIUS_PX:
		return
	_alert(gain, source.global_position)


func _process_sight(delta: float) -> void:
	if not _player_alive():
		return
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var aware := state == State.CHASE or state == State.ATTACK or state == State.STAGGER

	# 1) Proximity: someone right next to the zombie is noticed from any direction, fast.
	var prox_px := proximity_radius_m * PX_PER_M
	if player.is_crouching:
		prox_px *= proximity_crouch_multiplier
	if dist <= prox_px and not _wall_between(player):
		_alert(proximity_fill_rate * delta, player.global_position)
		return

	# 1b) Flashlight: the infected react to direct light (GDD 4.2). A beam on this zombie
	# raises its detection from any direction, as long as nothing solid is in between.
	var lit: bool = player.has_method("flashlight_hits") and bool(player.get("flashlight_on"))
	if lit and player.flashlight_hits(global_position + EYE_OFFSET) and not _wall_between(player):
		_alert(balance.flashlight_beam_fill_rate * delta, player.global_position)
		return

	# 2) Vision: a forward cone, but 360 degrees (and farther) once the zombie is already hunting.
	var range_px := balance.zombie_sight_range_m * PX_PER_M
	if player.is_crouching:
		range_px *= balance.crouch_sight_multiplier
	if lit:
		range_px *= balance.flashlight_sight_multiplier   # a lit player is easier to see
	elif player.has_method("is_glowing") and player.is_glowing():
		range_px *= balance.flashlight_sight_multiplier   # Chem Light
	if aware:
		range_px *= chase_sight_multiplier
	if dist > range_px:
		return
	if not aware:
		var angle := absf(rad_to_deg(Vector2(_dir, 0).angle_to(to_p)))
		if angle > balance.zombie_cone_half_angle_deg:
			return
	if _wall_between(player):
		return
	_alert(balance.sight_fill_rate * delta, player.global_position)


func _alert(gain: float, at: Vector2) -> void:
	_last_sense_msec = Time.get_ticks_msec()
	_last_known = at
	# A feeding runner is distracted: everything it senses counts for less.
	var g := gain
	if player != null and player.has_method("buff_mult"):
		g *= player.buff_mult("detection_mult")   # Focus Pill
	if state == State.EAT and zombie_type != null:
		g *= zombie_type.feeding_detection_multiplier
	detection = minf(detection + g, 100.0)
	match state:
		State.PATROL, State.EAT:
			if detection >= 100.0:
				state = State.CHASE
			elif detection >= balance.investigate_threshold:
				_start_investigate()
		State.INVESTIGATE:
			if detection >= 100.0:
				state = State.CHASE
			else:
				_arrived = false
				_wait_left = balance.zombie_investigate_wait


func _decay_detection(delta: float) -> void:
	if state == State.ATTACK or state == State.STAGGER:
		return
	var grace_ms := 300
	if state == State.CHASE:
		grace_ms = int(chase_memory_seconds * 1000.0)
	if Time.get_ticks_msec() - _last_sense_msec > grace_ms:
		detection = maxf(detection - balance.detection_decay_rate * delta, 0.0)


## Looks a few px ahead of the body with two short rays (world layer only):
## one near the feet, one just above the jumpable height.
## high ray hit = tall wall (BLOCKED), only the low ray hit = low obstacle (LOW).
func _probe_ahead() -> Obstacle:
	var x0 := _dir * (BODY_HALF_WIDTH - 2.0)
	var x1 := _dir * (BODY_HALF_WIDTH + wall_check_distance)
	var low_y := HALF_HEIGHT - 4.0
	var high_y := HALF_HEIGHT - low_obstacle_height - 4.0
	if _ray_hits(Vector2(x0, high_y), Vector2(x1, high_y)):
		return Obstacle.BLOCKED
	if _ray_hits(Vector2(x0, low_y), Vector2(x1, low_y)):
		return Obstacle.LOW
	return Obstacle.CLEAR


## True when there is no ground a short step ahead (a drop deeper than max_drop_px).
func _ledge_ahead() -> bool:
	if not avoid_ledges or not is_on_floor():
		return false
	var from := Vector2(_dir * (BODY_HALF_WIDTH + ledge_check_distance), HALF_HEIGHT - 2.0)
	return not _ray_hits(from, from + Vector2(0.0, max_drop_px))


## Ray between two points relative to this zombie, against the solid world (layer 1).
func _ray_hits(from_offset: Vector2, to_offset: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(
			global_position + from_offset, global_position + to_offset, 1)
	# The player's body is on the same layer as the world. Without this the zombie sees
	# the player as a wall and stops a few pixels short of attack range.
	var ignore: Array[RID] = [get_rid()]
	if player != null and is_instance_valid(player) and player is CollisionObject2D:
		ignore.append((player as CollisionObject2D).get_rid())
	q.exclude = ignore
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## True if solid world (layer 1) blocks the line between this zombie and the source.
func _wall_between(source: Node2D) -> bool:
	var q := PhysicsRayQueryParameters2D.create(
			global_position + EYE_OFFSET, source.global_position, 1)
	if source is CollisionObject2D:
		q.exclude = [(source as CollisionObject2D).get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ States
func _start_investigate() -> void:
	state = State.INVESTIGATE
	_arrived = false
	_wait_left = balance.zombie_investigate_wait
	_look_timer = 0.0


## Random sequence: walk a while, stand still, maybe glance the other way, maybe turn around.
func _do_patrol(delta: float) -> void:
	_phase_left -= delta
	if _patrol_walking:
		velocity.x = _dir * _speed_px() * 0.4
		if global_position.x > _patrol_origin_x + patrol_distance_px:
			_dir = -1
		elif global_position.x < _patrol_origin_x - patrol_distance_px:
			_dir = 1
		if _probe_ahead() != Obstacle.CLEAR or _ledge_ahead() or is_on_wall():
			# Wall or drop ahead: turn around and stand still a moment (no wall-hugging).
			_dir = -_dir
			_patrol_walking = false
			_pause_turned = true
			_pause_total = randf_range(pause_time_range.x, pause_time_range.y)
			_phase_left = _pause_total
			velocity.x = 0.0
		elif _phase_left <= 0.0:
			_patrol_walking = false
			_pause_turned = false
			_pause_total = randf_range(pause_time_range.x, pause_time_range.y)
			_phase_left = _pause_total
	else:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		# Halfway through the pause: 50% chance to look the other way (the vision cone follows)
		if not _pause_turned and _phase_left < _pause_total * 0.5:
			_pause_turned = true
			if randf() < 0.5:
				_dir = -_dir
		if _phase_left <= 0.0:
			_patrol_walking = true
			_phase_left = randf_range(walk_time_range.x, walk_time_range.y)
			if randf() < turn_around_chance:
				_dir = -_dir


func _do_eat(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)


func _do_investigate(delta: float) -> void:
	var dx := _last_known.x - global_position.x
	if not _arrived and absf(dx) > 8.0:
		_dir = 1 if dx > 0.0 else -1
		if _probe_ahead() != Obstacle.CLEAR or _ledge_ahead() or is_on_wall():
			_arrived = true       # cannot get closer: stop here and look around
			velocity.x = 0.0
			return
		velocity.x = _dir * _speed_px() * 0.6
		return
	# Arrived: stand still, look left and right, then give up.
	_arrived = true
	velocity.x = 0.0
	_look_timer -= delta
	if _look_timer <= 0.0:
		_dir = -_dir
		_look_timer = 0.7
	_wait_left -= delta
	if _wait_left <= 0.0:
		state = State.PATROL
		_patrol_origin_x = global_position.x
		detection = 0.0


func _do_chase() -> void:
	if detection < balance.chase_lose_threshold:
		_start_investigate()
		return
	var dx := _last_known.x - global_position.x
	if absf(dx) > 4.0:
		_dir = 1 if dx > 0.0 else -1
		var ahead := _probe_ahead()
		var runner := _is_runner()
		# Only runners can jump. Generic zombies treat a low obstacle like a wall.
		if ahead == Obstacle.BLOCKED or _ledge_ahead() \
				or (not runner and (ahead == Obstacle.LOW or is_on_wall())):
			# Stop instead of pushing into it.
			velocity.x = 0.0
		else:
			velocity.x = _dir * _speed_px(true)
			if runner and (ahead == Obstacle.LOW or is_on_wall()) \
					and is_on_floor() and _vault_left <= 0.0:
				velocity.y = -zombie_type.jump_speed_px
				_vault_left = zombie_type.jump_cooldown
	else:
		velocity.x = 0.0
	if _player_alive() and _cooldown <= 0.0:
		var d := player.global_position - global_position
		if absf(d.x) <= balance.zombie_attack_range_m * PX_PER_M and absf(d.y) < 20.0:
			state = State.ATTACK
			_attack_timer = balance.zombie_attack_windup
			_attack_hit_done = false
			_attack_tail = 0.0
			velocity.x = 0.0
			_start_attack_animation()


func _do_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if not _attack_hit_done:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_try_hit_player()
			_cooldown = balance.zombie_attack_cooldown
			_attack_hit_done = true
			_attack_tail = attack_recover_time
	if _attack_hit_done:
		_attack_tail -= delta
		if _attack_tail <= 0.0:
			state = State.CHASE


func _do_stagger(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	_stagger_left -= delta
	if _stagger_left <= 0.0:
		state = State.CHASE


# ------------------------------------------------------------------ Combat
func _try_hit_player() -> void:
	if not _player_alive():
		return
	var reach := balance.zombie_attack_range_m * PX_PER_M + 6.0
	var d := player.global_position - global_position
	if absf(d.x) <= reach and absf(d.y) < 20.0:
		player.take_damage(balance.zombie_hit_damage)
		player.add_infection(balance.infection_per_bite)


## Same interface as dummy.gd; the player's hitbox calls this.
func take_hit(damage: float, stagger_seconds: float, from_position: Vector2) -> void:
	if state == State.DEAD:
		return
	hp -= damage
	Fx.blood(self, global_position + Vector2(0.0, -6.0), signf(global_position.x - from_position.x), 22 if hp <= 0.0 else 8)
	print("Zombie hit: -%s HP (left %s)" % [damage, maxf(hp, 0.0)])
	if hp <= 0.0:
		_die()
		return
	_alert(100.0, from_position)     # being hit = fully alerted
	state = State.STAGGER            # also cancels a wind-up attack
	_stagger_left = stagger_seconds
	velocity.x = signf(global_position.x - from_position.x) * balance.zombie_knockback
	_play_anim("hurt", true)
	_say("hurt", true)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	remove_from_group("hearers")
	_say("death", true)
	if _has_anim("death"):
		_sprite.modulate = Color.WHITE
		_play_anim("death", true)
	else:
		_visual.color = Color(0.2, 0.2, 0.2, 0.6)
	_bar.visible = false
	queue_redraw()
	if corpse_lifetime < 0.0:
		return
	await get_tree().create_timer(corpse_lifetime).timeout
	queue_free()


# ------------------------------------------------------------------ Helpers
func _speed_px(chase := false) -> float:
	var m: float = balance.urban_zombie_speed_m if is_urban else balance.zombie_speed_m
	m *= _speed_mult
	if zombie_type != null:
		m *= (zombie_type.chase_speed_multiplier if chase else zombie_type.walk_speed_multiplier)
	return m * PX_PER_M


func _player_alive() -> bool:
	return player != null and is_instance_valid(player) and not player.is_dead


func _update_visuals() -> void:
	if _sprite != null:
		_update_animation()
	else:
		match state:
			State.PATROL: _visual.color = Color(0.4, 0.6, 0.4)          # green
			State.INVESTIGATE: _visual.color = Color(0.8, 0.8, 0.4)     # pale yellow
			State.CHASE: _visual.color = Color(0.8, 0.3, 0.2)           # red
			State.ATTACK: _visual.color = Color(1.0, 1.0, 1.0)          # white = about to strike
			State.STAGGER: _visual.color = Color(1.0, 0.6, 0.2)         # orange
			State.EAT: _visual.color = Color(0.5, 0.5, 0.6)             # grey-blue = feeding
	_bar.visible = detection > 0.5
	_bar.size.x = BAR_WIDTH * detection / 100.0
	_bar.color = Color.YELLOW.lerp(Color.RED, detection / 100.0)
	queue_redraw()


func _update_animation() -> void:
	_sprite.flip_h = _dir < 0
	var moving := absf(velocity.x) > 5.0
	var anim := "idle"
	match state:
		State.PATROL, State.INVESTIGATE:
			if moving:
				anim = "walk"
		State.CHASE:
			if moving:
				anim = "run" if (_is_runner() and _has_anim("run")) else "walk"
		State.ATTACK:
			anim = _attack_anim
		State.STAGGER:
			anim = "hurt"
		State.EAT:
			anim = "eat"
	if not is_on_floor() and _has_anim("jump") and state != State.ATTACK and state != State.STAGGER:
		anim = "jump"
	_play_anim(anim)
	# Feet follow the ground: slow patrol steps, faster chase steps
	if anim == "walk":
		var ratio := clampf(absf(velocity.x) / maxf(_speed_px(true), 1.0), 0.3, 1.5)
		_sprite.speed_scale = ratio * walk_anim_speed * _anim_jitter
	if tint_by_state:
		_sprite.modulate = _state_tint()


func _state_tint() -> Color:
	match state:
		State.INVESTIGATE: return Color(1.0, 1.0, 0.65)
		State.CHASE: return Color(1.0, 0.7, 0.65)
		State.ATTACK: return Color(1.0, 0.35, 0.35)      # about to strike
		State.STAGGER: return Color(1.0, 0.75, 0.4)
		State.EAT: return Color(0.85, 0.85, 0.9)
	return Color.WHITE


func _draw() -> void:
	if not show_cone or state == State.DEAD:
		return
	var r := balance.zombie_sight_range_m * PX_PER_M
	var half := deg_to_rad(balance.zombie_cone_half_angle_deg)
	var pts := PackedVector2Array([EYE_OFFSET])
	for i in 9:
		var a := lerpf(-half, half, i / 8.0)
		pts.append(EYE_OFFSET + Vector2(_dir, 0).rotated(a) * r)
	var col := Color.YELLOW.lerp(Color.RED, detection / 100.0)
	col.a = 0.15
	draw_colored_polygon(pts, col)
	# Proximity circle: inside it the zombie notices you from any direction
	var prox_col := col
	prox_col.a = 0.3
	draw_arc(EYE_OFFSET, proximity_radius_m * PX_PER_M, 0.0, TAU, 24, prox_col, 1.0)
