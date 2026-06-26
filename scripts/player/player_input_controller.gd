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
