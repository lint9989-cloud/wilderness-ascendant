# Building Material Ecology Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first playable building-material-ecology loop: realm-gated buildings, 18 first-version materials, biome-based resources, blueprint placement, material consumption, and generalized companion construction.

**Architecture:** Keep logic data and rendering separated. Add small catalog/data scripts for materials and buildings, a deterministic ecology generator that writes resource markers into `WorldMapData`, a placement validator that reads map data only, and construction controllers/layers that consume those data objects. Existing `WorldGenerator`, `WorldResourceInstanceLayer`, `WorldBuildingLayer`, `GamePlayer`, and `SettlementController` remain focused and gain narrow integration points instead of becoming monoliths.

**Tech Stack:** Godot 4.x, GDScript with static typing, `RandomNumberGenerator`, Godot headless tests.

---

## Scope and sequencing

The design spec covers one dependent vertical slice, not independent products. The correct execution order is:

1. Definitions.
2. Ecology resource generation.
3. Blueprint and placement validation.
4. Building instances and layer.
5. Player construction controller.
6. UI and scene integration.
7. Companion construction expansion.
8. Full verification.

Do not stage the existing `assets/guge` and `assets/guge/zhengmian` working tree changes. All git commands in this plan use explicit file paths.

## File structure

Create:

- `scripts/resources/material_definition.gd` — one material id/name/category/stack description.
- `scripts/resources/material_catalog.gd` — first-version 18 material ids and display names.
- `scripts/resources/resource_node_definition.gd` — a gatherable ecology node definition.
- `scripts/resources/resource_node_catalog.gd` — maps biomes to resource node spawn weights and gather yields.
- `scripts/world/world_ecology_resource_generator.gd` — deterministic biome-based resource marker generation.
- `scripts/buildings/building_definition.gd` — one building id/name/category/realm/recipe/footprint.
- `scripts/buildings/building_catalog.gd` — 12 first-version buildings and recipes.
- `scripts/buildings/building_blueprint_data.gd` — blueprint position/material/progress data.
- `scripts/buildings/building_placement_validator.gd` — pure placement checks from map data.
- `scripts/buildings/building_instance.gd` — procedural first-version building visual and protection query.
- `scenes/buildings/generic_building.tscn` — reusable procedural building scene.
- `scripts/buildings/building_construction_controller.gd` — player-facing construction request and material consumption.
- `scripts/ui/building_menu_hud.gd` — minimal building list, unlock state, and controls.
- `tests/building_material_definition_test.gd`
- `tests/ecology_resource_generation_test.gd`
- `tests/building_placement_validator_test.gd`
- `tests/building_construction_flow_test.gd`
- `tests/settlement_building_orders_test.gd`

Modify:

- `scripts/world/world_resource_type.gd` — expose new first-version material ids while preserving old ids.
- `scripts/world/world_generator.gd` — call ecology generator behind an export flag.
- `scripts/world/world_spawn_generator.gd` — keep spawn resources compatible with new material catalog.
- `scripts/map/world_resource_instance_layer.gd` — instantiate scenes for new resource ids using the generic resource scene when needed.
- `scripts/resources/world_resource_instance.gd` — support catalog display names and new resource drawing branches.
- `scripts/map/world_building_layer.gd` — support `place_building()` while preserving `place_campfire()`.
- `scripts/player/game_player.gd` — route building placement through construction controller instead of special-casing only campfire.
- `scripts/gameplay/settlement_work_order.gd` — store arbitrary `building_id`.
- `scripts/gameplay/settlement_controller.gd` — enqueue and complete arbitrary building orders.
- `scenes/map/game_map.tscn` — add construction controller and building menu HUD.
- Existing tests that set stage-specific generation should disable `generate_ecology_resources` when asserting old stage scope.

---

## Task 1: Material and building catalogs

**Files:**

- Create: `scripts/resources/material_definition.gd`
- Create: `scripts/resources/material_catalog.gd`
- Create: `scripts/buildings/building_definition.gd`
- Create: `scripts/buildings/building_catalog.gd`
- Modify: `scripts/world/world_resource_type.gd`
- Test: `tests/building_material_definition_test.gd`

- [ ] **Step 1: Write the failing definition test**

Create `tests/building_material_definition_test.gd`:

```gdscript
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
```

- [ ] **Step 2: Run the test and verify it fails**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_material_definition_test.gd'
```

Expected: FAIL because `material_catalog.gd` and `building_catalog.gd` do not exist.

- [ ] **Step 3: Add material data classes**

Create `scripts/resources/material_definition.gd` with:

```gdscript
class_name MaterialDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var category: String = ""
var max_stack: int = 99

## Configures one material definition used by inventory, recipes, and resource nodes.
func setup(new_id: String, new_display_name: String, new_category: String, new_max_stack: int = 99) -> void:
	id = new_id
	display_name = new_display_name
	category = new_category
	max_stack = maxi(new_max_stack, 1)
```

Create `scripts/resources/material_catalog.gd` with exact first-version ids:

```gdscript
class_name MaterialCatalog
extends RefCounted

const MaterialDefinitionScript := preload("res://scripts/resources/material_definition.gd")

const WOOD: String = "tree"
const STONE: String = "stone"
const GRASS: String = "grass"
const VINE: String = "vine"
const BERRY: String = "food"
const RAW_MEAT: String = "raw_meat"
const HIDE: String = "hide"
const BONE: String = "bone"
const HERB: String = "herb"
const SPIRIT_HERB: String = "spirit_herb"
const SPIRIT_DEW: String = "spirit_dew"
const GHOSTLIGHT_GRASS: String = "ghostlight_grass"
const IRON_ORE: String = "iron_ore"
const BROKEN_SWORD_FRAGMENT: String = "broken_sword_fragment"
const SPIRIT_STONE_SHARD: String = "spirit_stone_shard"
const PLANK: String = "plank"
const STONE_BRICK: String = "stone_brick"
const GRASS_ROPE: String = "grass_rope"

const CATEGORY_NATURE: String = "nature"
const CATEGORY_ANIMAL: String = "animal"
const CATEGORY_SPIRIT: String = "spirit"
const CATEGORY_MINERAL: String = "mineral"
const CATEGORY_PROCESSED: String = "processed"

