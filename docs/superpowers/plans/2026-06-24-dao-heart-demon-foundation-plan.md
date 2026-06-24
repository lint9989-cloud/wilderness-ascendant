# Dao Heart and Demon Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the current four-value survival model with health, hunger, and Dao Heart, then add a separate hidden demon-intent model that later encounter and compulsion systems can consume.

**Architecture:** `PlayerSurvivalStats` remains a focused `RefCounted` container for the three visible survival values. A new `PlayerDemonState` owns hidden demon intent, tier thresholds, nearby-human pressure, and the pure decision that says when forced refinement becomes eligible. Biome pressure, environment application, HUD rendering, and player accessors migrate to the new names without adding ghosts, encounters, or autonomous player control in this plan.

**Tech Stack:** Godot 4.6, statically typed GDScript, SceneTree headless tests, existing procedural world and HUD architecture.

---

## Scope boundary and follow-up plans

The approved design contains independent systems and must not be implemented as one giant change. This plan is the first dependency. Later plans should be authored and reviewed in this order:

1. Night ghosts and light-zone safety.
2. Standard/hardcore saves, pure pause, and safe time skipping.
3. Deterministic world ecology and runtime event persistence.
4. Random human encounters, recruitment, attitudes, and memories.
5. Building blueprints, occupancy, hauling, and production queues.
6. Multi-thread threat director and scouting warnings.
7. Playable characters, combat, cultivation, and realm progression.
8. Wildlife, taming, and spirit beasts.
9. Seven-day vertical-slice integration.

This plan intentionally does not spawn heart demons, take control away from the player, refine NPCs, save demon state, or alter world generation noise named `spirit_value`. The map's spirit-noise channel is terrain-generation data and is unrelated to the removed player Spirit bar.

## Repository note

`D:\wilderness-ascendant` currently has no `.git` directory. Each task therefore ends with a verified checkpoint and a suggested commit message, not an executable commit command. Once the user initializes Git, make one commit per checkpoint using the suggested message.

## File responsibility map

### Files modified

- `scripts/player/player_survival_stats.gd` — three visible survival values and their mutations.
- `scripts/world/biome_pressure_profile.gd` — typed Dao Heart and health pressure profile.
- `scripts/world/biome_pressure_rules.gd` — five-biome pressure tuning.
- `scripts/world/survival_environment_controller.gd` — applies pressure and exposes a HUD snapshot.
- `scripts/ui/player_status_hud.gd` — renders exactly three visible bars.
- `scripts/player/game_player.gd` — owns and exposes hidden demon state for the formal player.
- `scripts/player/debug_player.gd` — owns and exposes hidden demon state for the debug player.
- `tests/player_survival_stage_three_test.gd` — visible survival regression tests.
- `tests/day_night_region_pressure_stage_five_test.gd` — Dao Heart biome-pressure tests.

### Files created

- `scripts/player/player_demon_state.gd` — hidden demon intent and compulsion eligibility.
- `tests/player_demon_state_test.gd` — pure demon-state unit tests.
- `tests/player_demon_integration_test.gd` — formal/debug player ownership tests.
- `tests/player_status_hud_three_stat_test.gd` — HUD row-count and naming test.

## Task 1: Migrate visible survival data to Dao Heart

**Files:**

- Modify: `tests/player_survival_stage_three_test.gd:37-117`
- Modify: `scripts/player/player_survival_stats.gd:1-125`

- [ ] **Step 1: Replace the survival assertions with failing three-stat expectations**

Replace `_validate_default_values`, `_validate_time_changes`, `_validate_actions`, and the clamping portion of `_validate_starvation_damage` with:

