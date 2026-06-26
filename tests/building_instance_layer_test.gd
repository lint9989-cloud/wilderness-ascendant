extends SceneTree

const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var layer: WorldBuildingLayer = WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	root.add_child(layer)

	var ghost_lamp: Node2D = layer.place_building(BuildingCatalogScript.GHOST_LAMP, Vector2(64.0, 64.0))
	if not _expect_true("ghost lamp is placed", ghost_lamp != null):
		layer.free()
		quit(1)
		return

	var building_id: String = String(ghost_lamp.get("building_id"))
	if not _expect_true("ghost lamp keeps catalog id", building_id == BuildingCatalogScript.GHOST_LAMP):
		layer.free()
		quit(1)
		return

	if not _expect_true("ghost lamp protects a nearby position", layer.is_position_protected(Vector2(96.0, 64.0))):
		layer.free()
		quit(1)
		return

	var campfire: Node2D = layer.place_building(BuildingCatalogScript.CAMPFIRE, Vector2.ZERO)
	if not (
		_expect_true("campfire uses existing path", campfire != null)
		and _expect_true("campfire count remains compatible", layer.count_campfires() == 1)
		and _expect_true("campfire protects through existing path", layer.is_position_protected(Vector2(32.0, 0.0)))
	):
		layer.free()
		quit(1)
		return

	var missing_building: Node2D = layer.place_building("missing_building", Vector2.ZERO)
	if not _expect_true("missing building returns null", missing_building == null):
		layer.free()
		quit(1)
		return

	layer.free()
	print("Building instance layer test passed.")
	quit(0)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false
