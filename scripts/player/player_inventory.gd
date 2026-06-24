class_name PlayerInventory
extends RefCounted

const SLOT_CAPACITY: int = 20

var _items: Dictionary = {}
var _slot_item_ids: Array[String] = []

func _init() -> void:
	_slot_item_ids.resize(SLOT_CAPACITY)
	_slot_item_ids.fill("")

## Adds a positive item amount to the inventory.
func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return

	if not _items.has(item_id):
		var free_slot_index := _find_first_free_slot()

		if free_slot_index < 0:
			push_warning("PlayerInventory has no free slot for item: %s" % item_id)
			return

		_slot_item_ids[free_slot_index] = item_id

	_items[item_id] = get_count(item_id) + amount

## Returns true when the inventory contains at least the requested amount.
func has_item(item_id: String, amount: int = 1) -> bool:
	return get_count(item_id) >= amount

## Returns true when every required item amount is available.
func has_items(requirements: Dictionary) -> bool:
	for item_id in requirements.keys():
		var required_amount: int = requirements[item_id]

		if not has_item(item_id, required_amount):
			return false

	return true

## Removes items when available and returns whether the removal succeeded.
func remove_item(item_id: String, amount: int = 1) -> bool:
	if item_id.is_empty() or amount <= 0 or not has_item(item_id, amount):
		return false

	var next_count := get_count(item_id) - amount

	if next_count <= 0:
		_items.erase(item_id)
		_clear_item_slot(item_id)
	else:
		_items[item_id] = next_count

	return true

## Removes all required items when available and returns whether it succeeded.
func remove_items(requirements: Dictionary) -> bool:
	if not has_items(requirements):
		return false

	for item_id in requirements.keys():
		remove_item(item_id, requirements[item_id])

	return true

## Returns the current amount of one item.
func get_count(item_id: String) -> int:
	return int(_items.get(item_id, 0))

## Returns a copy of all stored item counts.
func get_all_items() -> Dictionary:
	return _items.duplicate()

## Returns the fixed number of slots exposed to inventory interfaces and saves.
func get_slot_capacity() -> int:
	return SLOT_CAPACITY

## Returns the item occupying a slot, or an empty string when the slot is unused.
func get_slot_item_id(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= _slot_item_ids.size():
		return ""

	return _slot_item_ids[slot_index]

## Returns the stack count currently shown in one inventory slot.
func get_slot_item_count(slot_index: int) -> int:
	return get_count(get_slot_item_id(slot_index))

func _find_first_free_slot() -> int:
	for slot_index in range(_slot_item_ids.size()):
		if _slot_item_ids[slot_index].is_empty():
			return slot_index

	return -1

func _clear_item_slot(item_id: String) -> void:
	for slot_index in range(_slot_item_ids.size()):
		if _slot_item_ids[slot_index] == item_id:
			_slot_item_ids[slot_index] = ""
			return
