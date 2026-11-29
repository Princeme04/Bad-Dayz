class_name SpriteSheetLoader
extends RefCounted
## Builds a SpriteFrames from one horizontal-strip PNG per action (idle.png, walk.png, ...).
## Frame count = texture width / frame_size, so every animation may have a different length.
## File names are matched with a few aliases and capitalizations (idle / Idle / IDLE).

const ALIASES := {
	"idle": ["idle"],
	"walk": ["walk"],
	"run": ["run"],
	"jump": ["jump"],
	"crouch": ["crouch"],
	"attack": ["attack", "attack_1"],
	"attack_2": ["attack_2"],
	"attack_3": ["attack_3"],
	"hurt": ["hurt"],
	"death": ["death", "dead", "die"],
	"eat": ["eat", "eating"],
}

const LOOPING := ["idle", "walk", "run", "crouch", "eat"]


static func build(folder: String, anim_names: Array, frame_size: int = 128, fps: float = 10.0, optional_names: Array = []) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var base: String = folder.trim_suffix("/")
	var all_names: Array = anim_names + optional_names
	for anim in all_names:
		var anim_name: String = str(anim)
		var tex: Texture2D = _find_texture(base, anim_name)
		if tex == null:
			if not optional_names.has(anim_name):
				push_warning("SpriteSheetLoader: no sheet for '%s' in %s" % [anim_name, base])
			continue
		var count: int = maxi(1, int(tex.get_width() / float(frame_size)))
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, LOOPING.has(anim_name))
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i * frame_size, 0, frame_size, tex.get_height())
			frames.add_frame(anim_name, atlas)
	return frames


static func _find_texture(base: String, anim_name: String) -> Texture2D:
	var aliases: Array = ALIASES.get(anim_name, [anim_name])
	for alias in aliases:
		var a: String = str(alias)
		for variant in [a, a.substr(0, 1).to_upper() + a.substr(1), a.to_upper()]:
			var path: String = "%s/%s.png" % [base, variant]
			if ResourceLoader.exists(path):
				var tex: Texture2D = load(path) as Texture2D
				if tex != null:
					return tex
	return null
