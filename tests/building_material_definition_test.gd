extends SceneTree

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const PlayerCultivationStateScript := preload("res://scripts/player/player_cultivation_state.gd")

func _init() -> void:
	var passed := true
	passed = _validate_material_count() and passed
	passed = _validate_building_count() and passed
	passed = _validate_building_recipes_reference_materials() and passed
	passed = _validate_realm_unlocks() and passed
	if passed:
		print("Building material definition test passed.")
		quit(0)
	else:
		quit(1)

func _validate_material_count() -> bool:
	var materials := MaterialCatalogScript.get_all_materials()
	return _expect_true("first version exposes exactly 18 materials", materials.size() == 18)

func _validate_building_count() -> bool:
	var buildings := BuildingCatalogScript.get_all_buildings()
	return _expect_true("first version exposes exactly 12 buildings", buildings.size() == 12)

func _validate_building_recipes_reference_materials() -> bool:
	var material_ids := MaterialCatalogScript.get_material_ids()
	for building in BuildingCatalogScript.get_all_buildings():
		if building.id.is_empty():
			return _fail("building id is empty")
		if building.recipe.is_empty():
			return _fail("building recipe is empty: %s" % building.id)
		for material_id in building.recipe.keys():
			if not material_ids.has(String(material_id)):
				return _fail("unknown material %s in recipe %s" % [material_id, building.id])
	return true

func _validate_realm_unlocks() -> bool:
	var mortal_ids := BuildingCatalogScript.get_unlocked_building_ids(PlayerCultivationState.Realm.MORTAL)
	var qi_ids := BuildingCatalogScript.get_unlocked_building_ids(PlayerCultivationState.Realm.QI_CONDENSATION)
	var foundation_ids := BuildingCatalogScript.get_unlocked_building_ids(PlayerCultivationState.Realm.FOUNDATION)
	var core_ids := BuildingCatalogScript.get_unlocked_building_ids(PlayerCultivationState.Realm.GOLDEN_CORE)
	return (
		_expect_true("mortal unlocks campfire", mortal_ids.has(BuildingCatalogScript.CAMPFIRE))
		and _expect_true("mortal does not unlock alchemy furnace", not mortal_ids.has(BuildingCatalogScript.ALCHEMY_FURNACE))
		and _expect_true("qi unlocks alchemy furnace", qi_ids.has(BuildingCatalogScript.ALCHEMY_FURNACE))
		and _expect_true("foundation unlocks forge", foundation_ids.has(BuildingCatalogScript.FORGE))
		and _expect_true("golden core unlocks animal pen", core_ids.has(BuildingCatalogScript.ANIMAL_PEN))
	)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value

func _fail(message: String) -> bool:
	printerr("Failed: %s" % message)
	return false
