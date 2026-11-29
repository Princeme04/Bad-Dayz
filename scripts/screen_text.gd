class_name ScreenText
extends RefCounted
## Text that follows a world position but keeps the same size on screen, whatever the camera
## zoom is. (A Label or draw_string inside the world gets magnified by the camera zoom.)
## Put the labels in a CanvasLayer made with make_layer(), then call place() every frame.


## Layer 10 sits above the HUD but below the inventory (30) and menus. The inventory hides all
## layers in the group "screen_text" while it is open.
static func make_layer(host: Node, layer_index: int = 10) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	layer.add_to_group("screen_text")
	host.add_child(layer)
	return layer


static func make_label(font_px: int, color: Color = Color.WHITE) -> Label:
	# Floating text grows with the window, but at half the HUD's rate (7 px -> 14 px at 1280x720).
	var mult: float = maxf(1.0, UiScale.factor() * 0.5)
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiFont.regular())
	l.add_theme_font_size_override("font_size", roundi(font_px * mult))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", roundi(2.0 * mult))
	return l


## world position -> screen (viewport) position, following the camera and its zoom.
static func to_screen(node: CanvasItem, world: Vector2) -> Vector2:
	return node.get_viewport().get_canvas_transform() * world


## Centres the label above a world point. lift = extra screen pixels upward.
static func place(label: Label, node: CanvasItem, world: Vector2, lift: float = 0.0) -> void:
	var sz: Vector2 = label.get_minimum_size()
	label.position = to_screen(node, world) - Vector2(sz.x * 0.5, sz.y + lift)
