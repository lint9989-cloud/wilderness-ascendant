# Blueprint Production Player Split Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build UI-driven blueprint construction, first-version alchemy/forge production, and split `GamePlayer.gd` input/gather/building responsibilities into focused scripts.

**Architecture:** Keep game rules in controllers and data catalogs, while UI layers only display state and call public controller APIs. Blueprint construction lives in `BuildingConstructionController` plus a small `BuildingBlueprintPreview` renderer. Production lives in a separate `scripts/production/` catalog/controller layer. `GamePlayer.gd` keeps player state and stable public methods, while child interactors handle input, gathering, and building calls.

**Tech Stack:** Godot 4.x, GDScript with static typing, Godot headless script tests, existing `PlayerInventory`, `BuildingCatalog`, `WorldMapData`, `WorldBuildingLayer`, and CanvasLayer HUD patterns.

---

## Scope guard

This plan implements the approved first version only:

- No building rotation.
- No production timer.
- No alchemy failure rate, fire-control minigame, item quality, or random affixes.
- No companion production jobs.
- No building upgrades.
- No full golden-core hunger rule for bigu pills.

## File map

### Create

- `scripts/buildings/building_blueprint_preview.gd`
  - Draws one semi-transparent footprint preview and exposes `show_blueprint()`, `hide_blueprint()`, `is_showing_blueprint()`, and `get_preview_cell()`.

- `scripts/production/production_recipe_definition.gd`
  - Data object for one production recipe.

- `scripts/production/production_catalog.gd`
  - Static catalog for alchemy and forge recipes.

- `scripts/production/production_controller.gd`
  - Executes production after checking recipe, building availability, realm, and materials.

- `scripts/ui/production_menu_hud.gd`
  - Lightweight production UI that lists recipes for nearby valid stations and calls `ProductionController`.

- `scripts/player/player_input_controller.gd`
  - Handles movement/input edge detection and calls public `GamePlayer` methods.

- `scripts/player/player_gathering_interactor.gd`
  - Finds gatherable resources and executes gather logic.

- `scripts/player/player_building_interactor.gd`
  - Wraps building controller calls and legacy campfire compatibility.

- `tests/building_blueprint_mode_test.gd`
  - Covers blueprint start, preview update, confirm, cancel, and material safety.

- `tests/building_menu_blueprint_ui_test.gd`
  - Covers building UI selection and removal of numeric build prompts.

- `tests/production_catalog_controller_test.gd`
  - Covers recipe definitions and production controller behavior.

- `tests/player_interactor_split_test.gd`
  - Covers public player methods after the split and line-count guard.

### Modify

- `scripts/buildings/building_construction_controller.gd`
  - Add blueprint state API and optional preview node.

- `scripts/ui/building_menu_hud.gd`
  - Replace text-only label with interactive building buttons and material rows.

- `scripts/map/world_building_layer.gd`
  - Add helpers for detecting placed buildings by id near a scene position.

- `scripts/buildings/building_instance.gd`
  - Keep `building_id` stable for production station lookup.

- `scripts/player/game_player.gd`
  - Delegate input, gathering, and building operations to child interactors while preserving public methods.

- `scripts/player/player_crafting_system.gd`
  - Add produced item ids and display names for pills and forged items; do not add station production rules here.

- `scripts/ui/item_display_catalog.gd`
  - Add colors/display handling for new production outputs.

- `scenes/map/game_map.tscn`
  - Add blueprint preview, production controller, production HUD, and player interactor child nodes.

- Existing tests:
  - `tests/building_construction_flow_test.gd`
  - `tests/inventory_crafting_ui_test.gd`
  - `tests/full_survival_slice_test.gd`
  - `tests/gather_crafting_stage_four_test.gd`
  - Update assertions for removed numeric build hotkeys and new scene nodes.

## Execution preflight

- [ ] **Step 1: Confirm clean starting state**

Run:

```powershell
git status --short --branch --untracked-files=all
```

Expected: `## main` with no changed files.

- [ ] **Step 2: Create an implementation branch or worktree**

If staying in the same checkout:

```powershell
git switch -c codex/blueprint-production-player-split
```

Expected: branch switches to `codex/blueprint-production-player-split`.

If using an isolated worktree, use the `superpowers:using-git-worktrees` skill before writing code and create the branch there.

- [ ] **Step 3: Use TDD for every production change**

Before each task below, use `superpowers:test-driven-development`. Each task lists the red test command and the expected failing reason.

---

## Task 1: Blueprint controller state and preview node

**Files:**

- Create: `scripts/buildings/building_blueprint_preview.gd`
- Create: `tests/building_blueprint_mode_test.gd`
- Modify: `scripts/buildings/building_construction_controller.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] **Step 1: Write the failing blueprint mode test**

Create `tests/building_blueprint_mode_test.gd` with this structure:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const BuildingBlueprintPreviewScript := preload("res://scripts/buildings/building_blueprint_preview.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_confirm_and_cancel_flow()
	passed = _validate_invalid_confirm_preserves_materials() and passed
	if passed:
		print("Building blueprint mode test passed.")
		quit(0)
	else:
		quit(1)

func _validate_confirm_and_cancel_flow() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	var controller := BuildingConstructionControllerScript.new()
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, map_data, preview)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)

	var started := controller.start_blueprint(BuildingCatalogScript.CAMPFIRE)
	var updated := controller.update_blueprint_cell(map_data.spawn_cell)
	var confirmed := controller.confirm_blueprint()
	var occupied_cell := map_data.get_cell(map_data.spawn_cell)
	var restart := controller.start_blueprint(BuildingCatalogScript.STRAW_MAT)
	controller.update_blueprint_cell(map_data.spawn_cell + Vector2i(3, 0))
	controller.cancel_blueprint()
	var passed := (
		_expect_true("blueprint starts", started)
		and _expect_true("blueprint is active", controller.is_blueprint_active())
		and _expect_true("preview receives selected cell", updated and preview.get_preview_cell() == map_data.spawn_cell)
		and _expect_true("confirm builds campfire", confirmed)
		and _expect_true("confirm exits blueprint mode", not controller.is_blueprint_active())
		and _expect_true("confirm hides preview", not preview.is_showing_blueprint())
		and _expect_true("confirm reserves map cell", occupied_cell.has_structure)
		and _expect_true("cancel can start a second blueprint", restart)
		and _expect_true("cancel exits blueprint mode", not controller.is_blueprint_active())
		and _expect_true("cancel hides preview", not preview.is_showing_blueprint())
	)
	host.free()
	return passed

func _validate_invalid_confirm_preserves_materials() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	var controller := BuildingConstructionControllerScript.new()
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, map_data, preview)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)

	var started := controller.start_blueprint(BuildingCatalogScript.CAMPFIRE)
	controller.update_blueprint_cell(Vector2i(-1, -1))
	var confirmed := controller.confirm_blueprint()
	var passed := (
		_expect_true("invalid blueprint starts", started)
		and _expect_true("invalid confirm fails", not confirmed)
		and _expect_true("invalid confirm keeps blueprint active", controller.is_blueprint_active())
		and _expect_true("invalid confirm stores placement error", controller.get_last_error() == "invalid_placement")
		and _expect_true("invalid confirm preserves wood", inventory.get_count(MaterialCatalogScript.WOOD) == 3)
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
	var map_data := generator.generate_world(1001)
	generator.free()
	return map_data

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_blueprint_mode_test.gd'
```

