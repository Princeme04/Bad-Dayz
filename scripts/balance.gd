class_name Balance
extends Resource
## All tuning numbers live here (GDD Tables 3.1-3.5).
## Save an instance as res://resources/balance.tres and edit values in the Inspector.

@export_group("Player")
@export var player_max_hp := 100.0
@export var player_max_stamina := 100.0
@export var crouch_speed_m := 1.2
@export var walk_speed_m := 2.8
@export var player_run_speed := 4.8      # m/s (sprint)
@export var inventory_capacity := 12

@export_group("Stamina")
@export var sprint_stamina_cost := 10.0   # per second
@export var stamina_recharge_rate := 20.0 # per second
@export var stamina_recharge_delay := 1.0 # seconds of no activity first
@export var sprint_unlock_threshold := 15.0

@export_group("Infection")
# NOTE: the GDD gives no number for this, so 25 (4 bites = infected) is a placeholder.
@export var infection_per_bite := 25.0

@export_group("Wrench (Table 3.1)")
@export var wrench_base_damage := 25.0
@export var stamina_cost_swing := 30.0
@export var stagger_duration_seconds := 1.2
@export var wrench_windup := 0.12      # GDD says 0.25; shortened for feel (update Table 3.1)
@export var wrench_active := 0.12
@export var wrench_recovery := 0.3
@export_subgroup("Exhausted swing")
@export var exhausted_speed_scale := 0.5       # 50% speed -> every phase takes 2x as long
@export var exhausted_swing_damage := 10.0
@export var exhausted_stagger_duration := 0.4
@export_subgroup("Feel")
@export var attack_move_multiplier := 0.3      # walking speed while swinging (my placeholder)
@export var attack_buffer_time := 0.15         # press slightly early during recovery = queued swing
@export var screen_shake_intensity := 2.0
@export var screen_shake_duration := 0.1
@export var attack_lunge_speed := 90.0        # px/s forward push when the hit becomes active
@export var hit_stop_seconds := 0.05           # brief freeze on a landed hit
@export var windup_flash_alpha := 0.35         # dim telegraph during windup

@export_group("Enemies (Step 4)")
@export var zombie_base_hp := 60.0
@export var urban_zombie_hp := 120.0
@export var zombie_hit_damage := 20.0
@export_subgroup("Zombie behaviour (placeholders until Step 5 acoustics)")
@export var zombie_speed_m := 2.5              # GDD: 2.5 m/s
@export var zombie_sight_range_m := 7.0
@export var zombie_lose_range_m := 11.0
@export var zombie_attack_range_m := 1.0
@export var zombie_attack_windup := 0.5        # dodge window
@export var zombie_attack_cooldown := 1.0
@export var zombie_knockback := 90.0

@export_group("Acoustics (Table 3.3)")
@export var crouch_noise_radius_m := 0.5
@export var walk_noise_radius_m := 4.5
@export var sprint_noise_radius_m := 11.0
@export var door_break_noise_radius_m := 16.0   # not used until doors exist
@export var detection_fill_rate := 40.0         # %/s while noise overlaps an enemy
@export var wall_noise_damping := 0.5           # radius multiplier when a wall is in between (GDD: 50%)
@export_subgroup("Placeholders (not in GDD)")
@export var wrench_swing_noise_radius_m := 8.0
@export var burst_detection_gain := 100.0       # one-shot loud noise = instant alert
# Noise level (the NoiseBar): 100% of the bar = door_break_noise_radius_m. The walk / sprint / crouch
# radii above are the STEADY level of each movement; bursts push the level higher and it lingers.
@export var noise_rise_per_sec := 80.0           # %/s while climbing to the steady level of the movement
@export var noise_decay_per_sec := 18.0          # %/s fall-off once the noise stops
@export var noise_linger_seconds := 0.5          # the level holds this long before it starts to fall
@export var noise_still_decay_mult := 1.6        # standing still / crouching quiets down faster
@export var noise_burst_factor := 0.6            # a burst of R metres adds R / full * 100 * this (%)
@export var noise_min_audible_pct := 2.0         # below this the player makes no sound at all
# Floor material changes how loud footsteps are (placeholders; needs the "surface" tile tag).
@export var surface_noise_mult_metal := 1.3
@export var surface_noise_mult_concrete := 1.0
@export var surface_noise_mult_carpet := 0.6
@export var detection_decay_rate := 15.0        # %/s when nothing is sensed
@export var investigate_threshold := 20.0       # meter >= this: zombie walks to the sound
@export var chase_lose_threshold := 30.0        # meter < this while chasing: gives up, investigates
@export var zombie_investigate_wait := 2.0
@export var zombie_cone_half_angle_deg := 40.0
@export var sight_fill_rate := 80.0             # %/s while the player is inside the vision cone
@export var crouch_sight_multiplier := 0.5      # crouching halves the sight range

@export_group("Looting (Table 3.2)")
@export var loot_search_time := 1.5
@export var loot_noise_radius_m := 4.0
@export var loot_noise_interval := 0.5
@export var loot_chance_scrap := 0.34          # was 0.40; 0.06 now goes to buff items
@export var loot_chance_buff := 0.06
@export var loot_chance_bandage := 0.30
@export var loot_chance_wrench_part := 0.20
@export var loot_chance_battery := 0.08          # taken from the GDD's 10% empty slot (2% stays empty)
@export var loot_scrap_min := 1
@export var loot_scrap_max := 3
@export_subgroup("Placeholders (not in GDD)")
@export var interact_range_m := 1.5
@export var bandage_use_time := 2.0             # applying a bandage is NOT instant (design pillar 1)
@export var bandage_heal := 30.0                # GDD: +30 HP

@export_group("Barter (Table 3.4)")
@export var scrap_to_bandage_ratio := 5
@export var wrench_upgrade_cost := 12
@export var wrench_upgrade_damage := 10.0
@export var wrench_upgrade_stagger := 1.5
@export var keycard2_cost := 20
@export var vendor_safe_distance_m := 5.0
@export_subgroup("Placeholders (not in GDD)")
@export var trader_talk_range_m := 2.0

@export_group("Levels (Step 8)")
@export var urban_zombie_speed_m := 3.5         # placeholder: faster than a normal zombie (2.5)
@export var zombie_vault_speed := 280.0         # px/s upward kick to climb a 2-tile desk
@export var zombie_vault_cooldown := 1.2        # desks slow zombies down
@export var respawn_min_hp_fraction := 0.5      # after death you restart with at least this much HP
@export var respawn_max_infection := 50.0       # ...and at most this much infection
@export var respawn_min_battery_pct := 25.0     # ...and the flashlight has at least this much charge
# Inventory and equipment (placeholders, not in the GDD)
@export var fist_damage := 8.0                  # nothing equipped in the weapon slot
@export var fist_stagger := 0.3
@export var fist_stamina_cost := 15.0
@export var fist_noise_mult := 0.5
@export var bag_upgrade_cost := 25              # scrap, per upgrade
@export var battery_cost := 6                   # scrap

@export_group("Flashlight (Step 9, placeholders - not in the GDD)")
@export var flashlight_battery_max := 100.0
@export var flashlight_drain_per_sec := 0.8      # about 2 minutes of light per full battery
@export var flashlight_battery_restore := 50.0   # one battery item
@export var flashlight_low_battery_pct := 20.0   # the light flickers below this
@export var flashlight_range_m := 13.0
@export var flashlight_half_angle_deg := 38.0
@export var flashlight_beam_fill_rate := 70.0    # %/s of zombie detection while the beam is on it
@export var flashlight_sight_multiplier := 1.3   # zombies see a lit player from farther away
