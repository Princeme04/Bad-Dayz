class_name AmbientAudio
extends Node
## Plug and play level background sound. Add this node to any level scene and drag
## audio files into the slots. An empty slot is simply silent.

## Looping room tone: generator hum, vent drone, distant noises.
@export var ambience: AudioStream
## Optional music bed (tense drone, calm synth for a safe zone).
@export var music: AudioStream
@export var ambience_volume_db := -10.0
@export var music_volume_db := -14.0
## Seconds to fade in when the level starts (hides the hard start of the loop).
@export var fade_in_seconds := 2.0
## Buses used when they exist. Falls back to Master, so nothing needs setting up first.
@export var ambience_bus := "Ambience"
@export var music_bus := "Music"
@export var play_on_start := true

var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer


func _ready() -> void:
	AudioBuses.ensure()
	_ambience_player = _make_player("AmbiencePlayer", ambience, ambience_bus)
	_music_player = _make_player("MusicPlayer", music, music_bus)
	if play_on_start:
		play()


func play() -> void:
	_fade_in(_ambience_player, ambience_volume_db)
	_fade_in(_music_player, music_volume_db)


## Fade everything out, for example on the victory or game over screen.
func fade_out(seconds := 1.0) -> void:
	for p in [_ambience_player, _music_player]:
		if p != null:
			create_tween().tween_property(p, "volume_db", -80.0, maxf(seconds, 0.01))


func _make_player(player_name: String, stream: AudioStream, bus: String) -> AudioStreamPlayer:
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.name = player_name
	p.stream = _looped(stream)
	p.bus = bus if AudioServer.get_bus_index(bus) != -1 else "Master"
	p.volume_db = -80.0
	# Safety net for streams without a loop flag: restart when finished.
	p.finished.connect(p.play)
	add_child(p)
	return p


func _fade_in(p: AudioStreamPlayer, target_db: float) -> void:
	if p == null:
		return
	p.volume_db = -80.0
	p.play()
	create_tween().tween_property(p, "volume_db", target_db, maxf(fade_in_seconds, 0.01))


func _looped(stream: AudioStream) -> AudioStream:
	var s := stream.duplicate() as AudioStream
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	return s
