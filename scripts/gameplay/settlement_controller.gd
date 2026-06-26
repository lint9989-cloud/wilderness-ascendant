class_name SettlementController
extends Node2D

const CompanionWorkerScript := preload("res://scripts/gameplay/companion_worker.gd")
const SettlementWorkOrderScript := preload("res://scripts/gameplay/settlement_work_order.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export_range(0.5, 20.0, 0.5) var campfire_required_work: float = 6.0

var _player: Node2D
var _building_layer: WorldBuildingLayer
var _companions: Array[CompanionWorker] = []
var _work_orders: Array[SettlementWorkOrder] = []
var _completed_order_count: int = 0
var _next_companion_index: int = 0
var _next_order_index: int = 0
var _was_queue_pressed: bool = false

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node2D
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer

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
	if BuildingCatalogScript.get_building(building_id) == null:
		return false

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

	if active_order.add_work(work_amount):
		_complete_order(active_order)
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

func _complete_order(order: SettlementWorkOrder) -> void:
	_completed_order_count += 1

	if _building_layer == null:
		return

	if order.order_type == SettlementWorkOrder.BUILDING:
		_building_layer.place_building(order.building_id, order.target_position)
	elif order.order_type == SettlementWorkOrder.BUILD_CAMPFIRE:
		_building_layer.place_campfire(order.target_position)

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

func _prune_invalid_companions() -> void:
	var alive_companions: Array[CompanionWorker] = []

	for companion in _companions:
		if companion != null and is_instance_valid(companion) and companion.is_alive_companion():
			alive_companions.append(companion)

	_companions = alive_companions