```gdscript
func _validate_default_values() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	var values: Dictionary = stats.get_values()

	return (
		_expect_close("health starts full", stats.health, stats.max_health)
		and _expect_close("hunger starts full", stats.hunger, stats.max_hunger)
		and _expect_close("dao heart starts full", stats.dao_heart, stats.max_dao_heart)
		and _expect_true("snapshot contains health", values.has("health"))
		and _expect_true("snapshot contains hunger", values.has("hunger"))
		and _expect_true("snapshot contains dao heart", values.has("dao_heart"))
		and _expect_true("snapshot removes mind", not values.has("mind"))
		and _expect_true("snapshot removes spirit", not values.has("spirit"))
		and _expect_true("player starts alive", stats.is_alive())
	)

func _validate_time_changes() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	var initial_hunger: float = stats.hunger
	var initial_dao_heart: float = stats.dao_heart

	stats.tick(10.0)

	if not _expect_true("hunger decays over time", stats.hunger < initial_hunger):
		return false

	if not _expect_close("dao heart has no passive decay", stats.dao_heart, initial_dao_heart):
		return false

	stats.dao_heart = 50.0
	stats.rest_for(2.0)
	return _expect_true("rest restores dao heart", stats.dao_heart > 50.0)

func _validate_actions() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	stats.hunger = 80.0
	stats.dao_heart = 80.0
	var hunger_before: float = stats.hunger
	var dao_heart_before: float = stats.dao_heart

	if not _expect_true("gather action succeeds while alive", stats.apply_gather_action()):
		return false

	if not _expect_true("gather costs hunger", stats.hunger < hunger_before):
		return false

	if not _expect_close("ordinary gathering does not cost dao heart", stats.dao_heart, dao_heart_before):
		return false

	stats.apply_dao_heart_change(-15.0)

	if not _expect_close("explicit events can damage dao heart", stats.dao_heart, 65.0):
		return false

	stats.hunger = 25.0
	stats.apply_food(20.0)

	if not _expect_close("food restores hunger", stats.hunger, 45.0):
		return false

	stats.apply_food(1000.0)
	return _expect_close("food clamps hunger", stats.hunger, stats.max_hunger)
```

In `_validate_starvation_damage`, replace the values assigned before the final assertion and the final assertion with:

```gdscript
	stats.health = -10.0
	stats.hunger = -10.0
	stats.dao_heart = 200.0
	stats.tick(1.0)

	return (
		_expect_close("health clamps low", stats.health, 0.0)
		and _expect_close("hunger clamps low", stats.hunger, 0.0)
		and _expect_close("dao heart clamps high", stats.dao_heart, stats.max_dao_heart)
	)
```

- [ ] **Step 2: Run the survival test and verify that it fails**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_survival_stage_three_test.gd"
```

Expected: FAIL during script parsing or execution because `dao_heart`, `max_dao_heart`, and `apply_dao_heart_change` do not exist.

- [ ] **Step 3: Replace `PlayerSurvivalStats` with the three-stat implementation**

Replace `scripts/player/player_survival_stats.gd` with:

```gdscript
class_name PlayerSurvivalStats
extends RefCounted

const DEFAULT_MAX_HEALTH: float = 100.0
const DEFAULT_MAX_HUNGER: float = 100.0
const DEFAULT_MAX_DAO_HEART: float = 100.0

const DEFAULT_HUNGER_DECAY_PER_SECOND: float = 0.08
const DEFAULT_REST_DAO_HEART_RECOVERY_PER_SECOND: float = 0.8
const DEFAULT_STARVATION_DAMAGE_PER_SECOND: float = 1.0
const DEFAULT_GATHER_HUNGER_COST: float = 1.0

var max_health: float = DEFAULT_MAX_HEALTH
var max_hunger: float = DEFAULT_MAX_HUNGER
var max_dao_heart: float = DEFAULT_MAX_DAO_HEART

var health: float = DEFAULT_MAX_HEALTH
var hunger: float = DEFAULT_MAX_HUNGER
var dao_heart: float = DEFAULT_MAX_DAO_HEART

var hunger_decay_per_second: float = DEFAULT_HUNGER_DECAY_PER_SECOND
var rest_dao_heart_recovery_per_second: float = DEFAULT_REST_DAO_HEART_RECOVERY_PER_SECOND
var starvation_damage_per_second: float = DEFAULT_STARVATION_DAMAGE_PER_SECOND
var gather_hunger_cost: float = DEFAULT_GATHER_HUNGER_COST

## Resets every visible survival stat to the first playable defaults.
func reset_to_defaults() -> void:
	max_health = DEFAULT_MAX_HEALTH
	max_hunger = DEFAULT_MAX_HUNGER
	max_dao_heart = DEFAULT_MAX_DAO_HEART
	health = max_health
	hunger = max_hunger
	dao_heart = max_dao_heart

## Advances passive survival changes for the given elapsed time.
func tick(delta: float, _is_moving: bool = false, is_resting: bool = false) -> void:
	if delta <= 0.0:
		return

	_clamp_all_stats()

	if not is_alive():
		return

	hunger -= hunger_decay_per_second * delta

	if is_resting:
		dao_heart += rest_dao_heart_recovery_per_second * delta

	_clamp_all_stats()
	_apply_survival_damage(delta)
	_clamp_all_stats()

