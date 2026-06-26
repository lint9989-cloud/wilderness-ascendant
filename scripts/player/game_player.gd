class_name GamePlayer
extends Node2D

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")

signal resource_gathered(resource_type: String, amount: int, used_tool: bool)
signal item_crafted(item_id: String)
signal campfire_placed(scene_position: Vector2)
signal food_consumed(food_value: float)

@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export var building_layer_path: NodePath
@export var construction_controller_path: NodePath
@export var move_speed: float = 180.0
@export var gather_radius: float = 96.0
@export_range(0.5, 3.0, 0.1) var draw_scale: float = 1.2

var survival_stats: PlayerSurvivalStats = PlayerSurvivalStats.new()
var inventory: PlayerInventory = PlayerInventory.new()
var crafting_system: PlayerCraftingSystem = PlayerCraftingSystem.new()
var _demon_state: PlayerDemonState = PlayerDemonState.new()

var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _building_layer: WorldBuildingLayerScript
var _construction_controller: Node
var _facing_direction := Vector2.DOWN
var _walk_time: float = 0.0
var _was_gather_pressed: bool = false
var _was_eat_pressed: bool = false
var _was_interact_pressed: bool = false
var _was_place_pressed: bool = false
var _craft_key_states: Dictionary = {}
var _build_key_states: Dictionary = {}
var _last_interaction_message: String = ""
var _gameplay_input_locks: Dictionary = {}