static func get_all_materials() -> Array[MaterialDefinition]:
	return [
		_create(WOOD, "木材", CATEGORY_NATURE),
		_create(STONE, "石头", CATEGORY_NATURE),
		_create(GRASS, "野草", CATEGORY_NATURE),
		_create(VINE, "藤蔓", CATEGORY_NATURE),
		_create(BERRY, "浆果", CATEGORY_ANIMAL),
		_create(RAW_MEAT, "生肉", CATEGORY_ANIMAL),
		_create(HIDE, "兽皮", CATEGORY_ANIMAL),
		_create(BONE, "骨头", CATEGORY_ANIMAL),
		_create(HERB, "草药", CATEGORY_SPIRIT),
		_create(SPIRIT_HERB, "灵草", CATEGORY_SPIRIT),
		_create(SPIRIT_DEW, "灵露", CATEGORY_SPIRIT),
		_create(GHOSTLIGHT_GRASS, "鬼火草", CATEGORY_SPIRIT),
		_create(IRON_ORE, "铁矿", CATEGORY_MINERAL),
		_create(BROKEN_SWORD_FRAGMENT, "残剑碎片", CATEGORY_MINERAL),
		_create(SPIRIT_STONE_SHARD, "灵石碎片", CATEGORY_MINERAL),
		_create(PLANK, "木板", CATEGORY_PROCESSED),
		_create(STONE_BRICK, "石砖", CATEGORY_PROCESSED),
		_create(GRASS_ROPE, "草绳", CATEGORY_PROCESSED),
	]

static func get_material_ids() -> Array[String]:
	var ids: Array[String] = []
	for material in get_all_materials():
		ids.append(material.id)
	return ids

static func has_material(material_id: String) -> bool:
	return get_material_ids().has(material_id)

static func get_display_name(material_id: String) -> String:
	for material in get_all_materials():
		if material.id == material_id:
			return material.display_name
	return "未知材料"

static func _create(material_id: String, display_name: String, category: String) -> MaterialDefinition:
	var definition: MaterialDefinition = MaterialDefinitionScript.new()
	definition.setup(material_id, display_name, category)
	return definition
```

- [ ] **Step 4: Add building data classes**

Create `scripts/buildings/building_definition.gd`:

```gdscript
class_name BuildingDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var category: String = ""
var unlock_realm: PlayerCultivationState.Realm = PlayerCultivationState.Realm.MORTAL
var recipe: Dictionary = {}
var footprint: Vector2i = Vector2i.ONE
var blocks_movement: bool = true
var protection_radius: float = 0.0

## Configures one buildable definition consumed by UI, validation, and building layers.
func setup(
	new_id: String,
	new_display_name: String,
	new_category: String,
	new_unlock_realm: PlayerCultivationState.Realm,
	new_recipe: Dictionary,
	new_footprint: Vector2i = Vector2i.ONE,
	new_blocks_movement: bool = true,
	new_protection_radius: float = 0.0
) -> void:
	id = new_id
	display_name = new_display_name
	category = new_category
	unlock_realm = new_unlock_realm
	recipe = new_recipe.duplicate()
	footprint = Vector2i(maxi(new_footprint.x, 1), maxi(new_footprint.y, 1))
	blocks_movement = new_blocks_movement
	protection_radius = maxf(new_protection_radius, 0.0)
```

Create `scripts/buildings/building_catalog.gd` with all 12 buildings and recipes from the spec. Use constants:

```gdscript
class_name BuildingCatalog
extends RefCounted

const BuildingDefinitionScript := preload("res://scripts/buildings/building_definition.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const CAMPFIRE: String = "campfire"
const STRAW_MAT: String = "straw_mat"
const SIMPLE_CHEST: String = "simple_chest"
const SIMPLE_WORKSHOP: String = "simple_workshop"
const DRYING_RACK: String = "drying_rack"
const HERB_GARDEN: String = "herb_garden"
const SPIRIT_CUSHION: String = "spirit_cushion"
const ALCHEMY_FURNACE: String = "alchemy_furnace"
const FORGE: String = "forge"
const WOODEN_FENCE: String = "wooden_fence"
const GHOST_LAMP: String = "ghost_lamp"
const ANIMAL_PEN: String = "animal_pen"

static func get_all_buildings() -> Array[BuildingDefinition]:
	return [
		_create(CAMPFIRE, "火堆", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalog.WOOD: 3, MaterialCatalog.STONE: 1, MaterialCatalog.GRASS: 2}, Vector2i.ONE, true, 160.0),
		_create(STRAW_MAT, "草席", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalog.GRASS: 6, MaterialCatalog.VINE: 2}),
		_create(SIMPLE_CHEST, "储物箱", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalog.PLANK: 4, MaterialCatalog.STONE: 2}),
		_create(SIMPLE_WORKSHOP, "简易工坊", "制造", PlayerCultivationState.Realm.MORTAL, {MaterialCatalog.WOOD: 8, MaterialCatalog.STONE: 4, MaterialCatalog.GRASS_ROPE: 2}, Vector2i(2, 1)),
		_create(DRYING_RACK, "晾晒架", "食物", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalog.WOOD: 4, MaterialCatalog.VINE: 3, MaterialCatalog.GRASS_ROPE: 2}, Vector2i(2, 1)),
		_create(HERB_GARDEN, "药圃", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalog.WOOD: 4, MaterialCatalog.STONE: 4, MaterialCatalog.HERB: 2, MaterialCatalog.SPIRIT_DEW: 1}, Vector2i(2, 2), false),
		_create(SPIRIT_CUSHION, "聚灵蒲团", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalog.GRASS: 8, MaterialCatalog.SPIRIT_HERB: 2, MaterialCatalog.SPIRIT_STONE_SHARD: 1}, Vector2i.ONE, false),
		_create(ALCHEMY_FURNACE, "炼丹炉", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalog.STONE_BRICK: 8, MaterialCatalog.STONE: 4, MaterialCatalog.SPIRIT_STONE_SHARD: 2, MaterialCatalog.WOOD: 4}),
		_create(FORGE, "锻造台", "制造", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalog.STONE_BRICK: 10, MaterialCatalog.IRON_ORE: 6, MaterialCatalog.WOOD: 6, MaterialCatalog.BROKEN_SWORD_FRAGMENT: 1}, Vector2i(2, 1)),
		_create(WOODEN_FENCE, "木栅栏", "防御", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalog.WOOD: 3, MaterialCatalog.VINE: 1}),
		_create(GHOST_LAMP, "驱鬼灯", "防御", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalog.WOOD: 2, MaterialCatalog.BONE: 2, MaterialCatalog.SPIRIT_STONE_SHARD: 1, MaterialCatalog.GHOSTLIGHT_GRASS: 1}, Vector2i.ONE, true, 120.0),
		_create(ANIMAL_PEN, "简易兽圈", "生产", PlayerCultivationState.Realm.GOLDEN_CORE, {MaterialCatalog.WOOD: 12, MaterialCatalog.GRASS_ROPE: 6, MaterialCatalog.HIDE: 2, MaterialCatalog.GRASS: 4}, Vector2i(3, 2)),
	]