Expected: FAIL because `res://scripts/buildings/building_blueprint_preview.gd` does not exist or `start_blueprint` is missing.

- [ ] **Step 3: Implement the preview script**

Create `scripts/buildings/building_blueprint_preview.gd` with public methods and comments:

```gdscript
class_name BuildingBlueprintPreview
extends Node2D

var _map_data: WorldMapData
var _building_id: String = ""
var _cell_position: Vector2i = Vector2i.ZERO
var _footprint: Vector2i = Vector2i.ONE
var _is_valid: bool = false
var _is_visible: bool = false

## Assigns map data used to convert logical cells into preview positions.
func setup_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	queue_redraw()

## Shows a blueprint footprint at a logical cell using green or red validity color.
func show_blueprint(building_id: String, cell_position: Vector2i, footprint: Vector2i, is_valid: bool) -> void:
	_building_id = building_id
	_cell_position = cell_position
	_footprint = Vector2i(maxi(footprint.x, 1), maxi(footprint.y, 1))
	_is_valid = is_valid
	_is_visible = true
	visible = true
	if _map_data != null:
		global_position = _map_data.cell_to_world_center(cell_position)
	queue_redraw()

## Hides the current blueprint preview without changing construction state.
func hide_blueprint() -> void:
	_is_visible = false
	visible = false
	queue_redraw()

## Returns whether a blueprint preview is currently visible.
func is_showing_blueprint() -> bool:
	return _is_visible

## Returns the logical cell currently represented by this preview.
func get_preview_cell() -> Vector2i:
	return _cell_position

func _draw() -> void:
	if not _is_visible or _map_data == null:
		return
	var cell_size := float(_map_data.cell_size)
	var size := Vector2(float(_footprint.x) * cell_size, float(_footprint.y) * cell_size)
	var top_left := Vector2(-cell_size * 0.5, -cell_size * 0.5)
	var color := Color(0.20, 0.95, 0.35, 0.35) if _is_valid else Color(0.95, 0.20, 0.18, 0.35)
	draw_rect(Rect2(top_left, size), color, true)
	draw_rect(Rect2(top_left, size), Color(color.r, color.g, color.b, 0.85), false, 2.0)
```

- [ ] **Step 4: Add blueprint API to the construction controller**

Modify `scripts/buildings/building_construction_controller.gd`:

```gdscript
@export var blueprint_preview_path: NodePath

var _blueprint_preview: BuildingBlueprintPreview
var _active_blueprint_id: String = ""
var _active_blueprint_cell: Vector2i = Vector2i.ZERO
```

Update `_ready()` and `setup_for_tests()`:

```gdscript
_blueprint_preview = get_node_or_null(blueprint_preview_path) as BuildingBlueprintPreview
if _blueprint_preview != null and _map_data != null:
	_blueprint_preview.setup_map_data(_map_data)

## Injects construction dependencies for headless tests without relying on scene paths.
func setup_for_tests(
	player: Node,
	building_layer: WorldBuildingLayer,
	map_data: WorldMapData,
	blueprint_preview: BuildingBlueprintPreview = null
) -> void:
	_player = player
	_building_layer = building_layer
	_map_data = map_data
	_ground_layer = null
	_cultivation_controller = null
	_blueprint_preview = blueprint_preview
	if _blueprint_preview != null:
		_blueprint_preview.setup_map_data(map_data)
	_last_error = ""
	_active_blueprint_id = ""
```

Add public methods:

```gdscript
## Starts a build blueprint for a catalog building without consuming materials.
func start_blueprint(building_id: String) -> bool:
	_last_error = ""
	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		_last_error = "unknown_building"
		return false
	if not _is_unlocked(definition):
		_last_error = "realm_locked"
		return false
	_active_blueprint_id = building_id
	return true

## Moves the active blueprint to a logical cell and refreshes preview validity.
func update_blueprint_cell(cell_position: Vector2i) -> bool:
	if _active_blueprint_id.is_empty():
		_last_error = "no_active_blueprint"
		return false
	_active_blueprint_cell = cell_position
	var is_valid := _can_place_active_blueprint(cell_position)
	_update_preview(is_valid)
	return is_valid

## Confirms the active blueprint at its current cell.
func confirm_blueprint() -> bool:
	if _active_blueprint_id.is_empty():
		_last_error = "no_active_blueprint"
		return false
	var built := try_build_at_cell(_active_blueprint_id, _active_blueprint_cell)
	if built:
		cancel_blueprint()
	return built

## Cancels the current blueprint and hides the preview.
func cancel_blueprint() -> void:
	_active_blueprint_id = ""
	if _blueprint_preview != null:
		_blueprint_preview.hide_blueprint()

## Returns whether a building blueprint is currently active.
func is_blueprint_active() -> bool:
	return not _active_blueprint_id.is_empty()
```

Add private helpers:

```gdscript
func _can_place_active_blueprint(cell_position: Vector2i) -> bool:
	if _map_data == null:
		_last_error = "missing_map"
		return false
	if not _validator.can_place_building(_map_data, _active_blueprint_id, cell_position):
		_last_error = "invalid_placement"
		return false
	_last_error = ""
	return true

func _update_preview(is_valid: bool) -> void:
	if _blueprint_preview == null:
		return
	var definition := BuildingCatalogScript.get_building(_active_blueprint_id)
	if definition == null:
		return
	_blueprint_preview.show_blueprint(_active_blueprint_id, _active_blueprint_cell, definition.footprint, is_valid)
```

- [ ] **Step 5: Integrate preview into `game_map.tscn`**

Add a `Node2D` named `BuildingBlueprintPreview` near `BuildingLayer`, with script `res://scripts/buildings/building_blueprint_preview.gd`.

Set:

```text
BuildingConstructionController.blueprint_preview_path = NodePath("../BuildingBlueprintPreview")
```

- [ ] **Step 6: Run green verification**

