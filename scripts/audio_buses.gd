class_name AudioBuses
extends RefCounted
## Makes sure the audio buses exist, so nothing has to be set up in the Audio tab first.
## Buses you made yourself are left alone; only missing ones are added at runtime.
##   SFX        - footsteps, voices, items
##   SFX_Muffled- same as SFX but low-passed ("heard through a wall"), sends into SFX
##   Music, Ambience
## Zombies and the trader switch their voice to SFX_Muffled while a wall is in the way.

const SFX := "SFX"
const SFX_MUFFLED := "SFX_Muffled"
const MUSIC := "Music"
const AMBIENCE := "Ambience"

## How dull a muffled sound is (lower = duller) and how much quieter it gets.
const MUFFLE_CUTOFF_HZ := 800.0
const MUFFLE_VOLUME_DB := -4.0


## Low-pass on the Master bus for the death screen (set by DeathFade).
static var _dampen_fx: AudioEffectLowPassFilter


static func ensure() -> void:
	_add_if_missing(SFX, "Master")
	_add_if_missing(MUSIC, "Master")
	_add_if_missing(AMBIENCE, "Master")
	if AudioServer.get_bus_index(SFX_MUFFLED) != -1:
		return
	_add_if_missing(SFX_MUFFLED, SFX)
	var idx: int = AudioServer.get_bus_index(SFX_MUFFLED)
	var low_pass := AudioEffectLowPassFilter.new()
	low_pass.cutoff_hz = MUFFLE_CUTOFF_HZ
	AudioServer.add_bus_effect(idx, low_pass)
	AudioServer.set_bus_volume_db(idx, MUFFLE_VOLUME_DB)


## True if solid world (collision layer 1) blocks the straight line from -> to.
## Pass the bodies to ignore (for example the player: he is on layer 1 as well).
static func blocked(world: World2D, from: Vector2, to: Vector2, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	q.exclude = exclude
	return not world.direct_space_state.intersect_ray(q).is_empty()


static func _add_if_missing(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)


## Slowly dulls all audio (death screen). Call undampen() to restore it.
static func dampen(host: Node, seconds: float, cutoff_hz: float) -> void:
	if _dampen_fx == null:
		_dampen_fx = AudioEffectLowPassFilter.new()
		_dampen_fx.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(0, _dampen_fx)
	host.create_tween().tween_property(_dampen_fx, "cutoff_hz", cutoff_hz, maxf(seconds, 0.01))


static func undampen(host: Node, seconds: float) -> void:
	if _dampen_fx == null:
		return
	var fx := _dampen_fx
	if seconds <= 0.0:
		_remove_dampen(fx)
		return
	var tw := host.create_tween()
	tw.tween_property(fx, "cutoff_hz", 20000.0, seconds)
	tw.tween_callback(_remove_dampen.bind(fx))


static func _remove_dampen(fx: AudioEffectLowPassFilter) -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == fx:
			AudioServer.remove_bus_effect(0, i)
			break
	if _dampen_fx == fx:
		_dampen_fx = null