## Applies the hunger cost of one basic gathering action.
func apply_gather_action() -> bool:
	if not is_alive():
		return false

	hunger -= gather_hunger_cost
	_clamp_all_stats()
	return true

## Restores hunger from a consumed food item.
func apply_food(food_value: float) -> void:
	if food_value <= 0.0 or not is_alive():
		return

	hunger += food_value
	_clamp_all_stats()

## Applies a signed immediate change to Dao Heart from an explicit event.
func apply_dao_heart_change(amount: float) -> void:
	if not is_alive() or is_zero_approx(amount):
		return

	dao_heart += amount
	_clamp_all_stats()

## Applies signed per-second changes produced by time and biome pressure systems.
func apply_environment_effects(
	delta: float,
	dao_heart_change_per_second: float,
	health_change_per_second: float
) -> void:
	if delta <= 0.0 or not is_alive():
		return

	dao_heart += dao_heart_change_per_second * delta
	health += health_change_per_second * delta
	_clamp_all_stats()

## Simulates resting for a fixed duration.
func rest_for(seconds: float) -> void:
	tick(seconds, false, true)

## Returns true while the player has health remaining.
func is_alive() -> bool:
	return health > 0.0

## Returns a copy of the three visible survival values for UI and tests.
func get_values() -> Dictionary:
	return {
		"health": health,
		"hunger": hunger,
		"dao_heart": dao_heart,
	}

func _apply_survival_damage(delta: float) -> void:
	if hunger <= 0.0:
		health -= starvation_damage_per_second * delta

func _clamp_all_stats() -> void:
	health = clampf(health, 0.0, max_health)
	hunger = clampf(hunger, 0.0, max_hunger)
	dao_heart = clampf(dao_heart, 0.0, max_dao_heart)
```

- [ ] **Step 4: Run the survival test and verify that it passes**

Run the command from Step 2.

Expected: exit code `0` and `Stage three player survival test passed.`

- [ ] **Step 5: Record checkpoint**

Record the passing command and these files in the implementation report:

- `scripts/player/player_survival_stats.gd`
- `tests/player_survival_stage_three_test.gd`

Suggested commit message after Git initialization: `refactor: replace mind and spirit with dao heart`

## Task 2: Rename biome pressure and remove player Spirit gain

**Files:**

- Modify: `scripts/world/biome_pressure_profile.gd:1-49`
- Modify: `scripts/world/biome_pressure_rules.gd:1-16`
- Modify: `scripts/world/survival_environment_controller.gd:68-145`
- Modify: `tests/day_night_region_pressure_stage_five_test.gd:69-117`

- [ ] **Step 1: Change biome-pressure tests to use Dao Heart**

Replace `_validate_biome_pressure_profiles` with:

```gdscript
func _validate_biome_pressure_profiles() -> bool:
	var valley: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.MORTAL_VALLEY)
	var bamboo: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.SPIRIT_BAMBOO_FOREST)
	var corrupted: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.CORRUPTED_WOOD_FOREST)
	var swamp: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)
	var sword_grave: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.SWORD_GRAVE_WASTELAND)

	return (
		_expect_close("valley has no daytime dao heart pressure", valley.get_dao_heart_drain_per_second(false), 0.0)
		and _expect_close("valley does not damage health at night", valley.get_health_damage_per_second(true), 0.0)
		and _expect_true("night pressures valley dao heart", valley.get_dao_heart_drain_per_second(true) > 0.0)
		and _expect_true("bamboo pressure stays below corrupted forest", bamboo.get_dao_heart_drain_per_second(false) < corrupted.get_dao_heart_drain_per_second(false))
		and _expect_true("corrupted forest damages health", corrupted.get_health_damage_per_second(false) > 0.0)
		and _expect_true("swamp dao heart pressure exceeds corrupted forest", swamp.get_dao_heart_drain_per_second(false) > corrupted.get_dao_heart_drain_per_second(false))
		and _expect_true("sword grave has the highest base danger", sword_grave.danger_level > swamp.danger_level)
		and _expect_true("night raises danger", sword_grave.get_danger_level(true) > sword_grave.get_danger_level(false))
	)
