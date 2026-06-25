class_name GhostNightThreatController
extends Node2D

@export var player_path: NodePath
@export var time_system_path: NodePath
@export var building_layer_path: NodePath
@export_range(0.0, 10.0, 0.05) var dao_heart_damage_per_second: float = 1.6
@export_range(0.0, 10.0, 0.05) var health_damage_per_second: float = 0.6
@export_range(1, 8, 1) var ghost_visual_count: int = 3

var _player: Node2D
var _time_system: WorldTimeSystem
var _building_layer: WorldBuildingLayer
var _threat_time: float = 0.0
var _ghosts_active: bool = false

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node2D
	_time_system = get_node_or_null(time_system_path) as WorldTimeSystem
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer

func _process(delta: float) -> void:
	advance_threat(delta)

func _draw() -> void:
	if not _ghosts_active or _player == null:
		return

	for index in range(ghost_visual_count):
		var angle := _threat_time * (0.85 + float(index) * 0.11) + TAU * float(index) / float(ghost_visual_count)
		var radius := 74.0 + 18.0 * sin(_threat_time * 1.7 + float(index))
		var ghost_position := to_local(_player.global_position + Vector2(cos(angle), sin(angle)) * radius)
		_draw_ghost(ghost_position, index)

## Advances unprotected-night ghost pressure and redraws procedural ghosts.
func advance_threat(delta: float) -> void:
	if delta <= 0.0 or is_nan(delta) or is_inf(delta):
		return

	_threat_time += delta
	_ghosts_active = _should_apply_ghost_pressure()

	if _ghosts_active and _player != null and _player.has_method("get_survival_stats"):
		var stats: PlayerSurvivalStats = _player.call("get_survival_stats") as PlayerSurvivalStats

		if stats != null:
			stats.apply_environment_effects(
				delta,
				-dao_heart_damage_per_second,
				-health_damage_per_second
			)

	queue_redraw()

## Returns current ghost-danger state for HUDs and tests.
func get_status_snapshot() -> Dictionary[String, Variant]:
	return {
		"ghosts_active": _ghosts_active,
		"is_night": _is_night(),
		"campfire_protected": _is_player_protected(),
		"visible_ghosts": ghost_visual_count if _ghosts_active else 0,
		"dao_heart_damage_per_second": dao_heart_damage_per_second if _ghosts_active else 0.0,
		"health_damage_per_second": health_damage_per_second if _ghosts_active else 0.0,
	}

func _should_apply_ghost_pressure() -> bool:
	return _is_night() and not _is_player_protected()

func _is_night() -> bool:
	return _time_system != null and _time_system.is_night()

func _is_player_protected() -> bool:
	return (
		_player != null
		and _building_layer != null
		and _building_layer.is_position_protected(_player.global_position)
	)

func _draw_ghost(center: Vector2, index: int) -> void:
	var pulse := 0.5 + 0.5 * sin(_threat_time * 4.0 + float(index))
	var veil_color := Color(0.72, 0.88, 1.0, 0.16 + pulse * 0.09)
	var eye_color := Color(0.95, 0.98, 1.0, 0.85)

	draw_circle(center, 18.0 + pulse * 4.0, veil_color)
	draw_circle(center + Vector2(-6.0, -3.0), 2.2, eye_color)
	draw_circle(center + Vector2(6.0, -3.0), 2.2, eye_color)
	draw_line(center + Vector2(-8.0, 9.0), center + Vector2(-15.0, 20.0), veil_color, 3.0)
	draw_line(center + Vector2(0.0, 11.0), center + Vector2(0.0, 23.0), veil_color, 3.0)
	draw_line(center + Vector2(8.0, 9.0), center + Vector2(15.0, 20.0), veil_color, 3.0)