static func get_building(building_id: String) -> BuildingDefinition:
	for building in get_all_buildings():
		if building.id == building_id:
			return building
	return null

static func get_unlocked_building_ids(realm: PlayerCultivationState.Realm) -> Array[String]:
	var ids: Array[String] = []
	for building in get_all_buildings():
		if realm >= building.unlock_realm:
			ids.append(building.id)
	return ids

static func can_build_in_realm(building_id: String, realm: PlayerCultivationState.Realm) -> bool:
	var building := get_building(building_id)
	return building != null and realm >= building.unlock_realm

static func _create(
	building_id: String,
	display_name: String,
	category: String,
	realm: PlayerCultivationState.Realm,
	recipe: Dictionary,
	footprint: Vector2i = Vector2i.ONE,
	blocks_movement: bool = true,
	protection_radius: float = 0.0
) -> BuildingDefinition:
	var definition: BuildingDefinition = BuildingDefinitionScript.new()
	definition.setup(building_id, display_name, category, realm, recipe, footprint, blocks_movement, protection_radius)
	return definition
```

- [ ] **Step 5: Preserve old resource ids**

Modify `scripts/world/world_resource_type.gd` to return MaterialCatalog names while keeping existing constants:

```gdscript
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const TREE: String = MaterialCatalogScript.WOOD
const STONE: String = MaterialCatalogScript.STONE
const GRASS: String = MaterialCatalogScript.GRASS
const FOOD: String = MaterialCatalogScript.BERRY
```

Then update `get_display_name()` to delegate to `MaterialCatalogScript.get_display_name(resource_type)`.

- [ ] **Step 6: Run the definition test and commit**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_material_definition_test.gd'
```

Expected: PASS with `Building material definition test passed.`

Commit:

```powershell
git add -- scripts/resources/material_definition.gd scripts/resources/material_catalog.gd scripts/buildings/building_definition.gd scripts/buildings/building_catalog.gd scripts/world/world_resource_type.gd tests/building_material_definition_test.gd
git commit -m "feat: add building and material catalogs"
```

---

## Task 2: Biome ecology resource generation

**Files:**

- Create: `scripts/resources/resource_node_definition.gd`
- Create: `scripts/resources/resource_node_catalog.gd`
- Create: `scripts/world/world_ecology_resource_generator.gd`
- Modify: `scripts/world/world_generator.gd`
- Modify: `scripts/world/world_spawn_generator.gd`
- Modify: `tests/world_spawn_resources_stage_three_test.gd`
- Modify: `tests/world_biome_generation_stage_two_test.gd`
- Test: `tests/ecology_resource_generation_test.gd`

- [ ] **Step 1: Write the failing ecology test**

Create `tests/ecology_resource_generation_test.gd`:

```gdscript
extends SceneTree

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

func _init() -> void:
	var passed := true
	var first_map := _generate_map(1001)
	var repeat_map := _generate_map(1001)
	var second_map := _generate_map(1002)
	passed = _validate_required_materials_exist(first_map) and passed
	passed = _expect_true("same seed keeps ecology signature", first_map.build_reproduction_signature() == repeat_map.build_reproduction_signature()) and passed
	passed = _expect_true("different seed changes ecology signature", first_map.build_reproduction_signature() != second_map.build_reproduction_signature()) and passed
	if passed:
		print("Ecology resource generation test passed.")
		quit(0)
	else:
		quit(1)

func _generate_map(seed: int) -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = seed
	generator.use_random_seed = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	generator.generate_ecology_resources = true
	return generator.generate_world(seed)

func _validate_required_materials_exist(map_data: WorldMapData) -> bool:
	var counts := {}
	for marker in map_data.resource_markers:
		counts[marker.resource_type] = int(counts.get(marker.resource_type, 0)) + 1
	var required := [
		MaterialCatalog.WOOD,
		MaterialCatalog.STONE,
		MaterialCatalog.GRASS,
		MaterialCatalog.BERRY,
		MaterialCatalog.HERB,
		MaterialCatalog.SPIRIT_HERB,
		MaterialCatalog.GHOSTLIGHT_GRASS,
		MaterialCatalog.IRON_ORE,
		MaterialCatalog.SPIRIT_STONE_SHARD,
	]
	for material_id in required:
		if int(counts.get(material_id, 0)) <= 0:
			return _fail("missing ecology material: %s counts=%s" % [material_id, counts])
	return true

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value

func _fail(message: String) -> bool:
	printerr("Failed: %s" % message)
	return false
```

- [ ] **Step 2: Run the test and verify it fails**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/ecology_resource_generation_test.gd'
```

Expected: FAIL because `WorldGenerator.generate_ecology_resources` does not exist.

- [ ] **Step 3: Add resource node definitions**

Create `scripts/resources/resource_node_definition.gd`:

```gdscript
class_name ResourceNodeDefinition
extends RefCounted

var id: String = ""
var material_id: String = ""
var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var gather_amount: int = 1
var placement_radius: float = 36.0
var weight: float = 1.0

## Configures one ecology-spawned gatherable resource node.
func setup(
	new_id: String,
	new_material_id: String,
	new_biome_id: int,
	new_gather_amount: int,
	new_placement_radius: float,
	new_weight: float
) -> void:
	id = new_id
	material_id = new_material_id
	biome_id = new_biome_id
	gather_amount = maxi(new_gather_amount, 1)
	placement_radius = maxf(new_placement_radius, 1.0)
	weight = maxf(new_weight, 0.0)