```

Replace `_validate_pressure_application` with:

```gdscript
func _validate_pressure_application() -> bool:
	var valley: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.MORTAL_VALLEY)
	var valley_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	valley_stats.apply_environment_effects(
		10.0,
		-valley.get_dao_heart_drain_per_second(true),
		-valley.get_health_damage_per_second(true)
	)

	if not _expect_true("new player keeps almost all dao heart after ten valley night seconds", valley_stats.dao_heart > 99.0):
		return false

	if not _expect_close("valley night does not damage health", valley_stats.health, valley_stats.max_health):
		return false

	var swamp: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)
	var swamp_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	swamp_stats.apply_environment_effects(
		10.0,
		-swamp.get_dao_heart_drain_per_second(true),
		-swamp.get_health_damage_per_second(true)
	)

	return (
		_expect_true("swamp night lowers dao heart", swamp_stats.dao_heart < swamp_stats.max_dao_heart)
		and _expect_true("swamp night lowers health", swamp_stats.health < swamp_stats.max_health)
	)
```

- [ ] **Step 2: Run the day/night test and verify that it fails**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/day_night_region_pressure_stage_five_test.gd"
```

Expected: FAIL because `get_dao_heart_drain_per_second` is undefined and the old environment call still expects Spirit gain.

- [ ] **Step 3: Replace the pressure profile and rules**

Replace `scripts/world/biome_pressure_profile.gd` with:

```gdscript
class_name BiomePressureProfile
extends RefCounted

var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var danger_level: int = 0
var day_dao_heart_drain_per_second: float = 0.0
var night_dao_heart_drain_bonus_per_second: float = 0.0
var day_health_damage_per_second: float = 0.0
var night_health_damage_bonus_per_second: float = 0.0

func _init(
	profile_biome_id: int = BiomeType.Id.MORTAL_VALLEY,
	profile_danger_level: int = 0,
	day_dao_heart_drain: float = 0.0,
	night_dao_heart_drain_bonus: float = 0.0,
	day_health_damage: float = 0.0,
	night_health_damage_bonus: float = 0.0
) -> void:
	biome_id = profile_biome_id
	danger_level = profile_danger_level
	day_dao_heart_drain_per_second = day_dao_heart_drain
	night_dao_heart_drain_bonus_per_second = night_dao_heart_drain_bonus
	day_health_damage_per_second = day_health_damage
	night_health_damage_bonus_per_second = night_health_damage_bonus

## Returns the total per-second Dao Heart drain for the current time period.
func get_dao_heart_drain_per_second(is_night: bool) -> float:
	var result: float = day_dao_heart_drain_per_second

	if is_night:
		result += night_dao_heart_drain_bonus_per_second

	return result

## Returns the total per-second health damage for the current time period.
func get_health_damage_per_second(is_night: bool) -> float:
	var result: float = day_health_damage_per_second

	if is_night:
		result += night_health_damage_bonus_per_second

	return result

## Returns the effective danger level, including one extra level at night.
func get_danger_level(is_night: bool) -> int:
	return mini(danger_level + (1 if is_night else 0), 5)
```

Replace `scripts/world/biome_pressure_rules.gd` with:

```gdscript
class_name BiomePressureRules
extends RefCounted

## Creates the reusable pressure profile for one of the five core biomes.
static func create_profile(biome_id: int) -> BiomePressureProfile:
	match biome_id:
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return BiomePressureProfile.new(biome_id, 1, 0.01, 0.03, 0.0, 0.0)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return BiomePressureProfile.new(biome_id, 2, 0.05, 0.08, 0.008, 0.007)
		BiomeType.Id.YIN_MIST_SWAMP:
			return BiomePressureProfile.new(biome_id, 3, 0.12, 0.12, 0.006, 0.006)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return BiomePressureProfile.new(biome_id, 4, 0.10, 0.10, 0.025, 0.015)
		_:
			return BiomePressureProfile.new(BiomeType.Id.MORTAL_VALLEY, 0, 0.0, 0.04, 0.0, 0.0)
```

- [ ] **Step 4: Migrate environment application and snapshot keys**

In `get_status_snapshot`, replace the pressure entries with:

```gdscript
		"dao_heart_drain_per_second": _get_active_dao_heart_drain(is_night_value, is_campfire_protected),
		"health_damage_per_second": _get_active_health_damage(is_night_value, is_campfire_protected),
		"campfire_protected": is_campfire_protected,
```

Replace `_apply_current_pressure` and the old mind helper with:

