class_name BuffManager
extends Node
## Active timed buffs of the player (player.buffs). Pauses together with the game.
## Other scripts only ask: buffs.mult("stamina_regen_mult"), buffs.has("chem_light").

signal changed

var player: Node
var _active: Dictionary = {}   # buff id -> seconds left


## Uses a buff (from a consumable). Using it again refreshes the timer.
func apply(id: String) -> void:
	var d: Dictionary = BuffDB.BUFFS.get(id, {})
	if d.is_empty() or player == null:
		return
	if d.has("cure_infection"):
		player.cure_infection(float(d["cure_infection"]))
	if d.get("refill_stamina", false):
		player.call("_set_stamina", player.balance.player_max_stamina)
	_active[id] = float(d["duration"])
	changed.emit()


func has(id: String) -> bool:
	return _active.has(id)


## Product of one stat over every active buff (1.0 when nothing changes it).
func mult(stat: String) -> float:
	var m := 1.0
	for id in _active:
		m *= float(BuffDB.BUFFS[id].get("stats", {}).get(stat, 1.0))
	return m


## For the HUD: [{"id", "short", "color", "bad", "left"}] in the order they were used.
func active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in _active:
		var d: Dictionary = BuffDB.BUFFS[id]
		out.append({"id": id, "short": d.get("short", "?"), "color": d.get("color", Color.WHITE),
				"bad": bool(d.get("bad", false)), "left": float(_active[id])})
	return out


func clear() -> void:
	_active.clear()
	changed.emit()


func _process(delta: float) -> void:
	if _active.is_empty():
		return
	var ended: Array[String] = []
	for id in _active.keys():
		_active[id] = float(_active[id]) - delta
		if float(_active[id]) <= 0.0:
			ended.append(id)
	for id in ended:
		_expire(id)


func _expire(id: String) -> void:
	_active.erase(id)
	var d: Dictionary = BuffDB.BUFFS[id]
	if d.has("end_damage") and player != null and not bool(player.get("is_dead")):
		player.hp = maxf(player.hp - float(d["end_damage"]), 1.0)
		player.hp_changed.emit(player.hp, player.balance.player_max_hp)
	if d.has("then") and BuffDB.has(str(d["then"])):
		_active[str(d["then"])] = float(BuffDB.BUFFS[str(d["then"])]["duration"])
	changed.emit()