func _ready() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayerScript
	_construction_controller = get_node_or_null(construction_controller_path)

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("GamePlayer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		_on_world_generated(generator.last_map_data)

## Returns the player position used by camera follow behavior.
func get_follow_position() -> Vector2:
	return global_position

## Returns the player's current survival stat container.
func get_survival_stats() -> PlayerSurvivalStats:
	return survival_stats

## Returns this player's hidden demon-state container.
func get_demon_state() -> PlayerDemonState:
	return _demon_state

## Records a finite positive human refinement gain in a living player's linked states.
func record_human_refinement(demon_intent_gain: float) -> void:
	if demon_intent_gain <= 0.0 or is_nan(demon_intent_gain) or is_inf(demon_intent_gain):
		return
	if not survival_stats.is_alive():
		return

	var previous_demon_intent: float = _demon_state.demon_intent
	_demon_state.add_demon_intent(demon_intent_gain)
	var accepted_demon_intent: float = _demon_state.demon_intent - previous_demon_intent
	survival_stats.apply_dao_heart_change(-accepted_demon_intent * 0.5)

## Returns the player's inventory data.
func get_inventory() -> PlayerInventory:
	return inventory

## Returns the player's crafting system.
func get_crafting_system() -> PlayerCraftingSystem:
	return crafting_system

## Returns the most recent gather or crafting feedback message.
func get_last_interaction_message() -> String:
	return _last_interaction_message

## Enables or disables movement and gameplay hotkeys while an interface is open.
func set_gameplay_input_blocked(is_blocked: bool) -> void:
	set_gameplay_input_lock("legacy", is_blocked)

## Adds or removes one named gameplay input lock without disturbing other open interfaces.
func set_gameplay_input_lock(lock_id: String, is_locked: bool) -> void:
	if lock_id.is_empty():
		return

	if is_locked:
		_gameplay_input_locks[lock_id] = true
	else:
		_gameplay_input_locks.erase(lock_id)

## Returns whether movement and gameplay hotkeys are currently blocked by UI.
func is_gameplay_input_blocked() -> bool:
	return not _gameplay_input_locks.is_empty()

## Applies one debug gather action to the survival stats.
func debug_gather() -> bool:
	return survival_stats.apply_gather_action()

## Applies one debug food action to the survival stats.
func debug_eat() -> void:
	survival_stats.apply_food(18.0)

## Consumes one gathered food item and restores hunger.
func eat_food_from_inventory() -> bool:
	if survival_stats.hunger >= survival_stats.max_hunger:
		_last_interaction_message = "现在还不饿"
		return false

	if not inventory.remove_item(WorldResourceType.FOOD, 1):
		_last_interaction_message = "背包中没有食物"
		return false

	var food_value := 18.0
	survival_stats.apply_food(food_value)
	_last_interaction_message = "食用野果，恢复饥饿"
	food_consumed.emit(food_value)
	return true

## Returns whether the player is currently holding the rest input.
func is_resting() -> bool:
	return not is_gameplay_input_blocked() and Input.is_key_pressed(KEY_SHIFT)

## Attempts to gather a specific resource instance into the inventory.
func gather_resource(resource: WorldResourceInstance) -> bool:
	if resource == null or not resource.can_gather():
		_last_interaction_message = "没有可采集资源"
		return false

	if not resource.can_gather_with(inventory):
		_last_interaction_message = "需要%s" % PlayerCraftingSystem.get_display_name(resource.get_required_tool_id())
		return false

	if not survival_stats.apply_gather_action():
		_last_interaction_message = "无法采集"
		return false

	var item_id := resource.gather()

	if item_id.is_empty():
		_last_interaction_message = "资源已经被采集"
		return false

	inventory.add_item(item_id, resource.gather_amount)
	_last_interaction_message = "获得 %s x%s" % [WorldResourceType.get_display_name(item_id), resource.gather_amount]
	resource_gathered.emit(item_id, resource.gather_amount, not resource.get_required_tool_id().is_empty())
	return true

## Attempts to gather the nearest resource within gather radius.
func gather_nearest_resource() -> bool:
	var nearest_resource := _find_nearest_resource()
	return gather_resource(nearest_resource)

## Attempts to craft the requested item from inventory materials.
func craft_item(item_id: String) -> bool:
	if crafting_system.craft(inventory, item_id):
		_last_interaction_message = "制作 %s" % PlayerCraftingSystem.get_display_name(item_id)
		item_crafted.emit(item_id)

		if item_id == PlayerCraftingSystem.CAMPFIRE and _building_layer != null:
			place_campfire()

		return true

	_last_interaction_message = "材料不足：%s" % PlayerCraftingSystem.get_display_name(item_id)
	return false

## Places one crafted campfire at the player's position.
func place_campfire() -> bool:
	var can_place_with_controller := (
		_construction_controller != null
		and _construction_controller.has_method("try_place_existing_at_scene_position")
	)
	if _building_layer == null and not can_place_with_controller:
		_last_interaction_message = "当前无法放置火堆"
		return false

	if not inventory.remove_item(PlayerCraftingSystem.CAMPFIRE, 1):
		_last_interaction_message = "背包中没有火堆"
		return false

	if can_place_with_controller:
		var placed_with_controller := bool(
			_construction_controller.call(
				"try_place_existing_at_scene_position",
				BuildingCatalogScript.CAMPFIRE,
				global_position
			)
		)
		if not placed_with_controller:
			inventory.add_item(PlayerCraftingSystem.CAMPFIRE, 1)
			var error := ""
			if _construction_controller.has_method("get_last_error"):
				error = String(_construction_controller.call("get_last_error"))
			_last_interaction_message = "营火放置失败：%s" % error
			return false

		_last_interaction_message = "火堆已经点燃"
		campfire_placed.emit(global_position)
		return true

	var campfire: Node2D = _building_layer.place_campfire(global_position)

	if campfire == null:
		inventory.add_item(PlayerCraftingSystem.CAMPFIRE, 1)
		_last_interaction_message = "火堆放置失败"
		return false

	_last_interaction_message = "火堆已经点燃"
	campfire_placed.emit(global_position)
	return true

## Attempts to construct a catalog building at the player's current scene position.
func build_catalog_building(building_id: String) -> bool:
	if _construction_controller == null or not _construction_controller.has_method("try_build_at_scene_position"):
		_last_interaction_message = "当前无法建造"
		return false

	var built := bool(_construction_controller.call("try_build_at_scene_position", building_id, global_position))
	if built:
		_last_interaction_message = "建造完成"
		if building_id == BuildingCatalogScript.CAMPFIRE:
			campfire_placed.emit(global_position)
		return true

	var error := ""
	if _construction_controller.has_method("get_last_error"):
		error = String(_construction_controller.call("get_last_error"))
	_last_interaction_message = "建造失败：%s" % error
	return false

func _process(delta: float) -> void:
	if is_gameplay_input_blocked():
		survival_stats.tick(delta)
		queue_redraw()
		return

	var is_resting := Input.is_key_pressed(KEY_SHIFT)
	var input_direction := _get_input_direction()
	var is_moving := not input_direction.is_zero_approx()

	survival_stats.tick(delta, is_moving, is_resting)
	_handle_debug_survival_actions()
	_handle_stage_four_actions()

	if not is_moving:
		queue_redraw()
		return

	_facing_direction = input_direction
	_walk_time += delta
	position += input_direction * move_speed * delta
	_clamp_to_map()
	queue_redraw()

func _draw() -> void:
	var s := draw_scale
	var bob := sin(_walk_time * 12.0) * 1.2 * s
	var outline := Color(0.04, 0.035, 0.03)
	var skin := Color(0.92, 0.73, 0.48)
	var robe_dark := Color(0.15, 0.18, 0.35)
	var robe_light := Color(0.27, 0.35, 0.62)
	var sash := Color(0.74, 0.63, 0.31)
	var hair := Color(0.05, 0.05, 0.06)

	draw_circle(Vector2(0.0, 16.0 * s), 10.0 * s, Color(0.0, 0.0, 0.0, 0.22))
	draw_line(Vector2(7.0, -2.0) * s, Vector2(18.0, -22.0) * s, outline, 2.2 * s)
	draw_line(Vector2(8.0, -3.0) * s, Vector2(18.0, -22.0) * s, Color(0.65, 0.58, 0.43), 1.2 * s)

	draw_circle(Vector2(0.0, -16.0 * s + bob), 7.0 * s, outline)
	draw_circle(Vector2(0.0, -16.0 * s + bob), 5.7 * s, skin)
	draw_circle(Vector2(0.0, -20.5 * s + bob), 5.1 * s, hair)

	draw_rect(Rect2(Vector2(-7.0, -9.0 + bob / s) * s, Vector2(14.0, 22.0) * s), outline, true)
	draw_rect(Rect2(Vector2(-5.6, -7.8 + bob / s) * s, Vector2(11.2, 19.0) * s), robe_dark, true)
	draw_polygon(
		[
			Vector2(-5.4, -7.5 + bob / s) * s,
			Vector2(5.2, -7.5 + bob / s) * s,
			Vector2(1.5, 10.8 + bob / s) * s,
			Vector2(-5.4, 10.8 + bob / s) * s,
		],
		[robe_light]
	)
	draw_line(Vector2(-5.0, 1.0 + bob / s) * s, Vector2(5.0, 1.0 + bob / s) * s, sash, 2.0 * s)

	var arm_swing := sin(_walk_time * 14.0) * 3.0 * s
	draw_line(Vector2(-6.0, -2.0 + bob / s) * s, Vector2(-12.0, 7.0) * s + Vector2(0.0, arm_swing), outline, 2.0 * s)
	draw_line(Vector2(6.0, -2.0 + bob / s) * s, Vector2(12.0, 7.0) * s - Vector2(0.0, arm_swing), outline, 2.0 * s)
	draw_line(Vector2(-3.4, 11.0 + bob / s) * s, Vector2(-6.2, 21.0) * s - Vector2(0.0, arm_swing), outline, 2.2 * s)
	draw_line(Vector2(3.4, 11.0 + bob / s) * s, Vector2(6.2, 21.0) * s + Vector2(0.0, arm_swing), outline, 2.2 * s)

	var facing_tip := _facing_direction.normalized() * 10.0 * s
	draw_line(Vector2.ZERO, facing_tip, Color(1.0, 0.91, 0.38), 1.5 * s)

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data

	if _ground_layer == null:
		return

	position = _ground_layer.world_to_map_position(map_data.spawn_world_position)
	_clamp_to_map()
	queue_redraw()

func _get_input_direction() -> Vector2:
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

func _handle_debug_survival_actions() -> void:
	var gather_pressed := Input.is_key_pressed(KEY_G)

	if gather_pressed and not _was_gather_pressed:
		debug_gather()

	_was_gather_pressed = gather_pressed

	var eat_pressed := Input.is_key_pressed(KEY_F)

	if eat_pressed and not _was_eat_pressed:
		eat_food_from_inventory()

	_was_eat_pressed = eat_pressed

func _handle_stage_four_actions() -> void:
	var interact_pressed := Input.is_key_pressed(KEY_E)

	if interact_pressed and not _was_interact_pressed:
		gather_nearest_resource()

	_was_interact_pressed = interact_pressed

	var place_pressed := Input.is_key_pressed(KEY_R)

	if place_pressed and not _was_place_pressed:
		place_campfire()

	_was_place_pressed = place_pressed
	_handle_craft_key(KEY_1, PlayerCraftingSystem.STONE_AXE)
	_handle_craft_key(KEY_2, PlayerCraftingSystem.STONE_PICKAXE)
	_handle_craft_key(KEY_3, PlayerCraftingSystem.CAMPFIRE)
	_handle_craft_key(KEY_4, PlayerCraftingSystem.STRAW_MAT)
	_handle_craft_key(KEY_5, PlayerCraftingSystem.SIMPLE_CHEST)
	_handle_build_key(KEY_6, BuildingCatalogScript.CAMPFIRE)
	_handle_build_key(KEY_7, BuildingCatalogScript.STRAW_MAT)

func _handle_craft_key(key_code: Key, item_id: String) -> void:
	var is_pressed := Input.is_key_pressed(key_code)
	var was_pressed: bool = _craft_key_states.get(key_code, false)

	if is_pressed and not was_pressed:
		craft_item(item_id)

	_craft_key_states[key_code] = is_pressed

func _handle_build_key(key_code: Key, building_id: String) -> void:
	var is_pressed := Input.is_key_pressed(key_code)
	var was_pressed: bool = _build_key_states.get(key_code, false)

	if is_pressed and not was_pressed:
		build_catalog_building(building_id)

	_build_key_states[key_code] = is_pressed

func _find_nearest_resource() -> WorldResourceInstance:
	if get_tree() == null:
		return null

	var compatible_resource := _find_nearest_resource_by_compatibility(true)

	if compatible_resource != null:
		return compatible_resource

	return _find_nearest_resource_by_compatibility(false)

func _find_nearest_resource_by_compatibility(require_compatible: bool) -> WorldResourceInstance:
	var nearest_resource: WorldResourceInstance = null
	var nearest_distance := gather_radius

	for node in get_tree().get_nodes_in_group("gatherable_resource"):
		var resource := node as WorldResourceInstance

		if resource == null or not resource.can_gather():
			continue

		if require_compatible and not resource.can_gather_with(inventory):
			continue

		var distance := global_position.distance_to(resource.global_position)

		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_resource = resource

	return nearest_resource

func _clamp_to_map() -> void:
	if _ground_layer == null or _map_data == null:
		return

	var map_size := _ground_layer.get_map_size()
	position.x = clampf(position.x, 0.0, map_size.x)
	position.y = clampf(position.y, 0.0, map_size.y)