```

Create `scripts/resources/resource_node_catalog.gd` with resource rows:

```gdscript
class_name ResourceNodeCatalog
extends RefCounted

const ResourceNodeDefinitionScript := preload("res://scripts/resources/resource_node_definition.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

static func get_nodes_for_biome(biome_id: int) -> Array[ResourceNodeDefinition]:
	var nodes: Array[ResourceNodeDefinition] = []
	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			nodes = [
				_create("valley_wood", MaterialCatalog.WOOD, biome_id, 3, 50.0, 5.0),
				_create("valley_stone", MaterialCatalog.STONE, biome_id, 1, 46.0, 4.0),
				_create("valley_grass", MaterialCatalog.GRASS, biome_id, 2, 30.0, 5.0),
				_create("valley_vine", MaterialCatalog.VINE, biome_id, 1, 32.0, 2.0),
				_create("valley_berry", MaterialCatalog.BERRY, biome_id, 1, 28.0, 3.0),
			]
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			nodes = [
				_create("bamboo_herb", MaterialCatalog.HERB, biome_id, 1, 28.0, 4.0),
				_create("bamboo_spirit_herb", MaterialCatalog.SPIRIT_HERB, biome_id, 1, 28.0, 3.0),
				_create("bamboo_spirit_dew", MaterialCatalog.SPIRIT_DEW, biome_id, 1, 24.0, 2.0),
				_create("bamboo_wood", MaterialCatalog.WOOD, biome_id, 2, 42.0, 2.0),
			]
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			nodes = [
				_create("rotting_bone", MaterialCatalog.BONE, biome_id, 1, 30.0, 3.0),
				_create("rotting_hide", MaterialCatalog.HIDE, biome_id, 1, 30.0, 2.0),
				_create("rotting_herb", MaterialCatalog.HERB, biome_id, 1, 28.0, 3.0),
			]
		BiomeType.Id.YIN_MIST_SWAMP:
			nodes = [
				_create("swamp_ghostlight", MaterialCatalog.GHOSTLIGHT_GRASS, biome_id, 1, 26.0, 4.0),
				_create("swamp_bone", MaterialCatalog.BONE, biome_id, 1, 30.0, 2.0),
				_create("swamp_spirit_dew", MaterialCatalog.SPIRIT_DEW, biome_id, 1, 24.0, 2.0),
			]
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			nodes = [
				_create("wasteland_iron", MaterialCatalog.IRON_ORE, biome_id, 1, 40.0, 4.0),
				_create("wasteland_sword_fragment", MaterialCatalog.BROKEN_SWORD_FRAGMENT, biome_id, 1, 34.0, 2.0),
				_create("wasteland_spirit_stone", MaterialCatalog.SPIRIT_STONE_SHARD, biome_id, 1, 32.0, 3.0),
			]
	return nodes

static func _create(id: String, material_id: String, biome_id: int, gather_amount: int, radius: float, weight: float) -> ResourceNodeDefinition:
	var definition: ResourceNodeDefinition = ResourceNodeDefinitionScript.new()
	definition.setup(id, material_id, biome_id, gather_amount, radius, weight)
	return definition
```

- [ ] **Step 4: Add deterministic ecology generator**

Create `scripts/world/world_ecology_resource_generator.gd`:

```gdscript
class_name WorldEcologyResourceGenerator
extends RefCounted

const ResourceNodeCatalogScript := preload("res://scripts/resources/resource_node_catalog.gd")
const RESOURCE_OFFSET_LIMIT: float = 22.0
const CELLS_PER_ECOLOGY_RESOURCE: int = 220
const MAX_ATTEMPTS_PER_MARKER: int = 120

var _rng := RandomNumberGenerator.new()

## Adds deterministic biome-themed resource markers outside the spawn guarantee pass.
func generate_ecology_resources(map_data: WorldMapData, world_seed: int) -> void:
	if map_data == null:
		return
	_rng.seed = world_seed + 12021
	for biome_id in BiomeType.get_all_ids():
		_place_biome_resources(map_data, biome_id)

func _place_biome_resources(map_data: WorldMapData, biome_id: int) -> void:
	var candidates := _collect_candidate_cells(map_data, biome_id)
	if candidates.is_empty():
		return
	var target_count := maxi(3, candidates.size() / CELLS_PER_ECOLOGY_RESOURCE)
	for index in range(target_count):
		_try_place_one_resource(map_data, candidates, biome_id)

func _collect_candidate_cells(map_data: WorldMapData, biome_id: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x in range(map_data.width):
		for y in range(map_data.height):
			var position := Vector2i(x, y)
			var cell := map_data.get_cell(position)
			if cell.biome_id == biome_id and cell.is_walkable and not cell.has_water and not cell.has_structure and cell.resource_id.is_empty() and cell.point_of_interest_id.is_empty():
				result.append(position)
	return result

func _try_place_one_resource(map_data: WorldMapData, candidates: Array[Vector2i], biome_id: int) -> void:
	var definitions := ResourceNodeCatalog.get_nodes_for_biome(biome_id)
	if definitions.is_empty():
		return
	for attempt in range(MAX_ATTEMPTS_PER_MARKER):
		var cell_position := candidates[_rng.randi_range(0, candidates.size() - 1)]
		if not _can_place_resource(map_data, cell_position):
			continue
		var definition := _pick_weighted_definition(definitions)
		_add_marker(map_data, cell_position, definition.material_id, definition.placement_radius)
		return

func _pick_weighted_definition(definitions: Array[ResourceNodeDefinition]) -> ResourceNodeDefinition:
	var total_weight := 0.0
	for definition in definitions:
		total_weight += definition.weight
	var roll := _rng.randf_range(0.0, total_weight)
	var running := 0.0
	for definition in definitions:
		running += definition.weight
		if roll <= running:
			return definition
	return definitions[definitions.size() - 1]

func _can_place_resource(map_data: WorldMapData, cell_position: Vector2i) -> bool:
	if not map_data.is_in_bounds(cell_position):
		return false
	var cell := map_data.get_cell(cell_position)
	return cell.resource_id.is_empty() and cell.point_of_interest_id.is_empty() and cell.is_walkable and not cell.has_water

func _add_marker(map_data: WorldMapData, cell_position: Vector2i, resource_type: String, placement_radius: float) -> void:
	var marker_index := map_data.resource_markers.size()
	var marker_id := "%s_%04d" % [resource_type, marker_index]
	var display_offset := _create_display_offset()
	var marker := WorldResourceMarkerData.new()
	marker.setup(marker_id, resource_type, cell_position, display_offset, map_data.cell_to_world_center(cell_position) + display_offset, placement_radius)
	map_data.add_resource_marker(marker)

func _create_display_offset() -> Vector2:
	var offset := Vector2(_rng.randf_range(-RESOURCE_OFFSET_LIMIT, RESOURCE_OFFSET_LIMIT), _rng.randf_range(-RESOURCE_OFFSET_LIMIT, RESOURCE_OFFSET_LIMIT))
	if offset.length() < 1.0:
		offset.x += 3.0
	return offset
```

- [ ] **Step 5: Wire generator with an export flag**

Modify `scripts/world/world_generator.gd`:

```gdscript
@export var generate_ecology_resources: bool = true
```

After spawn resources and before POI generation:

```gdscript
if generate_ecology_resources:
	var ecology_generator := WorldEcologyResourceGenerator.new()
	ecology_generator.generate_ecology_resources(map_data, world_seed)
```

Update stage tests that assert old narrow scopes to set:

```gdscript
generator.generate_ecology_resources = false
```

- [ ] **Step 6: Run ecology and existing world tests, then commit**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/ecology_resource_generation_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/world_spawn_resources_stage_three_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/world_generation_smoke_test.gd'
```

Expected: all PASS.

Commit:

```powershell
git add -- scripts/resources/resource_node_definition.gd scripts/resources/resource_node_catalog.gd scripts/world/world_ecology_resource_generator.gd scripts/world/world_generator.gd scripts/world/world_spawn_generator.gd tests/ecology_resource_generation_test.gd tests/world_spawn_resources_stage_three_test.gd tests/world_biome_generation_stage_two_test.gd
git commit -m "feat: generate biome ecology resources"
```

---

## Task 3: Building blueprint data and placement validation

**Files:**

- Create: `scripts/buildings/building_blueprint_data.gd`
- Create: `scripts/buildings/building_placement_validator.gd`
- Test: `tests/building_placement_validator_test.gd`

- [ ] **Step 1: Write the failing placement validator test**

Create `tests/building_placement_validator_test.gd`:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingPlacementValidatorScript := preload("res://scripts/buildings/building_placement_validator.gd")

func _init() -> void:
	var map_data := _generate_map()
	var validator: BuildingPlacementValidator = BuildingPlacementValidatorScript.new()
	var passed := true
	passed = _expect_true("spawn campfire can be placed", validator.can_place_building(map_data, BuildingCatalog.CAMPFIRE, map_data.spawn_cell)) and passed
	passed = _expect_true("outside map is rejected", not validator.can_place_building(map_data, BuildingCatalog.CAMPFIRE, Vector2i(-1, -1))) and passed
	var resource_cell := map_data.resource_markers[0].cell_position
	passed = _expect_true("resource overlap is rejected", not validator.can_place_building(map_data, BuildingCatalog.CAMPFIRE, resource_cell)) and passed
	if passed:
		print("Building placement validator test passed.")
		quit(0)
	else:
		quit(1)

func _generate_map() -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = 1001
	generator.use_random_seed = false
	generator.generate_points_of_interest = true
	generator.generate_roads = true
	generator.generate_ecology_resources = true
	return generator.generate_world(1001)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run test and verify it fails**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_placement_validator_test.gd'
```

Expected: FAIL because validator script does not exist.

- [ ] **Step 3: Add blueprint data**

Create `scripts/buildings/building_blueprint_data.gd`:

```gdscript
class_name BuildingBlueprintData
extends RefCounted

var blueprint_id: String = ""
var building_id: String = ""
var cell_position: Vector2i = Vector2i.ZERO
var scene_position: Vector2 = Vector2.ZERO
var required_materials: Dictionary = {}
var progress: float = 0.0
var required_work: float = 1.0

## Configures one construction blueprint before a building instance is created.
func setup(
	new_blueprint_id: String,
	new_building_id: String,
	new_cell_position: Vector2i,
	new_scene_position: Vector2,
	new_required_materials: Dictionary,
	new_required_work: float
) -> void:
	blueprint_id = new_blueprint_id
	building_id = new_building_id
	cell_position = new_cell_position
	scene_position = new_scene_position
	required_materials = new_required_materials.duplicate()
	required_work = maxf(new_required_work, 0.1)
	progress = 0.0

## Adds work and returns true when construction is complete.
func add_work(amount: float) -> bool:
	if amount <= 0.0 or is_nan(amount) or is_inf(amount):
		return is_complete()
	progress = minf(required_work, progress + amount)
	return is_complete()

## Returns true when enough work has been applied.
func is_complete() -> bool:
	return progress >= required_work
```

- [ ] **Step 4: Add placement validator**

Create `scripts/buildings/building_placement_validator.gd`:

```gdscript
class_name BuildingPlacementValidator
extends RefCounted

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

## Returns true when every occupied footprint cell can hold the requested building.
func can_place_building(map_data: WorldMapData, building_id: String, anchor_cell: Vector2i) -> bool:
	if map_data == null:
		return false
	var definition := BuildingCatalog.get_building(building_id)
	if definition == null:
		return false
	for offset_x in range(definition.footprint.x):
		for offset_y in range(definition.footprint.y):
			var cell_position := anchor_cell + Vector2i(offset_x, offset_y)
			if not _can_use_cell(map_data, cell_position):
				return false
	return true

func _can_use_cell(map_data: WorldMapData, cell_position: Vector2i) -> bool:
	if not map_data.is_in_bounds(cell_position):
		return false
	var cell := map_data.get_cell(cell_position)
	return (
		cell.is_walkable
		and not cell.has_water
		and not cell.has_structure
		and cell.resource_id.is_empty()
		and cell.point_of_interest_id.is_empty()
	)
```

- [ ] **Step 5: Run placement test and commit**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_placement_validator_test.gd'
```

Expected: PASS.

Commit:

```powershell
git add -- scripts/buildings/building_blueprint_data.gd scripts/buildings/building_placement_validator.gd tests/building_placement_validator_test.gd
git commit -m "feat: validate building placement"
```

---

## Task 4: Generic building instances and building layer

**Files:**

- Create: `scripts/buildings/building_instance.gd`
- Create: `scenes/buildings/generic_building.tscn`
- Modify: `scripts/map/world_building_layer.gd`
- Test: extend `tests/building_construction_flow_test.gd` in Task 5, and add layer checks there.

- [ ] **Step 1: Add generic building instance**

Create `scripts/buildings/building_instance.gd`:

```gdscript
class_name BuildingInstance
extends Node2D

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

var building_id: String = ""
var display_name: String = ""
var protection_radius: float = 0.0

## Applies a building definition to this procedural first-version building instance.
func setup_from_definition(definition: BuildingDefinition) -> void:
	if definition == null:
		return
	building_id = definition.id
	display_name = definition.display_name
	protection_radius = definition.protection_radius
	queue_redraw()

## Returns true when this building protects a world position from night ghost pressure.
func protects_position(world_position: Vector2) -> bool:
	return protection_radius > 0.0 and global_position.distance_to(world_position) <= protection_radius

func _draw() -> void:
	var base_color := _get_color()
	draw_circle(Vector2(0.0, 10.0), 18.0, Color(0.0, 0.0, 0.0, 0.16))
	draw_rect(Rect2(Vector2(-18.0, -18.0), Vector2(36.0, 36.0)), base_color, true)
	draw_rect(Rect2(Vector2(-18.0, -18.0), Vector2(36.0, 36.0)), Color(0.05, 0.04, 0.03), false, 2.0)
	if protection_radius > 0.0:
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(0.95, 0.78, 0.28, 0.55), 2.0)

func _get_color() -> Color:
	match building_id:
		BuildingCatalog.CAMPFIRE:
			return Color(0.90, 0.36, 0.12)
		BuildingCatalog.ALCHEMY_FURNACE:
			return Color(0.46, 0.20, 0.58)
		BuildingCatalog.FORGE:
			return Color(0.42, 0.43, 0.45)
		BuildingCatalog.GHOST_LAMP:
			return Color(0.36, 0.70, 0.86)
		BuildingCatalog.HERB_GARDEN:
			return Color(0.20, 0.48, 0.18)
		_:
			return Color(0.50, 0.34, 0.18)
```

Create `scenes/buildings/generic_building.tscn`:

```text
[gd_scene load_steps=2 format=4]

[ext_resource type="Script" path="res://scripts/buildings/building_instance.gd" id="1_building_instance"]

[node name="BuildingInstance" type="Node2D"]
script = ExtResource("1_building_instance")
```

- [ ] **Step 2: Extend building layer**

Modify `scripts/map/world_building_layer.gd`:

```gdscript
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingInstanceScript := preload("res://scripts/buildings/building_instance.gd")

@export var generic_building_scene: PackedScene

## Places any catalog building at a scene position and returns the created node.
func place_building(building_id: String, scene_position: Vector2) -> Node2D:
	var definition := BuildingCatalog.get_building(building_id)
	if definition == null:
		return null
	if building_id == BuildingCatalog.CAMPFIRE:
		return place_campfire(scene_position)
	if generic_building_scene == null:
		return null
	var instance := generic_building_scene.instantiate() as BuildingInstanceScript
	if instance == null:
		return null
	add_child(instance)
	instance.global_position = scene_position
	instance.setup_from_definition(definition)
	return instance
```

Update `is_position_protected()` to check both old `CampfireInstance` and new `BuildingInstance`.

- [ ] **Step 3: Commit**

Run a syntax smoke with an existing test:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/day_night_region_pressure_stage_five_test.gd'
```

Expected: PASS.

Commit:

```powershell
git add -- scripts/buildings/building_instance.gd scenes/buildings/generic_building.tscn scripts/map/world_building_layer.gd
git commit -m "feat: add generic building instances"
```

---

## Task 5: Player construction flow

**Files:**

- Create: `scripts/buildings/building_construction_controller.gd`
- Modify: `scripts/player/game_player.gd`
- Test: `tests/building_construction_flow_test.gd`

- [ ] **Step 1: Write the failing construction flow test**

Create `tests/building_construction_flow_test.gd`:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")

func _init() -> void:
	var passed := _validate_construction_flow()
	if passed:
		print("Building construction flow test passed.")
		quit(0)
	else:
		quit(1)

func _validate_construction_flow() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayer.new()
	var building_layer: WorldBuildingLayer = WorldBuildingLayerScript.new()
	building_layer.campfire_scene = CAMPFIRE_SCENE
	building_layer.generic_building_scene = GENERIC_BUILDING_SCENE
	host.add_child(building_layer)
	host.add_child(player)
	var controller: BuildingConstructionController = BuildingConstructionControllerScript.new()
	host.add_child(controller)
	controller.setup_for_tests(player, building_layer, map_data)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalog.WOOD, 99)
	inventory.add_item(MaterialCatalog.STONE, 99)
	inventory.add_item(MaterialCatalog.GRASS, 99)
	inventory.add_item(MaterialCatalog.VINE, 99)
	var campfire_ok := controller.try_build_at_cell(BuildingCatalog.CAMPFIRE, map_data.spawn_cell)
	var chest_ok := controller.try_build_at_cell(BuildingCatalog.SIMPLE_CHEST, map_data.spawn_cell + Vector2i(2, 0))
	var alchemy_locked := controller.try_build_at_cell(BuildingCatalog.ALCHEMY_FURNACE, map_data.spawn_cell + Vector2i(4, 0))
	var passed := (
		_expect_true("campfire can be built", campfire_ok)
		and _expect_true("campfire count changed", building_layer.count_campfires() == 1)
		and _expect_true("chest fails because processed materials are missing", not chest_ok)
		and _expect_true("alchemy furnace locked at mortal realm", not alchemy_locked)
	)
	host.free()
	return passed

func _generate_map() -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = 1001
	generator.use_random_seed = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	generator.generate_ecology_resources = false
	return generator.generate_world(1001)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run test and verify it fails**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_construction_flow_test.gd'
```

Expected: FAIL because construction controller does not exist.

- [ ] **Step 3: Add construction controller**

Create `scripts/buildings/building_construction_controller.gd`:

```gdscript
class_name BuildingConstructionController
extends Node

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingPlacementValidatorScript := preload("res://scripts/buildings/building_placement_validator.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: Node
var _building_layer: WorldBuildingLayer
var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _cultivation_controller: CultivationController
var _validator: BuildingPlacementValidator = BuildingPlacementValidatorScript.new()
var _last_error: String = ""

func _ready() -> void:
	_player = get_node_or_null(player_path)
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController
	var generator := get_node_or_null(world_generator_path) as WorldGenerator
	if generator != null:
		generator.world_generated.connect(_on_world_generated)
		_map_data = generator.last_map_data

## Injects dependencies for headless tests without a scene tree.
func setup_for_tests(player: Node, building_layer: WorldBuildingLayer, map_data: WorldMapData) -> void:
	_player = player
	_building_layer = building_layer
	_map_data = map_data

## Attempts to consume materials and place a complete building at the requested logical cell.
func try_build_at_cell(building_id: String, cell_position: Vector2i) -> bool:
	_last_error = ""
	var definition := BuildingCatalog.get_building(building_id)
	if definition == null:
		_last_error = "未知建筑"
		return false
	if not _is_unlocked(definition):
		_last_error = "境界不足"
		return false
	if _map_data == null or not _validator.can_place_building(_map_data, building_id, cell_position):
		_last_error = "无法在此处建造"
		return false
	var inventory := _get_inventory()
	if inventory == null or not inventory.has_items(definition.recipe):
		_last_error = "材料不足"
		return false
	if not inventory.remove_items(definition.recipe):
		_last_error = "材料扣除失败"
		return false
	var scene_position := _get_scene_position(cell_position)
	var placed := _building_layer.place_building(building_id, scene_position)
	if placed == null:
		for material_id in definition.recipe.keys():
			inventory.add_item(String(material_id), int(definition.recipe[material_id]))
		_last_error = "建筑放置失败"
		return false
	return true

## Returns the most recent construction failure reason.
func get_last_error() -> String:
	return _last_error

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data

func _get_inventory() -> PlayerInventory:
	if _player == null or not _player.has_method("get_inventory"):
		return null
	return _player.call("get_inventory") as PlayerInventory

func _is_unlocked(definition: BuildingDefinition) -> bool:
	return _get_realm() >= definition.unlock_realm

func _get_realm() -> PlayerCultivationState.Realm:
	if _cultivation_controller == null:
		return PlayerCultivationState.Realm.MORTAL
	return _cultivation_controller.get_cultivation_state().get_realm()

func _get_scene_position(cell_position: Vector2i) -> Vector2:
	var world_position := _map_data.cell_to_world_center(cell_position)
	if _ground_layer != null:
		return _ground_layer.world_to_map_position(world_position)
	return world_position
```

- [ ] **Step 4: Run construction test and commit**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/building_construction_flow_test.gd'
```

Expected: PASS.

Commit:

```powershell
git add -- scripts/buildings/building_construction_controller.gd tests/building_construction_flow_test.gd
git commit -m "feat: add player construction controller"
```

---

## Task 6: Build menu HUD and scene integration

**Files:**

- Create: `scripts/ui/building_menu_hud.gd`
- Modify: `scenes/map/game_map.tscn`
- Modify: `tests/building_construction_flow_test.gd`
- Test: extend scene integration checks in `tests/full_survival_slice_test.gd`

- [ ] **Step 1: Add scene integration assertions**

Extend `tests/full_survival_slice_test.gd` inside `_validate_poi_road_layer_and_scene_integration()`:

```gdscript
and _expect_true("game map has building construction controller", game_map.get_node_or_null("BuildingConstructionController") != null)
and _expect_true("game map has building menu HUD", game_map.get_node_or_null("BuildingMenuHud") != null)
```

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/full_survival_slice_test.gd'
```

Expected: FAIL because the nodes are not in `game_map.tscn`.

- [ ] **Step 2: Add minimal build HUD**

Create `scripts/ui/building_menu_hud.gd`:

```gdscript
class_name BuildingMenuHud
extends CanvasLayer

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

@export var construction_controller_path: NodePath
@export var cultivation_controller_path: NodePath

var _label: Label
var _construction_controller: BuildingConstructionController
var _cultivation_controller: CultivationController

func _ready() -> void:
	_construction_controller = get_node_or_null(construction_controller_path) as BuildingConstructionController
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController
	_label = Label.new()
	_label.position = Vector2(12.0, 260.0)
	_label.add_theme_font_size_override("font_size", 13)
	add_child(_label)
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if _label == null:
		return
	var lines: Array[String] = ["建造：按数字键选择，左键放置"]
	var realm := _get_realm()
	for building in BuildingCatalog.get_all_buildings():
		var state := "可建造" if realm >= building.unlock_realm else "未解锁"
		lines.append("%s  %s  %s" % [building.display_name, building.category, state])
	_label.text = "\n".join(lines)

func _get_realm() -> PlayerCultivationState.Realm:
	if _cultivation_controller == null:
		return PlayerCultivationState.Realm.MORTAL
	return _cultivation_controller.get_cultivation_state().get_realm()
```

- [ ] **Step 3: Wire game map**

Modify `scenes/map/game_map.tscn`:

- Add ext resource for `scripts/buildings/building_construction_controller.gd`.
- Add ext resource for `scripts/ui/building_menu_hud.gd`.
- Set `BuildingLayer.generic_building_scene = ExtResource("...generic_building...")`.
- Add node `BuildingConstructionController` with paths to `GamePlayer`, `BuildingLayer`, `WorldGenerator`, `gasslandmaplayer`, and `CultivationController`.
- Add CanvasLayer node `BuildingMenuHud` with paths to `BuildingConstructionController` and `CultivationController`.

- [ ] **Step 4: Run scene integration and smoke**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/full_survival_slice_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --quit-after 3
```

Expected: test PASS and smoke exits 0.

Commit:

```powershell
git add -- scripts/ui/building_menu_hud.gd scenes/map/game_map.tscn tests/full_survival_slice_test.gd
git commit -m "feat: add building menu integration"
```

---

## Task 7: Generalized companion building orders

**Files:**

- Modify: `scripts/gameplay/settlement_work_order.gd`
- Modify: `scripts/gameplay/settlement_controller.gd`
- Test: `tests/settlement_building_orders_test.gd`

- [ ] **Step 1: Write failing settlement order test**

Create `tests/settlement_building_orders_test.gd`:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const SettlementControllerScript := preload("res://scripts/gameplay/settlement_controller.gd")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")

func _init() -> void:
	var passed := _validate_companion_can_build_non_campfire()
	if passed:
		print("Settlement building orders test passed.")
		quit(0)
	else:
		quit(1)

func _validate_companion_can_build_non_campfire() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var layer: WorldBuildingLayer = WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	host.add_child(layer)
	var settlement: SettlementController = SettlementControllerScript.new()
	settlement.set("building_layer_path", NodePath("../BuildingLayer"))
	layer.name = "BuildingLayer"
	host.add_child(settlement)
	settlement.add_companion("worker_01", Vector2.ZERO)
	var enqueued := settlement.enqueue_building_order(BuildingCatalog.WOODEN_FENCE, Vector2(64.0, 0.0))
	settlement.advance_settlement(10.0)
	var passed := (
		_expect_true("fence order enqueued", enqueued)
		and _expect_true("order completed", settlement.get_completed_order_count() == 1)
		and _expect_true("generic building placed", layer.get_child_count() == 1)
	)
	host.free()
	return passed

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run test and verify it fails**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/settlement_building_orders_test.gd'
```

Expected: FAIL because `enqueue_building_order()` does not exist.

- [ ] **Step 3: Extend work order data**

Modify `scripts/gameplay/settlement_work_order.gd`:

```gdscript
const BUILDING: String = "building"

var building_id: String = ""

## Configures a build order for a specific building id.
func setup_building_order(new_order_id: String, new_building_id: String, new_target_position: Vector2, new_required_work: float) -> void:
	setup(new_order_id, BUILDING, new_target_position, new_required_work)
	building_id = new_building_id
```

Keep `BUILD_CAMPFIRE` for old tests, but route it to `building_id = BuildingCatalog.CAMPFIRE`.

- [ ] **Step 4: Extend settlement controller**

Modify `scripts/gameplay/settlement_controller.gd`:

```gdscript
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

## Adds a building work order to the companion queue.
func enqueue_building_order(building_id: String, target_position: Vector2) -> bool:
	if BuildingCatalog.get_building(building_id) == null:
		return false
	var order: SettlementWorkOrder = SettlementWorkOrderScript.new()
	order.setup_building_order("order_%02d" % _next_order_index, building_id, target_position, _get_required_work_for_building(building_id))
	_next_order_index += 1
	_work_orders.append(order)
	return true
```

Update `enqueue_work_order()` so `BUILD_CAMPFIRE` calls:

```gdscript
return enqueue_building_order(BuildingCatalog.CAMPFIRE, target_position)
```

Update `_complete_order(order)`:

```gdscript
if order.order_type == SettlementWorkOrder.BUILDING and _building_layer != null:
	_building_layer.place_building(order.building_id, order.target_position)
```

Add:

```gdscript
func _get_required_work_for_building(building_id: String) -> float:
	var definition := BuildingCatalog.get_building(building_id)
	if definition == null:
		return campfire_required_work
	return campfire_required_work * float(definition.footprint.x * definition.footprint.y)
```

- [ ] **Step 5: Run settlement tests and commit**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/settlement_building_orders_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' -s 'res://tests/full_survival_slice_test.gd'
```

Expected: both PASS.

Commit:

```powershell
git add -- scripts/gameplay/settlement_work_order.gd scripts/gameplay/settlement_controller.gd tests/settlement_building_orders_test.gd
git commit -m "feat: let companions build catalog buildings"
```

---

## Task 8: Full verification and handoff notes

**Files:**

- Modify tests only if earlier integration requires narrow stage flags.
- No new gameplay files in this task.

- [ ] **Step 1: Run all headless tests**

Run:

```powershell
$godot = 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe'
$tests = Get-ChildItem -LiteralPath 'D:\wilderness-ascendant\tests' -Filter '*_test.gd' | Sort-Object Name
$failed = @()
foreach ($test in $tests) {
    & $godot --headless --path 'D:\wilderness-ascendant' -s "res://tests/$($test.Name)"
    if ($LASTEXITCODE -ne 0) {
        $failed += $test.Name
    }
}
if ($failed.Count -gt 0) {
    Write-Output "FAILED_TESTS $($failed -join ', ')"
    exit 1
}
Write-Output "ALL_TESTS_PASSED total=$($tests.Count)"
```

Expected: `ALL_TESTS_PASSED` and zero failed tests.

- [ ] **Step 2: Run main scene smoke**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --quit-after 3
```

Expected: exit code 0 and a `World generated seed=...` line.

- [ ] **Step 3: Inspect changed files and avoid unrelated assets**

Run:

```powershell
git status --short --untracked-files=all
git diff --check
```

Expected:

- Only task files are staged or unstaged for the current task.
- Existing `assets/guge` changes remain unstaged unless the user separately asks to handle them.
- `git diff --check` prints no whitespace errors.

- [ ] **Step 4: Final commit if there are integration fixes**

If Task 8 required any integration fixes, commit only those files:

```powershell
git add -- tests scenes/map/game_map.tscn scripts
git commit -m "test: verify building material ecology loop"
```

If no files changed in Task 8, do not create an empty commit.

---

## Godot editor test path for the user

After implementation, user-facing test steps:

1. Open `D:\wilderness-ascendant\project.godot` in Godot 4.x.
2. Open `scenes/map/game_map.tscn`.
3. Run the scene.
4. Verify the map still generates five biomes.
5. Gather basic resources near spawn.
6. Open the building menu HUD and confirm only mortal buildings are marked available.
7. Build a fire, grass mat, chest, or workshop when materials are present.
8. Advance or debug cultivation to Qi Condensation and confirm alchemy-related buildings become available.
9. Recruit a companion and enqueue a non-campfire building order.
10. Confirm night protection still works around fire and ghost lamp buildings.

## Plan self-review checklist

- Spec coverage: The tasks cover 12 buildings, 18 materials, realm unlocks, ecology generation, blueprint validation, material consumption, UI integration, and companion construction.
- Placeholder scan: The plan contains exact file paths, concrete test names, exact commands, and explicit expected outputs.
- Type consistency: `BuildingCatalog`, `MaterialCatalog`, `BuildingPlacementValidator`, `BuildingConstructionController`, and `WorldBuildingLayer.place_building()` are introduced before downstream tasks reference them.
