# Project Handoff v3: Godot 2D Survival Platformer ("Bad Dayz")

Paste or upload this file at the start of a new chat (it replaces `PROJECT_HANDOFF_v2.md`). Also upload:
- `Laporan_GDD_Chapters_1-4.pdf`
- **every script currently in `res://scripts/`** (list in section 4), so the new chat edits the real, latest code and never guesses.

**Status at the end of this chat:** Steps 1-8 are confirmed working by the user ("previous step is perfect"). Step 9 (art, audio, lighting) is mostly built. Claude cannot run Godot, so everything written in Step 9 was only syntax-checked with `gdparse` (grammar only, it does not catch type errors) and verified by the user as far as noted in section 2. The last event: the user got a compile error in `zombie.gd` line 375 (`var lit :=` could not infer a type); it was fixed to `var lit: bool = ...`. **Not yet confirmed that the fix works or that the flashlight runs.** First thing in the new chat: ask for that result.

---

## 1. Context

- **User**: university student (Universitas Muhammadiyah Malang, Game Development course). Builds a 2D survival-horror platformer in **Godot 4.7.2**, GDScript. Writes Indonesian and English mixed; **asked for English replies**. The GDD report is in Indonesian.
- **Game** (GDD Chapters 1-4): Finn, a maintenance technician at Apex Corp, escapes a zombie-infested office building floor by floor. Pillars: (1) resource fragility, no power fantasy; (2) hit-and-run agility; (3) acoustic realism (sound is a mechanic); (4) grounded narrative.
- **Scale**: 1 m = 16 px, base resolution 320x180, tiles 16x16, Rendering Compatibility, Stretch `viewport`, Scale `integer`, Default Texture Filter `Nearest`, 60 physics ticks. Folders: `scenes/ scripts/ assets/ resources/`.
- **Scope**: vertical slice. Cut from the slice: Raider, assembled pistol, Floor 4/roof. **The user designs levels, world and missions himself** (the generated 3-floor levels are greybox test levels). His working scene is `test_level.tscn` (root `TestLevel` > `Node2D` with TileMapLayers `WallIndustrial` and `FloorIndustrial`, plus `CharacterBody2D` = Finn, `CanvasLayer`, `CharacterBody2D2` = a zombie). The tile map is scaled down so tiles end up 16 px.

## 2. Roadmap and status

| # | Step | Status |
|---|---|---|
| 1-4 | Movement, stamina/HP, wrench, basic zombie | done, tested |
| 5 | Acoustics + stealth | done, tested by user |
| 6 | Looting + 12-slot inventory | done, tested |
| 7 | Trader + barter UI | done, tested |
| 8 | 3-floor greybox levels, doors, keycards, alarm, checkpoint, win | done, tested |
| 9a | Sprites: Finn, zombies (7 variants), trader | done; user said "everything is fine, maybe a little tweak" |
| 9b | Audio plug-and-play: zombie, player, trader, loot/pickup, level ambience | delivered; user tuned footsteps (long loop files, transitions) |
| 9c | Lighting: flashlight, dark levels, emergency lights | **delivered, NOT yet confirmed by user** (compile error just fixed) |
| 9d | Battery item + HUD bar + battery kept across deaths | **pending** (needs `item_db.gd`, `hud.gd`, `run_state.gd`) |
| 9e | Audio buses (SFX/Music/Ambience), wall muffling, footsteps by floor material | pending |
| 10 | Polish: fade-to-red on death, title screen, full gamepad, save searched containers, particles, HUD per GDD Ch.8 | pending |
| 11 | Help write GDD Chapters V-VIII and update Chapters 3-4 | pending |

The user picked **lighting** as the next step after trader sprites. Always ask which step to do next before starting it.

## 3. Design decisions beyond or against the GDD (note them back into the GDD)

