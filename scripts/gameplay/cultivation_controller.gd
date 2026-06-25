class_name CultivationController
extends Node

const PlayerCultivationStateScript := preload("res://scripts/player/player_cultivation_state.gd")

@export var player_path: NodePath
@export var role_route: PlayerCultivationState.RoleRoute = PlayerCultivationState.RoleRoute.GATE_DISCIPLE
@export var active_technique: PlayerCultivationState.Technique = PlayerCultivationState.Technique.BASIC_BREATHING
@export_range(1.0, 120.0, 1.0) var practice_seconds_per_input_second: float = 12.0

var _player: Node
var _cultivation_state: PlayerCultivationState = PlayerCultivationStateScript.new()

func _ready() -> void:
	_player = get_node_or_null(player_path)
	_cultivation_state.set_role_route(role_route)
	_cultivation_state.set_active_technique(active_technique)

func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_T):
		practice_for(delta * practice_seconds_per_input_second)

## Practices cultivation through this controller using the linked player's Dao Heart.
func practice_for(seconds: float) -> void:
	_cultivation_state.practice(seconds, _get_player_dao_heart())

## Returns the cultivation state model owned by this controller.
func get_cultivation_state() -> PlayerCultivationState:
	return _cultivation_state

## Returns cultivation state for HUDs and tests.
func get_status_snapshot() -> Dictionary[String, Variant]:
	return _cultivation_state.get_snapshot()

func _get_player_dao_heart() -> float:
	if _player == null or not _player.has_method("get_survival_stats"):
		return 100.0

	var stats: PlayerSurvivalStats = _player.call("get_survival_stats") as PlayerSurvivalStats

	if stats == null:
		return 100.0

	return stats.dao_heart
