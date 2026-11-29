class_name NoiseBar
extends Control
## HUD noise meter. Plug and play: add under your HUD CanvasLayer; it finds Finn by itself.
## The bar is Finn's noise LEVEL (0-100%): footsteps push it up to their steady loudness, loud
## actions (wrench swing, looting, doors) make it jump, and it lingers before fading.
## Zombies hear Finn within the radius shown on the right, so a full bar = door-break loud.

enum HudCorner { TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT }

@export var corner: HudCorner = HudCorner.TOP_RIGHT
## Distance from the screen edge, in viewport pixels (the game is 320x180).
@export var margin := Vector2(6.0, 6.0)
@export var bar_size := Vector2(64.0, 6.0)
@export var show_label := true
@export var label_text := "NOISE"
@export var label_size := 7
## Show how far zombies can hear Finn right now ("9 m").
@export var show_radius_text := true
## Small marks where walking and sprinting settle (off: they make it look like a speed meter).
@export var show_ticks := false
@export var color_quiet := Color(0.3, 0.85, 0.4)
@export var color_mid := Color(0.95, 0.85, 0.2)
@export var color_loud := Color(0.95, 0.2, 0.15)
## Smoothing of the displayed value, in % per second.
@export var smoothing_speed := 400.0

var _player: Node
var _shown_pct := 0.0
var _flash := 0.0
var _radius_m := 0.0
var _walk_pct := 0.0
var _sprint_pct := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := bar_size.y + (float(label_size) + 2.0 if show_label else 0.0)
	custom_minimum_size = Vector2(bar_size.x, h)
	size = custom_minimum_size


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player != null:
			_read_balance()
	var target := 0.0
	if _player != null and _player.has_method("get_noise_pct"):
		target = float(_player.call("get_noise_pct"))
		_radius_m = float(_player.call("get_noise_radius_m"))
	# A sudden jump (wrench swing, door) flashes the bar.
	if target - _shown_pct > 6.0:
		_flash = 1.0
	_flash = move_toward(_flash, 0.0, 3.0 * delta)
	_shown_pct = move_toward(_shown_pct, target, smoothing_speed * delta)
	_place()
	queue_redraw()


func _read_balance() -> void:
	var bal: Balance = _player.get("balance") as Balance
	if bal == null:
		return
	var full: float = maxf(bal.door_break_noise_radius_m, 1.0)
	_walk_pct = bal.walk_noise_radius_m / full * 100.0
	_sprint_pct = bal.sprint_noise_radius_m / full * 100.0


func _place() -> void:
	var vp := get_viewport_rect().size
	# Inside a scaled CanvasLayer (the HUD) the usable size is smaller by the layer scale.
	var local := get_canvas_transform().affine_inverse().basis_xform(vp)
	vp = Vector2(absf(local.x), absf(local.y))
	var x := margin.x
	var y := margin.y
	if corner == HudCorner.TOP_RIGHT or corner == HudCorner.BOTTOM_RIGHT:
		x = vp.x - size.x - margin.x
	if corner == HudCorner.BOTTOM_LEFT or corner == HudCorner.BOTTOM_RIGHT:
		y = vp.y - size.y - margin.y
	position = Vector2(x, y)


func _draw() -> void:
	var top := 0.0
	if show_label:
		var font: Font = UiFont.regular()
		var base := float(label_size)
		draw_string(font, Vector2(0.0, base), label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_size, Color(1, 1, 1, 0.75))
		if show_radius_text:
			draw_string(font, Vector2(0.0, base), "%.0f m" % _radius_m,
					HORIZONTAL_ALIGNMENT_RIGHT, bar_size.x, label_size, Color(1, 1, 1, 0.75))
		top = base + 2.0
	var frac := clampf(_shown_pct / 100.0, 0.0, 1.0)
	var rect := Rect2(0.0, top, bar_size.x, bar_size.y)
	draw_rect(rect, Color(0, 0, 0, 0.6))
	var col := color_quiet.lerp(color_mid, clampf(frac * 2.0, 0.0, 1.0))
	if frac > 0.5:
		col = color_mid.lerp(color_loud, (frac - 0.5) * 2.0)
	if frac > 0.0:
		var fill := Rect2(rect.position, Vector2(bar_size.x * frac, bar_size.y))
		draw_rect(fill, col)
		if _flash > 0.0:
			draw_rect(fill, Color(1, 1, 1, _flash * 0.5))
	draw_rect(rect, Color(1, 1, 1, 0.5), false, 1.0)
	if show_ticks:
		for pct in [_walk_pct, _sprint_pct]:
			if float(pct) > 0.0:
				var tx := bar_size.x * clampf(float(pct) / 100.0, 0.0, 1.0)
				draw_line(Vector2(tx, top), Vector2(tx, top + bar_size.y), Color(1, 1, 1, 0.8), 1.0)