From earlier: wrench timing windup 0.12 / active 0.12 / recovery 0.3 (GDD 0.25/0.15/0.4); bandage is not instant (hold H for 2 s, cancelled by a hit); stack sizes scrap 10, bandage 3, wrench part 5, keycard 1; respawn with at least 50% HP and at most 50% infection; trader sells 3 items (bandage, wrench head upgrade, Keycard Lv2); many placeholder values in `balance.gd` ("Placeholders" subgroup).

New in this chat:
- **Zombie tiers.** Generic = `Zombie_1..4` (idle, walk, attack, hurt, death; cannot jump). **Runners** = `Feral Zombie`, `Zombie Man`, `Zombie Woman` (also run, jump, eat, 3 attack variants); all three behave the same, differ only in sprite; placed by hand in dangerous areas / boss-like encounters (a locked arena would break pillar 2, keep an exit open). **The armored Urban Zombie has no sprite and was dropped from the art**; `is_urban` remains only as a stats flag (120 HP, faster) because `level.gd` and `floor_*.gd` call `add_zombie(x, urban, ...)`.
- **Eating**: a runner with `start_feeding` stands eating; senses at 40% strength; wakes into investigate at 20% detection and chase at 100%; does not resume eating.
- **Only runners jump.** Generic zombies treat a low obstacle (<= 18 px) like a wall and stop (so a desk is a safe spot from generic zombies). The old vault values in `balance.gd` are unused.
- **Zombie awareness**: proximity circle 1.5 m (0.75 m crouched) noticed from any direction, fast (150 %/s); 360-degree vision at 1.25x range while chasing/attacking/staggered; chase memory 1.5 s before detection decays; random patrol (walk/pause/glance/turn) instead of strict left-right; per-zombie speed and animation jitter; attack animation plays 0.15 s past the hit; corpses stay 3 s.
- **Flashlight (placeholders, not in GDD):** F toggles (gamepad D-pad up), R swaps a battery (D-pad right). Battery 100, drains 0.8/s (about 2 min), battery item restores 50, flickers below 20%. Beam 6 m, half angle 28 degrees. A beam on a zombie fills its detection 70 %/s from any direction (GDD 4.2: infected react to direct light); a lit player is seen from 1.3x range. Levels default **dark** (flashlight needed). GDD says Finn starts with a "manual pocket flashlight" (3.4); the GDD loot table has no battery.
- **Battery loot plan (not done):** take the battery chance from the 10% "empty" slot (`loot_chance_battery` ~0.08), or place batteries by hand with `guaranteed_item = "battery"`. User has not decided.
- **GDD inconsistencies to fix:** Ch.4.1 says climb to the ground-floor lobby, Ch.3.4 puts the safe lobby on Floor 3; Ch.3 and 4 still describe the armored Urban Zombie sprite (Fig 4.6) that no longer exists; Tables 3.1 (timing), 3.3 (detection placeholders), 3.5 need updating.

## 4. Files (`res://scripts/`)

**Changed or new in this chat (latest versions are the ones the user last downloaded):**

