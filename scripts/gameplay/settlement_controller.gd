class_name SettlementController
extends Node2D

const CompanionWorkerScript := preload("res://scripts/gameplay/companion_worker.gd")
const SettlementWorkOrderScript := preload("res://scripts/gameplay/settlement_work_order.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingPlacementValidatorScript := preload("res://scripts/buildings/building_placement_validator.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export_range(0.5, 20.0, 0.5) var campfire_required_work: float = 6.0

var _player: Node2D
var _building_layer: WorldBuildingLayer
var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _companions: Array[CompanionWorker] = []
var _work_orders: Array[SettlementWorkOrder] = []
var _completed_order_count: int = 0
var _next_companion_index: int = 0
var _next_order_index: int = 0
var _was_queue_pressed: bool = false
var _placement_validator := BuildingPlacementValidatorScript.new()

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node2D
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer

	var generator := get_node_or_null(world_generator_path) as WorldGenerator
	if generator != null:
		generator.world_generated.connect(_on_world_generated)
		_map_data = generator.last_map_data

func _process(delta: float) -> void:
	_handle_debug_queue_input()
	advance_settlement(delta)

## Adds one recruited companion worker to the settlement.
func add_companion(companion_id: String = "", spawn_position: Vector2 = Vector2.ZERO) -> CompanionWorker:
	var companion: CompanionWorker = CompanionWorkerScript.new()
	var resolved_id := companion_id

	if resolved_id.is_empty():
		resolved_id = "companion_%02d" % _next_companion_index

	_next_companion_index += 1

	if spawn_position == Vector2.ZERO and _player != null:
		spawn_position = _player.global_position + Vector2(34.0 + float(_companions.size()) * 12.0, 24.0)

	add_child(companion)
	companion.setup(resolved_id, spawn_position)
	_companions.append(companion)
	return companion

## Adds a build order to the settlement work queue.
func enqueue_work_order(order_type: String, target_position: Vector2) -> bool:
	if order_type.is_empty():
		return false

	if order_type == SettlementWorkOrder.BUILD_CAMPFIRE:
		return enqueue_building_order(BuildingCatalogScript.CAMPFIRE, target_position)

	if order_type == SettlementWorkOrder.BUILDING:
		return false

	var order: SettlementWorkOrder = SettlementWorkOrderScript.new()
	order.setup(
		"order_%02d" % _next_order_index,
		order_type,
		target_position,
		_get_required_work(order_type)
	)
	_next_order_index += 1
	_work_orders.append(order)
	return true

## Adds a catalog building work order to the companion queue.
func enqueue_building_order(building_id: String, target_position: Vector2) -> bool:
	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		return false

	if _map_data != null:
		var target_cell := _scene_position_to_cell(target_position)
		if not _placement_validator.can_place_building(_map_data, building_id, target_cell):
			return false
		_map_data.mark_structure_footprint(target_cell, definition.get("footprint"))

	var order: SettlementWorkOrder = SettlementWorkOrderScript.new()
	order.setup_building_order(
		"order_%02d" % _next_order_index,
		building_id,
		target_position,
		_get_required_work_for_building(building_id)
	)
	_next_order_index += 1
	_work_orders.append(order)
	return true

## Advances companion AI and completes queued work orders.
func advance_settlement(delta: float) -> void:
	if delta <= 0.0 or is_nan(delta) or is_inf(delta):
		return

	_prune_invalid_companions()

	if _companions.is_empty() or _work_orders.is_empty():
		return

	var active_order := _work_orders[0]
	var work_amount := _get_total_work_power() * delta
	var target_position := active_order.target_position

	for companion in _companions:
		if companion != null and companion.is_alive_companion():
			companion.global_position = companion.global_position.lerp(target_position, clampf(delta * 1.5, 0.0, 1.0))

	if active_order.add_work(work_amount) and _complete_order(active_order):
		_work_orders.pop_front()

## Returns how many live companions are currently available.
func get_companion_count() -> int:
	_prune_invalid_companions()
	return _companions.size()

## Returns how many work orders have completed.
func get_completed_order_count() -> int:
	return _completed_order_count

## Returns how many work orders are waiting or in progress.
func get_pending_order_count() -> int:
	return _work_orders.size()

## Consumes the nearest live companion within radius for forced refinement.
func consume_nearest_companion_for_refinement(origin: Vector2, maximum_distance: float) -> bool:
	_prune_invalid_companions()
	var nearest_index := -1
	var nearest_distance := maximum_distance

	for index in range(_companions.size()):
		var companion := _companions[index]

		if companion == null or not companion.is_alive_companion():
			continue

		var distance := companion.global_position.distance_to(origin)

		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_index = index

	if nearest_index < 0:
		return false

	var companion_to_consume := _companions[nearest_index]
	_companions.remove_at(nearest_index)
	companion_to_consume.consume_for_refinement()
	return true

## Returns settlement status for HUDs and tests.
func get_status_snapshot() -> Dictionary[String, Variant]:
	return {
		"companions": get_companion_count(),
		"pending_orders": get_pending_order_count(),
		"completed_orders": _completed_order_count,
	}

func _handle_debug_queue_input() -> void:
	var queue_pressed := Input.is_key_pressed(KEY_B)

	if queue_pressed and not _was_queue_pressed and _player != null:
		enqueue_work_order(SettlementWorkOrder.BUILD_CAMPFIRE, _player.global_position + Vector2(72.0, 0.0))

	_was_queue_pressed = queue_pressed

func _get_total_work_power() -> float:
	var total := 0.0

	for companion in _companions:
		if companion != null and companion.is_alive_companion():
			total += companion.work_power

	return total

func _complete_order(order: SettlementWorkOrder) -> bool:
	var placed: Node2D = null
	var building_id := ""
	if order.order_type == SettlementWorkOrder.BUILDING:
		if _building_layer == null:
			return false
		building_id = order.building_id
		placed = _building_layer.place_building(building_id, order.target_position)
	elif order.order_type == SettlementWorkOrder.BUILD_CAMPFIRE:
		if _building_layer == null:
			return false
		building_id = BuildingCatalogScript.CAMPFIRE
		placed = _building_layer.place_building(building_id, order.target_position)

	if placed != null and not building_id.is_empty():
		_reserve_building_footprint(building_id, order.target_position)
		_completed_order_count += 1
		return true

	if order.order_type != SettlementWorkOrder.BUILDING and order.order_type != SettlementWorkOrder.BUILD_CAMPFIRE:
		_completed_order_count += 1
		return true

	return false

func _get_required_work(order_type: String) -> float:
	match order_type:
		SettlementWorkOrder.BUILD_CAMPFIRE:
			return _get_required_work_for_building(BuildingCatalogScript.CAMPFIRE)
		_:
			return campfire_required_work

func _get_required_work_for_building(building_id: String) -> float:
	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		return campfire_required_work

	var footprint: Vector2i = definition.get("footprint")
	return campfire_required_work * float(maxi(footprint.x, 1) * maxi(footprint.y, 1))

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data

func _reserve_building_footprint(building_id: String, scene_position: Vector2) -> void:
	if _map_data == null:
		return

	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		return

	_map_data.mark_structure_footprint(_scene_position_to_cell(scene_position), definition.get("footprint"))

func _scene_position_to_cell(scene_position: Vector2) -> Vector2i:
	if _ground_layer != null:
		var render_cell_size := maxf(_ground_layer.render_cell_size, 1.0)
		return Vector2i(
			int(floor(scene_position.x / render_cell_size)),
			int(floor(scene_position.y / render_cell_size))
		)

	if _map_data != null:
		var cell_size := maxf(float(_map_data.cell_size), 1.0)
		return Vector2i(
			int(floor(scene_position.x / cell_size)),
			int(floor(scene_position.y / cell_size))
		)

	return Vector2i.ZERO

func _prune_invalid_companions() -> void:
	var alive_companions: Array[CompanionWorker] = []

	for companion in _companions:
		if companion != null and is_instance_valid(companion) and companion.is_alive_companion():
			alive_companions.append(companion)

	_companions = alive_companions