```gdscript
func _apply_current_pressure(delta: float) -> void:
	if delta <= 0.0 or _player == null or _time_system == null:
		return

	if not _player.has_method("get_survival_stats"):
		return

	var stats: PlayerSurvivalStats = _player.call("get_survival_stats") as PlayerSurvivalStats

	if stats == null:
		return

	var is_night_value: bool = _time_system.is_night()
	var is_campfire_protected: bool = _is_player_protected_by_campfire()
	stats.apply_environment_effects(
		delta,
		-_get_active_dao_heart_drain(is_night_value, is_campfire_protected),
		-_get_active_health_damage(is_night_value, is_campfire_protected)
	)

func _get_active_dao_heart_drain(is_night_value: bool, is_campfire_protected: bool) -> float:
	var result: float = _current_profile.get_dao_heart_drain_per_second(is_night_value)

	if is_night_value and is_campfire_protected:
		result -= _current_profile.night_dao_heart_drain_bonus_per_second

	return maxf(result, 0.0)
```

Keep `_get_active_health_damage` unchanged except for explicit typing:

```gdscript
func _get_active_health_damage(is_night_value: bool, is_campfire_protected: bool) -> float:
	var result: float = _current_profile.get_health_damage_per_second(is_night_value)

	if is_night_value and is_campfire_protected:
		result -= _current_profile.night_health_damage_bonus_per_second

	return maxf(result, 0.0)
```

- [ ] **Step 5: Run the day/night and survival tests**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/day_night_region_pressure_stage_five_test.gd"
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_survival_stage_three_test.gd"
```

Expected: both commands exit `0` with their existing pass messages.

- [ ] **Step 6: Record checkpoint**

Record the four modified production files, the pressure test, and both passing commands.

Suggested commit message after Git initialization: `refactor: migrate biome pressure to dao heart`

## Task 3: Render exactly three visible HUD rows

**Files:**

- Create: `tests/player_status_hud_three_stat_test.gd`
- Modify: `scripts/ui/player_status_hud.gd:17-183`

- [ ] **Step 1: Create a failing HUD structure test**

Create `tests/player_status_hud_three_stat_test.gd`:

```gdscript
extends SceneTree

