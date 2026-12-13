class_name Inventory
extends Node
## Grid inventory (Resident Evil 4 style) plus four equipment slots.
## Created by the Player in code (player.inventory). Items occupy tiles of the bag grid; the bag can
## be upgraded to a bigger grid. Stackable items share one placed entry with a count.

signal changed

const SLOT_NAMES: Array[String] = ["weapon", "armor", "head", "accessory"]
## Bag sizes as (columns, rows). Level 0 is the starting bag; the trader sells upgrades.
const BAG_LEVELS: Array[Vector2i] = [Vector2i(6, 4), Vector2i(8, 4), Vector2i(8, 6)]
const MAX_COLS := 8
const MAX_ROWS := 6

var bag_level := 0
var cols := 6
var rows := 4
## Placed items: {"uid": int, "id": String, "count": int, "x": int, "y": int, "rot": bool}
var slots: Array[Dictionary] = []
## Equipment: slot name -> item id.
var equipped: Dictionary = {}
## Old scripts read "capacity": number of tiles in the bag.
var capacity: int:
	get:
		return cols * rows
	set(_value):
		pass

var _next_uid := 1


func _ready() -> void:
	_set_bag_level(0)
	# Starting loadout (a saved run overrides this through load_state).
	if equipped.is_empty():
		equipped["weapon"] = "wrench"


# ------------------------------------------------------------------ Queries
func dims_of(id: String, rot: bool) -> Vector2i:
	var s := ItemDB.size_of(id)
	return Vector2i(s.y, s.x) if rot else s


func size_of_entry(e: Dictionary) -> Vector2i:
	return dims_of(str(e["id"]), bool(e.get("rot", false)))


func entry_at(x: int, y: int) -> Dictionary:
	for e in slots:
		var s := size_of_entry(e)
		if x >= int(e["x"]) and x < int(e["x"]) + s.x and y >= int(e["y"]) and y < int(e["y"]) + s.y:
			return e
	return {}


func overlapping(id: String, x: int, y: int, rot: bool, ignore_uid: int = -1) -> Array[Dictionary]:
	var d := dims_of(id, rot)
	var out: Array[Dictionary] = []
	for e in slots:
		if int(e["uid"]) == ignore_uid:
			continue
		var s := size_of_entry(e)
		if x < int(e["x"]) + s.x and x + d.x > int(e["x"]) and y < int(e["y"]) + s.y and y + d.y > int(e["y"]):
			out.append(e)
	return out


func fits_bounds(id: String, x: int, y: int, rot: bool) -> bool:
	var d := dims_of(id, rot)
	return x >= 0 and y >= 0 and x + d.x <= cols and y + d.y <= rows


func can_place(id: String, x: int, y: int, rot: bool, ignore_uid: int = -1) -> bool:
	return fits_bounds(id, x, y, rot) and overlapping(id, x, y, rot, ignore_uid).is_empty()


## First free spot (top-left first), also trying the rotated item. {} when the bag is full.
func find_space(id: String) -> Dictionary:
	var s := ItemDB.size_of(id)
	for rot in [false, true]:
		if rot and s.x == s.y:
			continue
		for y in rows:
			for x in cols:
				if can_place(id, x, y, rot):
					return {"x": x, "y": y, "rot": rot}
	return {}


func count_of(id: String) -> int:
	var total := 0
	for e in slots:
		if e["id"] == id:
			total += int(e["count"])
	return total


func has_item(id: String, amount: int = 1) -> bool:
	return count_of(id) >= amount


# ------------------------------------------------------------------ Adding and removing
## Adds items: fills existing stacks first, then uses free tiles. Returns how many did NOT fit.
func add_item(id: String, amount: int = 1) -> int:
	var stack_max := ItemDB.stack_size(id)
	var remaining := amount
	for e in slots:
		if remaining <= 0:
			break
		if e["id"] == id and int(e["count"]) < stack_max:
			var add := mini(stack_max - int(e["count"]), remaining)
			e["count"] = int(e["count"]) + add
			remaining -= add
	while remaining > 0:
		var spot := find_space(id)
		if spot.is_empty():
			break
		var add := mini(stack_max, remaining)
		slots.append(_make_entry(id, add, int(spot["x"]), int(spot["y"]), bool(spot["rot"])))
		remaining -= add
	if remaining != amount:
		changed.emit()
	return remaining


## Removes items from the bag. Returns false (and removes nothing) if there are not enough.
func remove_item(id: String, amount: int = 1) -> bool:
	if count_of(id) < amount:
		return false
	var remaining := amount
	var i := slots.size() - 1
	while i >= 0 and remaining > 0:
		if slots[i]["id"] == id:
			var take := mini(int(slots[i]["count"]), remaining)
			slots[i]["count"] = int(slots[i]["count"]) - take
			remaining -= take
			if int(slots[i]["count"]) <= 0:
				slots.remove_at(i)
		i -= 1
	changed.emit()
	return true


## Uses up one unit of a stack (a consumable). Removes the entry when it is empty.
func consume_one(uid: int) -> void:
	for i in slots.size():
		if int(slots[i]["uid"]) == uid:
			slots[i]["count"] = int(slots[i]["count"]) - 1
			if int(slots[i]["count"]) <= 0:
				slots.remove_at(i)
			changed.emit()
			return


