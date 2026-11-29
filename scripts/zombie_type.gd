class_name ZombieType
extends Resource
## One zombie variant. Create one .tres per variant (Zombie_1..4, Feral Zombie, Zombie Man, Zombie Woman).
## Stat multipliers are PLACEHOLDERS (not from the GDD); tune them after playtesting.

@export var display_name: String = "Zombie"
## Folder that holds idle.png, walk.png, attack.png ... for this variant.
@export_dir var sprite_folder: String = ""

@export_group("Tier")
## Runner tier: can run, jump and eat. Generic tier only has idle/walk/attack/hurt/death.
@export var is_runner: bool = false

@export_group("Sprite")
@export var frame_size: int = 128
@export var sprite_scale: float = 0.2
@export var animation_fps: float = 10.0
## Nudge the sprite up (negative) or down (positive) until the feet touch the ground.
@export var sprite_y_adjust: float = 0.0

@export_group("Stat multipliers (placeholders)")
@export var hp_multiplier: float = 1.0
@export var walk_speed_multiplier: float = 1.0
@export var chase_speed_multiplier: float = 1.0

@export_group("Runner jump (placeholders, runner only)")
## Upward speed in px/s when a runner jumps a low obstacle. Only runners can jump; generic zombies cannot.
@export var jump_speed_px: float = 320.0
@export var jump_cooldown: float = 0.35

@export_group("Voice")
@export var voice_pitch_min: float = 0.9
@export var voice_pitch_max: float = 1.1

@export_group("Audio (drop files in, empty slot = silent)")
## Several files per slot = a random one is played each time (plus a random pitch).
@export var idle_sounds: Array[AudioStream] = []     # patrol groans
@export var alert_sounds: Array[AudioStream] = []    # "heard something"
@export var chase_sounds: Array[AudioStream] = []    # spotted you, growl / screech
@export var attack_sounds: Array[AudioStream] = []   # lunge / bite
@export var hurt_sounds: Array[AudioStream] = []     # hit by the wrench
@export var death_sounds: Array[AudioStream] = []
@export var eat_sounds: Array[AudioStream] = []      # feeding runners
@export var voice_volume_db: float = -4.0
## Beyond this distance (px) the voice is silent. The screen is 320 px wide.
@export var voice_max_distance_px: float = 220.0

@export_group("Feeding (runner only)")
## While eating, noise and sight add this fraction of normal detection.
@export_range(0.0, 1.0) var feeding_detection_multiplier: float = 0.4


## Animation names this variant is expected to have.
func get_animation_names() -> Array:
	var names: Array = ["idle", "walk", "attack", "hurt", "death"]
	if is_runner:
		names.append_array(["run", "jump", "eat"])
	return names


## Extra attack variants (Attack_2.png, Attack_3.png). Loaded if present, no warning if missing.
func get_optional_animation_names() -> Array:
	return ["attack_2", "attack_3"]


func build_frames() -> SpriteFrames:
	return SpriteSheetLoader.build(sprite_folder, get_animation_names(), frame_size, animation_fps, get_optional_animation_names())
