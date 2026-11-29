class_name AlarmTrigger
extends Area2D
## Floor-2 bottleneck: the first time the player enters, a building alarm sounds.
## It pulses loud noise so zombies converge. Origin = bottom-centre.

@export var size_px := Vector2(48, 64)
@export var duration := 12.0
@export var radius_m := 30.0
@export var gain_per_pulse := 50.0
@export var pulse_interval := 1.0

var _active := false
var _done := false
var _left := 0.0
var _pulse := 0.0
var _t := 0.0
var _overlay: ColorRect
var _layer: CanvasLayer


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size_px
	shape.shape = r
	shape.position = Vector2(0, -size_px.y / 2.0)
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	_active = true
	_left = duration
	_pulse = 0.0
	_layer = CanvasLayer.new()
	_layer.layer = 5
	_overlay = ColorRect.new()
	_overlay.color = Color(1, 0, 0, 0.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_overlay)
	add_child(_layer)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_left -= delta
	_pulse -= delta
	_t += delta
	if _pulse <= 0.0:
		_pulse = pulse_interval
		get_tree().call_group("hearers", "hear_noise", self, radius_m * 16.0, gain_per_pulse)
	_overlay.color.a = 0.07 + 0.07 * sin(_t * 8.0)
	if _left <= 0.0:
		_active = false
		_layer.queue_free()