## Lifts an entry out of the bag (used while the player carries it in the inventory screen).
func take_entry(uid: int) -> Dictionary:
	for i in slots.size():
		if int(slots[i]["uid"]) == uid:
			var e := slots[i]
			slots.remove_at(i)
			changed.emit()
			return e
	return {}


## Puts an entry (from take_entry, or a fresh {"id", "count"}) at a spot. False if it does not fit.
func place_entry(entry: Dictionary, x: int, y: int, rot: bool) -> bool:
	var id := str(entry["id"])
	if not can_place(id, x, y, rot):
		return false
	var e := entry.duplicate()
	if not e.has("uid"):
		e["uid"] = _next_uid
		_next_uid += 1
	e["x"] = x
	e["y"] = y
	e["rot"] = rot
	slots.append(e)
	changed.emit()
	return true


# ------------------------------------------------------------------ Equipment
func equipped_id(slot: String) -> String:
	return str(equipped.get(slot, ""))


func set_equipped(slot: String, id: String) -> void:
	if id == "":
		equipped.erase(slot)
	else:
		equipped[slot] = id
	changed.emit()


## Equips a bag item, swapping out what is in the slot. Returns "" on success, else a message.
func quick_equip(uid: int) -> String:
	var entry: Dictionary = {}
	for e in slots:
		if int(e["uid"]) == uid:
			entry = e
	if entry.is_empty():
		return "Nothing there."
	var id := str(entry["id"])
	var slot := ItemDB.slot_of(id)
	if slot == "":
		return "That cannot be equipped."
	var old := equipped_id(slot)
	var ex := int(entry["x"])
	var ey := int(entry["y"])
	slots.erase(entry)
	if old != "":
		if can_place(old, ex, ey, false):
			slots.append(_make_entry(old, 1, ex, ey, false))
		else:
			var spot := find_space(old)
			if spot.is_empty():
				slots.append(entry)
				return "No room to swap."
			slots.append(_make_entry(old, 1, int(spot["x"]), int(spot["y"]), bool(spot["rot"])))
	equipped[slot] = id
	changed.emit()
	return ""


## Weapons Finn has (equipped or in the bag), in the order ItemDB defines them.
func owned_weapons() -> Array[String]:
	var out: Array[String] = []
	for id in ItemDB.weapon_ids():
		if equipped_id("weapon") == id or count_of(id) > 0:
			out.append(id)
	return out


## Equips a weapon by id (from the bag). Returns "" on success, else a message.
func equip_weapon(id: String) -> String:
	if equipped_id("weapon") == id:
		return ""
	for e in slots:
		if e["id"] == id:
			return quick_equip(int(e["uid"]))
	return "That weapon is not in the bag."


## Moves an equipped item into the bag. Returns "" on success, else a message.
func unequip(slot: String) -> String:
	var id := equipped_id(slot)
	if id == "":
		return ""
	var spot := find_space(id)
	if spot.is_empty():
		return "The bag is full."
	slots.append(_make_entry(id, 1, int(spot["x"]), int(spot["y"]), bool(spot["rot"])))
	equipped.erase(slot)
	changed.emit()
	return ""


## Sum of one stat over everything equipped (for example "damage_reduction").
func equip_sum(stat: String) -> float:
	var total := 0.0
	for slot in equipped:
		total += float(ItemDB.stats_of(str(equipped[slot])).get(stat, 0.0))
	return total


## Product of one multiplier stat over everything equipped (for example "footstep_noise_mult").
func equip_mult(stat: String) -> float:
	var m := 1.0
	for slot in equipped:
		m *= float(ItemDB.stats_of(str(equipped[slot])).get(stat, 1.0))
	return m


# ------------------------------------------------------------------ Bag upgrades
func can_upgrade_bag() -> bool:
	return bag_level < BAG_LEVELS.size() - 1


func upgrade_bag() -> bool:
	if not can_upgrade_bag():
		return false
	_set_bag_level(bag_level + 1)
	changed.emit()
	return true


# ------------------------------------------------------------------ Saving (RunState)
func load_state(items: Array, equip: Dictionary, level: int) -> void:
	_set_bag_level(level)
	slots.clear()
	_next_uid = 1
	for e in items:
		var d: Dictionary = (e as Dictionary).duplicate(true)
		if not d.has("uid"):
			d["uid"] = _next_uid
		_next_uid = maxi(_next_uid, int(d["uid"]) + 1)
		slots.append(d)
	equipped = equip.duplicate(true)
	changed.emit()


func _set_bag_level(level: int) -> void:
	bag_level = clampi(level, 0, BAG_LEVELS.size() - 1)
	cols = BAG_LEVELS[bag_level].x
	rows = BAG_LEVELS[bag_level].y


func _make_entry(id: String, count: int, x: int, y: int, rot: bool) -> Dictionary:
	var e := {"uid": _next_uid, "id": id, "count": count, "x": x, "y": y, "rot": rot}
	_next_uid += 1
	return e
