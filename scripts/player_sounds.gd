class_name PlayerSounds
extends Resource
## Finn's sound slots. Create one resource of this type and drop audio files into the slots.
## Several files in a slot = a random one is played each time (never the same twice in a row).
## An empty slot is silent. Optional slots fall back to a related slot (noted below).

@export_group("Movement")
@export var step_sounds: Array[AudioStream] = []           # walking footsteps
@export var step_run_sounds: Array[AudioStream] = []       # optional, falls back to step
@export var step_crouch_sounds: Array[AudioStream] = []    # optional, falls back to step
@export var jump_sounds: Array[AudioStream] = []
@export var land_sounds: Array[AudioStream] = []

@export_group("Footsteps by surface")
## Tag floor tiles with a "surface" value (metal / concrete / carpet) in the TileSet.
## Empty slots fall back to the generic step / land slots above, so you can fill only some.
@export var step_metal_sounds: Array[AudioStream] = []
@export var step_metal_run_sounds: Array[AudioStream] = []       # optional, falls back to metal walk
@export var step_metal_crouch_sounds: Array[AudioStream] = []    # optional, falls back to metal walk
@export var land_metal_sounds: Array[AudioStream] = []
@export var step_concrete_sounds: Array[AudioStream] = []
@export var step_concrete_run_sounds: Array[AudioStream] = []       # optional, falls back to concrete walk
@export var step_concrete_crouch_sounds: Array[AudioStream] = []    # optional, falls back to concrete walk
@export var land_concrete_sounds: Array[AudioStream] = []
@export var step_carpet_sounds: Array[AudioStream] = []
@export var step_carpet_run_sounds: Array[AudioStream] = []       # optional, falls back to carpet walk
@export var step_carpet_crouch_sounds: Array[AudioStream] = []    # optional, falls back to carpet walk
@export var land_carpet_sounds: Array[AudioStream] = []

@export_group("Combat")
@export var swing_sounds: Array[AudioStream] = []              # wrench whoosh
@export var swing_exhausted_sounds: Array[AudioStream] = []    # optional, falls back to swing
@export var hit_sounds: Array[AudioStream] = []                # wrench hits an enemy
@export var hurt_sounds: Array[AudioStream] = []
@export var death_sounds: Array[AudioStream] = []
@export var exhausted_sounds: Array[AudioStream] = []          # out of breath (sprint locked)

@export_group("Items")
@export var flashlight_on_sounds: Array[AudioStream] = []    # flashlight switch click
@export var flashlight_off_sounds: Array[AudioStream] = []
@export var battery_sounds: Array[AudioStream] = []          # swapping in a battery
@export var heal_sounds: Array[AudioStream] = []           # bandage used
@export var loot_sounds: Array[AudioStream] = []           # searching a container (needs the Interactor hook)
@export var pickup_sounds: Array[AudioStream] = []         # item picked up (needs the Interactor hook)

@export_group("Mix")
@export var volume_db: float = -4.0
@export var pitch_min: float = 0.95
@export var pitch_max: float = 1.05
## Seconds between footsteps.
@export var step_interval_walk: float = 0.5
@export var step_interval_run: float = 0.3
@export var step_interval_crouch: float = 0.75
## A step file at least this long (seconds) is treated as a WALKING LOOP: it plays while you
## move and is cut off when you stop. Shorter files are single footsteps played on a timer.
@export var step_loop_min_length: float = 1.0
## Fade-out (seconds) when a walking loop is cut off.
@export var step_fade_out: float = 0.12
## Fade-in (seconds) when a walking loop starts.
@export var step_fade_in: float = 0.06
## Crossfade (seconds) when switching between walk / run / crouch loops.
@export var step_crossfade: float = 0.15
## No footsteps for this long after landing, so the land sound is not buried by a step.
@export var land_step_delay: float = 0.2
## If run / crouch have no files of their own, the walk loop is reused at this pitch (speed).
@export var step_run_pitch: float = 1.2
@export var step_crouch_pitch: float = 0.85
