class_name FlashlightTexture
extends RefCounted
## Light textures made in code, so no image files are needed.
## beam(): a cone pointing RIGHT from the texture centre (the light node rotates it).
## radial(): a soft round glow for lamps.

const SIZE := 256
const RADIUS := 128.0        # beam length in texture pixels
const GLOW_RADIUS := 60.0    # small halo around the light origin so Finn's feet stay visible

## Lower = light stays strong farther down the beam (1.25 was too dim at the far end).
const BEAM_FALLOFF := 0.5

static var _cache := {}


static func beam(half_angle_deg: float) -> Texture2D:
	var key := int(round(half_angle_deg * 10.0))
	if _cache.has(key):
		return _cache[key] as Texture2D
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half := deg_to_rad(half_angle_deg)
	var c := SIZE / 2.0
	for y in SIZE:
		for x in SIZE:
			var dx := x + 0.5 - c
			var dy := y + 0.5 - c
			var d := sqrt(dx * dx + dy * dy)
			var v := 0.0
			if dx > 0.0 and d < RADIUS:
				var ang := absf(atan2(dy, dx))
				var side := 1.0 - smoothstep(half * 0.5, half, ang)
				v = side * pow(1.0 - d / RADIUS, BEAM_FALLOFF)
			var glow := pow(maxf(1.0 - d / GLOW_RADIUS, 0.0), 2.0) * 0.6
			v = minf(v + glow, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func radial() -> Texture2D:
	if _cache.has("radial"):
		return _cache["radial"] as Texture2D
	var grad := Gradient.new()
	grad.set_color(0, Color.WHITE)
	grad.set_color(1, Color.BLACK)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_cache["radial"] = tex
	return tex


## Soft light with a wide bright core and a long gentle edge (lamps and the glow around Finn).
## Same size as radial(): 128 px wide, so the radius is 64 px at texture_scale 1.
static func soft() -> Texture2D:
	if _cache.has("soft"):
		return _cache["soft"] as Texture2D
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	grad.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.16, 0.16, 0.16), Color.BLACK])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_cache["soft"] = tex
	return tex
