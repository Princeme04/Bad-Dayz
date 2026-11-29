class_name RunState
extends RefCounted
## Progress that survives scene changes (floor transitions) and death reloads.
## Uses static vars, so no autoload is needed.

static var has_snapshot := false
static var died := false
static var hp := 100.0
static var infection := 0.0
static var slots: Array[Dictionary] = []
static var wrench_damage_bonus := 0.0
static var wrench_stagger_bonus := 0.0
## Flashlight charge. -1 = nothing saved yet. Also saved at the moment of death, so dying
## does not refill the flashlight.
static var battery := -1.0
## Equipment and bag size, saved with the items.
static var equipped: Dictionary = {}
static var bag_level := 0


static func checkpoint(player) -> void:
	has_snapshot = true
	hp = player.hp
	infection = player.infection_pct
	slots.assign(player.inventory.slots.duplicate(true))
	wrench_damage_bonus = player.wrench_damage_bonus
	wrench_stagger_bonus = player.wrench_stagger_bonus
	battery = player.battery
	equipped = player.inventory.equipped.duplicate(true)
	bag_level = player.inventory.bag_level


static func apply_to(player) -> void:
	# The flashlight charge is restored even before the first checkpoint.
	if battery >= 0.0:
		player.battery = battery
		if died:
			player.battery = maxf(player.battery, player.balance.flashlight_battery_max
					* player.balance.respawn_min_battery_pct / 100.0)
	if not has_snapshot:
		died = false
		return
	player.hp = hp
	player.infection_pct = infection
	player.inventory.load_state(slots, equipped, bag_level)
	player.wrench_damage_bonus = wrench_damage_bonus
	player.wrench_stagger_bonus = wrench_stagger_bonus
	if died:
		# After a death, never restart nearly dead / nearly infected (placeholders in Balance)
		player.hp = maxf(player.hp, player.balance.player_max_hp * player.balance.respawn_min_hp_fraction)
		player.infection_pct = minf(player.infection_pct, player.balance.respawn_max_infection)
		died = false
	player.inventory.changed.emit()


static func reset() -> void:
	has_snapshot = false
	died = false
	slots.clear()
	wrench_damage_bonus = 0.0
	wrench_stagger_bonus = 0.0
	battery = -1.0
	equipped = {}
	bag_level = 0
