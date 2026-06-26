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
