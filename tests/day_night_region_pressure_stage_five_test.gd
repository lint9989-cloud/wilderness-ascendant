extends SceneTree

const WorldTimeSystemScript := preload("res://scripts/world/world_time_system.gd")
const BiomePressureRulesScript := preload("res://scripts/world/biome_pressure_rules.gd")
const PlayerSurvivalStatsScript := preload("res://scripts/player/player_survival_stats.gd")
const WorldClockHudScript := preload("res://scripts/ui/world_clock_hud.gd")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

const FLOAT_EPSILON: float = 0.001

func _init() -> void:
	if not _validate_day_night_cycle():
		quit(1)
		return

	if not _validate_biome_pressure_profiles():
		quit(1)
		return

	if not _validate_pressure_application():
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

	if not _expect_close("time wraps after midnight", time_system.time_of_day, 0.10):
		time_system.free()
		return false

	time_system.advance_time(20.0)
	var returned_to_day := time_system.get_period() == WorldTimeSystem.Period.DAY
	time_system.free()
	return _expect_true("clock returns to day", returned_to_day)

func _validate_biome_pressure_profiles() -> bool:
	var valley := BiomePressureRulesScript.create_profile(BiomeType.Id.MORTAL_VALLEY)
	var bamboo := BiomePressureRulesScript.create_profile(BiomeType.Id.SPIRIT_BAMBOO_FOREST)
	var corrupted := BiomePressureRulesScript.create_profile(BiomeType.Id.CORRUPTED_WOOD_FOREST)
	var swamp := BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)
	var sword_grave := BiomePressureRulesScript.create_profile(BiomeType.Id.SWORD_GRAVE_WASTELAND)

	return (
		_expect_close("valley has no daytime mind pressure", valley.get_mind_drain_per_second(false), 0.0)
		and _expect_close("valley does not damage health at night", valley.get_health_damage_per_second(true), 0.0)
		and _expect_true("night pressures the valley", valley.get_mind_drain_per_second(true) > 0.0)
		and _expect_true("bamboo forest has the best early spirit gain", bamboo.spirit_gain_per_second > valley.spirit_gain_per_second)
		and _expect_true("corrupted forest damages health", corrupted.get_health_damage_per_second(false) > 0.0)
		and _expect_true("swamp mind pressure exceeds corrupted forest", swamp.get_mind_drain_per_second(false) > corrupted.get_mind_drain_per_second(false))
		and _expect_true("sword grave has the highest base danger", sword_grave.danger_level > swamp.danger_level)
		and _expect_true("night raises danger", sword_grave.get_danger_level(true) > sword_grave.get_danger_level(false))
	)

func _validate_pressure_application() -> bool:
	var valley := BiomePressureRulesScript.create_profile(BiomeType.Id.MORTAL_VALLEY)
	var valley_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	valley_stats.apply_environment_effects(
		10.0,
		-valley.get_mind_drain_per_second(true),
		-valley.get_health_damage_per_second(true),
		valley.spirit_gain_per_second
	)

	if not _expect_true("new player keeps almost all mind after ten valley night seconds", valley_stats.mind > 99.0):
		return false

	if not _expect_close("valley night does not damage health", valley_stats.health, valley_stats.max_health):
		return false

	var swamp := BiomePressureRulesScript.create_profile(BiomeType.Id.YIN_MIST_SWAMP)
	var swamp_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	var initial_spirit := swamp_stats.spirit
	swamp_stats.apply_environment_effects(
		10.0,
		-swamp.get_mind_drain_per_second(true),
		-swamp.get_health_damage_per_second(true),
		swamp.spirit_gain_per_second
	)

	return (
		_expect_true("swamp night lowers mind", swamp_stats.mind < swamp_stats.max_mind)
		and _expect_true("swamp night lowers health", swamp_stats.health < swamp_stats.max_health)
		and _expect_true("dangerous regions still provide spirit", swamp_stats.spirit > initial_spirit)
	)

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

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= FLOAT_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
