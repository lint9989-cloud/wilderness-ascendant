extends SceneTree

const WorldTimeSystemScript := preload("res://scripts/world/world_time_system.gd")
const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const BiomePressureRulesScript := preload("res://scripts/world/biome_pressure_rules.gd")
const SurvivalEnvironmentControllerScript := preload("res://scripts/world/survival_environment_controller.gd")
const PlayerSurvivalStatsScript := preload("res://scripts/player/player_survival_stats.gd")
const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const WorldClockHudScript := preload("res://scripts/ui/world_clock_hud.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

const CLOCK_EPSILON: float = 0.001
const RATE_EPSILON: float = 0.000001

class MissingSurvivalStatsPlayer:
	extends Node2D

class NullSurvivalStatsPlayer:
	extends Node2D

	## Returns no stats to exercise the environment controller's null-result guard.
	func get_survival_stats() -> PlayerSurvivalStats:
		return null

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	if not _validate_day_night_cycle():
		quit(1)
		return

	if not _validate_biome_pressure_profiles():
		quit(1)
		return

	if not _validate_pressure_application():
		quit(1)
		return

	if not _validate_environment_controller():
		quit(1)
		return

	if not _validate_pressure_application_guards():
		quit(1)
		return

	if not _validate_game_map_integration():
		quit(1)
		return

	print("Stage five day/night and region pressure test passed.")
	quit(0)

func _validate_day_night_cycle() -> bool:
	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.auto_advance = false
	time_system.day_length_seconds = 100.0
	time_system.start_time_of_day = 0.30
	time_system.reset_clock()

	if not _expect_true("clock starts during day", time_system.get_period() == WorldTimeSystem.Period.DAY):
		time_system.free()
		return false

	time_system.advance_time(40.0)

	if not _expect_true("clock reaches dusk", time_system.get_period() == WorldTimeSystem.Period.DUSK):
		time_system.free()
		return false

	time_system.advance_time(20.0)

	if not _expect_true("clock reaches night", time_system.is_night()):
		time_system.free()
		return false

	time_system.advance_time(20.0)

	if not _expect_true("crossing midnight increments day", time_system.day_number == 2):
		time_system.free()
		return false

	if not _expect_clock_close("time wraps after midnight", time_system.time_of_day, 0.10):
		time_system.free()
		return false

	time_system.advance_time(20.0)
	var returned_to_day := time_system.get_period() == WorldTimeSystem.Period.DAY
	time_system.free()
	return _expect_true("clock returns to day", returned_to_day)

func _validate_biome_pressure_profiles() -> bool:
	var valley: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.MORTAL_VALLEY)
	var bamboo: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.SPIRIT_BAMBOO_FOREST)
	var corrupted: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.CORRUPTED_WOOD_FOREST)
	var swamp: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)
	var sword_grave: BiomePressureProfile = BiomePressureRulesScript.create_profile(BiomeType.Id.SWORD_GRAVE_WASTELAND)

	return (
		_expect_profile_tuning("valley", valley, 0, 0.0, 0.04, 0.0, 0.0)
		and _expect_profile_tuning("bamboo", bamboo, 1, 0.01, 0.03, 0.0, 0.0)
		and _expect_profile_tuning("corrupted", corrupted, 2, 0.05, 0.08, 0.008, 0.007)
		and _expect_profile_tuning("swamp", swamp, 3, 0.12, 0.12, 0.006, 0.006)
		and _expect_profile_tuning("sword grave", sword_grave, 4, 0.10, 0.10, 0.025, 0.015)
		and _expect_rate_close("valley has no daytime dao heart pressure", valley.get_dao_heart_drain_per_second(false), 0.0)
		and _expect_rate_close("valley night dao heart pressure tuning", valley.get_dao_heart_drain_per_second(true), 0.04)
		and _expect_rate_close("valley does not damage health at night", valley.get_health_damage_per_second(true), 0.0)
		and _expect_true("night pressures the valley dao heart", valley.get_dao_heart_drain_per_second(true) > 0.0)
		and _expect_rate_close("bamboo daytime dao heart pressure tuning", bamboo.get_dao_heart_drain_per_second(false), 0.01)
		and _expect_rate_close("bamboo night dao heart pressure tuning", bamboo.get_dao_heart_drain_per_second(true), 0.04)
		and _expect_true(
			"bamboo daytime dao heart drain is below corrupted forest",
			bamboo.get_dao_heart_drain_per_second(false) < corrupted.get_dao_heart_drain_per_second(false)
		)
		and _expect_rate_close("corrupted daytime dao heart pressure tuning", corrupted.get_dao_heart_drain_per_second(false), 0.05)
		and _expect_rate_close("corrupted night dao heart pressure tuning", corrupted.get_dao_heart_drain_per_second(true), 0.13)
		and _expect_true("corrupted forest damages health", corrupted.get_health_damage_per_second(false) > 0.0)
		and _expect_rate_close("corrupted daytime health damage tuning", corrupted.get_health_damage_per_second(false), 0.008)
		and _expect_rate_close("corrupted night health damage tuning", corrupted.get_health_damage_per_second(true), 0.015)
		and _expect_true(
			"swamp daytime dao heart pressure exceeds corrupted forest",
			swamp.get_dao_heart_drain_per_second(false) > corrupted.get_dao_heart_drain_per_second(false)
		)
		and _expect_rate_close("swamp daytime dao heart pressure tuning", swamp.get_dao_heart_drain_per_second(false), 0.12)
		and _expect_rate_close("swamp night dao heart pressure tuning", swamp.get_dao_heart_drain_per_second(true), 0.24)
		and _expect_rate_close("swamp daytime health damage tuning", swamp.get_health_damage_per_second(false), 0.006)
		and _expect_rate_close("swamp night health damage tuning", swamp.get_health_damage_per_second(true), 0.012)
		and _expect_rate_close("sword grave daytime dao heart pressure tuning", sword_grave.get_dao_heart_drain_per_second(false), 0.10)
		and _expect_rate_close("sword grave night dao heart pressure tuning", sword_grave.get_dao_heart_drain_per_second(true), 0.20)
		and _expect_rate_close("sword grave daytime health damage tuning", sword_grave.get_health_damage_per_second(false), 0.025)
		and _expect_rate_close("sword grave night health damage tuning", sword_grave.get_health_damage_per_second(true), 0.040)
		and _expect_true("sword grave has the highest base danger", sword_grave.danger_level > swamp.danger_level)
		and _expect_true("night raises danger", sword_grave.get_danger_level(true) > sword_grave.get_danger_level(false))
		and _expect_true("danger level is capped at five", sword_grave.get_danger_level(true) == 5)
	)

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

	if not _expect_rate_close("valley night does not damage health", valley_stats.health, valley_stats.max_health):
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