| File | class_name | Purpose |
|---|---|---|
| `sprite_sheet_loader.gd` | SpriteSheetLoader | Cuts one-PNG-per-action strips into SpriteFrames. `build(folder, names, frame_size, fps, optional_names)`. Frame count = width / 128. Matches `Idle.png`/`idle.png`, aliases (`dead`, `eating`, `attack_1`...). |
| `zombie_type.gd` | ZombieType | Resource per variant: `sprite_folder`, `is_runner`, `frame_size`, `sprite_scale`, `sprite_y_adjust`, multipliers, `jump_speed_px`, audio slots (idle, alert, chase, attack, hurt, death, eat), voice volume/pitch/distance. |
| `zombie.gd` | Zombie | AI + sprites + audio + obstacle rays (ignore player body) + awareness + flashlight detection. States add `EAT`. Picks a random generic type from `res://resources/zombie_types/zombie_1..4.tres` when `zombie_type` is empty. |
| `player.gd` | (none) | + AnimatedSprite2D built in code (ColorRect hidden), animation by state, crouch = squashed idle/walk, attack alternates Attack_1/2 and is fitted to swing time, audio pool + footstep walking loops with crossfade, flashlight + battery, `play_sfx(kind)`, `flashlight_hits(point)`. |
| `player_sounds.gd` | PlayerSounds | Resource `res://resources/player_sounds.tres` (auto-loaded). Slots: step, step_run, step_crouch, jump, land, swing, swing_exhausted, hit, hurt, death, exhausted, flashlight_on/off, battery, heal, loot, pickup; mix + step loop/crossfade/land-delay settings. |
| `trader.gd` | Trader | + sprites (Idle/Idle_2/Idle_3 chain, Dialogue loop while menu open, Approval after purchase, turns to Finn), + audio. `sprite_folder` per trader. |
| `trader_sounds.gd` | TraderSounds | Resource `res://resources/trader_sounds.tres`: notice, greet, buy, fail, warn, close. |
| `interactor.gd`, `pickup.gd` | Interactor, Pickup | + search rustle (loops while holding E, cut on cancel) and pickup sound via `player.play_sfx("pickup")`. |
| `balance.gd` | Balance | + group "Flashlight (Step 9)". |
| `ambient_audio.gd` | AmbientAudio | Node for any level: `ambience` + `music` slots, fade-in, loops. |
| `level_lighting.gd` | LevelLighting | Node: CanvasModulate darkness (`darkness_color`, default near black). |
| `emergency_light.gd` | EmergencyLight | PointLight2D with built-in radial texture and red flicker. |
| `flashlight_texture.gd` | FlashlightTexture | Generates the beam and radial light textures in code. |

**Unchanged from v2** (upload them anyway): `dummy.gd`, `hud.gd`, `camera_shake.gd`, `inventory.gd`, `item_db.gd`, `loot_container.gd`, `barter_menu.gd`, `door.gd`, `exit_door.gd`, `checkpoint_zone.gd`, `alarm_trigger.gd`, `run_state.gd`, `end_screen.gd`, `level.gd`, `floor_1.gd`, `floor_2.gd`, `floor_3.gd`. Architecture, interfaces, collision layers (1 = world + player + doors, 2 = enemies), scene node names and RunState behavior are as in v2 (summary: player group `"player"`, enemies group `"enemies"` with `take_hit(damage, stagger, from)`, zombies also in `"hearers"` with `hear_noise`, interactables group with `finish(player, interactor)`; `RunState.apply_to(self)` runs last in `player._ready`; death reloads the scene after 1.5 s).

**Input actions** (registered in code, `player._register_inputs`): move_left/right A,D,arrows; jump Space/W/Up; crouch Ctrl/C; sprint Shift; attack X/LMB/pad X; interact E/pad Y; use_bandage H/pad D-down; **flashlight F/pad D-up; swap_battery R/pad D-right**; debug K damage, J heal, L infect, O +10 scrap.

## 5. Sprites, resources and scene setup

- **Sprite format**: PNG horizontal strips, one file per action, 128x128 frames, facing right, any frame count per animation. Folders under `res://assets/arts/`:
  - `Finn/`: Attack_1, Attack_2, Dead, Hurt, Idle, Jump, Recharge, Run, Shot, Walk (no Crouch; Recharge/Shot are pistol animations, unused).
  - `enemy/`: `Feral Zombie`, `Zombie Man`, `Zombie Woman` (Attack_1-3, Dead, Eating, Hurt, Idle, Jump, Run, Walk); `Zombie_1..4` (Attack, Dead, Hurt, Idle, Walk). Folder names contain spaces.
  - `NPC/`: `Trader_1..3` (Idle, Idle_2, Idle_3, Dialogue, Approval); `Raider_2`, `Raider_3` unused.
