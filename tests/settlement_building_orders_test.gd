extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const SettlementControllerScript := preload("res://scripts/gameplay/settlement_controller.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_companion_can_build_catalog_buildings()
	if passed:
		print("Settlement building orders test passed.")
		quit(0)
	else:
		quit(1)

func _validate_companion_can_build_catalog_buildings() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)

	var layer := WorldBuildingLayerScript.new()
	layer.name = "BuildingLayer"
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	host.add_child(layer)

	var settlement := SettlementControllerScript.new()
	settlement.name = "SettlementController"
	settlement.building_layer_path = NodePath("../BuildingLayer")
	host.add_child(settlement)
	settlement._ready()

	settlement.add_companion("worker_01", Vector2.ZERO)
	var fence_enqueued: bool = settlement.enqueue_building_order(BuildingCatalogScript.WOODEN_FENCE, Vector2(64.0, 0.0))
	_advance_for_seconds(settlement, 12)
	var fence_completed_count: int = settlement.get_completed_order_count()
	var fence_child_count: int = layer.get_child_count()
	var fence_building_id := ""
	if fence_child_count > 0:
		fence_building_id = String(layer.get_child(0).get("building_id"))
	var invalid_enqueued: bool = settlement.enqueue_building_order("missing_building", Vector2(128.0, 0.0))

	var campfire_enqueued: bool = settlement.enqueue_work_order(SettlementWorkOrder.BUILD_CAMPFIRE, Vector2(128.0, 0.0))
	_advance_for_seconds(settlement, 12)
	var invalid_generic_enqueued: bool = settlement.enqueue_work_order(SettlementWorkOrder.BUILDING, Vector2(192.0, 0.0))

	var passed := (
		_expect_true("fence order enqueued", fence_enqueued)
		and _expect_true("fence order completed", fence_completed_count == 1)
		and _expect_true("generic building placed", fence_child_count == 1)
		and _expect_true("generic building keeps requested id", fence_building_id == BuildingCatalogScript.WOODEN_FENCE)
		and _expect_true("invalid building order is rejected", not invalid_enqueued)
		and _expect_true("legacy campfire order still enqueues", campfire_enqueued)
		and _expect_true("legacy campfire order still places campfire", layer.count_campfires() == 1)
		and _expect_true("generic building order without id is rejected", not invalid_generic_enqueued)
	)

	host.free()
	return passed

func _advance_for_seconds(settlement: Node, seconds: int) -> void:
	for _index in range(seconds):
		settlement.advance_settlement(1.0)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