func _validate_environment_controller() -> bool:
	var host: Node = Node.new()
	var world_generator: WorldGenerator = WorldGeneratorScript.new()
	world_generator.name = "WorldGenerator"
	world_generator.auto_generate_on_ready = false
	host.add_child(world_generator)

	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.name = "WorldTimeSystem"
	time_system.auto_advance = false
	time_system.start_time_of_day = 0.80
	host.add_child(time_system)

	var building_layer: WorldBuildingLayerScript = WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	host.add_child(building_layer)

	var player: DebugPlayer = DebugPlayerScript.new()
	player.name = "DebugPlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)

	var environment: SurvivalEnvironmentController = SurvivalEnvironmentControllerScript.new()
	environment.name = "SurvivalEnvironment"
	environment.world_generator_path = NodePath("../WorldGenerator")
	environment.player_path = NodePath("../DebugPlayer")
	environment.time_system_path = NodePath("../WorldTimeSystem")
	environment.building_layer_path = NodePath("../BuildingLayer")
	host.add_child(environment)
	root.add_child(host)

	environment._current_biome_id = BiomeType.Id.SWORD_GRAVE_WASTELAND
	environment._current_profile = BiomePressureRulesScript.create_profile(BiomeType.Id.SWORD_GRAVE_WASTELAND)
	player.global_position = Vector2.ZERO
	var campfire: CampfireInstance = building_layer.place_campfire(Vector2.ZERO)
	var protected_snapshot: Dictionary = environment.get_status_snapshot()

	if not (
		_expect_true("campfire scene creates a CampfireInstance", campfire != null)
		and _expect_true("placed campfire protects player", building_layer.is_position_protected(player.global_position))
		and _expect_true("snapshot contains dao heart drain", protected_snapshot.has("dao_heart_drain_per_second"))
		and _expect_true("snapshot contains health damage", protected_snapshot.has("health_damage_per_second"))
		and _expect_true("snapshot contains campfire protection", protected_snapshot.has("campfire_protected"))
		and _expect_true("snapshot omits mind drain", not protected_snapshot.has("mind_drain_per_second"))
		and _expect_true("snapshot omits spirit gain", not protected_snapshot.has("spirit_gain_per_second"))
		and _expect_true("wired snapshot reports campfire protection", bool(protected_snapshot["campfire_protected"]))
		and _expect_rate_close(
			"protected snapshot removes sword grave night dao heart bonus",
			float(protected_snapshot["dao_heart_drain_per_second"]),
			0.10
		)
		and _expect_rate_close(
			"protected snapshot removes sword grave night health bonus",
			float(protected_snapshot["health_damage_per_second"]),
			0.025
		)
	):
		host.free()
		return false

	var stats: PlayerSurvivalStats = player.get_survival_stats()
	environment._apply_current_pressure(10.0)
	var protected_dao_heart: float = stats.dao_heart
	var protected_health: float = stats.health
	if not (
		_expect_rate_close("protected pressure applies daytime dao heart rate", protected_dao_heart, 99.0)
		and _expect_rate_close("protected pressure applies daytime health rate", protected_health, 99.75)
	):
		host.free()
		return false

	stats.reset_to_defaults()
	player.global_position = Vector2(1000.0, 0.0)
	var unprotected_snapshot: Dictionary = environment.get_status_snapshot()
	if not (
		_expect_true("player outside radius is unprotected", not building_layer.is_position_protected(player.global_position))
		and _expect_true("wired snapshot reports no campfire protection", not bool(unprotected_snapshot["campfire_protected"]))
		and _expect_rate_close(
			"unprotected snapshot keeps sword grave night dao heart bonus",
			float(unprotected_snapshot["dao_heart_drain_per_second"]),
			0.20
		)
		and _expect_rate_close(
			"unprotected snapshot keeps sword grave night health bonus",
			float(unprotected_snapshot["health_damage_per_second"]),
			0.040
		)
	):
		host.free()
		return false

	environment._apply_current_pressure(10.0)
	var integration_passed: bool = (
		_expect_rate_close("unprotected pressure applies full dao heart rate", stats.dao_heart, 98.0)
		and _expect_rate_close("unprotected pressure applies full health rate", stats.health, 99.60)
		and _expect_true("campfire protection preserves more dao heart", protected_dao_heart > stats.dao_heart)
		and _expect_true("campfire protection preserves more health", protected_health > stats.health)
	)
	host.free()
	return integration_passed

