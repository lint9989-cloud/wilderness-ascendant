class_name SurvivalEnvironmentController
extends Node

const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")

@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export var player_path: NodePath
@export var time_system_path: NodePath
@export var building_layer_path: NodePath

var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _player: Node2D
var _time_system: WorldTimeSystem
var _building_layer: WorldBuildingLayerScript
var _current_biome_id: int = BiomeType.Id.MORTAL_VALLEY
var _current_profile: BiomePressureProfile = BiomePressureRules.create_profile(BiomeType.Id.MORTAL_VALLEY)

func _ready() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	_player = get_node_or_null(player_path) as Node2D
	_time_system = get_node_or_null(time_system_path) as WorldTimeSystem
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayerScript

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("SurvivalEnvironmentController could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		_on_world_generated(generator.last_map_data)

func _process(delta: float) -> void:
	refresh_environment_sample()
	_apply_current_pressure(delta)

## Re-samples the biome under the player without changing world generation data.
func refresh_environment_sample() -> void:
	if _map_data == null or _ground_layer == null or _player == null:
		return

	var relative_position := _player.global_position - _ground_layer.global_position
	var render_cell_size := maxf(_ground_layer.render_cell_size, 1.0)
	var cell_position := Vector2i(
		floori(relative_position.x / render_cell_size),
		floori(relative_position.y / render_cell_size)
	)
	var cell := _map_data.get_cell(cell_position)

	if cell == null or cell.biome_id == _current_biome_id:
		return

	_current_biome_id = cell.biome_id
	_current_profile = BiomePressureRules.create_profile(_current_biome_id)

## Returns the biome currently occupied by the player.
func get_current_biome_id() -> int:
	return _current_biome_id

## Returns the current pressure profile for gameplay systems and tests.
func get_current_profile() -> BiomePressureProfile:
	return _current_profile

## Returns time, biome, and active pressure values for HUD and debug tools.
func get_status_snapshot() -> Dictionary:
	var is_night_value := false
	var is_campfire_protected := false
	var day_value := 1
	var clock_text := "--:--"
	var period_name := "未知"

	if _time_system != null:
		is_night_value = _time_system.is_night()
		day_value = _time_system.day_number
		clock_text = _time_system.get_clock_text()
		period_name = _time_system.get_period_display_name()
		is_campfire_protected = _is_player_protected_by_campfire()

	return {
		"day_number": day_value,
		"clock_text": clock_text,
		"period_name": period_name,
		"is_night": is_night_value,
		"biome_id": _current_biome_id,
		"biome_name": BiomeType.get_display_name(_current_biome_id),
		"danger_level": _current_profile.get_danger_level(is_night_value),
		"dao_heart_drain_per_second": _get_active_dao_heart_drain(is_night_value, is_campfire_protected),
		"health_damage_per_second": _get_active_health_damage(is_night_value, is_campfire_protected),
		"campfire_protected": is_campfire_protected,
	}

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data
	_current_biome_id = BiomeType.Id.MORTAL_VALLEY
	_current_profile = BiomePressureRules.create_profile(_current_biome_id)
	refresh_environment_sample()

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
	var active_dao_heart_drain: float = _get_active_dao_heart_drain(
		is_night_value,
		is_campfire_protected
	)
	var active_health_damage: float = _get_active_health_damage(
		is_night_value,
		is_campfire_protected
	)
	stats.apply_environment_effects(
		delta,
		-active_dao_heart_drain,
		-active_health_damage
	)

func _is_player_protected_by_campfire() -> bool:
	return (
		_player != null
		and _building_layer != null
		and _building_layer.is_position_protected(_player.global_position)
	)

func _get_active_dao_heart_drain(is_night_value: bool, is_campfire_protected: bool) -> float:
	var result: float = _current_profile.get_dao_heart_drain_per_second(is_night_value)

	if is_night_value and is_campfire_protected:
		result -= _current_profile.night_dao_heart_drain_bonus_per_second

	return maxf(result, 0.0)

func _get_active_health_damage(is_night_value: bool, is_campfire_protected: bool) -> float:
	var result: float = _current_profile.get_health_damage_per_second(is_night_value)

	if is_night_value and is_campfire_protected:
		result -= _current_profile.night_health_damage_bonus_per_second

	return maxf(result, 0.0)
