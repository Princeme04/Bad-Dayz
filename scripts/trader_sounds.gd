class_name TraderSounds
extends Resource
## The trader's sound slots. Create one resource of this type and drop audio files into the slots.
## Several files in a slot = a random one plays each time. An empty slot is silent.
## Give a trader its own resource (Trader node -> Sounds) for a different voice per trader.

@export_group("Voice and effects")
@export var notice_sounds: Array[AudioStream] = []   # Finn walks into talking range
@export var greet_sounds: Array[AudioStream] = []    # the barter menu opens
@export var buy_sounds: Array[AudioStream] = []      # a purchase succeeded
@export var fail_sounds: Array[AudioStream] = []     # not enough scrap, out of stock, bag full
@export var warn_sounds: Array[AudioStream] = []     # refuses to trade: enemy nearby
@export var close_sounds: Array[AudioStream] = []    # the menu closes

@export_group("Mix")
@export var volume_db: float = -4.0
@export var pitch_min: float = 0.97
@export var pitch_max: float = 1.03
## Beyond this distance (px) the trader is silent. The screen is 320 px wide.
@export var max_distance_px: float = 200.0
## Minimum seconds between two "notice" sounds, so walking back and forth does not spam it.
@export var notice_cooldown: float = 8.0
