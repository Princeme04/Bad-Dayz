class_name Level
extends Node2D
## Base class for greybox floors. A floor script extends this, sets its size in _init()
## and describes the layout in _layout() with the add_* helpers (all x values in TILES, 1 tile = 16 px).
## Builds the player, HUD, solid blocks, camera limits and a title card at runtime,
## so a floor scene is just a Node2D with a floor script attached.

const T := 16.0
const GROUND := 10          # row of the walkable surface
const CEIL := 3             # ceiling is rows 0..2
const HEIGHT_TILES := 12
const PLAYER_SCENE := "res://scenes/player.tscn"
const ZOMBIE_SCENE := "res://scenes/zombie.tscn"
const HUD_SCRIPT := "res://scripts/hud.gd"

const C_WALL := Color(0.16, 0.16, 0.2)
const C_FLOOR := Color(0.2, 0.2, 0.25)
const C_DESK := Color(0.32, 0.26, 0.2)

@export var floor_name := "Lantai"
@export var width_tiles := 64
@export var player_start_tile := 3
@export_file("*.tscn") var first_scene := "res://scenes/floor_1.tscn"
@export var ambient := Color(0.72, 0.72, 0.82)

var player
var balance: Balance
var _zombie_scene: PackedScene


## Floors override this.
func _layout() -> void:
	pass


func _ready() -> void:
	_zombie_scene = load(ZOMBIE_SCENE)
	_spawn_player()
	_make_environment()
	_layout()
	_add_hud()
	_camera_limits()
	_show_title()
	await get_tree().process_frame
	RunState.checkpoint(player)      # snapshot at floor entry (also used after death)
	_print_loot_summary()


func win() -> void:
	player.input_locked = true
	var e := EndScreen.new()
	e.restart_scene = first_scene
	add_child(e)


# ------------------------------------------------------------------ Building blocks
func solid(tx: float, ty: float, tw: float, th: float, color: Color = C_WALL) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(tx, ty) * T
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = -1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tw, th) * T
	shape.shape = rect
	shape.position = rect.size / 2.0
	body.add_child(shape)
	var vis := ColorRect.new()
	vis.size = rect.size
	vis.color = color
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(vis)
	add_child(body)
	return body


## Low obstacle (desk / generator / cubicle wall), 2 tiles high: the player can jump it.
func add_desk(x: float, w: float = 1.0) -> void:
	solid(x, GROUND - 2, w, 2, C_DESK)


## Full wall column from ceiling to floor (no opening).
func add_wall(x: float) -> void:
	solid(x, CEIL, 1, GROUND - CEIL)


## Opening 1 tile wide and 3 tiles high in a wall.
func add_doorway(x: float) -> void:
	solid(x, CEIL, 1, GROUND - 3 - CEIL)


func add_door(x: float, kind: Door.Kind, card: String = "keycard_1") -> Door:
	add_doorway(x)
	var d := Door.new()
	d.kind = kind
	d.keycard_id = card
	d.position = Vector2(x * T + T / 2.0, GROUND * T)
	add_child(d)
	return d


func add_container(x: float, cname: String = "Meja kantor", g_item: String = "", g_count: int = 1) -> LootContainer:
	var c := LootContainer.new()
	c.container_name = cname
	c.guaranteed_item = g_item
	c.guaranteed_count = g_count
	c.position = Vector2(x * T + T / 2.0, GROUND * T)
	add_child(c)
	return c


func add_zombie(x: float, urban: bool = false, patrol_tiles: float = 3.0) -> Zombie:
	var z := _zombie_scene.instantiate() as Zombie
	z.is_urban = urban
	z.patrol_distance_px = patrol_tiles * T
	z.balance = balance                     # same tuning resource as the player
	z.position = Vector2(x * T + T / 2.0, GROUND * T - 12.0)
	add_child(z)
	return z


func add_trader(x: float) -> Trader:
	var t := Trader.new()
	t.position = Vector2(x * T + T / 2.0, GROUND * T)
	add_child(t)
	return t


func add_exit(x: float, next_scene: String, card: String = "", label: String = "Tangga darurat") -> ExitDoor:
	var e := ExitDoor.new()
	e.next_scene = next_scene
	e.required_card = card
	e.label = label
	e.position = Vector2(x * T + T / 2.0, GROUND * T)
	add_child(e)
	return e


func add_alarm(x0: float, x1: float) -> AlarmTrigger:
	var a := AlarmTrigger.new()
	a.size_px = Vector2((x1 - x0) * T, 64)
	a.position = Vector2((x0 + x1) / 2.0 * T, GROUND * T)
	add_child(a)
	return a


func add_checkpoint(x0: float, x1: float) -> CheckpointZone:
	var c := CheckpointZone.new()
	c.size_px = Vector2((x1 - x0) * T, 48)
	c.position = Vector2((x0 + x1) / 2.0 * T, GROUND * T)
	add_child(c)
	return c


# ------------------------------------------------------------------ Setup
func _spawn_player() -> void:
	player = (load(PLAYER_SCENE) as PackedScene).instantiate()
	player.position = Vector2(player_start_tile * T + T / 2.0, GROUND * T - 12.0)
	add_child(player)
	balance = player.balance


func _make_environment() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.09)
	bg.size = Vector2(width_tiles * T, HEIGHT_TILES * T)
	bg.z_index = -100
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var mod := CanvasModulate.new()
	mod.color = ambient
	add_child(mod)
	solid(0, GROUND, width_tiles, 2, C_FLOOR)
	solid(0, 0, width_tiles, CEIL, C_WALL)
	solid(-1, 0, 1, HEIGHT_TILES, C_WALL)
	solid(width_tiles, 0, 1, HEIGHT_TILES, C_WALL)


func _add_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(load(HUD_SCRIPT))
	add_child(hud)


func _camera_limits() -> void:
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(width_tiles * T)
	cam.limit_bottom = int(HEIGHT_TILES * T)


func _show_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var l := Label.new()
	l.text = floor_name
	l.position = Vector2(12, 10)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	layer.add_child(l)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(layer.queue_free)


## Prints the expected loot of this floor so you can balance it (see Output panel).
func _print_loot_summary() -> void:
	var count := 0
	var scrap := 0.0
	var bandages := 0.0
	var avg_scrap := (balance.loot_scrap_min + balance.loot_scrap_max) / 2.0
	for n in get_tree().get_nodes_in_group("interactables"):
		var c := n as LootContainer
		if c == null:
			continue
		count += 1
		match c.guaranteed_item:
			"scrap": scrap += c.guaranteed_count
			"bandage": bandages += c.guaranteed_count
			"": 
				scrap += balance.loot_chance_scrap * avg_scrap
				bandages += balance.loot_chance_bandage
	print("[%s] containers: %d | expected scrap: %.1f | expected bandages: %.1f" % [
			floor_name, count, scrap, bandages])