Run:

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_blueprint_mode_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_construction_flow_test.gd'
```

Expected: both tests pass.

- [ ] **Step 7: Commit**

```powershell
git add scripts/buildings/building_blueprint_preview.gd scripts/buildings/building_construction_controller.gd scenes/map/game_map.tscn tests/building_blueprint_mode_test.gd
git commit -m "feat: add blueprint construction mode"
```

---

## Task 2: Building UI selection instead of numeric build keys

**Files:**

- Create: `tests/building_menu_blueprint_ui_test.gd`
- Modify: `scripts/ui/building_menu_hud.gd`
- Modify: `scripts/player/game_player.gd`
- Modify: `tests/full_survival_slice_test.gd`
- Modify: `tests/building_construction_flow_test.gd`

- [ ] **Step 1: Write the failing UI test**

Create `tests/building_menu_blueprint_ui_test.gd`:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingMenuHudScript := preload("res://scripts/ui/building_menu_hud.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const BuildingBlueprintPreviewScript := preload("res://scripts/buildings/building_blueprint_preview.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_building_menu_selects_blueprint()
	if passed:
		print("Building menu blueprint UI test passed.")
		quit(0)
	else:
		quit(1)

func _validate_building_menu_selects_blueprint() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	player.name = "GamePlayer"
	var layer := WorldBuildingLayerScript.new()
	layer.name = "BuildingLayer"
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	preview.name = "BuildingBlueprintPreview"
	var controller := BuildingConstructionControllerScript.new()
	controller.name = "BuildingConstructionController"
	var hud := BuildingMenuHudScript.new()
	hud.name = "BuildingMenuHud"
	hud.player_path = NodePath("../GamePlayer")
	hud.construction_controller_path = NodePath("../BuildingConstructionController")
	host.add_child(player)
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(controller)
	host.add_child(hud)
	controller.setup_for_tests(player, layer, map_data, preview)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)
	hud._ready()

	var prompt_text := hud.get_visible_debug_text()
	var selected := hud.select_building(BuildingCatalogScript.CAMPFIRE)
	var passed := (
		_expect_true("building menu does not mention numeric build keys", not prompt_text.contains("6") and not prompt_text.contains("7"))
		and _expect_true("building menu selection starts blueprint", selected)
		and _expect_true("controller has active blueprint", controller.is_blueprint_active())
		and _expect_true("selected building id is exposed", hud.get_selected_building_id() == BuildingCatalogScript.CAMPFIRE)
		and _expect_true("gameplay input is locked while building menu is open", player.is_gameplay_input_blocked())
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
	var map_data := generator.generate_world(1001)
	generator.free()
	return map_data

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_menu_blueprint_ui_test.gd'
```

Expected: FAIL because `BuildingMenuHud.player_path`, `select_building`, or `get_visible_debug_text` is missing.

- [ ] **Step 3: Replace text-only building HUD with an interactive panel**

Modify `scripts/ui/building_menu_hud.gd`:

```gdscript
class_name BuildingMenuHud
extends CanvasLayer

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")

const INPUT_LOCK_ID: String = "building_menu"

@export var player_path: NodePath
@export var construction_controller_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: GamePlayer
var _construction_controller: Node
var _cultivation_controller: CultivationController
var _panel: PanelContainer
var _status_label: Label
var _selected_building_id: String = ""

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_construction_controller = get_node_or_null(construction_controller_path)
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController
	_build_interface()
	set_menu_open(false)
	_refresh()

## Opens or closes the building menu.
func set_menu_open(is_open: bool) -> void:
	if _panel != null:
		_panel.visible = is_open
	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Selects a building and starts blueprint placement through the construction controller.
func select_building(building_id: String) -> bool:
	if _construction_controller == null or not _construction_controller.has_method("start_blueprint"):
		return false
	var started := bool(_construction_controller.call("start_blueprint", building_id))
	if started:
		_selected_building_id = building_id
		set_menu_open(true)
	_refresh()
	return started

## Returns selected building id for tests and save restoration.
func get_selected_building_id() -> String:
	return _selected_building_id

## Returns current visible text for UI smoke tests.
func get_visible_debug_text() -> String:
	return _status_label.text if _status_label != null else ""
```

Add `_build_interface()`, `_add_building_button()`, `_refresh()`, `_can_afford()`, and `_get_realm()` using the existing crafting menu style. Each building button calls `select_building(building.id)`.

Use this status text format:

```gdscript
_status_label.text = "选择建筑后进入蓝图模式。左键确认，右键或 Esc 取消。"
```

Do not mention `6` or `7`.

- [ ] **Step 4: Remove numeric build key handling from `GamePlayer.gd`**

Delete `_build_key_states`, `_handle_build_key()`, and these calls:

```gdscript
_handle_build_key(KEY_6, BuildingCatalogScript.CAMPFIRE)
_handle_build_key(KEY_7, BuildingCatalogScript.STRAW_MAT)
```

Keep `build_catalog_building(building_id)` public for tests and scripted callers.

- [ ] **Step 5: Add mouse confirm/cancel handling to the construction controller**

Add `_unhandled_input(event: InputEvent)` or `_input(event: InputEvent)` to `BuildingConstructionController`:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if not is_blueprint_active():
		return
	var mouse_button := event as InputEventMouseButton
	if mouse_button != null and mouse_button.pressed and not mouse_button.double_click:
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			update_blueprint_cell(_scene_position_to_cell(get_viewport().get_mouse_position()))
			confirm_blueprint()
			get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			cancel_blueprint()
			get_viewport().set_input_as_handled()
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
		cancel_blueprint()
		get_viewport().set_input_as_handled()
```

If viewport mouse position needs camera transform adjustment during manual testing, refine in Task 8 after scene smoke testing.

- [ ] **Step 6: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_menu_blueprint_ui_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_construction_flow_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\full_survival_slice_test.gd'
```

Expected: all three tests pass.

- [ ] **Step 7: Commit**

```powershell
git add scripts/ui/building_menu_hud.gd scripts/player/game_player.gd scripts/buildings/building_construction_controller.gd tests/building_menu_blueprint_ui_test.gd tests/full_survival_slice_test.gd tests/building_construction_flow_test.gd
git commit -m "feat: select buildings through blueprint UI"
```

---

## Task 3: Production catalog and produced item ids

**Files:**

- Create: `scripts/production/production_recipe_definition.gd`
- Create: `scripts/production/production_catalog.gd`
- Create: `tests/production_catalog_controller_test.gd`
- Modify: `scripts/player/player_crafting_system.gd`
- Modify: `scripts/ui/item_display_catalog.gd`

- [ ] **Step 1: Write the failing catalog test**

Create `tests/production_catalog_controller_test.gd` with the catalog section first:

```gdscript
extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")

func _init() -> void:
	var passed := _validate_recipe_catalog()
	if passed:
		print("Production catalog/controller test passed.")
		quit(0)
	else:
		quit(1)

func _validate_recipe_catalog() -> bool:
	var alchemy_recipes := ProductionCatalogScript.get_recipes_for_building(BuildingCatalogScript.ALCHEMY_FURNACE)
	var forge_recipes := ProductionCatalogScript.get_recipes_for_building(BuildingCatalogScript.FORGE)
	var healing_recipe := ProductionCatalogScript.get_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var iron_axe_recipe := ProductionCatalogScript.get_recipe(ProductionCatalogScript.IRON_AXE)
	return (
		_expect_true("alchemy furnace has three recipes", alchemy_recipes.size() == 3)
		and _expect_true("forge has three recipes", forge_recipes.size() == 3)
		and _expect_true("minor healing pill belongs to alchemy furnace", healing_recipe.station_building_id == BuildingCatalogScript.ALCHEMY_FURNACE)
		and _expect_true("minor healing pill consumes herb", int(healing_recipe.input_materials[MaterialCatalogScript.HERB]) == 2)
		and _expect_true("iron axe belongs to forge", iron_axe_recipe.station_building_id == BuildingCatalogScript.FORGE)
		and _expect_true("iron axe outputs item id", iron_axe_recipe.output_item_id == PlayerCraftingSystem.IRON_AXE)
	)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\production_catalog_controller_test.gd'
```

Expected: FAIL because `scripts/production/production_catalog.gd` does not exist.

- [ ] **Step 3: Add produced item ids and display names**

Modify `scripts/player/player_crafting_system.gd`:

