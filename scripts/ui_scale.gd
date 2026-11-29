class_name UiScale
extends RefCounted
## The HUD and menus are designed for a 320x180 screen. When the game window is bigger
## (for example 1280x720) they are scaled up by a whole number, so they never look tiny.
## With the project stretch mode set to a 320x180 viewport the factor is simply 1.

const DESIGN_HEIGHT := 180.0


static func factor() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 1.0
	var h: float = tree.root.get_visible_rect().size.y
	return maxf(1.0, floorf(h / DESIGN_HEIGHT))


## Screen size in "design pixels" (what a scaled layer sees as its own size).
static func design_size(vp: Viewport) -> Vector2:
	return vp.get_visible_rect().size / factor()


static func apply(layer: CanvasLayer) -> void:
	var f := factor()
	layer.scale = Vector2(f, f)