const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const PlayerStatusHudScript := preload("res://scripts/ui/player_status_hud.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var host := Node.new()
	host.name = "HudTestHost"

	var player: DebugPlayer = DebugPlayerScript.new()
	player.name = "DebugPlayer"
	host.add_child(player)

	var hud: PlayerStatusHud = PlayerStatusHudScript.new()
	hud.name = "PlayerStatusHud"
	hud.player_path = NodePath("../DebugPlayer")
	host.add_child(hud)
	root.add_child(host)
	await process_frame

	var is_valid: bool = (
		hud.find_child("HealthRow", true, false) != null
		and hud.find_child("HungerRow", true, false) != null
		and hud.find_child("DaoHeartRow", true, false) != null
		and hud.find_child("MindRow", true, false) == null
		and hud.find_child("SpiritRow", true, false) == null
	)
	host.free()

	if not is_valid:
		printerr("Player HUD must render health, hunger, and Dao Heart only.")
		quit(1)
		return

	print("Player status HUD three-stat test passed.")
	quit(0)
```

- [ ] **Step 2: Run the HUD test and verify that it fails**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_status_hud_three_stat_test.gd"
```

Expected: FAIL because `DaoHeartRow` is absent and the old HUD still contains Spirit.

- [ ] **Step 3: Rename the HUD members and create only three rows**

Replace the mind/spirit member declarations with:

```gdscript
var _dao_heart_label: Label
var _dao_heart_bar: ProgressBar
```

Replace the four row calls in `_build_hud` with:

```gdscript
	_health_label = Label.new()
	_health_bar = _create_status_bar(Color(0.82, 0.18, 0.16))
	_add_status_row(layout, &"HealthRow", "生命", _health_label, _health_bar)

	_hunger_label = Label.new()
	_hunger_bar = _create_status_bar(Color(0.86, 0.55, 0.18))
	_add_status_row(layout, &"HungerRow", "饥饿", _hunger_label, _hunger_bar)

	_dao_heart_label = Label.new()
	_dao_heart_bar = _create_status_bar(Color(0.40, 0.62, 0.92))
	_add_status_row(layout, &"DaoHeartRow", "道心", _dao_heart_label, _dao_heart_bar)
```

Replace `_add_status_row` with:

```gdscript
func _add_status_row(
	layout: VBoxContainer,
	row_name: StringName,
	stat_name: String,
	value_label: Label,
	progress_bar: ProgressBar
) -> void:
	var row := VBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", 3)
	layout.add_child(row)

	value_label.text = "%s --/--" % stat_name
	value_label.add_theme_font_size_override("font_size", 13)
	row.add_child(value_label)
	row.add_child(progress_bar)
```

- [ ] **Step 4: Bind the three values and Dao Heart pressure text**

Replace `_update_survival_stats` with:

```gdscript
func _update_survival_stats() -> void:
	if _health_label == null:
		return

	var stats: PlayerSurvivalStats = _get_player_stats()

	if stats == null:
		_set_survival_stat(_health_label, _health_bar, "生命", 0.0, 100.0)
		_set_survival_stat(_hunger_label, _hunger_bar, "饥饿", 0.0, 100.0)
		_set_survival_stat(_dao_heart_label, _dao_heart_bar, "道心", 0.0, 100.0)
		return

	_set_survival_stat(_health_label, _health_bar, "生命", stats.health, stats.max_health)
	_set_survival_stat(_hunger_label, _hunger_bar, "饥饿", stats.hunger, stats.max_hunger)
	_set_survival_stat(_dao_heart_label, _dao_heart_bar, "道心", stats.dao_heart, stats.max_dao_heart)
```

In `_update_environment_info`, replace the old pressure values and text with:

```gdscript
	var dao_heart_drain: float = float(snapshot.get("dao_heart_drain_per_second", 0.0))
	var health_damage: float = float(snapshot.get("health_damage_per_second", 0.0))
	var campfire_protected: bool = bool(snapshot.get("campfire_protected", false))
	var protection_text: String = "  火堆庇护" if campfire_protected else ""

	_region_label.text = "区域：%s  危险等级：%d" % [biome_name, danger_level]
	_pressure_label.text = "道心 -%.2f/s  生命 -%.2f/s%s" % [
		dao_heart_drain,
		health_damage,
		protection_text,
	]
```

- [ ] **Step 5: Run HUD and day/night tests**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_status_hud_three_stat_test.gd"
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/day_night_region_pressure_stage_five_test.gd"
```

Expected: both commands exit `0`; the first prints `Player status HUD three-stat test passed.`

- [ ] **Step 6: Record checkpoint**

Record the HUD script, new HUD test, and passing outputs.

Suggested commit message after Git initialization: `feat: show health hunger and dao heart HUD`

## Task 4: Add the hidden demon-intent model

**Files:**

- Create: `tests/player_demon_state_test.gd`
- Create: `scripts/player/player_demon_state.gd`

- [ ] **Step 1: Write the failing demon-state unit test**

Create `tests/player_demon_state_test.gd`:

```gdscript
extends SceneTree

const PlayerDemonStateScript := preload("res://scripts/player/player_demon_state.gd")
const FLOAT_EPSILON: float = 0.001

func _init() -> void:
	var state: PlayerDemonState = PlayerDemonStateScript.new()

	if not _expect_true("demon intent starts dormant", state.get_tier() == PlayerDemonState.Tier.DORMANT):
		quit(1)
		return

	if not _expect_close("no nearby human means no pressure", state.get_dao_heart_pressure_per_second(false), 0.0):
		quit(1)
		return

	state.add_demon_intent(65.0)

	if not _expect_true("sixty-five intent reaches craving", state.get_tier() == PlayerDemonState.Tier.CRAVING):
		quit(1)
		return

	if not _expect_true("craving pressures dao heart near humans", state.get_dao_heart_pressure_per_second(true) > 0.0):
		quit(1)
		return

	if not _expect_true("low dao heart enables forced refinement", state.should_force_refinement(20.0, true)):
		quit(1)
		return

	if not _expect_true("distance prevents forced refinement", not state.should_force_refinement(20.0, false)):
		quit(1)
		return

	state.reduce_demon_intent(1000.0)

	if not _expect_close("demon intent clamps at zero", state.demon_intent, 0.0):
		quit(1)
		return

	state.add_demon_intent(1000.0)

	if not _expect_close("demon intent clamps at maximum", state.demon_intent, PlayerDemonState.MAX_DEMON_INTENT):
		quit(1)
		return

	print("Player demon state test passed.")
	quit(0)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= FLOAT_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
```

- [ ] **Step 2: Run the demon-state test and verify that it fails**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_demon_state_test.gd"
```

Expected: FAIL because `scripts/player/player_demon_state.gd` does not exist.

- [ ] **Step 3: Implement the pure hidden-state model**

Create `scripts/player/player_demon_state.gd`:

```gdscript
class_name PlayerDemonState
extends RefCounted

enum Tier {
	DORMANT,
	STIRRING,
	CRAVING,
	UNCONTROLLED,
}

const MAX_DEMON_INTENT: float = 100.0
const STIRRING_THRESHOLD: float = 25.0
const CRAVING_THRESHOLD: float = 60.0
const UNCONTROLLED_THRESHOLD: float = 90.0
const CRAVING_FORCE_DAO_HEART_THRESHOLD: float = 25.0
const UNCONTROLLED_FORCE_DAO_HEART_THRESHOLD: float = 60.0

var demon_intent: float = 0.0

## Adds hidden demon intent after refinement or another corrupting event.
func add_demon_intent(amount: float) -> void:
	if amount <= 0.0:
		return

	demon_intent = clampf(demon_intent + amount, 0.0, MAX_DEMON_INTENT)

## Reduces hidden demon intent through a later purification or suppression effect.
func reduce_demon_intent(amount: float) -> void:
	if amount <= 0.0:
		return

	demon_intent = clampf(demon_intent - amount, 0.0, MAX_DEMON_INTENT)

## Returns the current coarse demon-intent tier.
func get_tier() -> int:
	if demon_intent >= UNCONTROLLED_THRESHOLD:
		return Tier.UNCONTROLLED

	if demon_intent >= CRAVING_THRESHOLD:
		return Tier.CRAVING

	if demon_intent >= STIRRING_THRESHOLD:
		return Tier.STIRRING

	return Tier.DORMANT

## Returns Dao Heart pressure while a human target is nearby.
func get_dao_heart_pressure_per_second(is_human_nearby: bool) -> float:
	if not is_human_nearby:
		return 0.0

	match get_tier():
		Tier.STIRRING:
			return 0.01
		Tier.CRAVING:
			return 0.04
		Tier.UNCONTROLLED:
			return 0.12
		_:
			return 0.0

## Returns whether a later encounter controller may begin forced refinement.
func should_force_refinement(dao_heart_value: float, is_human_nearby: bool) -> bool:
	if not is_human_nearby:
		return false

	var safe_dao_heart: float = maxf(dao_heart_value, 0.0)

	match get_tier():
		Tier.CRAVING:
			return safe_dao_heart <= CRAVING_FORCE_DAO_HEART_THRESHOLD
		Tier.UNCONTROLLED:
			return safe_dao_heart <= UNCONTROLLED_FORCE_DAO_HEART_THRESHOLD
		_:
			return false

## Returns hidden state for persistence and debug tools, never for the normal HUD.
func get_snapshot() -> Dictionary:
	return {
		"demon_intent": demon_intent,
		"tier": get_tier(),
	}
```

- [ ] **Step 4: Run the demon-state test and verify that it passes**

Run the command from Step 2.

Expected: exit code `0` and `Player demon state test passed.`

- [ ] **Step 5: Record checkpoint**

Record the new state class, unit test, and passing output.

Suggested commit message after Git initialization: `feat: add hidden demon intent state`

## Task 5: Give formal and debug players the same demon-state API

**Files:**

- Create: `tests/player_demon_integration_test.gd`
- Modify: `scripts/player/game_player.gd:18-56`
- Modify: `scripts/player/debug_player.gd:8-37`

- [ ] **Step 1: Write a failing player integration test**

Create `tests/player_demon_integration_test.gd`:

```gdscript
extends SceneTree

const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")

func _init() -> void:
	if not _validate_game_player():
		quit(1)
		return

	if not _validate_debug_player():
		quit(1)
		return

	print("Player demon integration test passed.")
	quit(0)

func _validate_game_player() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	var dao_heart_before: float = player.get_survival_stats().dao_heart
	player.record_human_refinement(30.0)
	var is_valid: bool = (
		player.get_demon_state().demon_intent == 30.0
		and player.get_survival_stats().dao_heart < dao_heart_before
		and not player.get_survival_stats().get_values().has("demon_intent")
	)
	player.free()
	return _expect_true("game player separates visible stats and hidden demon state", is_valid)

func _validate_debug_player() -> bool:
	var player: DebugPlayer = DebugPlayerScript.new()
	player.record_human_refinement(30.0)
	var is_valid: bool = (
		player.get_demon_state().demon_intent == 30.0
		and player.get_survival_stats().dao_heart == 85.0
	)
	player.free()
	return _expect_true("debug player uses the same refinement API", is_valid)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false
```

- [ ] **Step 2: Run the integration test and verify that it fails**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_demon_integration_test.gd"
```

Expected: FAIL because the player classes do not expose demon state or `record_human_refinement`.

- [ ] **Step 3: Add the formal-player API**

After `survival_stats` in `scripts/player/game_player.gd`, add:

```gdscript
var demon_state: PlayerDemonState = PlayerDemonState.new()
```

After `get_survival_stats`, add:

```gdscript
## Returns the player's hidden demon-intent state for gameplay systems and saves.
func get_demon_state() -> PlayerDemonState:
	return demon_state

## Records one human refinement without exposing demon intent as a survival bar.
func record_human_refinement(demon_intent_gain: float) -> void:
	if demon_intent_gain <= 0.0:
		return

	demon_state.add_demon_intent(demon_intent_gain)
	survival_stats.apply_dao_heart_change(-demon_intent_gain * 0.5)
```

- [ ] **Step 4: Add the identical debug-player API**

After `survival_stats` in `scripts/player/debug_player.gd`, add:

```gdscript
var demon_state: PlayerDemonState = PlayerDemonState.new()
```

After `get_survival_stats`, add:

```gdscript
## Returns the debug player's hidden demon-intent state.
func get_demon_state() -> PlayerDemonState:
	return demon_state

## Records one debug refinement through the same rules as the formal player.
func record_human_refinement(demon_intent_gain: float) -> void:
	if demon_intent_gain <= 0.0:
		return

	demon_state.add_demon_intent(demon_intent_gain)
	survival_stats.apply_dao_heart_change(-demon_intent_gain * 0.5)
```

- [ ] **Step 5: Run demon integration and unit tests**

Run:

```powershell
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_demon_integration_test.gd"
& "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe" --headless --path "D:\wilderness-ascendant" -s "res://tests/player_demon_state_test.gd"
```

Expected: both commands exit `0` and print their pass messages.

- [ ] **Step 6: Record checkpoint**

Record both player scripts, the integration test, and the passing commands.

Suggested commit message after Git initialization: `feat: integrate demon state with player models`

## Task 6: Run the complete regression suite

**Files:**

- Verify only; no production files should change.

- [ ] **Step 1: Scan for obsolete player-stat names**

Run:

```powershell
rg -n "mind|spirit|心神|灵力" scripts tests -g '*.gd'
```

Expected: no references in player survival, environment pressure, HUD, or their tests. References such as `spirit_value`, `spirit_frequency`, and `spirit_vein` may remain because they describe world-generation data, not the removed player bar.

- [ ] **Step 2: Run every headless test in isolation**

Run:

```powershell
$godot = "D:\Program Files\Godot_v4.6.3-stable_win64_console.exe"
$tests = Get-ChildItem -LiteralPath "D:\wilderness-ascendant\tests" -Filter "*_test.gd" | Sort-Object Name
foreach ($test in $tests) {
	& $godot --headless --path "D:\wilderness-ascendant" -s "res://tests/$($test.Name)"
	if ($LASTEXITCODE -ne 0) {
		exit $LASTEXITCODE
	}
}
```

Expected: exit code `0`; all existing and newly added test scripts print their pass messages.

- [ ] **Step 3: Run an editor smoke test**

Open `res://scenes/map/game_map.tscn` in Godot and run the scene.

Verify:

1. The upper-left status panel shows only 生命、饥饿、道心.
2. No `Invalid get index 'mind'` or `Invalid get index 'spirit'` error appears.
3. Standing in the Mortal Valley at night drains Dao Heart.
4. A lit campfire removes only the night bonus, preserving any biome daytime pressure.
5. Gathering reduces hunger but not Dao Heart.
6. Holding the existing rest input restores Dao Heart.

Expected: the scene runs without parser or runtime errors and all six checks pass.

- [ ] **Step 4: Record final checkpoint**

Record:

- Every modified and created file.
- The complete headless-test output.
- The six editor checks.
- Confirmation that no scene-tree node or exported variable changed in this plan.

Suggested commit message after Git initialization: `test: verify dao heart and demon foundation`
