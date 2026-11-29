class_name LootContainer
extends Node2D
## Searchable desk / cabinet / crate. Origin = bottom-centre (place it on the floor).
## No child nodes needed: it draws itself.

@export var container_name := "Meja kantor"
@export var size_px := Vector2(18, 12)
## If set, the container always gives this item (use for keycards / story items).
@export var guaranteed_item := ""
@export var guaranteed_count := 1

## Crates and desks block light (adds a LightOccluder2D).
@export var blocks_light := true

var searched := false
var highlighted := false


func _ready() -> void:
	add_to_group("interactables")
	if blocks_light:
		var poly := OccluderPolygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(-size_px.x / 2.0, -size_px.y), Vector2(size_px.x / 2.0, -size_px.y),
			Vector2(size_px.x / 2.0, 0.0), Vector2(-size_px.x / 2.0, 0.0)])
		var occ := LightOccluder2D.new()
		occ.occluder = poly
		add_child(occ)


# ---- interactable interface (used by Interactor) ----
func is_available() -> bool:
	return not searched


func can_interact(_player) -> bool:
	return true


func get_hold_time(b) -> float:
	return b.loot_search_time


func has_search_noise() -> bool:
	return true


func get_prompt(_player) -> String:
	return "[E] Search"


func finish(player, interactor) -> void:
	var loot := roll_loot(player.balance)
	var spot := global_position
	mark_searched()
	interactor.give_items(loot, spot)


func set_highlight(on: bool) -> void:
	highlighted = on
	queue_redraw()


func mark_searched() -> void:
	searched = true
	highlighted = false
	queue_redraw()


## Loot table from GDD Table 3.2 (values come from Balance). Returns [{"id","count"}].
func roll_loot(b: Balance) -> Array:
	if guaranteed_item != "":
		return [{"id": guaranteed_item, "count": guaranteed_count}]
	var r := randf()
	if r < b.loot_chance_buff:
		return [{"id": ItemDB.BUFF_ITEMS[randi() % ItemDB.BUFF_ITEMS.size()], "count": 1}]
	r -= b.loot_chance_buff
	if r < b.loot_chance_scrap:
		return [{"id": "scrap", "count": randi_range(b.loot_scrap_min, b.loot_scrap_max)}]
	r -= b.loot_chance_scrap
	if r < b.loot_chance_bandage:
		return [{"id": "bandage", "count": 1}]
	r -= b.loot_chance_bandage
	if r < b.loot_chance_wrench_part:
		return [{"id": "wrench_part", "count": 1}]
	r -= b.loot_chance_wrench_part
	if r < b.loot_chance_battery:
		return [{"id": "battery", "count": 1}]
	return []   # empty


func _draw() -> void:
	var rect := Rect2(-size_px.x / 2.0, -size_px.y, size_px.x, size_px.y)
	var fill := Color(0.28, 0.2, 0.14) if searched else Color(0.5, 0.36, 0.22)
	draw_rect(rect, fill)
	draw_rect(rect, Color(0, 0, 0, 0.7), false, 1.0)
	if highlighted:
		draw_rect(rect.grow(1.0), Color(0.2, 1.0, 0.3), false, 1.0)
