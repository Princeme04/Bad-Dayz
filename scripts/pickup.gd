class_name Pickup
extends Area2D
## Item lying on the floor (e.g. dropped because the bag was full).
## Picked up automatically when the player touches it AND has room.

var item_id := ""
var count := 1

var _t := 0.0
var _check := 0.0


static func spawn(parent: Node, pos: Vector2, id: String, amount: int) -> Pickup:
	var p := Pickup.new()
	p.item_id = id
	p.count = amount
	p.collision_layer = 0
	p.collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 14)
	shape.shape = rect
	shape.position = Vector2(0, -7)
	p.add_child(shape)
	p.top_level = true          # position below is global
	p.position = pos
	parent.add_child.call_deferred(p)
	return p


func _physics_process(delta: float) -> void:
	_t += delta
	_check -= delta
	if _check <= 0.0:
		_check = 0.2
		for body in get_overlapping_bodies():
			if not body.is_in_group("player"):
				continue
			var inv = body.get("inventory")
			if inv == null:
				continue
			var before := count
			var left: int = inv.add_item(item_id, count)
			count = left
			if left < before and body.has_method("play_sfx"):
				body.play_sfx("pickup")
			if count <= 0:
				queue_free()
				return
	queue_redraw()


func _draw() -> void:
	var off := sin(_t * 4.0) * 1.5
	var tex := ItemDB.icon_of(item_id)
	if tex != null:
		var k := minf(14.0 / tex.get_width(), 14.0 / tex.get_height())
		var sz := tex.get_size() * k
		draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, -sz.y - 2.0 + off), sz), false)
		return
	var r := Rect2(-4, -10 + off, 8, 8)
	draw_rect(r, ItemDB.color_of(item_id))
	draw_rect(r, Color.BLACK, false, 1.0)