```gdscript
const MINOR_HEALING_PILL: String = "minor_healing_pill"
const DAO_HEART_PILL: String = "dao_heart_pill"
const BIGU_PILL: String = "bigu_pill"
const IRON_AXE: String = "iron_axe"
const IRON_PICKAXE: String = "iron_pickaxe"
const SWORD_BLANK: String = "sword_blank"
```

Extend `get_display_name(item_id)`:

```gdscript
		MINOR_HEALING_PILL:
			return "小还丹"
		DAO_HEART_PILL:
			return "定心丹"
		BIGU_PILL:
			return "辟谷丹"
		IRON_AXE:
			return "铁斧"
		IRON_PICKAXE:
			return "铁镐"
		SWORD_BLANK:
			return "剑坯"
```

Do not add these ids to `RECIPES`; they are station outputs, not hand-crafted recipes.

- [ ] **Step 4: Add production recipe data object**

Create `scripts/production/production_recipe_definition.gd`:

```gdscript
class_name ProductionRecipeDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var station_building_id: String = ""
var category: String = ""
var input_materials: Dictionary = {}
var output_item_id: String = ""
var output_amount: int = 1
var unlock_realm: PlayerCultivationState.Realm = PlayerCultivationState.Realm.MORTAL

## Configures one production recipe with its station, inputs, output, and realm gate.
func setup(
	new_id: String,
	new_display_name: String,
	new_station_building_id: String,
	new_category: String,
	new_input_materials: Dictionary,
	new_output_item_id: String,
	new_output_amount: int,
	new_unlock_realm: PlayerCultivationState.Realm
) -> void:
	id = new_id
	display_name = new_display_name
	station_building_id = new_station_building_id
	category = new_category
	input_materials = new_input_materials.duplicate(true)
	output_item_id = new_output_item_id
	output_amount = maxi(new_output_amount, 1)
	unlock_realm = new_unlock_realm
```

- [ ] **Step 5: Add production catalog**

Create `scripts/production/production_catalog.gd`:

```gdscript
class_name ProductionCatalog
extends RefCounted

const ProductionRecipeDefinitionScript := preload("res://scripts/production/production_recipe_definition.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const MINOR_HEALING_PILL: String = "minor_healing_pill"
const DAO_HEART_PILL: String = "dao_heart_pill"
const BIGU_PILL: String = "bigu_pill"
const IRON_AXE: String = "iron_axe"
const IRON_PICKAXE: String = "iron_pickaxe"
const SWORD_BLANK: String = "sword_blank"

const CATEGORY_ALCHEMY: String = "alchemy"
const CATEGORY_FORGE: String = "forge"

## Returns every first-version station production recipe.
static func get_all_recipes() -> Array[ProductionRecipeDefinitionScript]:
	return [
		_create(MINOR_HEALING_PILL, "小还丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.HERB: 2, MaterialCatalogScript.SPIRIT_DEW: 1}, PlayerCraftingSystem.MINOR_HEALING_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(DAO_HEART_PILL, "定心丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.SPIRIT_HERB: 2, MaterialCatalogScript.GHOSTLIGHT_GRASS: 1, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1}, PlayerCraftingSystem.DAO_HEART_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(BIGU_PILL, "辟谷丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.SPIRIT_HERB: 2, MaterialCatalogScript.SPIRIT_DEW: 2, MaterialCatalogScript.BERRY: 2}, PlayerCraftingSystem.BIGU_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(IRON_AXE, "铁斧", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 3, MaterialCatalogScript.WOOD: 2, MaterialCatalogScript.GRASS_ROPE: 1}, PlayerCraftingSystem.IRON_AXE, 1, PlayerCultivationState.Realm.FOUNDATION),
		_create(IRON_PICKAXE, "铁镐", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 4, MaterialCatalogScript.WOOD: 2, MaterialCatalogScript.GRASS_ROPE: 1}, PlayerCraftingSystem.IRON_PICKAXE, 1, PlayerCultivationState.Realm.FOUNDATION),
		_create(SWORD_BLANK, "剑坯", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 6, MaterialCatalogScript.BROKEN_SWORD_FRAGMENT: 1, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1}, PlayerCraftingSystem.SWORD_BLANK, 1, PlayerCultivationState.Realm.FOUNDATION),
	]

## Returns one production recipe by id, or null when unknown.
static func get_recipe(recipe_id: String) -> ProductionRecipeDefinitionScript:
	for recipe in get_all_recipes():
		if recipe.id == recipe_id:
			return recipe
	return null

## Returns recipes that require a specific station building.
static func get_recipes_for_building(building_id: String) -> Array[ProductionRecipeDefinitionScript]:
	var result: Array[ProductionRecipeDefinitionScript] = []
	for recipe in get_all_recipes():
		if recipe.station_building_id == building_id:
			result.append(recipe)
	return result

static func _create(
	recipe_id: String,
	display_name: String,
	station_building_id: String,
	category: String,
	input_materials: Dictionary,
	output_item_id: String,
	output_amount: int,
	unlock_realm: PlayerCultivationState.Realm
) -> ProductionRecipeDefinitionScript:
	var recipe: ProductionRecipeDefinitionScript = ProductionRecipeDefinitionScript.new()
	recipe.setup(recipe_id, display_name, station_building_id, category, input_materials, output_item_id, output_amount, unlock_realm)
	return recipe
```

- [ ] **Step 6: Extend item display catalog**

Modify `scripts/ui/item_display_catalog.gd` so new output ids display names through `PlayerCraftingSystem.get_display_name(item_id)` and return stable colors:

```gdscript
		PlayerCraftingSystem.MINOR_HEALING_PILL:
			return Color(0.86, 0.22, 0.22)
		PlayerCraftingSystem.DAO_HEART_PILL:
			return Color(0.42, 0.62, 0.95)
		PlayerCraftingSystem.BIGU_PILL:
			return Color(0.82, 0.72, 0.30)
		PlayerCraftingSystem.IRON_AXE:
			return Color(0.62, 0.58, 0.52)
		PlayerCraftingSystem.IRON_PICKAXE:
			return Color(0.50, 0.56, 0.62)
		PlayerCraftingSystem.SWORD_BLANK:
			return Color(0.66, 0.68, 0.76)
```

- [ ] **Step 7: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\production_catalog_controller_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\inventory_crafting_ui_test.gd'
```

Expected: both tests pass.

- [ ] **Step 8: Commit**

```powershell
git add scripts/production/production_recipe_definition.gd scripts/production/production_catalog.gd scripts/player/player_crafting_system.gd scripts/ui/item_display_catalog.gd tests/production_catalog_controller_test.gd
git commit -m "feat: add production recipe catalog"
```

---

## Task 4: Production controller and station availability

**Files:**

- Create: `scripts/production/production_controller.gd`
- Modify: `scripts/map/world_building_layer.gd`
- Modify: `tests/production_catalog_controller_test.gd`

- [ ] **Step 1: Extend the production test with controller behavior**

Add to `tests/production_catalog_controller_test.gd`:

```gdscript
const ProductionControllerScript := preload("res://scripts/production/production_controller.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")
```

Call after `_validate_recipe_catalog()`:

```gdscript
	passed = _validate_production_controller() and passed