- **Scale**: `sprite_scale` default 0.2 on Finn and in each ZombieType (the user adjusts it); the trader copies Finn's scale (`match_player_scale`). `sprite_y_adjust` fixes floating feet. Player and zombie colliders are 10x24 px; origin of player/zombie = body centre, trader origin = feet.
- **Resources the user must have**: `res://resources/balance.tres`, `zombie_types/zombie_1..4.tres, feral.tres, zombie_man.tres, zombie_woman.tres`, `player_sounds.tres`, `trader_sounds.tres` (optional; empty slots are silent). Buses `SFX`, `Music`, `Ambience` are used when they exist, otherwise Master (not confirmed created).
- **Level nodes** (plug and play, add to the level root): `AmbientAudio`, `LevelLighting`, `EmergencyLight` (any number). Runner zombies: set **Zombie Type** (and optionally **Start Feeding**) on the instance. Traders: set **Sprite Folder**.
- Shadows from the flashlight need LightOccluder2D on tiles (TileSet Occlusion Layer) and `flashlight_shadows = true`; not set up yet.

## 6. Open items and known issues

1. **Confirm 9c**: does `zombie.gd` compile after the `lit: bool` fix, and does the flashlight, darkness, battery drain, flicker and zombie light-detection work? Tune numbers by feel.
2. **Battery (9d)**: add the `battery` item to `ItemDB`, a HUD battery bar (listen to `battery_changed(current, max)`), persist `player.battery` through `RunState` (otherwise dying refills it), battery loot (`loot_chance_battery` in Balance + `loot_container.gd`), optionally sell batteries at the trader. Needs the three files above.
3. Audio buses, muffling through walls (use the existing raycast layer-1 check), footsteps by surface, possibly a Feral screech that alerts nearby zombies (needs the user's OK; not built).
4. Step 10 items; containers reset on death (searched state not saved).
5. Wrench spare parts still have no function (idea: upgrade material at the trader; undecided).
6. `zombie_vault_speed/cooldown` in Balance are unused.
7. A long death sound can be cut by `corpse_lifetime` (3 s). Footstep timing uses a timer, not animation frames.
8. Unverified in Godot: all Step 9 code. Only `gdparse` syntax checks were run.

## 7. Lessons to avoid repeating

- After adding a script with a new `class_name`, the user must **Project -> Reload Current Project**.
- **Never use `:=` on values read from `player.` / dynamic calls** (they are Variant); write explicit types (`var lit: bool = ...`). This broke the build twice.
- Indentation is tabs; check with grep before delivering.
- **Always present every changed file and say which ones to replace.** A stale `sprite_sheet_loader.gd` (4-argument `build`) caused the error "Too many arguments for build()".
- Rays and physics queries on layer 1 hit the **player's own body** (same layer); always exclude it (a zombie once stopped short because of this).
- `balance.tres` overrides script defaults; new variables use script defaults automatically.
- Node names in scenes must match `$Name` exactly.

## 8. How to work with this user

- **Ask for confirmation before starting each next step**, and prefer short tappable questions for design choices.
- Replies in English, concise and well structured; user follows along in the Godot editor, so give exact node names, menu paths and Inspector values.
- Deliver **complete files** (edit the user's latest version, keep earlier changes), run a syntax check, call `present_files`, then give a short setup list and test checklist.
- Mark invented numbers as placeholders; keep GDD values as defaults; never claim something was tested if it was not run in Godot.
- The user often sends screenshots of errors or the Inspector: read the first red line, check node names, file versions and layers first.
- Plug-and-play style is preferred: resources with slots the user fills in the Inspector, nodes he adds to levels, empty slots silent.

## 9. Where the conversation stopped and what to do first

1. Ask whether the latest `zombie.gd` (with `var lit: bool`) compiles and what the flashlight test showed (darkness level, beam size and length, battery drain, flicker, zombies reacting to the beam).
2. Ask the user to upload `item_db.gd`, `hud.gd`, `run_state.gd` (and confirm the loot choice: battery chance taken from the 10% empty slot, or hand-placed batteries) to finish the battery.
3. Then continue the roadmap: audio buses + muffling + surface footsteps, Step 10 polish, GDD Chapters V-VIII. Confirm the order with the user first.
