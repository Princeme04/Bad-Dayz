class_name CheckpointZone
extends Area2D
## Safe-zone save point: entering it stores inventory / HP (RunState). Origin = bottom-centre.

@export var size_px := Vector2(64, 48)

var _used := false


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
	if _used or not body.is_in_group("player"):
		return
	_used = true
	RunState.checkpoint(body)
	var it := body.get_node_or_null("Interactor")
	if it != null:
		it.popup("Progres tersimpan", Color(0.5, 1.0, 0.6), 0)
