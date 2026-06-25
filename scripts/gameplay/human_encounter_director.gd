class_name HumanEncounterDirector
extends Node2D

const HumanEncounterActorScript := preload("res://scripts/gameplay/human_encounter_actor.gd")

@export var player_path: NodePath
@export var settlement_path: NodePath
@export var encounter_seed: int = 1001
@export_range(64.0, 512.0, 8.0) var interaction_radius: float = 128.0
@export_range(1.0, 240.0, 1.0) var spawn_interval_seconds: float = 75.0
@export_range(0, 6, 1) var maximum_active_humans: int = 2

var _player: Node2D
var _settlement: SettlementController
var _rng := RandomNumberGenerator.new()
var _spawn_timer: float = 0.0
var _next_actor_index: int = 0
var _forced_refinements: int = 0
var _was_recruit_pressed: bool = false
var _was_refine_pressed: bool = false

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node2D
	_settlement = get_node_or_null(settlement_path) as SettlementController
	_rng.seed = encounter_seed

func _process(delta: float) -> void:
	_handle_choice_input()
	advance_director(delta)

## Advances deterministic human encounter spawning and forced refinement checks.
func advance_director(delta: float) -> void:
	if delta <= 0.0 or is_nan(delta) or is_inf(delta):
		return

	_spawn_timer += delta

	if _spawn_timer >= spawn_interval_seconds and get_available_human_count() < maximum_active_humans:
		_spawn_timer = 0.0
		spawn_encounter_near_player()

	_apply_forced_refinement()

## Spawns a procedural human encounter at an exact world position.
func spawn_encounter_at(spawn_position: Vector2) -> HumanEncounterActor:
	var actor: HumanEncounterActor = HumanEncounterActorScript.new()
	var actor_id := "human_%02d" % _next_actor_index
	_next_actor_index += 1
	add_child(actor)
	actor.setup(actor_id, spawn_position, "流民%s" % _next_actor_index)
	return actor

## Spawns a deterministic encounter around the player.
func spawn_encounter_near_player() -> HumanEncounterActor:
	var origin := Vector2.ZERO

	if _player != null:
		origin = _player.global_position

	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(96.0, 180.0)
	return spawn_encounter_at(origin + Vector2(cos(angle), sin(angle)) * distance)

## Recruits the nearest available human as a settlement companion.
func recruit_nearest_human() -> bool:
	var actor := _find_nearest_available_human()

	if actor == null:
		return false

	if _settlement != null:
		_settlement.add_companion(actor.actor_id, actor.global_position)

	actor.consume("recruited")
	return true

## Refines the nearest available human and increases hidden demon intent.
func refine_nearest_human() -> bool:
	var actor := _find_nearest_available_human()

	if actor == null:
		return false

	_refine_actor(actor, actor.refinement_value)
	return true

## Returns active, still-available human encounters.
func get_available_human_count() -> int:
	var count := 0

	for child in get_children():
		var actor := child as HumanEncounterActor

		if actor != null and actor.is_available():
			count += 1

	return count

## Returns encounter and refinement state for HUDs and tests.
func get_status_snapshot() -> Dictionary[String, Variant]:
	return {
		"available_humans": get_available_human_count(),
		"forced_refinements": _forced_refinements,
	}

func _handle_choice_input() -> void:
	var recruit_pressed := Input.is_key_pressed(KEY_Q)
	var refine_pressed := Input.is_key_pressed(KEY_V)

	if recruit_pressed and not _was_recruit_pressed:
		recruit_nearest_human()

	if refine_pressed and not _was_refine_pressed:
		refine_nearest_human()

	_was_recruit_pressed = recruit_pressed
	_was_refine_pressed = refine_pressed

func _apply_forced_refinement() -> void:
	if _player == null or not _player.has_method("get_demon_state") or not _player.has_method("get_survival_stats"):
		return

	var stats: PlayerSurvivalStats = _player.call("get_survival_stats") as PlayerSurvivalStats
	var demon_state: PlayerDemonState = _player.call("get_demon_state") as PlayerDemonState

	if stats == null or demon_state == null:
		return

	var has_human_nearby := _has_nearby_human_target()

	if not demon_state.should_force_refinement(stats.dao_heart, has_human_nearby):
		return

	var actor := _find_nearest_available_human()

	if actor != null:
		_refine_actor(actor, actor.refinement_value)
		_forced_refinements += 1
		return

	if _settlement != null and _settlement.consume_nearest_companion_for_refinement(_player.global_position, interaction_radius):
		_record_player_refinement(25.0)
		_forced_refinements += 1

func _has_nearby_human_target() -> bool:
	if _find_nearest_available_human() != null:
		return true

	if _player == null or _settlement == null:
		return false

	return _settlement.get_companion_count() > 0

func _find_nearest_available_human() -> HumanEncounterActor:
	if _player == null:
		return null

	var nearest: HumanEncounterActor = null
	var nearest_distance := interaction_radius

	for child in get_children():
		var actor := child as HumanEncounterActor

		if actor == null or not actor.is_available():
			continue

		var distance := actor.global_position.distance_to(_player.global_position)

		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = actor

	return nearest

func _refine_actor(actor: HumanEncounterActor, refinement_value: float) -> void:
	_record_player_refinement(refinement_value)
	actor.consume("refined")

func _record_player_refinement(refinement_value: float) -> void:
	if _player != null and _player.has_method("record_human_refinement"):
		_player.call("record_human_refinement", refinement_value)
