class_name Fx
extends RefCounted
## Small one-shot particle effects (blood, sparks). Everything is made in code and frees itself,
## so no scenes are needed. Call from anywhere with any node that is in the scene tree:
##   Fx.blood(self, global_position, dir, 8)    dir: -1 / +1 = sprays that way, 0 = upward
##   Fx.sparks(self, global_position, dir)      sparks plus a short warm light flash

const Z := 20


static func blood(host: Node, pos: Vector2, dir: float, amount: int = 8) -> void:
	_burst(host, pos, dir, amount, Color(0.6, 0.03, 0.03), 50.0, 130.0, 520.0, 0.55, 1.0, 2.2, 55.0)


static func sparks(host: Node, pos: Vector2, dir: float, amount: int = 8) -> void:
	_burst(host, pos, dir, amount, Color(1.0, 0.85, 0.4), 70.0, 170.0, 380.0, 0.28, 1.0, 1.6, 40.0)
	_flash(host, pos)


static func _burst(host: Node, pos: Vector2, dir: float, amount: int, color: Color,
		speed_min: float, speed_max: float, gravity: float, life: float,
		size_min: float, size_max: float, spread_deg: float) -> void:
	if host == null or not host.is_inside_tree():
		return
	var root: Node = host.get_tree().current_scene
	if root == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector2(dir * 0.8, -1.0).normalized() if dir != 0.0 else Vector2.UP
	p.spread = spread_deg if dir != 0.0 else 70.0
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.gravity = Vector2(0.0, gravity)
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	p.z_index = Z
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _flash(host: Node, pos: Vector2) -> void:
	var root: Node = host.get_tree().current_scene
	if root == null:
		return
	var l := PointLight2D.new()
	l.texture = FlashlightTexture.radial()
	l.texture_scale = 0.6
	l.color = Color(1.0, 0.85, 0.5)
	l.energy = 1.4
	root.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "energy", 0.0, 0.12)
	tw.tween_callback(l.queue_free)