func _validate_pressure_application_guards() -> bool:
	var environment: SurvivalEnvironmentController = SurvivalEnvironmentControllerScript.new()
	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.set_time_of_day(0.80)
	var player: DebugPlayer = DebugPlayerScript.new()
	var stats: PlayerSurvivalStats = player.get_survival_stats()
	environment._current_profile = BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)

	environment._player = null
	environment._time_system = time_system
	environment._apply_current_pressure(1.0)
	var null_player_returned: bool = true

	environment._player = player
	environment._time_system = null
	environment._apply_current_pressure(1.0)
	var null_time_returned: bool = true

	environment._time_system = time_system
	var missing_stats_player: MissingSurvivalStatsPlayer = MissingSurvivalStatsPlayer.new()
	environment._player = missing_stats_player
	environment._apply_current_pressure(1.0)
	var missing_method_returned: bool = true

	var null_stats_player: NullSurvivalStatsPlayer = NullSurvivalStatsPlayer.new()
	environment._player = null_stats_player
	environment._apply_current_pressure(1.0)
	var null_stats_returned: bool = true

	environment._player = player
	stats.dao_heart = 75.0
	stats.health = 80.0
	environment._apply_current_pressure(0.0)
	environment._apply_current_pressure(-1.0)
	var guards_passed: bool = (
		_expect_true("null player guard returns safely", null_player_returned)
		and _expect_true("null time system guard returns safely", null_time_returned)
		and _expect_true("missing stats method guard returns safely", missing_method_returned)
		and _expect_true("null stats guard returns safely", null_stats_returned)
		and _expect_rate_close("zero and negative delta preserve dao heart", stats.dao_heart, 75.0)
		and _expect_rate_close("zero and negative delta preserve health", stats.health, 80.0)
	)
	missing_stats_player.free()
	null_stats_player.free()
	player.free()
	time_system.free()
	environment.free()
	return guards_passed

func _validate_game_map_integration() -> bool:
	var game_map := GAME_MAP.instantiate()
	var time_system := game_map.get_node_or_null("WorldTimeSystem") as WorldTimeSystem
	var environment := game_map.get_node_or_null("SurvivalEnvironment") as SurvivalEnvironmentController
	var visual := game_map.get_node_or_null("DayNightModulate") as DayNightCanvasModulate
	var hud := game_map.get_node_or_null("PlayerStatusHud") as PlayerStatusHud
	var clock_hud := game_map.get_node_or_null("WorldClockHud")

	var is_integrated: bool = (
		time_system != null
		and environment != null
		and visual != null
		and hud != null
		and clock_hud != null
		and hud.environment_path == NodePath("../SurvivalEnvironment")
		and clock_hud.get_script() == WorldClockHudScript
		and clock_hud.get("time_system_path") == NodePath("../WorldTimeSystem")
	)
	game_map.free()
	return _expect_true("game map contains stage five nodes and HUD link", is_integrated)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false

func _expect_profile_tuning(
	label: String,
	profile: BiomePressureProfile,
	expected_danger: int,
	expected_day_dao_heart: float,
	expected_night_dao_heart_bonus: float,
	expected_day_health: float,
	expected_night_health_bonus: float
) -> bool:
	return (
		_expect_true("%s danger tuning" % label, profile.danger_level == expected_danger)
		and _expect_rate_close("%s daytime dao heart tuning" % label, profile.day_dao_heart_drain_per_second, expected_day_dao_heart)
		and _expect_rate_close("%s night dao heart bonus tuning" % label, profile.night_dao_heart_drain_bonus_per_second, expected_night_dao_heart_bonus)
		and _expect_rate_close("%s daytime health tuning" % label, profile.day_health_damage_per_second, expected_day_health)
		and _expect_rate_close("%s night health bonus tuning" % label, profile.night_health_damage_bonus_per_second, expected_night_health_bonus)
	)

func _expect_clock_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= CLOCK_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false

func _expect_rate_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= RATE_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