```

Add:

```gdscript
func _validate_production_controller() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var controller := ProductionControllerScript.new()
	host.add_child(player)
	host.add_child(layer)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, PlayerCultivationState.Realm.QI_CONDENSATION)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.HERB, 2)
	inventory.add_item(MaterialCatalogScript.SPIRIT_DEW, 1)
	var no_station_ok := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	layer.place_building(BuildingCatalogScript.ALCHEMY_FURNACE, Vector2.ZERO)
	var produced := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var duplicate := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var forge_locked := controller.produce_recipe(ProductionCatalogScript.IRON_AXE)
	var passed := (
		_expect_true("production fails without station", not no_station_ok)
		and _expect_true("missing station error is explicit", controller.get_last_error() == "missing_station")
		and _expect_true("alchemy production succeeds near station", produced)
		and _expect_true("alchemy consumes herb", inventory.get_count(MaterialCatalogScript.HERB) == 0)
		and _expect_true("alchemy adds pill", inventory.get_count(PlayerCraftingSystem.MINOR_HEALING_PILL) == 1)
		and _expect_true("duplicate production fails without materials", not duplicate)
		and _expect_true("duplicate production preserves pill", inventory.get_count(PlayerCraftingSystem.MINOR_HEALING_PILL) == 1)
		and _expect_true("forge recipe is realm locked", not forge_locked and controller.get_last_error() == "realm_locked")
	)
	host.free()
	return passed
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\production_catalog_controller_test.gd'
```

Expected: FAIL because `ProductionController` is missing.

- [ ] **Step 3: Add station lookup to building layer**

Modify `scripts/map/world_building_layer.gd`:

```gdscript
## Returns true when at least one placed building matches the requested id.
func has_building(building_id: String) -> bool:
	return get_first_building_by_id(building_id) != null

## Returns the first placed building with the requested id, or null.
func get_first_building_by_id(building_id: String) -> Node2D:
	for child in get_children():
		if String(child.get("building_id")) == building_id:
			return child as Node2D
	return null
```

For campfires, set the building id if needed when placing:

```gdscript
if campfire != null:
	campfire.set("building_id", BuildingCatalogScript.CAMPFIRE)
```

If `campfire_instance.gd` does not expose `building_id`, do not force this for production; alchemy and forge use `BuildingInstance`.

- [ ] **Step 4: Create production controller**

Create `scripts/production/production_controller.gd`:

```gdscript
class_name ProductionController
extends Node

const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: GamePlayer
var _building_layer: WorldBuildingLayer
var _cultivation_controller: CultivationController
var _test_realm: PlayerCultivationState.Realm = PlayerCultivationState.Realm.MORTAL
var _uses_test_realm: bool = false
var _last_error: String = ""

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController

## Injects dependencies for headless tests.
func setup_for_tests(player: GamePlayer, building_layer: WorldBuildingLayer, realm: PlayerCultivationState.Realm) -> void:
	_player = player
	_building_layer = building_layer
	_test_realm = realm
	_uses_test_realm = true
	_last_error = ""

## Produces one recipe immediately when station, realm, and materials are available.
func produce_recipe(recipe_id: String) -> bool:
	_last_error = ""
	var recipe := ProductionCatalogScript.get_recipe(recipe_id)
	if recipe == null:
		_last_error = "unknown_recipe"
		return false
	if _get_realm() < int(recipe.unlock_realm):
		_last_error = "realm_locked"
		return false
	if _building_layer == null or not _building_layer.has_building(recipe.station_building_id):
		_last_error = "missing_station"
		return false
	var inventory := _get_inventory()
	if inventory == null or not inventory.has_items(recipe.input_materials):
		_last_error = "missing_materials"
		return false
	if not inventory.remove_items(recipe.input_materials):
		_last_error = "material_removal_failed"
		return false
	inventory.add_item(recipe.output_item_id, recipe.output_amount)
	return true

## Returns the latest production failure reason.
func get_last_error() -> String:
	return _last_error

func _get_inventory() -> PlayerInventory:
	if _player == null:
		return null
	return _player.get_inventory()

func _get_realm() -> int:
	if _uses_test_realm:
		return int(_test_realm)
	if _cultivation_controller == null:
		return int(PlayerCultivationState.Realm.MORTAL)
	return int(_cultivation_controller.get_cultivation_state().get_realm())
```

- [ ] **Step 5: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\production_catalog_controller_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_instance_layer_test.gd'
```

Expected: both tests pass.

- [ ] **Step 6: Commit**

```powershell
git add scripts/production/production_controller.gd scripts/map/world_building_layer.gd tests/production_catalog_controller_test.gd
git commit -m "feat: add station production controller"
```

---

## Task 5: Production HUD and scene integration

**Files:**

- Create: `scripts/ui/production_menu_hud.gd`
- Modify: `scenes/map/game_map.tscn`
- Modify: `tests/full_survival_slice_test.gd`

- [ ] **Step 1: Extend scene integration test**

In `tests/full_survival_slice_test.gd`, inside `_validate_poi_road_layer_and_scene_integration()`, add:

```gdscript
var scene_production_controller := game_map.get_node_or_null("ProductionController")
var scene_production_menu := game_map.get_node_or_null("ProductionMenuHud")
```

Add assertions:

```gdscript
and _expect_true("game map has production controller", scene_production_controller != null)
and _expect_true("game map has production menu HUD", scene_production_menu != null)
and _expect_true("production controller targets player", scene_production_controller != null and scene_production_controller.get("player_path") == NodePath("../GamePlayer"))
and _expect_true("production controller targets building layer", scene_production_controller != null and scene_production_controller.get("building_layer_path") == NodePath("../BuildingLayer"))
and _expect_true("production menu targets controller", scene_production_menu != null and scene_production_menu.get("production_controller_path") == NodePath("../ProductionController"))
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\full_survival_slice_test.gd'
```

Expected: FAIL because `ProductionController` and `ProductionMenuHud` are absent from `game_map.tscn`.

- [ ] **Step 3: Create production menu HUD**

Create `scripts/ui/production_menu_hud.gd`:

```gdscript
class_name ProductionMenuHud
extends CanvasLayer

const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")
const ItemDisplayCatalogScript := preload("res://scripts/ui/item_display_catalog.gd")

const INPUT_LOCK_ID: String = "production_menu"

@export var player_path: NodePath
@export var production_controller_path: NodePath

var _player: GamePlayer
var _production_controller: ProductionController
var _panel: PanelContainer
var _recipe_list: VBoxContainer
var _status_label: Label

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_production_controller = get_node_or_null(production_controller_path) as ProductionController
	_build_interface()
	set_menu_open(false)
	refresh_recipes()

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_P:
		set_menu_open(not is_menu_open())
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE and is_menu_open():
		set_menu_open(false)
		get_viewport().set_input_as_handled()

## Opens or closes the production menu and updates gameplay input lock.
func set_menu_open(is_open: bool) -> void:
	if _panel != null:
		_panel.visible = is_open
	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Returns whether the production panel is visible.
func is_menu_open() -> bool:
	return _panel != null and _panel.visible

## Rebuilds recipe rows from the production catalog.
func refresh_recipes() -> void:
	if _recipe_list == null:
		return
	for child in _recipe_list.get_children():
		child.queue_free()
	for recipe in ProductionCatalogScript.get_all_recipes():
		var button := Button.new()
		button.text = "%s -> %s" % [recipe.display_name, ItemDisplayCatalogScript.get_display_name(recipe.output_item_id)]
		GameUiStyleFactoryScript.style_button(button, ItemDisplayCatalogScript.get_item_color(recipe.output_item_id))
		button.pressed.connect(_on_recipe_pressed.bind(recipe.id))
		_recipe_list.add_child(button)

func _build_interface() -> void:
	_panel = PanelContainer.new()
	_panel.name = "ProductionMenu"
	_panel.offset_left = 680.0
	_panel.offset_top = 96.0
	_panel.offset_right = 1010.0
	_panel.offset_bottom = 420.0
	_panel.add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var title := Label.new()
	title.text = "炼丹 / 锻造"
	title.add_theme_font_size_override("font_size", 18)
	layout.add_child(title)
	_recipe_list = VBoxContainer.new()
	_recipe_list.add_theme_constant_override("separation", 6)
	layout.add_child(_recipe_list)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	layout.add_child(_status_label)

func _on_recipe_pressed(recipe_id: String) -> void:
	if _production_controller == null:
		return
	var produced := _production_controller.produce_recipe(recipe_id)
	_status_label.text = "生产完成" if produced else "生产失败：%s" % _production_controller.get_last_error()
```

- [ ] **Step 4: Integrate nodes into `game_map.tscn`**

Add:

```text
[ext_resource type="Script" path="res://scripts/production/production_controller.gd" id="33_production_controller"]
[ext_resource type="Script" path="res://scripts/ui/production_menu_hud.gd" id="34_production_menu"]

[node name="ProductionController" type="Node" parent="."]
script = ExtResource("33_production_controller")
player_path = NodePath("../GamePlayer")
building_layer_path = NodePath("../BuildingLayer")
cultivation_controller_path = NodePath("../CultivationController")

[node name="ProductionMenuHud" type="CanvasLayer" parent="."]
layer = 24
script = ExtResource("34_production_menu")
player_path = NodePath("../GamePlayer")
production_controller_path = NodePath("../ProductionController")
```

Use the fixed ext_resource ids above unless the scene already contains those ids; if an id collision exists, choose the next unused numeric id and update the node references in the same edit.

- [ ] **Step 5: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\full_survival_slice_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\production_catalog_controller_test.gd'
```

Expected: both tests pass.

- [ ] **Step 6: Commit**

```powershell
git add scripts/ui/production_menu_hud.gd scenes/map/game_map.tscn tests/full_survival_slice_test.gd
git commit -m "feat: add production menu integration"
```

---

## Task 6: Split gathering and building interactors out of `GamePlayer.gd`

**Files:**

- Create: `scripts/player/player_gathering_interactor.gd`
- Create: `scripts/player/player_building_interactor.gd`
- Create: `tests/player_interactor_split_test.gd`
- Modify: `scripts/player/game_player.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] **Step 1: Write the failing split test**

Create `tests/player_interactor_split_test.gd`:

```gdscript
extends SceneTree

const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const GatheringInteractorScript := preload("res://scripts/player/player_gathering_interactor.gd")
const BuildingInteractorScript := preload("res://scripts/player/player_building_interactor.gd")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

func _init() -> void:
	var passed := _validate_game_player_uses_interactors()
	passed = _validate_game_player_line_count() and passed
	if passed:
		print("Player interactor split test passed.")
		quit(0)
	else:
		quit(1)

func _validate_game_player_uses_interactors() -> bool:
	var game_map := GAME_MAP.instantiate()
	var player := game_map.get_node_or_null("GamePlayer") as GamePlayer
	var gathering := player.get_node_or_null("PlayerGatheringInteractor")
	var building := player.get_node_or_null("PlayerBuildingInteractor")
	var passed := (
		_expect_true("game player exists", player != null)
		and _expect_true("gathering interactor child exists", gathering != null and gathering.get_script() == GatheringInteractorScript)
		and _expect_true("building interactor child exists", building != null and building.get_script() == BuildingInteractorScript)
		and _expect_true("public gather method remains callable", player.has_method("gather_nearest_resource"))
		and _expect_true("public build method remains callable", player.has_method("build_catalog_building"))
		and _expect_true("public campfire method remains callable", player.has_method("place_campfire"))
	)
	game_map.free()
	return passed

func _validate_game_player_line_count() -> bool:
	var text := FileAccess.get_file_as_string("res://scripts/player/game_player.gd")
	return _expect_true("GamePlayer stays under 400 lines", text.split("\n").size() <= 400)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\player_interactor_split_test.gd'
```

Expected: FAIL because interactor scripts and child nodes are missing.

- [ ] **Step 3: Create gathering interactor**

Create `scripts/player/player_gathering_interactor.gd`:

```gdscript
class_name PlayerGatheringInteractor
extends Node

var _player: GamePlayer

## Assigns the owning player used for inventory, stats, and messages.
func setup(player: GamePlayer) -> void:
	_player = player

## Attempts to gather the nearest compatible resource for the owning player.
func gather_nearest_resource() -> bool:
	if _player == null:
		return false
	var nearest_resource := find_nearest_resource()
	return _player.gather_resource(nearest_resource)

## Finds the nearest gatherable resource, preferring resources compatible with current tools.
func find_nearest_resource() -> WorldResourceInstance:
	if _player == null or _player.get_tree() == null:
		return null
	var compatible_resource := _find_nearest_resource_by_compatibility(true)
	if compatible_resource != null:
		return compatible_resource
	return _find_nearest_resource_by_compatibility(false)

func _find_nearest_resource_by_compatibility(require_compatible: bool) -> WorldResourceInstance:
	var nearest_resource: WorldResourceInstance = null
	var nearest_distance := _player.gather_radius
	for node in _player.get_tree().get_nodes_in_group("gatherable_resource"):
		var resource := node as WorldResourceInstance
		if resource == null or not resource.can_gather():
			continue
		if require_compatible and not resource.can_gather_with(_player.get_inventory()):
			continue
		var distance := _player.global_position.distance_to(resource.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_resource = resource
	return nearest_resource
```

- [ ] **Step 4: Create building interactor**

Create `scripts/player/player_building_interactor.gd`:

```gdscript
class_name PlayerBuildingInteractor
extends Node

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

var _player: GamePlayer
var _building_layer: WorldBuildingLayer
var _construction_controller: Node

## Assigns dependencies used by player building actions.
func setup(player: GamePlayer, building_layer: WorldBuildingLayer, construction_controller: Node) -> void:
	_player = player
	_building_layer = building_layer
	_construction_controller = construction_controller

## Places one crafted campfire item through the construction controller when available.
func place_campfire() -> bool:
	if _player == null:
		return false
	var can_place_with_controller := _construction_controller != null and _construction_controller.has_method("try_place_existing_at_scene_position")
	if _building_layer == null and not can_place_with_controller:
		_player.set_last_interaction_message("当前无法放置火堆")
		return false
	if not _player.get_inventory().remove_item(PlayerCraftingSystem.CAMPFIRE, 1):
		_player.set_last_interaction_message("背包中没有火堆")
		return false
	if can_place_with_controller:
		var placed := bool(_construction_controller.call("try_place_existing_at_scene_position", BuildingCatalogScript.CAMPFIRE, _player.global_position))
		if not placed:
			_player.get_inventory().add_item(PlayerCraftingSystem.CAMPFIRE, 1)
			_player.set_last_interaction_message("营火放置失败：%s" % _get_construction_error())
			return false
		_player.set_last_interaction_message("火堆已经点燃")
		_player.emit_campfire_placed(_player.global_position)
		return true
	var campfire := _building_layer.place_campfire(_player.global_position)
	if campfire == null:
		_player.get_inventory().add_item(PlayerCraftingSystem.CAMPFIRE, 1)
		_player.set_last_interaction_message("火堆放置失败")
		return false
	_player.set_last_interaction_message("火堆已经点燃")
	_player.emit_campfire_placed(_player.global_position)
	return true

## Builds one catalog building at the owning player's current scene position.
func build_catalog_building(building_id: String) -> bool:
	if _player == null:
		return false
	if _construction_controller == null or not _construction_controller.has_method("try_build_at_scene_position"):
		_player.set_last_interaction_message("当前无法建造")
		return false
	var built := bool(_construction_controller.call("try_build_at_scene_position", building_id, _player.global_position))
	if built:
		_player.set_last_interaction_message("建造完成")
		if building_id == BuildingCatalogScript.CAMPFIRE:
			_player.emit_campfire_placed(_player.global_position)
		return true
	_player.set_last_interaction_message("建造失败：%s" % _get_construction_error())
	return false

func _get_construction_error() -> String:
	if _construction_controller != null and _construction_controller.has_method("get_last_error"):
		return String(_construction_controller.call("get_last_error"))
	return ""
```

- [ ] **Step 5: Add small public helpers to `GamePlayer.gd`**

Add:

```gdscript
## Updates the latest player interaction message from delegated interactors.
func set_last_interaction_message(message: String) -> void:
	_last_interaction_message = message

## Emits campfire placement from delegated building logic.
func emit_campfire_placed(scene_position: Vector2) -> void:
	campfire_placed.emit(scene_position)
```

In `_ready()`, find child interactors and call setup:

```gdscript
var gathering_interactor := get_node_or_null("PlayerGatheringInteractor") as PlayerGatheringInteractor
if gathering_interactor != null:
	gathering_interactor.setup(self)
var building_interactor := get_node_or_null("PlayerBuildingInteractor") as PlayerBuildingInteractor
if building_interactor != null:
	building_interactor.setup(self, _building_layer, _construction_controller)
```

Replace internal gather/build methods to delegate:

```gdscript
func gather_nearest_resource() -> bool:
	var interactor := get_node_or_null("PlayerGatheringInteractor") as PlayerGatheringInteractor
	if interactor != null:
		return interactor.gather_nearest_resource()
	return gather_resource(null)

func place_campfire() -> bool:
	var interactor := get_node_or_null("PlayerBuildingInteractor") as PlayerBuildingInteractor
	if interactor != null:
		return interactor.place_campfire()
	return false

func build_catalog_building(building_id: String) -> bool:
	var interactor := get_node_or_null("PlayerBuildingInteractor") as PlayerBuildingInteractor
	if interactor != null:
		return interactor.build_catalog_building(building_id)
	return false
```

Delete `_find_nearest_resource()`, `_find_nearest_resource_by_compatibility()`, and the old inline body of `place_campfire()` and `build_catalog_building()`.

- [ ] **Step 6: Add interactor child nodes to game map**

Under `GamePlayer` in `scenes/map/game_map.tscn`, add:

```text
[ext_resource type="Script" path="res://scripts/player/player_gathering_interactor.gd" id="35_player_gathering"]
[ext_resource type="Script" path="res://scripts/player/player_building_interactor.gd" id="36_player_building"]

[node name="PlayerGatheringInteractor" type="Node" parent="GamePlayer"]
script = ExtResource("35_player_gathering")

[node name="PlayerBuildingInteractor" type="Node" parent="GamePlayer"]
script = ExtResource("36_player_building")
```

- [ ] **Step 7: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\player_interactor_split_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\gather_crafting_stage_four_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\building_construction_flow_test.gd'
```

Expected: all three tests pass and `GamePlayer.gd` is under 400 lines.

- [ ] **Step 8: Commit**

```powershell
git add scripts/player/player_gathering_interactor.gd scripts/player/player_building_interactor.gd scripts/player/game_player.gd scenes/map/game_map.tscn tests/player_interactor_split_test.gd
git commit -m "refactor: split player gather and building interactors"
```

---

## Task 7: Split input controller out of `GamePlayer.gd`

**Files:**

- Create: `scripts/player/player_input_controller.gd`
- Modify: `scripts/player/game_player.gd`
- Modify: `scenes/map/game_map.tscn`
- Modify: `tests/player_interactor_split_test.gd`
- Modify: `tests/player_survival_stage_three_test.gd`

- [ ] **Step 1: Extend split test for input controller**

In `tests/player_interactor_split_test.gd`, add:

```gdscript
const InputControllerScript := preload("res://scripts/player/player_input_controller.gd")
```

Inside `_validate_game_player_uses_interactors()`:

```gdscript
var input_controller := player.get_node_or_null("PlayerInputController")
```

Add assertion:

```gdscript
and _expect_true("input controller child exists", input_controller != null and input_controller.get_script() == InputControllerScript)
```

- [ ] **Step 2: Run RED**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\player_interactor_split_test.gd'
```

Expected: FAIL because `PlayerInputController` node/script is missing.

- [ ] **Step 3: Create input controller**

Create `scripts/player/player_input_controller.gd`:

```gdscript
class_name PlayerInputController
extends Node

var _player: GamePlayer
var _was_gather_pressed: bool = false
var _was_eat_pressed: bool = false
var _was_interact_pressed: bool = false
var _was_place_pressed: bool = false
var _craft_key_states: Dictionary = {}

## Assigns the owning player that receives input actions.
func setup(player: GamePlayer) -> void:
	_player = player

## Returns movement direction from keyboard input, respecting rest input.
func get_input_direction() -> Vector2:
	if Input.is_key_pressed(KEY_SHIFT):
		return Vector2.ZERO
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction.is_zero_approx():
		return Vector2.ZERO
	return direction.normalized()

## Handles one frame of gameplay actions that are not UI-owned.
func handle_actions() -> void:
	if _player == null:
		return
	_handle_debug_survival_actions()
	_handle_stage_four_actions()

func _handle_debug_survival_actions() -> void:
	var gather_pressed := Input.is_key_pressed(KEY_G)
	if gather_pressed and not _was_gather_pressed:
		_player.debug_gather()
	_was_gather_pressed = gather_pressed
	var eat_pressed := Input.is_key_pressed(KEY_F)
	if eat_pressed and not _was_eat_pressed:
		_player.eat_food_from_inventory()
	_was_eat_pressed = eat_pressed

func _handle_stage_four_actions() -> void:
	var interact_pressed := Input.is_key_pressed(KEY_E)
	if interact_pressed and not _was_interact_pressed:
		_player.gather_nearest_resource()
	_was_interact_pressed = interact_pressed
	var place_pressed := Input.is_key_pressed(KEY_R)
	if place_pressed and not _was_place_pressed:
		_player.place_campfire()
	_was_place_pressed = place_pressed
	_handle_craft_key(KEY_1, PlayerCraftingSystem.STONE_AXE)
	_handle_craft_key(KEY_2, PlayerCraftingSystem.STONE_PICKAXE)
	_handle_craft_key(KEY_3, PlayerCraftingSystem.CAMPFIRE)
	_handle_craft_key(KEY_4, PlayerCraftingSystem.STRAW_MAT)
	_handle_craft_key(KEY_5, PlayerCraftingSystem.SIMPLE_CHEST)

func _handle_craft_key(key_code: Key, item_id: String) -> void:
	var is_pressed := Input.is_key_pressed(key_code)
	var was_pressed: bool = _craft_key_states.get(key_code, false)
	if is_pressed and not was_pressed:
		_player.craft_item(item_id)
	_craft_key_states[key_code] = is_pressed
```

