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
