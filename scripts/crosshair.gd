class_name Crosshair
extends CanvasLayer
## Crosshair at the mouse cursor (or in front of Finn when aiming with a gamepad stick). The
## system cursor is hidden while it is shown. The gap between the four ticks widens with Finn's
## noise level: sprinting and swinging make the aim sloppier and louder (acoustic pillar).
## Created by the Player in code.

@export var tick_length := 3.0
@export var min_gap := 1.5
@export var max_gap := 8.0
@export var color := Color(1.0, 1.0, 1.0, 0.9)
## How far in front of Finn the crosshair sits when he aims with a gamepad stick (pixels).
@export var pad_distance_px := 80.0

var player: Node
var _view: Control
var _gap := 1.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # restores the mouse cursor while paused
	layer = 12
	_view = Control.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.draw.connect(_on_draw)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _wanted() -> bool:
	if player == null or not is_instance_valid(player) or get_tree().paused:
		return false
	if bool(player.get("is_dead")) or bool(player.get("input_locked")):
		return false
	return str(player.get("aim_source")) != ""


func _process(delta: float) -> void:
	var shown := _wanted()
	_view.visible = shown
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if shown else Input.MOUSE_MODE_VISIBLE
	if not shown:
		return
	_view.size = get_viewport().get_visible_rect().size
	var noise: float = float(player.call("get_noise_pct")) / 100.0
	_gap = lerpf(_gap, lerpf(min_gap, max_gap, clampf(noise * 1.6, 0.0, 1.0)), minf(12.0 * delta, 1.0))
	_view.queue_redraw()


func _center() -> Vector2:
	if str(player.get("aim_source")) == "pad":
		var shoulder: Vector2 = (player as Node2D).global_position + Vector2(0.0, -6.0)
		var world: Vector2 = shoulder + (player.get("aim_dir") as Vector2) * pad_distance_px
		return get_viewport().get_canvas_transform() * world
	return get_viewport().get_mouse_position()


func _on_draw() -> void:
	if not _view.visible or player == null:
		return
	var f := UiScale.factor()
	var c := _center()
	var w := maxf(1.0, roundf(f * 0.5))
	var tick_len := tick_length * f
	var gap := _gap * f
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var a: Vector2 = c + dir * gap
		var b: Vector2 = c + dir * (gap + tick_len)
		_view.draw_line(a, b, Color(0, 0, 0, 0.8), w + 2.0)
		_view.draw_line(a, b, color, w)
	_view.draw_rect(Rect2(c - Vector2.ONE * w, Vector2.ONE * w * 2.0), Color(0, 0, 0, 0.8))
	_view.draw_rect(Rect2(c - Vector2.ONE * w * 0.5, Vector2.ONE * w), color)