- [ ] **Step 4: Delegate input in `GamePlayer.gd`**

Add:

```gdscript
var _input_controller: PlayerInputController
```

In `_ready()`:

```gdscript
_input_controller = get_node_or_null("PlayerInputController") as PlayerInputController
if _input_controller != null:
	_input_controller.setup(self)
```

In `_process(delta)` replace direct input helpers:

```gdscript
var input_direction := _input_controller.get_input_direction() if _input_controller != null else Vector2.ZERO
...
if _input_controller != null:
	_input_controller.handle_actions()
```

Remove `_get_input_direction()`, `_handle_debug_survival_actions()`, `_handle_stage_four_actions()`, `_handle_craft_key()`, `_was_*` fields, and `_craft_key_states` from `GamePlayer.gd`.

- [ ] **Step 5: Add input child node**

Under `GamePlayer` in `scenes/map/game_map.tscn`, add:

```text
[ext_resource type="Script" path="res://scripts/player/player_input_controller.gd" id="37_player_input"]

[node name="PlayerInputController" type="Node" parent="GamePlayer"]
script = ExtResource("37_player_input")
```

- [ ] **Step 6: Run green verification**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\player_interactor_split_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\player_survival_stage_three_test.gd'
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --script 'D:\wilderness-ascendant\tests\first_day_gameplay_flow_test.gd'
```

Expected: all three tests pass.

- [ ] **Step 7: Commit**

```powershell
git add scripts/player/player_input_controller.gd scripts/player/game_player.gd scenes/map/game_map.tscn tests/player_interactor_split_test.gd tests/player_survival_stage_three_test.gd
git commit -m "refactor: split player input controller"
```

---

## Task 8: Scene smoke, full test suite, and manual Godot test notes

**Files:**

- Modify: `docs/development_plan.md`

- [ ] **Step 1: Update development notes**

Append a short section to `docs/development_plan.md`:

```markdown
## 当前建造与生产交互

- 建造不再使用数字键直接放置建筑。
- 建筑 UI 中点击建筑后进入蓝图模式。
- 蓝图模式下左键确认建造，右键或 Esc 取消。
- 本阶段不支持建筑旋转。
- 炼丹/锻造通过 ProductionController 和 ProductionMenuHud 执行第一版即时生产。
- GamePlayer 的输入、采集、建造交互已拆分为子节点，GamePlayer 保留玩家状态和稳定公开接口。

### 编辑器测试步骤

1. 打开 `res://scenes/map/game_map.tscn`。
2. 运行场景并采集基础资源。
3. 打开建筑 UI，点击火堆或草席进入蓝图模式。
4. 移动鼠标观察蓝图颜色，左键确认，右键或 Esc 取消。
5. 建造炼丹炉或锻造台后打开生产 UI。
6. 准备对应材料，点击生产配方，确认背包材料减少且产物增加。
```

- [ ] **Step 2: Run the complete headless test suite**

Run:

```powershell
$godot = 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe'
$tests = Get-ChildItem -LiteralPath 'D:\wilderness-ascendant\tests' -Filter '*_test.gd' | Sort-Object Name
$failed = 0
foreach ($test in $tests) {
  Write-Host "RUN_TEST $($test.Name)"
  & $godot --headless --path 'D:\wilderness-ascendant' --script $test.FullName
  if ($LASTEXITCODE -ne 0) {
    Write-Host "FAILED_TEST $($test.Name) exit=$LASTEXITCODE"
    $failed += 1
  }
}
if ($failed -ne 0) {
  Write-Host "TESTS_FAILED failed=$failed total=$($tests.Count)"
  exit 1
}
Write-Host "ALL_TESTS_PASSED total=$($tests.Count)"
```

Expected: output starts with `ALL_TESTS_PASSED total=` and the total equals the number of `*_test.gd` files discovered by the command.

- [ ] **Step 3: Run main scene smoke**

```powershell
& 'D:\Program Files\Godot_v4.6.3-stable_win64_console.exe' --headless --path 'D:\wilderness-ascendant' --quit-after 3
```

Expected: exit code `0`, world generation log appears, no missing script/resource errors.

- [ ] **Step 4: Run static line-count guard**

```powershell
(Get-Content -LiteralPath 'D:\wilderness-ascendant\scripts\player\game_player.gd').Count
(Get-Content -LiteralPath 'D:\wilderness-ascendant\scripts\player\player_input_controller.gd').Count
(Get-Content -LiteralPath 'D:\wilderness-ascendant\scripts\player\player_gathering_interactor.gd').Count
(Get-Content -LiteralPath 'D:\wilderness-ascendant\scripts\player\player_building_interactor.gd').Count
```

Expected: every printed number is `400` or less.

- [ ] **Step 5: Run whitespace check**

```powershell
git diff --check
```

Expected: no output and exit code `0`.

- [ ] **Step 6: Commit documentation update**

```powershell
git add docs/development_plan.md
git commit -m "docs: update blueprint production test steps"
```

---

## Final verification checklist

- [ ] `tests/building_blueprint_mode_test.gd` passes.
- [ ] `tests/building_menu_blueprint_ui_test.gd` passes.
- [ ] `tests/production_catalog_controller_test.gd` passes.
- [ ] `tests/player_interactor_split_test.gd` passes.
- [ ] Full Godot headless test suite passes.
- [ ] Main scene headless smoke exits `0`.
- [ ] `git diff --check` exits `0`.
- [ ] `GamePlayer.gd` is 400 lines or less.
- [ ] New public functions have clear comments.
- [ ] New scene nodes and export variables are listed in the final response.
- [ ] Manual Godot test steps are included in the final response.

## Self-review results

- Spec coverage: covered blueprint UI construction, no rotation, left-click confirm, right-click/Esc cancel, first-version alchemy/forge production, and `GamePlayer.gd` input/gather/building split.
- Placeholder scan: clear; no open-ended implementation placeholders remain.
- Type consistency: planned APIs use Godot/GDScript names consistently:
  - `start_blueprint(building_id: String) -> bool`
  - `update_blueprint_cell(cell_position: Vector2i) -> bool`
  - `confirm_blueprint() -> bool`
  - `cancel_blueprint() -> void`
  - `produce_recipe(recipe_id: String) -> bool`
  - `get_last_error() -> String`
