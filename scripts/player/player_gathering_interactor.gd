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
